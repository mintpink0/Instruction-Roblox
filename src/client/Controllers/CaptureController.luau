--[[
	CaptureController — 붙잡힘 → 재시작의 화면(내 화면에만). 정본: CaptureDirector.cs(공용 틀 — 흔들림·암전·재시작 카드).
	순서와 시간은 서버(CaptureFlow)가 쥐고 NightHud "capture" {phase}로 알린다. 여기서는 그 단계를 그리고, 카드에서 아무 키나 누르면 "captureSkip"을 보낸다.
	첫 단계부터 끝까지 ClientState.Caught — 이동·시점·상호작용이 막히고 태블릿이 숨는다. 결근이면 암전을 결과 화면 뒤에 남긴다.
	임시: 「YOU DIED」는 유니티의 그림 대신 글자. 축별 처형 장면은 없다. 소리는 키만 부른다(에셋 없음).
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CaptureData = require(Shared.CaptureData)
local ClientState = require(Shared.ClientState)
local DirectionSounds = require(Shared.DirectionSounds)
local Vocabulary = require(Shared.Core.Vocabulary)
local CameraController = require(script.Parent.CameraController)

local CaptureController = {}

local OFFSET = "Capture"
local ORDER, ORDER_BEHIND = 500, 10 -- 다른 화면 위 · 결근: 하루 요약(19) 아래
local HIDDEN_HUD = { "HUD", "InspectionOrderHud" } -- 연출 동안 감출 화면(점검 안내와 태블릿은 붙잡히면 스스로 숨는다)
local KEY_TYPES = {
	[Enum.UserInputType.Keyboard] = true,
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.MouseButton2] = true,
	[Enum.UserInputType.MouseButton3] = true,
	[Enum.UserInputType.Touch] = true,
	[Enum.UserInputType.Gamepad1] = true,
}

local remote
local gui, black, card, texts
local phase -- 서버가 알린 단계. 돌지 않으면 nil
local clock, seed, riseSeconds = 0, 0, 0
local axisKey = ""
local hidden = {} -- 감춘 화면
local paused = {} -- 멈춘 소리

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "CaptureCard"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = ORDER
	gui.Enabled = false

	black = Instance.new("Frame")
	black.Name = "Black"
	black.Size = UDim2.fromScale(1, 1)
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BackgroundTransparency = 1
	black.BorderSizePixel = 0
	black.Parent = gui

	card = Instance.new("CanvasGroup")
	card.Name = "Card"
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundTransparency = 1
	card.GroupTransparency = 1
	card.Visible = false
	card.Parent = gui

	texts = {}
	local function text(name, size, at, color, box)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = at
		label.Size = UDim2.fromOffset(box.X, box.Y)
		label.BackgroundTransparency = 1
		label.TextColor3 = color
		label.Font = Enum.Font.SourceSans
		label.TextSize = size
		label.TextWrapped = true
		label.Text = ""
		local scale = Instance.new("UIScale")
		scale.Parent = label
		label.Parent = card
		texts[name] = label
		return label
	end
	for name, t in CaptureData.Texts do
		text(name, t.Size, UDim2.fromScale(t.At.X, t.At.Y), t.Color, Vector2.new(1500, t.Size * 5))
	end
	local logo = CaptureData.Logo
	local mark = text("Logo", 100, UDim2.fromScale(0.5, 0.5), Color3.fromRGB(150, 20, 18), logo.Size)
	mark.Font = Enum.Font.Garamond
	mark.TextScaled = true
	mark.Text = "YOU DIED"

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- 유니티 CanvasScaler(기준 해상도, 가로·세로 반반).
local function rescale()
	local view, base = workspace.CurrentCamera.ViewportSize, CaptureData.Canvas
	local k = math.sqrt(view.X / base.X * (view.Y / base.Y))
	for _, label in texts do
		label.UIScale.Scale = k
	end
	local shift = CaptureData.Logo.Offset * k
	texts.Logo.Position = UDim2.new(0.5, shift.X, 0.5, shift.Y)
end

local function playSound(key)
	local entry = DirectionSounds.FindExact(key)
	if not entry then
		print(("[소리] %s 2D (에셋 없음)"):format(key))
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = entry.Id
	s.Volume = entry.Volume or 1
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 20)
end

