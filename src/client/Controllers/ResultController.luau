--[[
	ResultController — 근무가 끝난 뒤의 화면(내 화면에만): 암전 → 근무 일지 → 일차 소개. 정본: DutyLogView.cs · ResultController.cs · ResultInspectionNotes.cs · DayIntro.cs.
	순서는 서버(ResultFlow)가 쥐고 NightHud "result" {phase}로 알린다. 확인을 누르면 "resultNext"를 보낸다.
	수치·등급·위반 이유는 적지 않는다. 어긴 수칙에 빨간 줄만 위에서부터 긋고, 다 그은 뒤에 확인이 열린다. 긋는 동안 아무 키나 누르면 바로 다 긋는다.
	5일차 피날레 뒤에는 일지 대신 엔딩 크레딧(EndingCredits.cs)이 뜬다. QUIT 글자가 다 나타나면 QUIT이나 아무 키로 넘긴다. 로고 그림 둘(제작지원)은 아직 없다.
	자리·글자·시간은 ResultData·FinaleData.Credits(생성 파일). 임시: 종이·폴더·배경·빨간 줄·일차 로고 그림이 없어 단색과 글자로 대신한다.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientState = require(Shared.ClientState)
local FinaleData = require(Shared.FinaleData)
local ResultData = require(Shared.ResultData)
local DaySummary = require(Shared.Core.DaySummary)

local ResultController = {}

local ORDER = 600 -- 붙잡힘 암전(500)보다 위
local STRIKE_HEIGHT = 3 -- 유니티는 높이 8의 붓 자국 그림. 단색으로 8이면 글자를 덮어 가늘게 한다
local NBSP = "\u{00A0}"
local Boxes, Texts = ResultData.Boxes, ResultData.Texts
local CR = FinaleData.Credits
local SKIP_TYPES = {
	[Enum.UserInputType.Keyboard] = true,
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.MouseButton2] = true,
	[Enum.UserInputType.MouseButton3] = true,
	[Enum.UserInputType.Touch] = true,
	[Enum.UserInputType.Gamepad1] = true,
}

local remote
local gui, canvas, scale, doc, rows, black, intro, confirm
local credits, endingLabel, quit
local labels = {}
local phase -- 서버가 알린 단계. 돌지 않으면 nil
local clock = 0
local strikes = {} -- { bar, body } 위에서부터
local skipped, canConfirm = false, false

local function place(inst, box)
	inst.AnchorPoint = box.Anchor
	inst.Position, inst.Size = box.Position, box.Size
	if box.Size.Y.Offset < 0 then -- 유니티의 높이가 음수인 선: 기준에서 위로 그만큼 그려진다
		inst.Position += UDim2.fromOffset(0, box.Size.Y.Offset)
		inst.Size = UDim2.new(box.Size.X, UDim.new(box.Size.Y.Scale, -box.Size.Y.Offset))
	end
	inst.BorderSizePixel = 0
end

local function box(name, parent, class)
	local data = Boxes[name]
	local f = Instance.new(class or "Frame")
	f.Name = name
	place(f, data)
	f.BackgroundTransparency = data.Transparency or 1
	if data.Color then f.BackgroundColor3 = data.Color end
	f.Parent = parent
	return f
end

local function text(name, parent, content)
	local data = Texts[name]
	local t = Instance.new("TextLabel")
	t.Name = name
	place(t, data)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.SourceSans
	t.TextColor3 = data.Color
	t.TextSize = data.TextSize
	t.TextWrapped = true
	t.RichText = true
	t.TextXAlignment, t.TextYAlignment = data.X, data.Y
	t.Text = content or ""
	t.Parent = parent
	labels[name] = t
	return t
end

-- 글자 크기 한계는 UIScale을 따르지 않고 화면 픽셀로 먹어서(Play에서 확인) 배율을 곱해 둔다.
local function applyLimit(limit)
	limit.MaxTextSize = math.max(1, math.round(limit:GetAttribute("Max") * scale.Scale))
	limit.MinTextSize = math.clamp(math.round(limit:GetAttribute("Min") * scale.Scale), 1, limit.MaxTextSize)
end

-- TMP의 자동 크기: 칸에 들어갈 때까지 줄인다.
local function autoSize(label, min, max)
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit:SetAttribute("Min", min)
	limit:SetAttribute("Max", max)
	applyLimit(limit)
	limit.Parent = label
end

local function fill(parent, name, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- 크레딧의 글 한 줄. d의 X·Y는 유니티 기준 해상도에서의 가운데 점.
local function creditText(parent, d, class)
	local t = Instance.new(class or "TextLabel")
	t.Name = d.Text or "Txt_Ending"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromOffset(d.X, d.Y)
	t.Size = UDim2.fromOffset(d.Width or CR.Paper.Width, d.Height or d.Size * 1.5)
	t.BackgroundTransparency = 1
	t.Font = if d.Bold then Enum.Font.SourceSansBold else Enum.Font.SourceSans
	t.TextSize = d.Size
	t.TextColor3 = CR.Ink
	t.Text = d.Text or ""
	t.Parent = parent
	return t
end

local function buildCredits()
	credits = fill(canvas, "Credits", Color3.new(0, 0, 0))
	credits.Active = true
	local page = Instance.new("Frame")
	page.Name = "Page"
	page.AnchorPoint, page.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	page.Size = UDim2.fromOffset(FinaleData.Canvas.X, FinaleData.Canvas.Y)
	page.BackgroundTransparency = 1
	page.Parent = credits
	local paper = fill(page, "Paper", Boxes.Paper.Color)
	paper.Position, paper.Size = UDim2.fromOffset(CR.Paper.X, CR.Paper.Y), UDim2.fromOffset(CR.Paper.Width, CR.Paper.Height)
	for _, line in CR.Lines do creditText(page, line) end
	endingLabel = creditText(page, CR.Ending)
	quit = creditText(page, CR.Quit, "TextButton")
	quit.TextColor3 = Color3.new(1, 1, 1)
	quit.AutoButtonColor = false
	quit.Activated:Connect(function() ResultController.Quit() end)
end

local function build()
	gui =Instance.new("ScreenGui")
	gui.Name = "ResultScreen"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = ORDER
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false

	-- 유니티 기준 해상도(ResultData.Canvas)의 좌표를 그대로 쓰는 판. rescale이 화면에 맞춘다.
	canvas = Instance.new("Frame")
	canvas.Name = "Canvas"
	canvas.BackgroundTransparency = 1
	scale = Instance.new("UIScale")
	scale.Parent = canvas
	canvas.Parent = gui

	doc = fill(canvas, "Log", Boxes.BG.Color)
	doc.Active = true -- 뒤 화면으로 클릭이 새지 않게
	local paper = box("Paper", box("DutyLog", doc))
	text("Txt_Title", paper, ResultData.Title)
	box("TitleLine", paper)
	local meta = box("Meta", paper)
	text("Txt_Day", meta)
	text("Txt_Hours", meta, ResultData.Hours)
	text("Txt_Patrol", meta, ResultData.Patrol)
	text("Txt_RulesLabel", paper, ResultData.RulesLabel)
	rows = box("Rows", paper)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = rows

	-- 특이사항 칸을 금일 점검 칸으로 쓴다(ResultInspectionNotes.LayOut)
	text("Txt_NotesLabel", paper, ResultData.InspectTitle)
	local notesBox = box("NotesBox", paper)
	notesBox.Size = UDim2.new(notesBox.Size.X, UDim.new(0, ResultData.NotesHeight))
	autoSize(text("Txt_Notes", notesBox), ResultData.NotesMinSize, Texts.Txt_Notes.TextSize)

	box("TailLine", paper)
	text("Txt_Disclaimer", paper, ResultData.Disclaimer)
	confirm = box("Btn_Confirm", paper, "TextButton")
	confirm.Text = ""
	text("Label", confirm, ResultData.Confirm)
	confirm.Activated:Connect(function() ResultController.Confirm() end)
	text("Txt_Remaining", paper)

	buildCredits()

	black = fill(canvas, "Black", Color3.new(0, 0, 0))
	black.ZIndex = 2
	intro = text("Intro", canvas)
	intro.ZIndex = 3

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- 유니티 CanvasScaler(기준 해상도, 가로·세로 반반).
local function rescale()
	local view, base = workspace.CurrentCamera.ViewportSize, ResultData.Canvas
	local k = math.sqrt(view.X / base.X * (view.Y / base.Y))
	scale.Scale = k
	canvas.Size = UDim2.fromScale(1 / k, 1 / k)
	for _, d in doc:GetDescendants() do
		if d:IsA("UITextSizeConstraint") then applyLimit(d) end
	end
end

local function colored(color, s) return `<font color="{color}">{s}</font>` end

local function addRow(i, line)
	local row = Instance.new("Frame")
	row.Name = "Row" .. i
	row.LayoutOrder = i
	row.Size = UDim2.new(1, 0, 0, ResultData.RowHeight)
	row.BackgroundTransparency = 1
	row.Parent = rows
	text("Number", row, i .. ".")
	local content = DaySummary.RichText(line.text)
	if line.mark ~= "" then content ..= "  " .. colored(ResultData.MarkColor, "— " .. line.mark) end
	if line.note ~= "" then content ..= "  " .. colored(ResultData.NoteColor, `({DaySummary.RichText(line.note)})`) end
	local body = text("Body", row, content)
	autoSize(body, Texts.Body.Min, Texts.Body.Max)
	box("Separator", row)
	if line.struck then
		local bar = box("Strike", body)
		bar.Size = UDim2.fromOffset(0, STRIKE_HEIGHT)
		table.insert(strikes, { bar = bar, body = body })
	end
end

local function fillLog(p)
	labels.Txt_Day.Text = ResultData.DayFormat:format(p.day, ResultData.FinalDay)
	labels.Txt_Remaining.Text = ResultData.RemainingFormat:format(math.max(0, ResultData.FinalDay - p.day))

	table.clear(strikes)
	for _, row in rows:GetChildren() do
		if row:IsA("Frame") then row:Destroy() end
	end
	for i, line in p.lines do addRow(i, line) end

	local notes = {}
	for _, n in p.notes do
		-- 항목 하나가 줄 끝에서 갈라지지 않게 묶는다
		local label = if n.wrong then colored(ResultData.WrongColor, n.label) else n.label
		table.insert(notes, DaySummary.RichText((n.name:gsub(" ", NBSP))) .. NBSP .. label)
	end
	labels.Txt_Notes.Text = if #notes > 0 then table.concat(notes, ResultData.InspectJoin) else ResultData.InspectNone
end

local function setConfirm(on)
	canConfirm = on
	confirm.Active, confirm.AutoButtonColor = on, on
	confirm.BackgroundTransparency = if on then 0 else 0.5
end

local function setStrike(s, k)
	local width = math.clamp(s.body.TextBounds.X / math.max(1, s.body.AbsoluteSize.X), 0, 1) -- 줄 길이 = 실제 글자 길이
	s.bar.Size = UDim2.new(width * math.clamp(k, 0, 1), 0, 0, STRIKE_HEIGHT)
end

local function onPhase(p)
	phase, clock = p.phase, 0
	if phase == "clear" then phase = nil end
	gui.Enabled = phase ~= nil
	doc.Visible = phase == "log"
	intro.Visible = phase == "intro"
	local ending = phase == "credits" or phase == "creditsOut"
	credits.Visible = ending
	black.BackgroundTransparency = if phase == "fade" or phase == "creditsOut" then 1 else 0
	setConfirm(false)
	ClientState.Set("DocumentOpen", phase == "log" or ending)
	ClientState.Set("DayIntro", phase == "intro")
	ClientState.Set("Cutscene", phase == "intro")
	if not phase then return end

	rescale()
	if phase == "log" then
		skipped = false
		fillLog(p)
	elseif phase == "credits" then
		endingLabel.Text = CR.Ending.Format:format(p.ending)
		quit.TextTransparency = 1
	elseif phase == "intro" then
		intro.Text = ResultData.IntroFormat:format(p.day)
		intro.TextTransparency = 1
	end
end

-- 빨간 줄을 위에서부터 차례로 긋고, 다 그으면 확인을 연다(DutyLogView.PlayStrikes).
local function updateLog()
	black.BackgroundTransparency = math.clamp(clock / ResultData.FadeInSeconds, 0, 1)
	local t = clock - ResultData.FadeInSeconds - ResultData.StrikeStartDelay
	local step = ResultData.StrikeSeconds + ResultData.StrikeInterval
	for i, s in strikes do
		setStrike(s, if skipped then 1 else (t - (i - 1) * step) / ResultData.StrikeSeconds)
	end
	local finish = math.max(0, #strikes * step - ResultData.StrikeInterval)
	-- 넘기려고 누른 클릭이 확인으로 이어지지 않게 마우스를 뗀 뒤에 연다
	if not canConfirm and (skipped or t >= finish) and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		setConfirm(true)
	end
end

local function updateIntro()
	intro.TextTransparency = 1 - math.clamp(clock / ResultData.IntroFadeInSeconds, 0, 1)
	local out = (clock - ResultData.IntroFadeInSeconds - ResultData.IntroHoldSeconds) / ResultData.IntroFadeOutSeconds
	if out > 0 then
		black.BackgroundTransparency = math.min(out, 1)
		intro.TextTransparency = math.min(out, 1)
	end
end

local function updateCredits()
	black.BackgroundTransparency = math.clamp(clock / CR.FadeInSeconds, 0, 1)
	local k = math.clamp((clock - CR.QuitDelay) / CR.QuitFade, 0, 1)
	quit.TextTransparency = (1 - k) ^ 2 -- DOTween OutQuad
	canConfirm = k >= 1
end

local function update(dt)
	if not phase then return end
	clock += dt
	if phase == "credits" then
		updateCredits()
	elseif phase == "creditsOut" then
		black.BackgroundTransparency = 1 - math.clamp(clock / CR.FadeOutSeconds, 0, 1)
	elseif phase == "fade" then
		black.BackgroundTransparency = 1 - math.clamp(clock / ResultData.FadeOutSeconds, 0, 1)
	elseif phase == "log" then
		updateLog()
	elseif phase == "intro" then
		updateIntro()
	end
end

-- 아무 키: 남은 줄을 바로 긋는다. 일지가 다 밝아진 뒤부터 받는다.
function ResultController.Skip()
	if phase == "log" and clock >= ResultData.FadeInSeconds then skipped = true end
end

function ResultController.Confirm()
	if phase ~= "log" or not canConfirm then return end
	setConfirm(false)
	remote:FireServer("resultNext")
end

-- 크레딧을 넘긴다. 서버가 한 번만 받는다.
function ResultController.Quit()
	if phase == "credits" and canConfirm then remote:FireServer("resultNext") end
end

function ResultController.Start()
	remote = Shared.Remotes:WaitForChild("NightHud")
	build()
	remote.OnClientEvent:Connect(function(kind, payload)
		if kind == "result" then onPhase(payload) end
	end)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if phase then rescale() end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if not SKIP_TYPES[input.UserInputType] then return end
		ResultController.Skip()
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then ResultController.Quit() end -- 왼쪽 클릭은 QUIT 버튼이 받는다
	end)
	RunService.RenderStepped:Connect(update)
end

return ResultController
