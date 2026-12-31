--[[
	FinaleController — 5일차 피날레의 화면(내 화면에만). 정본: FinaleDirector.cs(강제 복귀 컷 · 메시지 확인 · 창밖 남자를 봤는지).
	순서와 시간은 서버(FinaleFlow)가 쥐고 NightHud "finale" {phase}로 알린다. 여기서는 암전과 문구를 그리고,
	메시지란을 보고 있으면 "finaleChecked"를, 창밖 남자가 보이는지가 바뀌면 "finaleSight"를 보낸다.
	암전 동안에는 ClientState.ControlsHeld — 이동·시점만 막고 태블릿은 그대로 둔다(알람이 울려야 한다).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientState = require(Shared.ClientState)
local FinaleData = require(Shared.FinaleData)
local DirectionController = require(script.Parent.DirectionController)
local TabletController = require(script.Parent.TabletController)

local FinaleController = {}

local ORDER = 450 -- 붙잡힘(500) 아래
local WINDOW_ID = "finale.window"

local remote
local gui, black, label
local phase, clock = nil, 0
local sight = false

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "FinaleScreen"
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

	label = Instance.new("TextLabel")
	label.Name = "Text"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromOffset(FinaleData.TextBox.X, FinaleData.TextBox.Y)
	label.BackgroundTransparency = 1
	label.TextColor3 = FinaleData.TextColor
	label.Font = Enum.Font.SourceSans
	label.TextSize = FinaleData.TextSize
	label.TextWrapped = true
	label.Text = ""
	Instance.new("UIScale").Parent = label
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function onPhase(p)
	phase, clock, sight = p.phase, 0, false
	local cut = phase == "fadeOut" or phase == "notice" or phase == "fadeIn"
	gui.Enabled = cut
	ClientState.Set("ControlsHeld", cut)
	label.Text = ""
	if phase == "notice" then
		local view, base = workspace.CurrentCamera.ViewportSize, FinaleData.Canvas
		label.UIScale.Scale = math.sqrt(view.X / base.X * (view.Y / base.Y))
		label.Text = FinaleData.ShiftOverNotice
		black.BackgroundTransparency = 0
	elseif phase == "clear" then
		phase = nil
	end
end

local function update(dt)
	if not phase then return end
	clock += dt
	local k = math.clamp(clock / FinaleData.FadeSeconds, 0, 1)
	if phase == "fadeOut" then
		black.BackgroundTransparency = 1 - k
	elseif phase == "fadeIn" then
		black.BackgroundTransparency = k
	elseif phase == "wait" then
		if TabletController.ShowsMessages() then
			phase = nil -- 한 번만 알린다
			remote:FireServer("finaleChecked")
		end
	elseif phase == "gaze" then
		-- 확대한 태블릿이 화면을 덮고 있으면 보이지 않는 것으로 친다
		local now = not ClientState.Get("TabletZoomed") and DirectionController.Recognized(WINDOW_ID)
		if now ~= sight then
			sight = now
			remote:FireServer("finaleSight", now)
		end
	end
end

function FinaleController.Start()
	remote = Shared.Remotes:WaitForChild("NightHud")
	build()
	remote.OnClientEvent:Connect(function(kind, payload)
		if kind == "finale" then onPhase(payload) end
	end)
	RunService.RenderStepped:Connect(update)
end

return FinaleController