-- 소리 끊김(AudioListener.pause): 지금 나는 소리를 모두 멈춘다.
local function cutSounds()
	for _, root in { workspace, SoundService } do
		for _, s in root:GetDescendants() do
			if s:IsA("Sound") and s.IsPlaying then
				s:Pause()
				table.insert(paused, s)
			end
		end
	end
end

local function resumeSounds()
	for _, s in paused do
		if s.Parent then s:Resume() end
	end
	table.clear(paused)
end

local function hideHud()
	for _, name in HIDDEN_HUD do
		local other = gui.Parent:FindFirstChild(name)
		if other and other.Enabled then
			other.Enabled = false
			table.insert(hidden, other)
		end
	end
end

local function restoreHud()
	for _, other in hidden do
		other.Enabled = true
	end
	table.clear(hidden)
end

-- CanvasGroup은 완전히 투명해도 지난 그림이 화면에 남을 때가 있어(Play에서 확인) 0이면 끈다.
local function setCard(alpha)
	card.GroupTransparency = 1 - alpha
	card.Visible = alpha > 0
end

local function clearShake()
	CameraController.Offsets[OFFSET] = nil
end

local function reset()
	phase = nil
	clearShake()
	resumeSounds()
	restoreHud()
	black.BackgroundTransparency = 1
	setCard(0)
	gui.Enabled = false
	gui.DisplayOrder = ORDER
	ClientState.Set("Caught", false)
end

local function onPhase(p)
	if p.phase == "clear" then
		reset()
		return
	end
	phase, clock = p.phase, 0
	gui.Enabled = true
	if phase == "rise" then
		ClientState.Set("Caught", true)
		axisKey = string.lower(Vocabulary.FearAxisName[p.axis])
		riseSeconds, seed = p.seconds, math.random() * 100
		hideHud()
		playSound("capture.rise." .. axisKey)
		if p.axis == Vocabulary.FearAxis.Auditory then playSound("capture.rise2.auditory") end
		playSound("capture.breath")
	elseif phase == "black" then
		clearShake()
		cutSounds()
		black.BackgroundTransparency = 0
		playSound("capture.cut")
		playSound("capture.cut." .. axisKey)
	elseif phase == "card" then
		rescale()
		texts.Title.Text = p.title
		texts.Sign.Text = p.sign
		texts.Sources.Text = p.line or ""
		texts.Hint.Text = CaptureData.Hint
		playSound("capture.precard." .. axisKey)
		playSound("capture.died")
		playSound("capture.card")
	elseif phase == "wake" then
		setCard(0)
		resumeSounds()
		playSound("capture.return")
		playSound("capture.wake")
	elseif phase == "absent" then
		-- 결근: 암전은 그대로 두고 결과가 그 위에 보이게 한다. 조작은 새 밤까지 막혀 있다.
		gui.DisplayOrder = ORDER_BEHIND
		resumeSounds()
		restoreHud()
	end
end

-- 흔들림: 끝으로 갈수록 세고 빠르게(PreCapture).
local function shake()
	local k = math.clamp(clock / riseSeconds, 0, 1)
	local amp = CaptureData.ShakeDegrees * k * k
	local f = 9 + 14 * k
	local function wave(offset, scale)
		return math.rad(math.clamp(math.noise(seed + offset, clock * f) * 1.35, -1, 1) * amp * scale)
	end
	CameraController.Offsets[OFFSET] = { Rotation = CFrame.Angles(wave(0, 1), wave(7.3, 1), wave(13.1, 0.5)) }
end

local function update(dt)
	if not phase then return end
	clock += dt
	local k = math.clamp(clock / CaptureData.FadeSeconds, 0, 1)
	if phase == "rise" then
		shake()
	elseif phase == "card" then
		setCard(k)
	elseif phase == "cardOut" then
		setCard(1 - k)
	elseif phase == "wake" then
		black.BackgroundTransparency = k
	end
end

-- 카드 넘기기(Input.anyKeyDown). 언제부터 받을지는 서버가 정한다.
function CaptureController.Skip()
	if phase == "card" then remote:FireServer("captureSkip") end
end

function CaptureController.Start()
	remote = Shared.Remotes:WaitForChild("NightHud")
	build()
	remote.OnClientEvent:Connect(function(kind, payload)
		if kind == "capture" then onPhase(payload) end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if KEY_TYPES[input.UserInputType] then CaptureController.Skip() end
	end)
	RunService.RenderStepped:Connect(update)
end

return CaptureController
