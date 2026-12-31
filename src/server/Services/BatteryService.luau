--[[
	BatteryService — 플레이어별 손전등 배터리(서버 권한). 정본: FlashlightBattery.cs, FlashlightPower.cs.

	Player 속성(클라이언트가 읽음): BatteryCharge(0~1), BatterySpare, BatterySwapping, BatterySwapBlocked
	상태는 그 밤의 NightRun.Battery(FlashlightBattery)에 있고, 여기서는 닳게 하고 갈고 속성으로 내려준다. 첫 밤 전에는 100%·예비 0.
	- 살아 있는 밤에 손전등이 켜져 있는 동안만 닳는다. 0이 되면 서버가 끈다.
	- R(BatterySwap): 1.2초 꺼졌다가 예비 하나를 쓰고 100%(예비는 다 갈았을 때 쓴다). 0.9 이상·정전 중엔 거부.

	외부 API: Bind(player, run)(밤 시작), Sync(player)(값을 밖에서 바꾼 뒤 속성 맞춤), SetSwapBlocked(player, bool),
	          BlackoutStart(player, darkSeconds)/BlackoutEnd(player), CancelSwap(player)(갈던 중이면 없던 일로), Get(player) -> charge, spare
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Rules = require(ReplicatedStorage.Shared.Config.BatteryRules)
local FlashlightService = require(ServerScriptService.Services.FlashlightService)
local FlashlightBattery = require(ServerScriptService.Core.FlashlightBattery)
local Remotes = ReplicatedStorage.Shared.Remotes

local BatteryService = {}

local batteries = {} -- player -> FlashlightBattery(정확한 값. 속성은 조금씩만 갱신)
local runs = {} -- player -> NightRun(첫 밤 전에는 nil)
local swapGen = {} -- player -> 교체 세대. onSwap·CancelSwap이 올려서, 이전 task.delay가 새 밤 상태를 덮어쓰지 못하게 한다.

local function publish(player, force)
	local b = batteries[player]
	local shown = player:GetAttribute("BatteryCharge") or -1
	if force or math.abs(shown - b.Charge) >= 0.002 or (b.Charge == 0 and shown ~= 0) then
		player:SetAttribute("BatteryCharge", b.Charge)
	end
	if player:GetAttribute("BatterySpare") ~= b.Spare then
		player:SetAttribute("BatterySpare", b.Spare)
	end
end

local function live(player)
	local run = runs[player]
	return run ~= nil and run:IsNightActive() and not run:IsCaptured() and not run.CaptureScene and not run.KnockedDown -- 재시작 카드가 떠 있거나 넘어진 동안에도 닳지 않는다
end

local function notice(player, text)
	Remotes.Notice:FireClient(player, text)
end

function BatteryService.Get(player)
	local b = batteries[player]
	if not b then
		return 0, 0
	end
	return b.Charge, b.Spare
end

-- 충전량 그대로(초기화 전이면 nil). 유니티 `_battery == null` 구분용.
function BatteryService.ChargeOrNil(player)
	return batteries[player] and batteries[player].Charge
end

-- 줍기·재시작처럼 NightRun이 값을 바꾼 뒤 부른다.
function BatteryService.Sync(player)
	player:SetAttribute("NoFlashlight", not runs[player]:HasFlashlight())
	publish(player, true)
end

-- 새 밤의 배터리를 잡는다(BeginNight 뒤). 0%로 시작하는 밤에 켜진 채 들어왔으면 안내 없이 끈다.
function BatteryService.Bind(player, run)
	runs[player] = run
	batteries[player] = run.Battery
	BatteryService.Sync(player)
	if run.Battery:IsEmpty() then
		FlashlightService.Set(player, false)
	end
end

-- 갈던 중이면 없던 일로 한다(FlashlightPower: 살아 있는 밤이 아니거나 재시작하면 취소). 예비는 아직 쓰지 않았고 손전등은 꺼진 채 둔다.
function BatteryService.CancelSwap(player)
	if not player:GetAttribute("BatterySwapping") then
		return
	end
	swapGen[player] = (swapGen[player] or 0) + 1 -- 진행 중인 교체 타이머를 무효로
	player:SetAttribute("BatterySwapping", false)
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
	if not live(player) then
		return
	end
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
	FlashlightService.Set(player, false)
	task.delay(Rules.SwapSeconds, function()
		if not player.Parent or swapGen[player] ~= gen then
			return -- 나갔거나, 그 사이 밤이 리셋·다시 교체되어 이 타이머는 낡았다
		end
		local swapped = batteries[player]:Swap() -- 남은 양은 버린다
		publish(player, true)
		player:SetAttribute("BatterySwapping", false)
		if swapped and wasOn then
			FlashlightService.Set(player, true)
		end
	end)
end

local function step(dt)
	for player, b in pairs(batteries) do
		if live(player) and FlashlightService.IsOn(player) then
			local drained = b:Drain(dt)
			publish(player, false)
			if drained or b:IsEmpty() then
				FlashlightService.Set(player, false)
				notice(player, Rules.EmptyHint(player)) -- 예비 R · 책상 · 남은 배터리 찾기
			end
		end
	end
end

function BatteryService.Start()
	local function add(player)
		batteries[player] = FlashlightBattery.new()
		publish(player, true)
		player:SetAttribute("BatterySwapping", false)
		player:SetAttribute("BatterySwapBlocked", false)
		if RunService:IsStudio() then
			-- 테스트용(Studio만): Player 속성 DebugBattery = Vector2(충전량, 예비)
			player:GetAttributeChangedSignal("DebugBattery"):Connect(function()
				local v = player:GetAttribute("DebugBattery")
				if typeof(v) == "Vector2" then
					batteries[player]:DebugSet(v.X, math.floor(v.Y))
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
		batteries[p] = nil
		runs[p] = nil
		swapGen[p] = nil
		blackouts[p] = nil
		darkGen[p] = nil
	end)
	-- 빈 배터리·교체 중에는 켜기를 아예 거부한다(켰다가 되돌리면 판정 신호에 가짜 true→false가 들어간다). 서버가 최종.
	FlashlightService.CanTurnOn = function(player)
		return (BatteryService.Get(player)) > 0 and not player:GetAttribute("NoFlashlight") and not player:GetAttribute("BatterySwapping") and not player:GetAttribute("BlackoutDark")
	end
	Remotes.BatterySwap.OnServerEvent:Connect(onSwap)
	RunService.Heartbeat:Connect(step)
end

return BatteryService
