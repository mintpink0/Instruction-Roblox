--[[
	InspectionController — 점검 보고 입력(내 화면). 정본: InspectionSensor.cs의 키·문구. 서버(InspectionSensor)가 보낸 보고 포커스가 있을 때만 동작한다.
	Z = 정상(또는 있음) / X = 이상(또는 없음)을 0.5초(SensingRules.ReportHoldSeconds) 길게 누르면 서버에 보고 요청을 보낸다.
	키를 바꿔 잡으면 처음부터. 보고했으면 «보고함 · 다른 키로 바꾸기»(정정). 판정은 서버가 한다 — 여기는 입력과 문구뿐이다.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientState = require(ReplicatedStorage.Shared.ClientState)
local SensingRules = require(ReplicatedStorage.Shared.Core.SensingRules)

local NORMAL_KEY, ANOMALY_KEY = Enum.KeyCode.Z, Enum.KeyCode.X
local WHITE = Color3.new(1, 1, 1)

local InspectionController = {}

local focus = nil -- { id, name, ok, bad, reported, anomaly }
local hold, holdAnomaly = 0, false
local gui, label, bar, barFill
local flashUntil = 0

local function promptText()
	local f = focus
	if not f then return "" end
	if not f.reported then
		return ("%s    [Z] %s   [X] %s"):format(f.name, f.ok, f.bad)
	elseif f.anomaly then
		return ("%s — [%s] 보고함    [Z] %s(으)로 바꾸기"):format(f.name, f.bad, f.ok)
	end
	return ("%s — [%s] 보고함    [X] %s(으)로 바꾸기"):format(f.name, f.ok, f.bad)
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "InspectionHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Enabled = false

	label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 0.82, 0)
	label.Size = UDim2.new(0, 520, 0, 30)
	label.BackgroundTransparency = 0.45
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.BorderSizePixel = 0
	label.TextColor3 = WHITE
	label.Font = Enum.Font.SourceSansBold
	label.TextSize = 20
	label.Parent = gui

	bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0.82, 4)
	bar.Size = UDim2.new(0, 520, 0, 6)
	bar.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
	bar.BorderSizePixel = 0
	bar.Parent = gui
	barFill = Instance.new("Frame")
	barFill.Size = UDim2.new(0, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(230, 220, 160)
	barFill.BorderSizePixel = 0
	barFill.Parent = bar

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function refresh()
	if os.clock() < flashUntil then return end
	gui.Enabled = focus ~= nil
	label.Text = promptText()
end

local function flash(text)
	gui.Enabled = true
	label.Text = text
	flashUntil = os.clock() + 1.5
end

function InspectionController.Start()
	local remotes = ReplicatedStorage.Shared.Remotes
	local focusRemote = remotes:WaitForChild("InspectionFocus")
	local reportRemote = remotes:WaitForChild("InspectionReport")
	build()

	focusRemote.OnClientEvent:Connect(function(kind, payload)
		if kind == "focus" then
			focus = payload
			hold = 0
			refresh()
		elseif kind == "result" then
			hold = 0
			if payload.accepted then
				flash(("접수: %s"):format(payload.anomaly and "이상" or "정상"))
			else
				flash(("거절: %s"):format(payload.reason))
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		if flashUntil > 0 and os.clock() >= flashUntil then
			flashUntil = 0
			refresh()
		end
		local blocked = ClientState.Get("Paused") or ClientState.Get("Caught") or focus == nil
		local z = not blocked and UserInputService:IsKeyDown(NORMAL_KEY)
		local x = not blocked and UserInputService:IsKeyDown(ANOMALY_KEY)
		if not z and not x then
			hold = 0
		else
			local anomaly = x
			if hold > 0 and holdAnomaly ~= anomaly then hold = 0 end -- 키를 바꿔 잡았으면 처음부터
			holdAnomaly = anomaly
			hold += dt
			if hold >= SensingRules.ReportHoldSeconds then
				hold = 0
				reportRemote:FireServer(anomaly)
			end
		end
		barFill.Size = UDim2.new(math.clamp(hold / SensingRules.ReportHoldSeconds, 0, 1), 0, 1, 0)
	end)
end

return InspectionController
