--[[
	BatteryService — 플레이어별 손전등 배터리(서버 권한). 정본: FlashlightBattery.cs, FlashlightPower.cs.

	Player 속성(클라이언트가 읽음): BatteryCharge(0~1), BatterySpare, BatterySwapping, BatterySwapBlocked
	- 손전등이 켜져 있는 동안만 닳는다. 0이 되면 서버가 끈다.
	- R(BatterySwap): 예비 하나 써서 1.2초 꺼졌다가 100%. 0.9 이상·정전 중엔 거부.

	외부 API: AddSpare(player) -> bool(가득이면 false), SetSwapBlocked(player, bool), BlackoutStart(player, darkSeconds)/BlackoutEnd(player),
	          ResetNight(player)(100%, 예비 0), CancelSwap(player)(갈던 중이면 없던 일로), Get(player) -> charge, spare
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Rules = require(ReplicatedStorage.Shared.Config.BatteryRules)
local FlashlightService = require(ServerScriptService.Services.FlashlightService)
local Remotes = ReplicatedStorage.Shared.Remotes

local BatteryService = {}

local charge = {} -- player -> 정확한 값(속성은 조금씩만 갱신)
local swapGen = {} -- player -> 교체 세대. onSwap·ResetNight가 올려서, 이전 task.delay가 새 밤 상태를 덮어쓰지 못하게 한다.

local function publish(player, force)
	local c = charge[player]
	local shown = player:GetAttribute("BatteryCharge") or -1
	if force or math.abs(shown - c) >= 0.002 or (c == 0 and shown ~= 0) then
		player:SetAttribute("BatteryCharge", c)
	end
end

local function notice(player, text)
	Remotes.Notice:FireClient(player, text)
end

function BatteryService.Get(player)
	return charge[player] or 0, player:GetAttribute("BatterySpare") or 0
end

-- 충전량 그대로(밤 전·초기화 전이면 nil). 유니티 `_battery == null` 구분용.
function BatteryService.ChargeOrNil(player)
	return charge[player]
end

function BatteryService.ResetNight(player)
	swapGen[player] = (swapGen[player] or 0) + 1
	charge[player] = 1
	player:SetAttribute("BatterySpare", 0)
	player:SetAttribute("BatterySwapping", false)
	publish(player, true)
end

-- 갈던 중이면 없던 일로 한다(FlashlightPower: 살아 있는 밤이 아니거나 재시작하면 취소). 예비는 돌려주고 손전등은 꺼진 채 둔다.
function BatteryService.CancelSwap(player)
	if not player:GetAttribute("BatterySwapping") then
		return
	end
	swapGen[player] = (swapGen[player] or 0) + 1 -- 진행 중인 교체 타이머를 무효로
	player:SetAttribute("BatterySwapping", false)
	player:SetAttribute("BatterySpare", math.min(Rules.PocketMax, (player:GetAttribute("BatterySpare") or 0) + 1))
end

function BatteryService.AddSpare(player)
	local spare = player:GetAttribute("BatterySpare") or 0
	if spare >= Rules.PocketMax then
		return false
	end
	player:SetAttribute("BatterySpare", spare + 1)
	return true
end

function BatteryService.SetSwapBlocked(player, blocked)
	player:SetAttribute("BatterySwapBlocked", blocked and true or false)
end

-- 소등 연출(FlashlightPower.BlackoutStart/End): 손전등을 끄고 darkSeconds초 켜지지 않게 하며(Player 속성 BlackoutDark),
-- 소등이 끝날 때까지 R을 받지 않는다. 갈던 중이면 그만둔다(예비는 쓰지 않음). 겹친 소등은 수를 센다.
local blackouts = {} -- player -> 진행 중인 소등 수
local darkGen = {} -- player -> 켜기 막힘 세대(새 소등이 시간을 덮어쓴다)

function BatteryService.BlackoutStart(player, darkSeconds)
	blackouts[player] = (blackouts[player] or 0) + 1
	BatteryService.SetSwapBlocked(player, true)
	BatteryService.CancelSwap(player)
	local gen = (darkGen[player] or 0) + 1
	darkGen[player] = gen
	player:SetAttribute("BlackoutDark", true)
	FlashlightService.Set(player, false)
	task.delay(math.max(0, darkSeconds), function()
		if player.Parent and darkGen[player] == gen then
			player:SetAttribute("BlackoutDark", false)
		end
	end)
end

function BatteryService.BlackoutEnd(player)
	local n = math.max(0, (blackouts[player] or 0) - 1)
	blackouts[player] = n
	if n == 0 then
		BatteryService.SetSwapBlocked(player, false)
		darkGen[player] = (darkGen[player] or 0) + 1
		player:SetAttribute("BlackoutDark", false)
	end
end

local function onSwap(player)
	if player:GetAttribute("NoFlashlight") then
		notice(player, Rules.Desk.NoFlashlight) -- 손에 손전등이 없으면 예비를 쓰지 않는다
		return
	end
	local c, spare = BatteryService.Get(player)
	local refusal = Rules.SwapRefusal(c, spare, player:GetAttribute("BatterySwapping"), player:GetAttribute("BatterySwapBlocked"))
	if refusal ~= nil then
		if type(refusal) == "string" then
			notice(player, refusal)
		end
		return
	end
	local wasOn = FlashlightService.IsOn(player)
	local gen = (swapGen[player] or 0) + 1
	swapGen[player] = gen
	player:SetAttribute("BatterySwapping", true)
	player:SetAttribute("BatterySpare", spare - 1)
	FlashlightService.Set(player, false)
	task.delay(Rules.SwapSeconds, function()
		if not player.Parent or swapGen[player] ~= gen then
			return -- 나갔거나, 그 사이 밤이 리셋·다시 교체되어 이 타이머는 낡았다
		end
		charge[player] = 1 -- 남은 양은 버린다
		publish(player, true)
		player:SetAttribute("BatterySwapping", false)
		if wasOn then
			FlashlightService.Set(player, true)
		end
	end)
end

local function step(dt)
	for player, c in pairs(charge) do
		if c > 0 and FlashlightService.IsOn(player) then
			c = math.max(0, c - dt / Rules.FullSeconds)
			charge[player] = c
			publish(player, false)
			if c <= 0 then
				FlashlightService.Set(player, false)
				notice(player, Rules.EmptyHint(player)) -- 예비 R · 책상 · 남은 배터리 찾기
			end
		end
	end
end

function BatteryService.Start()
	local function add(player)
		BatteryService.ResetNight(player)
		player:SetAttribute("BatterySwapBlocked", false)
		if RunService:IsStudio() then
			-- 테스트용(Studio만): Player 속성 DebugBattery = Vector2(충전량, 예비)
			player:GetAttributeChangedSignal("DebugBattery"):Connect(function()
				local v = player:GetAttribute("DebugBattery")
				if typeof(v) == "Vector2" then
					charge[player] = math.clamp(v.X, 0, 1)
					player:SetAttribute("BatterySpare", math.clamp(math.floor(v.Y), 0, Rules.PocketMax))
					publish(player, true)
				end
			end)
		end
	end
	Players.PlayerAdded:Connect(add)
	for _, p in ipairs(Players:GetPlayers()) do
		add(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		charge[p] = nil
		swapGen[p] = nil
		blackouts[p] = nil
		darkGen[p] = nil
	end)
	-- 빈 배터리·교체 중에는 켜기를 아예 거부한다(켰다가 되돌리면 판정 신호에 가짜 true→false가 들어간다). 서버가 최종.
	FlashlightService.CanTurnOn = function(player)
		return (charge[player] or 0) > 0 and not player:GetAttribute("NoFlashlight") and not player:GetAttribute("BatterySwapping") and not player:GetAttribute("BlackoutDark")
	end
	Remotes.BatterySwap.OnServerEvent:Connect(onSwap)
	RunService.Heartbeat:Connect(step)
end

return BatteryService
