--[[
	InspectionController — 점검 보고 입력(내 화면). 정본: InspectionSensor.cs의 키·문구. 서버(InspectionSensor)가 보낸 보고 포커스가 있을 때만 동작한다.
	Z = 정상(또는 있음) / X = 이상(또는 없음)을 0.5초(SensingRules.ReportHoldSeconds) 길게 누르면 서버에 보고 요청을 보낸다.
	키를 바꿔 잡으면 처음부터. 보고했으면 «보고함 · 다른 키로 바꾸기»(정정). 판정은 서버가 한다 — 여기는 입력과 문구뿐이다.
	점검 지시 목록(임시, 태블릿 P4에서 교체): Remotes.InspectionOrders가 보낸 문장을 그대로 오른쪽 위에 쌓고, 보고한 줄에는 취소선만 긋는다.
	같은 자리의 근무 지시 문자·수칙 목록과 가운데 하루 요약은 Remotes.NightHud가 보낸다(역시 임시).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientState = require(ReplicatedStorage.Shared.ClientState)
local SensingRules = require(ReplicatedStorage.Shared.Core.SensingRules)
local DaySummary = require(ReplicatedStorage.Shared.Core.DaySummary)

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

local function textBlock(parent, textSize, order)
	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(1, 0, 0, 0)
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.LayoutOrder = order
	text.BackgroundTransparency = 0.45
	text.BackgroundColor3 = Color3.new(0, 0, 0)
	text.BorderSizePixel = 0
	text.TextColor3 = WHITE
	text.Font = Enum.Font.SourceSans
	text.TextSize = textSize
	text.TextWrapped = true
	text.RichText = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Visible = false
	text.Parent = parent
	return text
end

local function setBlock(text, rows)
	text.Text = table.concat(rows, "\n")
	text.Visible = #rows > 0
end

-- 임시 HUD: 오른쪽 위에 점검 지시 · 근무 지시 문자(최근 4통) · 수칙, 가운데에 하루 요약.
local function buildTempHud()
	local orderGui = Instance.new("ScreenGui")
	orderGui.Name = "InspectionOrderHud"
	orderGui.ResetOnSpawn = false
	orderGui.DisplayOrder = 19

	local column = Instance.new("Frame")
	column.AnchorPoint = Vector2.new(1, 0)
	column.Position = UDim2.new(1, -16, 0, 64) -- 오른쪽 위(배터리 아래). 왼쪽은 개발자 패널 자리
	column.Size = UDim2.new(0, 360, 1, -80)
	column.BackgroundTransparency = 1
	column.Parent = orderGui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = column

	local hud = {
		column = column,
		ring = textBlock(column, 18, 0),
		orders = textBlock(column, 18, 1),
		log = textBlock(column, 15, 2),
		rules = textBlock(column, 14, 3),
		summary = textBlock(orderGui, 18, 0),
	}
	hud.summary.AnchorPoint = Vector2.new(0.5, 0.5)
	hud.summary.Position = UDim2.new(0.5, 0, 0.45, 0)
	hud.summary.Size = UDim2.new(0, 560, 0, 0)
	hud.summary.BackgroundTransparency = 0.15

	orderGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return hud
end

local function escape(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- 결과에는 수치 없이 말만. 어긴 수칙은 빨간 줄(유니티 결과창과 같다). 제목·항목 말은 임시 표기.
local function summaryRows(s)
	local rows = { ("<b>%d일차 %s</b>"):format(s.day, s.absent and "결근" or "근무 종료"), ("점검 %d/%d"):format(s.reported, s.total) }
	if #s.times > 0 then table.insert(rows, "어긴 시각 " .. table.concat(s.times, " · ")) end
	for i, line in s.lines do
		local text = escape(line.text)
		if line.struck then text = '<font color="#E06464"><s>' .. text .. "</s></font>" end
		if line.mark ~= "" then text ..= '  <font color="#9AA5AB">— ' .. line.mark .. "</font>" end
		if line.note ~= "" then text ..= '  <font color="#7FA6B8">(' .. escape(line.note) .. ")</font>" end
		table.insert(rows, ("%d. %s"):format(i, text))
	end
	return rows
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
	local hud = buildTempHud()
	remotes:WaitForChild("InspectionOrders").OnClientEvent:Connect(function(lines)
		local rows = {}
		for _, line in lines do
			table.insert(rows, if line.done then "<s>" .. line.text .. "</s>" else line.text)
		end
		setBlock(hud.orders, rows)
	end)
	remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		local rows = {}
		if kind == "log" then
			for i = math.max(1, #payload - 3), #payload do
				local text = escape(payload[i].text)
				table.insert(rows, if payload[i].done then "<s>" .. text .. "</s>" else text)
			end
			setBlock(hud.log, rows)
		elseif kind == "rules" then
			for i, text in payload do table.insert(rows, ("%d. %s"):format(i, DaySummary.RichText(text))) end
			setBlock(hud.rules, rows)
		elseif kind == "summary" then
			setBlock(hud.summary, payload and summaryRows(payload) or {})
			hud.column.Visible = payload == nil -- 좁은 화면에서 요약이 오른쪽 목록을 덮는다. 밤이 끝났으니 목록은 감춘다
		elseif kind == "duty" then
			-- 벨 소리 에셋이 아직 없어 글로 알린다(임시).
			setBlock(hud.ring, payload.ringing and { "[임시] 전화벨" } or {})
		end
	end)

	local interrupted = false -- 보고 도중 시체가 떨어지는 동안
	focusRemote.OnClientEvent:Connect(function(kind, payload)
		if kind == "interrupt" then
			interrupted = payload
		elseif kind == "focus" then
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
		if interrupted or (not z and not x) then
			hold = 0
		else
			local anomaly = x
			if hold > 0 and holdAnomaly ~= anomaly then hold = 0 end -- 키를 바꿔 잡았으면 처음부터
			holdAnomaly = anomaly
			if hold <= 0 then reportRemote:FireServer("hold") end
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
