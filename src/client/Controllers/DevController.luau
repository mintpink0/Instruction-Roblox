--[[
	DevController — 개발자 모드(DevMode) 패널. 최소판(P2-4). F7로 열고 닫는다. 서버(DevService)가 허용한 계정만 명령이 먹는다.
	버튼: 센서 켜기 · 센서 로그 · 문 전부 열기/닫기(Direction) · 구역 순간이동 · 앵커 순간이동 · 대상(JudgeId) 앞으로 순간이동.
	패널이 열려 있는 동안 ClientState.Paused = true(시점·상호작용·손전등 입력·이동 멈춤)로 마우스를 푼다.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapData = require(ReplicatedStorage.Shared.MapData)
local ClientState = require(ReplicatedStorage.Shared.ClientState)

local TOGGLE_KEY = Enum.KeyCode.F7
local WHITE = Color3.new(1, 1, 1)
local BTN = Color3.fromRGB(52, 52, 60)
local BTN_ON = Color3.fromRGB(40, 110, 70)
local HEAD = Color3.fromRGB(28, 28, 34)

local DevController = {}

local player = Players.LocalPlayer
local remote
local gui, list, status, sensorBtn, logBtn
local isOpen = false
local targetsBuilt = false

local function label(parent, text, order, color, height)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -8, 0, height or 22)
	l.LayoutOrder = order
	l.BackgroundColor3 = color or HEAD
	l.BorderSizePixel = 0
	l.TextColor3 = WHITE
	l.Font = Enum.Font.SourceSansBold
	l.TextSize = 15
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = " " .. text
	l.Parent = parent
	return l
end

local function button(parent, text, order, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -8, 0, 26)
	b.LayoutOrder = order
	b.BackgroundColor3 = BTN
	b.BorderSizePixel = 0
	b.TextColor3 = WHITE
	b.Font = Enum.Font.SourceSans
	b.TextSize = 15
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Text = " " .. text
	b.Parent = parent
	b.Activated:Connect(onClick)
	return b
end

local function fire(cmd, arg)
	remote:FireServer(cmd, arg)
end

local function buildTargets(order)
	label(list, "구역", order, HEAD)
	for i, z in ipairs(MapData.Zones) do
		if not z.OutOfScope then
			order += 1
			button(list, i .. ". " .. z.Space, order, function() fire("zone", i) end)
		end
	end
	order += 1
	label(list, "앵커", order, HEAD)
	for _, a in ipairs(MapData.StageAnchors) do
		order += 1
		button(list, a.Id, order, function() fire("anchor", a.Id) end)
	end
	order += 1
	label(list, "대상 앞으로", order, HEAD)
	local ids = {}
	for _, inst in ipairs(CollectionService:GetTagged("JudgeTarget")) do
		local id = inst:GetAttribute("JudgeId")
		if type(id) == "string" then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		order += 1
		button(list, id, order, function() fire("target", id) end)
	end
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "DevPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.Enabled = false

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 280, 0.8, 0)
	frame.Position = UDim2.new(0, 12, 0.1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local title = label(frame, "DevMode (F7)", 0, Color3.fromRGB(60, 40, 90), 24)
	title.Size = UDim2.new(1, 0, 0, 24)

	status = Instance.new("TextLabel")
	status.Size = UDim2.new(1, 0, 0, 36)
	status.Position = UDim2.new(0, 0, 1, -36)
	status.BackgroundColor3 = HEAD
	status.BorderSizePixel = 0
	status.TextColor3 = Color3.fromRGB(190, 230, 190)
	status.Font = Enum.Font.SourceSans
	status.TextSize = 14
	status.TextWrapped = true
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Text = " "
	status.Parent = frame

	list = Instance.new("ScrollingFrame")
	list.Position = UDim2.new(0, 0, 0, 26)
	list.Size = UDim2.new(1, 0, 1, -64)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = list

	label(list, "센서·문", 1, HEAD)
	sensorBtn = button(list, "센서 꺼짐", 2, function() fire("sensor") end)
	logBtn = button(list, "센서 로그 꺼짐", 3, function() fire("log") end)
	button(list, "문 전부 열기 (Direction)", 4, function() fire("doors", true) end)
	button(list, "문 전부 닫기 (Direction)", 5, function() fire("doors", false) end)
	label(list, "밤·점검", 6, HEAD)
	button(list, "1일차 밤 시작", 7, function() fire("night", 1) end)
	button(list, "2일차 밤 시작", 8, function() fire("night", 2) end)
	button(list, "3일차 밤 시작", 9, function() fire("night", 3) end)
	button(list, "시계 → 02:16(136)", 10, function() fire("minute", 136) end)
	button(list, "시계 → 03:50(230)", 11, function() fire("minute", 230) end)
	button(list, "점검 계획 출력(서버)", 12, function() fire("plan") end)
	button(list, "밤 정산(04:00)", 13, function() fire("endnight") end)
	button(list, "붙잡힌 밤 재시작", 14, function() fire("restart") end)
	label(list, "조우(긴장 디렉터)", 14, HEAD)
	button(list, "다음 조우 강제", 14, function() fire("enc", "force") end)
	button(list, "조우 단계 건너뛰기", 14, function() fire("enc", "skip") end)
	button(list, "자동 연출 켬/끔", 14, function() fire("enc", "auto") end)
	button(list, "조우 상태 출력(서버)", 14, function() fire("plan") end)
	button(list, "다음 점검 지시 강제", 24, function() fire("order") end)
	button(list, "다음 근무 지시 강제", 13, function() fire("duty") end) -- 20 이후는 buildTargets가 쓴다
	button(list, "청각 축 +25(심박·흔들림)", 13, function() fire("axis", "Auditory") end)
	button(list, "조도 축 +25(눈 깜빡임)", 13, function() fire("axis", "Illuminance") end)
	button(list, "배치 축 +25", 13, function() fire("axis", "Layout") end)
	button(list, "경비실 버티기 +30초", 13, function() fire("camp", 30) end)
	button(list, "1일차 책상에 손전등·배터리 다시 놓기", 13, function() fire("desk") end)
	button(list, "시계 → 02:00(120, 일지)", 10, function() fire("minute", 120) end)
	label(list, "연출 신호(수칙 판정 시험)", 15, HEAD)
	local cues = { { "빨간불", "cue.redlight" }, { "유리", "cue.glass" }, { "빈 방", "cue.emptyroom" }, { "전화벨", "cue.phone.ring" } }
	for i, c in cues do
		button(list, c[1] .. " 시작", 16 + (i - 1) * 2, function() fire("cue", c[2]) end)
		button(list, c[1] .. " 끝", 17 + (i - 1) * 2, function() fire("cueend", c[2]) end)
	end

	gui.Parent = player:WaitForChild("PlayerGui")
end

local function setOpen(on)
	isOpen = on
	gui.Enabled = on
	ClientState.Set("Paused", on)
	UserInputService.MouseIconEnabled = on
	if on then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		if not targetsBuilt then
			targetsBuilt = true
			buildTargets(20)
		end
		fire("sync")
	end
end

function DevController.Start()
	remote = ReplicatedStorage.Shared.Remotes:WaitForChild("DevCommand")
	build()

	remote.OnClientEvent:Connect(function(kind, a, b)
		if kind == "msg" then
			status.Text = " " .. tostring(a)
		elseif kind == "state" then
			sensorBtn.Text = a and " 센서 켜짐" or " 센서 꺼짐"
			sensorBtn.BackgroundColor3 = a and BTN_ON or BTN
			logBtn.Text = b and " 센서 로그 켜짐" or " 센서 로그 꺼짐"
			logBtn.BackgroundColor3 = b and BTN_ON or BTN
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= TOGGLE_KEY then
			return
		end
		setOpen(not isOpen)
	end)
end

return DevController
