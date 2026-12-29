--[[
	BatteryController — 배터리 화면 쪽: 약해짐·누렇게·깜빡임, 빈 손전등 딱깍, R 교체 요청, 우상단 HUD, 알림 한 줄.
	정본: FlashlightPower.cs, BatteryHud.cs. 값은 서버가 Player 속성으로 내려준다(BatteryService).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Config.BatteryRules)
local ClientState = require(ReplicatedStorage.Shared.ClientState)
local Remotes = ReplicatedStorage.Shared.Remotes
local Flashlight = require(script.Parent.FlashlightController)

local BatteryController = {}

local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local AMBER = Color3.fromRGB(255, 176, 60)
local RED = Color3.fromRGB(230, 60, 50)

local ui = {}
local nextFlicker = nil
local flickerUntil = 0
local noticeUntil = 0
local swapStart = nil
local dryFlashUntil = 0 -- 빈 손전등 딱깍 번쩍이 끝나는 시각(os.clock). 0 = 없음

local function charge()
	return player:GetAttribute("BatteryCharge") or 1
end

local function spare()
	return player:GetAttribute("BatterySpare") or 0
end

function BatteryController.ShowNotice(text, seconds)
	if not ui.notice or ClientState.Get("TabletIntro") then
		return -- HUD가 아직 없거나 1일차 태블릿 안내 중에는 띄우지 않는다
	end
	ui.notice.Text = text
	ui.notice.Visible = true
	noticeUntil = os.clock() + (seconds or Rules.Desk.NoticeSeconds)
end

local function dryClick()
	-- TODO 딱깍 소리(에셋 업로드 후)
	dryFlashUntil = os.clock() + Rules.DryFlashSeconds -- 연타하면 끝 시각만 미룬다(타이머 여러 개 금지)
	Flashlight.SetDryFlash(true)
end

local function onSwap(_, state)
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if ClientState.Get("Paused") or ClientState.Get("Caught") then
		return Enum.ContextActionResult.Pass
	end
	Remotes.BatterySwap:FireServer()
	return Enum.ContextActionResult.Sink
end

local function updateLight(now)
	if dryFlashUntil > 0 and now >= dryFlashUntil then
		dryFlashUntil = 0
		Flashlight.SetDryFlash(false)
	end
	local c = charge()
	if c <= 0 then
		Flashlight.SetOutput(Rules.DryFlashIntensity, 0.3, Rules.YellowColor)
		nextFlicker = nil
		return
	end
	local b, r = Rules.IntensityScale(c), Rules.RangeScale(c)
	local tintBase = Color3.fromRGB(255, 240, 208):Lerp(Rules.YellowColor, Rules.Yellowing(c))

	-- 깜빡임: 30% 아래에서 min~max초마다 2~3번 짧게 꺼짐
	local lo, hi = Rules.FlickerGap(c)
	if Flashlight.IsOn() and lo then
		if not nextFlicker then
			nextFlicker = now + lo + math.random() * (hi - lo)
		elseif now >= nextFlicker then
			flickerUntil = now + 0.12 * math.random(2, 3) * 2
			nextFlicker = now + lo + math.random() * (hi - lo)
		end
	else
		nextFlicker = nil
	end
	if now < flickerUntil then
		local phase = math.floor((flickerUntil - now) / 0.12) % 2
		if phase == 0 then
			b = 0
		end
	end
	Flashlight.SetOutput(b, r, tintBase)
end

local function updateHud(now)
	if not ui.fill then
		return -- HUD 바인딩 전
	end
	local c = charge()
	local swapping = player:GetAttribute("BatterySwapping")
	local shown = c
	if swapping then
		swapStart = swapStart or now
		shown = math.clamp((now - swapStart) / Rules.SwapSeconds, 0, 1) -- 막대가 다시 차오름
	else
		swapStart = nil
	end
	local color = WHITE
	local visible = true
	if not swapping and c < Rules.LowBelow then
		color = RED
		visible = (now % 0.8) < 0.5
	elseif not swapping and c < Rules.DimBelow then
		color = AMBER
	end
	ui.fill.Size = UDim2.new(math.max(0, shown) * 1, -6 * shown, 1, -6)
	ui.fill.BackgroundColor3 = color
	ui.fill.Visible = visible and shown > 0
	ui.stroke.Color = color
	local s = spare()
	ui.spare1.BackgroundTransparency = s >= 1 and 0 or 1
	ui.spare2.BackgroundTransparency = s >= 2 and 0 or 1
	ui.hint.Visible = s > 0 and c < Rules.DimBelow and not swapping and not player:GetAttribute("NoFlashlight")
	if ui.notice.Visible and now > noticeUntil then
		ui.notice.Visible = false
	end
end

function BatteryController.Start()
	-- HUD가 늦어도 빛 처리·교체 입력은 바로 동작하도록 UI 바인딩만 따로 기다린다. ui.fill이 마지막에 채워져 바인딩 완료 표시가 된다.
	task.spawn(function()
		local hud = player:WaitForChild("PlayerGui"):WaitForChild("HUD")
		local bat = hud:WaitForChild("Battery")
		ui.stroke = bat.Body:FindFirstChildOfClass("UIStroke")
		ui.spare1 = bat.Spare1
		ui.spare2 = bat.Spare2
		ui.hint = bat.SwapHint
		ui.notice = hud:WaitForChild("Notice")
		ui.fill = bat.Body.Fill
	end)

	Flashlight.CanTurnOn = function()
		if player:GetAttribute("NoFlashlight") then
			BatteryController.ShowNotice(Rules.Desk.NoFlashlight) -- 손이 비어 있다: 딸깍도 없다
			return false
		end
		if player:GetAttribute("BatterySwapping") or player:GetAttribute("BlackoutDark") then
			return false -- 소등 순간 잠깐은 켜지지 않는다(FlashlightPower.CanTurnOn)
		end
		if charge() <= 0 then
			dryClick()
			BatteryController.ShowNotice(Rules.EmptyHint(player))
			return false
		end
		return true
	end

	Remotes.Notice.OnClientEvent:Connect(function(text)
		BatteryController.ShowNotice(text)
	end)
	ContextActionService:BindAction("NightDutyBatterySwap", onSwap, false, Rules.SwapKey)
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		updateLight(now)
		updateHud(now)
	end)
end

return BatteryController
