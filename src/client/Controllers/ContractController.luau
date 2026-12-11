--[[
	ContractController — 리스폰 방 PC에서 [E] → 윈도우 XP 시절 인터넷 창으로 보는 파견 근무 계약서.
	1쪽(index.asp): 신규 근무자 안내 페이지 — 배너 · 흐르는 공지 · 파란 밑줄 링크 · 방문자 수.
	2쪽(contract.asp): 계약서 본문(플레이어 언어, ContractText) + 아래 서명 칸(마우스/터치로 그린다).
	링크·[뒤로]·[앞으로]로 이동할 때 상태 표시줄의 초록 진행 막대와 함께 "페이지 여는 중" 연출.
	서명이 충분하면 [출근] → Remotes.ContractSigned(출근 승인) → "출근 대기중... (n/m)" 팝업.
	  n·m은 ReplicatedStorage.Shared.ClockInState 속성 Ready·Total(서버가 입장·퇴장 때마다 갱신).
	  팝업 X·취소(또는 창이 닫힘) → Remotes.ClockInCancel — 다시 [출근]을 눌러야 한다.
	  모두 승인하면 Remotes.ClockInComplete("loading", 초) → 팝업에 "근무지로 이동 중..." + 막대를 채우고 화면을 어둡게(취소 불가).
	  서버가 밤을 시작하고 경비실로 옮긴 뒤 ("done") → 팝업·창을 닫고 화면을 밝힌다.

	대상: "Interactable" 태그 + InteractKind = "Contract" (InteractionController가 조준·[E]를 처리).
	열려 있는 동안 ClientState.DocumentOpen = true — 커서 풀림, 이동·시점·상호작용 막음.
	UI는 코드로 만든다(문구는 ReplicatedStorage.Shared.Config.ContractText).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientState = require(Shared.ClientState)
local ContractText = require(Shared.Config.ContractText)
local InteractionRules = require(Shared.Config.InteractionRules)
local InteractionController = require(script.Parent:WaitForChild("InteractionController"))
local signedRemote = Shared.Remotes:WaitForChild("ContractSigned")
local cancelRemote = Shared.Remotes:WaitForChild("ClockInCancel")
local completeRemote = Shared.Remotes:WaitForChild("ClockInComplete")
local clockState = Shared:WaitForChild("ClockInState")

local ContractController = {}

local KIND = "Contract"
local MIN_SIGN_POINTS = 8
local MAX_SIGN_POINTS = 2000
local URLS = {
	"http://intranet/dispatch/index.asp",
	"http://intranet/dispatch/contract.asp?no=0427",
}

local player = Players.LocalPlayer
local T -- 고른 언어 문구

-- 윈도우 XP(Luna) 색
local C = {
	Luna = Color3.fromRGB(0, 84, 227),
	Beige = Color3.fromRGB(236, 233, 216),
	BeigeLine = Color3.fromRGB(172, 168, 153),
	FieldLine = Color3.fromRGB(127, 157, 185),
	ButtonLine = Color3.fromRGB(0, 60, 116),
	Hover = Color3.fromRGB(248, 179, 48),
	Link = Color3.fromRGB(0, 0, 238),
	LinkHover = Color3.fromRGB(255, 0, 0),
	Navy = Color3.fromRGB(0, 0, 128),
	Text = Color3.fromRGB(0, 0, 0),
	Gray = Color3.fromRGB(110, 110, 110),
	Progress = Color3.fromRGB(46, 180, 46),
	SignInk = Color3.fromRGB(22, 28, 92),
}
local SANS = "rbxasset://fonts/families/Arimo.json"
local SERIF = "rbxasset://fonts/families/Merriweather.json"
local MONO = "rbxasset://fonts/families/RobotoMono.json"
local function font(family, weight, style)
	return Font.new(family, weight or Enum.FontWeight.Regular, style or Enum.FontStyle.Normal)
end

local gui, win, winScale, titleText, statusText, urlText, progressFrame
local pageHolder, pages, contentList, canvas, strokes, hintLabel
local clearButton, clockButton, backButton, forwardButton, marquee, marqueeText
local L = {} -- 문구를 넣을 라벨들
local progressBlocks = {}
local isOpen, page, busy, visitedContract = false, 0, false, false
local signPoints, drawing, lastPoint = 0, false, nil
local signedOnce = false
local waiting = false -- 출근 승인하고 다른 사람을 기다리는 중
local waitBlocker, waitStatus, waitBar, waitTime = nil, nil, nil, 0
local loading, loadTime, loadDuration = false, 0, 1 -- 출발 로딩 중
local waitFill, waitClose, waitCancel, fade

----------------------------------------------------------------
-- 만들기 도우미
----------------------------------------------------------------
local function new(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function frame(props, parent)
	props.BorderSizePixel = 0
	return new("Frame", props, parent)
end

local function label(props, parent)
	props.BackgroundTransparency = 1
	props.AutoLocalize = false -- 번역은 ContractText가 한다(자동 번역이 덮어쓰지 않게)
	props.FontFace = props.FontFace or font(SANS)
	props.TextColor3 = props.TextColor3 or C.Text
	return new("TextLabel", props, parent)
end

-- 높이에 맞춰 가로를 정하는 정사각형(아이콘류). Size는 (0, h) 로 준다
local function squareByHeight(inst, ratio)
	new("UIAspectRatioConstraint", {
		AspectRatio = ratio or 1,
		AspectType = Enum.AspectType.ScaleWithParentSize,
		DominantAxis = Enum.DominantAxis.Height,
	}, inst)
end

local function maxText(inst, size)
	new("UITextSizeConstraint", { MaxTextSize = size }, inst)
end

local function corner(parent, r)
	return new("UICorner", { CornerRadius = r or UDim.new(0, 3) }, parent)
end

local function stroke(parent, color, thickness)
	return new("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function vgradient(parent, stops)
	local kps = {}
	for i, s in ipairs(stops) do
		kps[i] = ColorSequenceKeypoint.new(s[1], s[2])
	end
	return new("UIGradient", { Color = ColorSequence.new(kps), Rotation = 90 }, parent)
end

local LUNA_TITLE = {
	{ 0, Color3.fromRGB(90, 160, 255) },
	{ 0.1, Color3.fromRGB(28, 110, 240) },
	{ 0.5, Color3.fromRGB(0, 85, 229) },
	{ 0.88, Color3.fromRGB(0, 72, 214) },
	{ 1, Color3.fromRGB(0, 58, 182) },
}
local CLOSE_RED = { { 0, Color3.fromRGB(240, 130, 100) }, { 0.5, Color3.fromRGB(222, 80, 46) }, { 1, Color3.fromRGB(190, 50, 22) } }

-- XP 기본 단추(흰→베이지, 짙은 파란 테두리, 마우스 올리면 주황 테두리)
local function xpButton(parent, props)
	local b = new("TextButton", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		AutoLocalize = false,
		FontFace = font(SANS),
		TextColor3 = C.Text,
		TextScaled = true,
		Text = "",
	}, parent)
	for k, v in pairs(props) do
		b[k] = v
	end
	corner(b, UDim.new(0, 3))
	local s = stroke(b, C.ButtonLine)
	vgradient(b, { { 0, Color3.fromRGB(255, 255, 255) }, { 0.85, Color3.fromRGB(236, 235, 230) }, { 1, Color3.fromRGB(214, 208, 197) } })
	new("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	maxText(b, 15)
	b.MouseEnter:Connect(function()
		if b:GetAttribute("Disabled") ~= true then
			s.Color = C.Hover
		end
	end)
	b.MouseLeave:Connect(function()
		s.Color = C.ButtonLine
	end)
	return b
end

local function setDisabled(b, disabled)
	b:SetAttribute("Disabled", disabled)
	b.TextColor3 = disabled and Color3.fromRGB(161, 161, 146) or C.Text
end

-- 빨간 X 단추(창·팝업 제목 표시줄)
local function closeButton(parent, props)
	local b = new("TextButton", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		AutoLocalize = false,
		Text = "",
	}, parent)
	for k, v in pairs(props) do
		b[k] = v
	end
	squareByHeight(b)
	corner(b, UDim.new(0, 3))
	stroke(b, Color3.new(1, 1, 1))
	vgradient(b, CLOSE_RED)
	label({ Size = UDim2.fromScale(1, 1), Text = "×", TextScaled = true, TextColor3 = Color3.new(1, 1, 1), FontFace = font(SANS, Enum.FontWeight.Bold), ZIndex = b.ZIndex + 1 }, b)
	return b
end

-- 동그란 툴바 아이콘(뒤로/앞으로/이동). 글리프는 기본 문자만 쓴다(일부 기호는 네모로 깨짐).
local function roundIcon(parent, glyph, top, bottom, props)
	local f = frame({ BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	for k, v in pairs(props) do
		f[k] = v
	end
	squareByHeight(f)
	corner(f, UDim.new(0.5, 0))
	stroke(f, bottom:Lerp(Color3.new(0, 0, 0), 0.35))
	vgradient(f, { { 0, top }, { 1, bottom } })
	label({ Size = UDim2.fromScale(1, 1), Text = glyph, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), FontFace = font(SANS, Enum.FontWeight.Bold), ZIndex = f.ZIndex + 1 }, f)
	return f
end

-- 접힌 종이 모양 페이지 아이콘(주소창·제목 표시줄)
local function pageIcon(parent, props)
	local f = frame({ BackgroundColor3 = Color3.new(1, 1, 1) }, parent)
	for k, v in pairs(props) do
		f[k] = v
	end
	squareByHeight(f, 0.8)
	stroke(f, Color3.fromRGB(90, 120, 170))
	for i = 1, 3 do
		frame({ Position = UDim2.fromScale(0.2, 0.25 + i * 0.15), Size = UDim2.new(0.6, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(80, 130, 210), ZIndex = f.ZIndex + 1 }, f)
	end
	return f
end

local function hr(parent, y)
	frame({ Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(150, 150, 150) }, parent)
	frame({ Position = UDim2.new(0, 0, y, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(235, 235, 235) }, parent)
end

----------------------------------------------------------------
-- 창
----------------------------------------------------------------
local close -- 아래에서 정의

local function buildWindow()
	gui = new("ScreenGui", {
		Name = "ContractGui",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 50,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	})
	frame({ Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35 }, gui)

	-- 1024×768 비율 창
	win = frame({
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.95, 0.88),
		BackgroundColor3 = C.Luna,
	}, gui)
	new("UIAspectRatioConstraint", { AspectRatio = 4 / 3, DominantAxis = Enum.DominantAxis.Height }, win)
	corner(win, UDim.new(0, 8))
	winScale = new("UIScale", { Scale = 1 }, win)

	-- 제목 표시줄
	local titleBar = frame({ Name = "TitleBar", Size = UDim2.fromScale(1, 0.048), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2 }, win)
	corner(titleBar, UDim.new(0, 8))
	vgradient(titleBar, LUNA_TITLE)
	pageIcon(titleBar, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.012, 0.5), Size = UDim2.fromScale(0, 0.55), ZIndex = 3 })
	titleText = label({
		Name = "Title",
		Position = UDim2.fromScale(0.042, 0.12),
		Size = UDim2.fromScale(0.75, 0.76),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = Color3.fromRGB(10, 24, 131),
		TextStrokeTransparency = 0.55,
		FontFace = font(SANS, Enum.FontWeight.Bold),
		ZIndex = 3,
	}, titleBar)
	maxText(titleText, 16)

	local caps = frame({
		Name = "Caption",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -5, 0.5, 0),
		Size = UDim2.fromScale(0.2, 0.74),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, titleBar)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, caps)
	local function capButton(order)
		local b = new("TextButton", {
			LayoutOrder = order,
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			AutoButtonColor = false,
			AutoLocalize = false,
			Text = "",
			ZIndex = 4,
		}, caps)
		squareByHeight(b)
		corner(b, UDim.new(0, 3))
		stroke(b, Color3.new(1, 1, 1))
		vgradient(b, { { 0, Color3.fromRGB(110, 170, 255) }, { 0.5, Color3.fromRGB(32, 110, 240) }, { 1, Color3.fromRGB(10, 80, 220) } })
		return b
	end
	local minB = capButton(1)
	frame({ Position = UDim2.fromScale(0.25, 0.64), Size = UDim2.fromScale(0.38, 0.13), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5 }, minB)
	local maxB = capButton(2)
	local box = frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.5, 0.48), BackgroundTransparency = 1, ZIndex = 5 }, maxB)
	stroke(box, Color3.new(1, 1, 1), 1)
	frame({ Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5 }, box)
	local closeB = closeButton(caps, { LayoutOrder = 3, Size = UDim2.fromScale(0, 1), ZIndex = 4 })
	closeB.Activated:Connect(function()
		close()
	end)

	-- 몸통(베이지)
	local body = frame({ Name = "Body", Position = UDim2.new(0, 4, 0.048, 0), Size = UDim2.new(1, -8, 0.952, -4), BackgroundColor3 = C.Beige, ZIndex = 2 }, win)

	-- 메뉴 막대
	local menu = frame({ Name = "MenuBar", Size = UDim2.fromScale(1, 0.04), BackgroundTransparency = 1, ZIndex = 2 }, body)
	L.Menu = label({ Position = UDim2.new(0, 8, 0.15, 0), Size = UDim2.new(1, -16, 0.7, 0), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, menu)
	maxText(L.Menu, 14)
	frame({ Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.BeigeLine, ZIndex = 3 }, menu)

	-- 단추 막대(뒤로/앞으로)
	local tools = frame({ Name = "Toolbar", Position = UDim2.fromScale(0, 0.04), Size = UDim2.fromScale(1, 0.075), BackgroundTransparency = 1, ZIndex = 2 }, body)
	backButton = new("TextButton", { Name = "Back", Position = UDim2.new(0, 6, 0.1, 0), Size = UDim2.fromScale(0.13, 0.8), BackgroundTransparency = 1, Text = "", AutoLocalize = false, ZIndex = 3 }, tools)
	roundIcon(backButton, "<", Color3.fromRGB(120, 210, 100), Color3.fromRGB(30, 140, 30), { Size = UDim2.fromScale(0, 0.95), Position = UDim2.fromScale(0, 0.025), ZIndex = 4 })
	L.Back = label({ Position = UDim2.fromScale(0.36, 0.2), Size = UDim2.fromScale(0.64, 0.6), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, backButton)
	maxText(L.Back, 14)
	forwardButton = new("TextButton", { Name = "Forward", Position = UDim2.fromScale(0.145, 0.1), Size = UDim2.fromScale(0.05, 0.8), BackgroundTransparency = 1, Text = "", AutoLocalize = false, ZIndex = 3 }, tools)
	roundIcon(forwardButton, ">", Color3.fromRGB(120, 210, 100), Color3.fromRGB(30, 140, 30), { Size = UDim2.fromScale(0, 0.95), Position = UDim2.fromScale(0, 0.025), ZIndex = 4 })
	frame({ Position = UDim2.fromScale(0.2, 0.15), Size = UDim2.new(0, 1, 0.7, 0), BackgroundColor3 = C.BeigeLine, ZIndex = 3 }, tools)
	frame({ Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.BeigeLine, ZIndex = 3 }, tools)

	-- 주소 표시줄
	local addr = frame({ Name = "AddressBar", Position = UDim2.fromScale(0, 0.115), Size = UDim2.fromScale(1, 0.05), BackgroundTransparency = 1, ZIndex = 2 }, body)
	L.Address = label({ Position = UDim2.new(0, 8, 0.2, 0), Size = UDim2.fromScale(0.07, 0.6), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(90, 90, 90), ZIndex = 3 }, addr)
	maxText(L.Address, 13)
	local field = frame({ Position = UDim2.fromScale(0.085, 0.14), Size = UDim2.fromScale(0.81, 0.72), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, addr)
	stroke(field, C.FieldLine)
	pageIcon(field, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromScale(0, 0.7), ZIndex = 4 })
	urlText = label({ Position = UDim2.new(0, 22, 0.15, 0), Size = UDim2.new(1, -26, 0.7, 0), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, field)
	maxText(urlText, 13)
	local go = frame({ Position = UDim2.fromScale(0.905, 0.14), Size = UDim2.fromScale(0.09, 0.72), BackgroundTransparency = 1, ZIndex = 3 }, addr)
	roundIcon(go, ">", Color3.fromRGB(120, 210, 100), Color3.fromRGB(30, 140, 30), { Size = UDim2.fromScale(0, 0.9), Position = UDim2.fromScale(0, 0.05), ZIndex = 4 })
	L.Go = label({ Position = UDim2.fromScale(0.32, 0.1), Size = UDim2.fromScale(0.68, 0.8), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, go)
	maxText(L.Go, 13)
	frame({ Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.BeigeLine, ZIndex = 3 }, addr)

	-- 페이지 영역(흰 바탕 + 오른쪽 스크롤 막대)
	local view = frame({ Name = "View", Position = UDim2.new(0, 2, 0.168, 0), Size = UDim2.new(1, -4, 0.79, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2 }, body)
	stroke(view, C.FieldLine)
	local bar = frame({ Name = "ScrollBar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 17, 1, 0), BackgroundColor3 = Color3.fromRGB(243, 241, 236), ZIndex = 3 }, view)
	for i, y in ipairs({ 0, 1 }) do
		local arrow = frame({ AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 17), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, bar)
		corner(arrow, UDim.new(0, 2))
		stroke(arrow, Color3.fromRGB(167, 185, 232))
		vgradient(arrow, { { 0, Color3.fromRGB(225, 234, 254) }, { 1, Color3.fromRGB(190, 208, 250) } })
		label({ Size = UDim2.fromScale(1, 1), Text = i == 1 and "^" or "v", TextScaled = true, TextColor3 = Color3.fromRGB(77, 97, 133), FontFace = font(SANS, Enum.FontWeight.Bold), ZIndex = 5 }, arrow)
	end
	local thumb = frame({ Position = UDim2.new(0, 1, 0, 19), Size = UDim2.new(1, -2, 0.38, 0), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, bar)
	corner(thumb, UDim.new(0, 2))
	stroke(thumb, Color3.fromRGB(169, 191, 240))
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(205, 220, 254), Color3.fromRGB(184, 204, 250)) }, thumb)

	pageHolder = frame({ Name = "Pages", Size = UDim2.new(1, -17, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 3 }, view)

	-- 상태 표시줄
	local status = frame({ Name = "StatusBar", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.038), BackgroundTransparency = 1, ZIndex = 2 }, body)
	frame({ Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.BeigeLine, ZIndex = 3 }, status)
	statusText = label({ Position = UDim2.new(0, 6, 0.18, 0), Size = UDim2.fromScale(0.55, 0.66), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, status)
	maxText(statusText, 13)
	progressFrame = frame({ Position = UDim2.fromScale(0.6, 0.2), Size = UDim2.fromScale(0.19, 0.6), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 3 }, status)
	stroke(progressFrame, Color3.fromRGB(150, 150, 150))
	new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, progressFrame)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, progressFrame)
	for i = 1, 14 do
		progressBlocks[i] = frame({ LayoutOrder = i, Size = UDim2.new(1 / 14, -2, 1, 0), BackgroundColor3 = C.Progress, Visible = false, ZIndex = 4 }, progressFrame)
	end
	frame({ Position = UDim2.fromScale(0.81, 0.15), Size = UDim2.new(0, 1, 0.7, 0), BackgroundColor3 = C.BeigeLine, ZIndex = 3 }, status)
	local globe = frame({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.82, 0.5), Size = UDim2.fromScale(0, 0.65), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 3 }, status)
	squareByHeight(globe)
	corner(globe, UDim.new(0.5, 0))
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(90, 170, 255), Color3.fromRGB(40, 150, 60)), Rotation = 45 }, globe)
	L.Internet = label({ Position = UDim2.fromScale(0.845, 0.18), Size = UDim2.fromScale(0.15, 0.66), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, status)
	maxText(L.Internet, 13)
end

----------------------------------------------------------------
-- 1쪽: 신규 근무자 안내
----------------------------------------------------------------
local function buildPortal()
	local p = frame({ Name = "Portal", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 4 }, pageHolder)
	new("UIPadding", { PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0), PaddingTop = UDim.new(0.03, 0), PaddingBottom = UDim.new(0.03, 0) }, p)

	local banner = frame({ Size = UDim2.fromScale(1, 0.14), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5 }, p)
	new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(0, 40, 100), Color3.fromRGB(60, 110, 170)) }, banner)
	stroke(banner, Color3.fromRGB(0, 30, 80))
	L.PortalTitle = label({ Position = UDim2.fromScale(0.03, 0.18), Size = UDim2.fromScale(0.75, 0.64), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1), FontFace = font(SERIF, Enum.FontWeight.Bold), ZIndex = 6 }, banner)
	maxText(L.PortalTitle, 30)
	local since = label({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.98, 0.85), Size = UDim2.fromScale(0.2, 0.3), Text = "Since 1999", TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 255, 153), FontFace = font(SERIF, Enum.FontWeight.Regular, Enum.FontStyle.Italic), ZIndex = 6 }, banner)
	maxText(since, 14)

	-- 흐르는 공지
	marquee = frame({ Position = UDim2.fromScale(0, 0.165), Size = UDim2.fromScale(1, 0.06), BackgroundColor3 = Color3.fromRGB(255, 255, 204), ClipsDescendants = true, ZIndex = 5 }, p)
	stroke(marquee, Color3.fromRGB(204, 204, 153))
	marqueeText = label({ Position = UDim2.fromScale(1, 0.1), Size = UDim2.fromScale(0, 0.8), AutomaticSize = Enum.AutomaticSize.X, TextColor3 = Color3.fromRGB(204, 0, 0), FontFace = font(SANS, Enum.FontWeight.Bold), ZIndex = 6 }, marquee)

	L.PortalBody = label({ Position = UDim2.fromScale(0, 0.27), Size = UDim2.fromScale(1, 0.16), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 }, p)

	local link = new("TextButton", {
		Name = "ContractLink",
		Position = UDim2.fromScale(0, 0.45),
		Size = UDim2.fromScale(1, 0.06),
		BackgroundTransparency = 1,
		AutoLocalize = false,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.Link,
		FontFace = font(SANS, Enum.FontWeight.Bold),
		ZIndex = 5,
	}, p)
	link.MouseEnter:Connect(function()
		link.TextColor3 = C.LinkHover
	end)
	link.MouseLeave:Connect(function()
		link.TextColor3 = C.Link
	end)
	L.Link = link

	hr(p, 0.56)

	L.Visitors = label({ Position = UDim2.fromScale(0, 0.6), Size = UDim2.fromScale(0.25, 0.05), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Gray, ZIndex = 5 }, p)
	maxText(L.Visitors, 15)
	local counter = frame({ Position = UDim2.fromScale(0.25, 0.595), Size = UDim2.fromScale(0.17, 0.06), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 5 }, p)
	stroke(counter, Color3.fromRGB(120, 120, 120), 2)
	local digits = label({ Size = UDim2.fromScale(1, 1), Text = "000427", TextScaled = true, TextColor3 = Color3.fromRGB(0, 255, 70), FontFace = font(MONO, Enum.FontWeight.Bold), ZIndex = 6 }, counter)
	maxText(digits, 20)

	L.BestViewed = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.04), TextScaled = true, TextColor3 = C.Gray, ZIndex = 5 }, p)
	maxText(L.BestViewed, 12)
	return p, link
end

----------------------------------------------------------------
-- 2쪽: 계약서 + 서명
----------------------------------------------------------------
local function buildContract()
	local p = frame({ Name = "Contract", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 4 }, pageHolder)
	new("UIPadding", { PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0), PaddingTop = UDim.new(0.035, 0), PaddingBottom = UDim.new(0.03, 0) }, p)

	contentList = frame({ Name = "Content", Size = UDim2.fromScale(1, 0.72), BackgroundTransparency = 1, ZIndex = 5 }, p)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0.006, 0) }, contentList)
	L.DocTitle = label({ LayoutOrder = 0, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, FontFace = font(SERIF, Enum.FontWeight.Bold), ZIndex = 6 }, contentList)
	new("UIPadding", { PaddingBottom = UDim.new(0, 8) }, L.DocTitle)
	L.Articles = {}
	for i = 1, 7 do
		local h = label({ LayoutOrder = i * 2 - 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Navy, FontFace = font(SANS, Enum.FontWeight.Bold), ZIndex = 6 }, contentList)
		local b = label({ LayoutOrder = i * 2, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, contentList)
		new("UIPadding", { PaddingLeft = UDim.new(0.03, 0) }, b)
		L.Articles[i] = { h, b }
	end

	hr(p, 0.745)

	-- 서명 칸
	local sign = frame({ Name = "SignArea", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.225), BackgroundTransparency = 1, ZIndex = 5 }, p)
	L.SignLabel = label({ Size = UDim2.fromScale(0.3, 0.2), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, FontFace = font(SANS, Enum.FontWeight.Bold), ZIndex = 6 }, sign)
	maxText(L.SignLabel, 15)
	canvas = frame({ Name = "SignCanvas", Position = UDim2.fromScale(0, 0.26), Size = UDim2.fromScale(0.62, 0.74), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, Active = true, ZIndex = 6 }, sign)
	stroke(canvas, C.FieldLine)
	frame({ Position = UDim2.new(0.05, 0, 0.78, 0), Size = UDim2.new(0.9, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(180, 180, 180), ZIndex = 7 }, canvas)
	label({ Position = UDim2.fromScale(0.04, 0.5), Size = UDim2.fromScale(0.06, 0.26), Text = "×", TextScaled = true, TextColor3 = Color3.fromRGB(150, 150, 150), ZIndex = 7 }, canvas)
	hintLabel = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.8, 0.22), TextScaled = true, TextColor3 = Color3.fromRGB(160, 160, 160), ZIndex = 7 }, canvas)
	maxText(hintLabel, 15)
	strokes = frame({ Name = "Strokes", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 8 }, canvas)

	clearButton = xpButton(sign, { Name = "Clear", Position = UDim2.fromScale(0.66, 0.26), Size = UDim2.fromScale(0.16, 0.3), ZIndex = 6 })
	clockButton = xpButton(sign, { Name = "ClockIn", Position = UDim2.fromScale(0.66, 0.66), Size = UDim2.fromScale(0.34, 0.34), FontFace = font(SANS, Enum.FontWeight.Bold), ZIndex = 6 })
	return p
end

----------------------------------------------------------------
-- 문구·글자 크기
----------------------------------------------------------------
local function applyText()
	L.Menu.Text = T.Menu
	L.Back.Text = T.Back
	L.Address.Text = T.Address
	L.Go.Text = T.Go
	L.Internet.Text = T.Internet
	L.PortalTitle.Text = T.PortalTitle
	marqueeText.Text = T.Notice
	L.PortalBody.Text = T.PortalBody
	L.Link.Text = "<u>" .. T.ViewContract .. "</u>"
	L.Visitors.Text = T.Visitors .. ":"
	L.BestViewed.Text = T.BestViewed
	L.DocTitle.Text = T.Title
	for i = 1, 7 do
		L.Articles[i][1].Text = T.Articles[i][1]
		L.Articles[i][2].Text = T.Articles[i][2]
	end
	L.SignLabel.Text = T.SignLabel
	hintLabel.Text = T.SignHint
	clearButton.Text = T.Clear
	clockButton.Text = T.ClockIn
end

-- 화면 크기에 맞춰 본문 글자 크기를 정하고, 계약서는 칸에 들어갈 때까지 줄인다(언어마다 길이가 달라서)
local function fitText()
	task.wait() -- 방금 켜진 창은 한 프레임 뒤에 크기가 잡힌다
	local h = pageHolder.AbsoluteSize.Y / math.max(winScale.Scale, 0.01)
	if h <= 0 then
		return
	end
	local body = math.floor(h * 0.034)
	L.PortalBody.TextSize = body
	L.Link.TextSize = math.floor(body * 1.05)
	marqueeText.TextSize = math.floor(h * 0.03)

	local size = math.floor(h * 0.03)
	local layout = contentList:FindFirstChildOfClass("UIListLayout")
	local function set(s)
		L.DocTitle.TextSize = math.floor(s * 1.6)
		for i = 1, 7 do
			L.Articles[i][1].TextSize = s + 1
			L.Articles[i][2].TextSize = s
		end
	end
	set(size)
	for _ = 1, 20 do
		task.wait()
		if layout.AbsoluteContentSize.Y <= contentList.AbsoluteSize.Y or size <= 8 then
			break
		end
		size -= 1
		set(size)
	end
end

----------------------------------------------------------------
-- 서명
----------------------------------------------------------------
-- input.Position은 GuiObject.AbsolutePosition과 같은 좌표계(상단 바 제외)다.
-- GetMouseLocation()은 상단 바를 포함해서 그 높이만큼 잉크가 아래로 밀린다 — 쓰지 않는다.
local function screenPoint(input)
	return Vector2.new(input.Position.X, input.Position.Y)
end

local function inkLine(a, b)
	local size = canvas.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local d = b - a
	local mid = (a + b) / 2
	local thick = math.max(2, math.floor(size.Y * 0.03))
	local seg = frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(mid.X / size.X, mid.Y / size.Y),
		Size = UDim2.fromOffset(d.Magnitude + thick, thick),
		Rotation = math.deg(math.atan2(d.Y, d.X)),
		BackgroundColor3 = C.SignInk,
		ZIndex = 9,
	}, strokes)
	corner(seg, UDim.new(0.5, 0))
end

local function updateSignState()
	hintLabel.Visible = signPoints == 0
	setDisabled(clockButton, waiting or signPoints < MIN_SIGN_POINTS)
	setDisabled(clearButton, signedOnce or signPoints == 0)
end

local function bindSignature()
	canvas.InputBegan:Connect(function(input)
		if not isOpen or page ~= 2 or busy or signedOnce or waiting then
			return
		end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			drawing = true
			lastPoint = screenPoint(input) - canvas.AbsolutePosition
			inkLine(lastPoint, lastPoint + Vector2.new(0.5, 0))
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not drawing then
			return
		end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then
			return
		end
		local p = screenPoint(input) - canvas.AbsolutePosition
		if lastPoint and (p - lastPoint).Magnitude >= 2 and signPoints < MAX_SIGN_POINTS then
			inkLine(lastPoint, p)
			lastPoint = p
			signPoints += 1
			updateSignState()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			drawing = false
			lastPoint = nil
		end
	end)
	clearButton.Activated:Connect(function()
		if signedOnce or clearButton:GetAttribute("Disabled") then
			return
		end
		strokes:ClearAllChildren()
		signPoints = 0
		updateSignState()
	end)
end

----------------------------------------------------------------
-- 페이지 이동
----------------------------------------------------------------
local function updateNav()
	local backOk = page == 2
	local fwdOk = page == 1 and visitedContract
	for _, b in ipairs({ { backButton, backOk }, { forwardButton, fwdOk } }) do
		local icon = b[1]:FindFirstChildOfClass("Frame")
		local g = icon and icon:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = b[2] and ColorSequence.new(Color3.fromRGB(120, 210, 100), Color3.fromRGB(30, 140, 30)) or ColorSequence.new(Color3.fromRGB(215, 215, 215), Color3.fromRGB(160, 160, 160))
		end
	end
	L.Back.TextColor3 = backOk and C.Text or Color3.fromRGB(161, 161, 146)
end

-- "웹 페이지 여는 중..." — 화면을 비우고 진행 막대를 채운 뒤 새 페이지를 보인다
local function navigate(n)
	if busy then
		return
	end
	busy = true
	drawing = false
	urlText.Text = URLS[n]
	statusText.Text = T.Loading .. " " .. URLS[n]
	progressFrame.Visible = true
	for _, b in ipairs(progressBlocks) do
		b.Visible = false
	end
	for i, b in ipairs(progressBlocks) do
		if i == 4 then
			for _, pg in ipairs(pages) do
				pg.Visible = false
			end
		end
		b.Visible = true
		task.wait(0.045)
	end
	page = n
	if n == 2 then
		visitedContract = true
	end
	for i, pg in ipairs(pages) do
		pg.Visible = i == n
	end
	task.spawn(fitText) -- 보이는 페이지 기준으로 글자 크기를 맞춘다
	titleText.Text = (n == 1 and T.PortalTitle or T.Title) .. " - " .. T.Browser
	progressFrame.Visible = false
	statusText.Text = T.Done
	updateNav()
	updateSignState()
	busy = false
end

----------------------------------------------------------------
-- 출근 대기 팝업
----------------------------------------------------------------
local function refreshWait()
	if not waitStatus then
		return
	end
	if loading then
		waitStatus.Text = T.Moving
		return
	end
	local dots = string.rep(".", 1 + math.floor(waitTime * 2.5) % 4)
	waitStatus.Text = ("%s%s (%d/%d)"):format(T.Waiting, dots, clockState:GetAttribute("Ready") or 0, clockState:GetAttribute("Total") or 0)
end

local function setLoading(on, duration)
	loading = on
	loadTime = 0
	loadDuration = duration or 1
	waitBar.Visible = not on
	waitFill.Visible = on
	waitFill.Size = UDim2.fromScale(0, 1)
	setDisabled(waitCancel, on)
	waitClose.Visible = not on
	refreshWait()
end

local function showWait(on)
	waitBlocker.Visible = on
	waitTime = 0
	if not on then
		setLoading(false)
	end
	refreshWait()
end

-- X·취소: 승인을 거둔다(다시 [출근]을 눌러야 한다)
local function cancelWait()
	if not waiting or loading then
		return
	end
	waiting = false
	cancelRemote:FireServer()
	showWait(false)
	updateSignState()
end

local function buildWaitPopup()
	-- 뒤 창을 누르지 못하게 덮는 투명 단추 + 가운데 대화상자
	waitBlocker = new("TextButton", {
		Name = "WaitBlocker",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.75,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		AutoLocalize = false,
		Text = "",
		Visible = false,
		ZIndex = 30,
	}, gui)
	local dlg = frame({
		Name = "WaitDialog",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 0.24),
		BackgroundColor3 = C.Luna,
		Active = true,
	}, waitBlocker)
	squareByHeight(dlg, 2.5)
	corner(dlg, UDim.new(0, 8))

	local bar = frame({ Size = UDim2.fromScale(1, 0.18), BackgroundColor3 = Color3.new(1, 1, 1) }, dlg)
	corner(bar, UDim.new(0, 8))
	vgradient(bar, LUNA_TITLE)
	local title = label({
		Position = UDim2.fromScale(0.03, 0.14),
		Size = UDim2.fromScale(0.8, 0.72),
		Text = T.WaitTitle,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = Color3.fromRGB(10, 24, 131),
		TextStrokeTransparency = 0.55,
		FontFace = font(SANS, Enum.FontWeight.Bold),
	}, bar)
	maxText(title, 15)
	waitClose = closeButton(bar, { Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromScale(0, 0.74) })

	local body = frame({ Position = UDim2.new(0, 4, 0.18, 0), Size = UDim2.new(1, -8, 0.82, -4), BackgroundColor3 = C.Beige }, dlg)
	-- XP 정보 아이콘(파란 동그라미 i)
	local icon = frame({ Position = UDim2.fromScale(0.05, 0.14), Size = UDim2.fromScale(0, 0.3), BackgroundColor3 = Color3.new(1, 1, 1) }, body)
	squareByHeight(icon)
	corner(icon, UDim.new(0.5, 0))
	stroke(icon, Color3.fromRGB(20, 60, 160))
	vgradient(icon, { { 0, Color3.fromRGB(110, 170, 255) }, { 1, Color3.fromRGB(20, 80, 210) } })
	label({ Size = UDim2.fromScale(1, 1), Text = "i", TextScaled = true, TextColor3 = Color3.new(1, 1, 1), FontFace = font(SERIF, Enum.FontWeight.Bold) }, icon)

	waitStatus = label({ Position = UDim2.fromScale(0.2, 0.12), Size = UDim2.fromScale(0.76, 0.2), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, FontFace = font(SANS, Enum.FontWeight.Bold) }, body)
	maxText(waitStatus, 18)
	local hint = label({ Position = UDim2.fromScale(0.2, 0.34), Size = UDim2.fromScale(0.76, 0.16), Text = T.WaitHint, TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(70, 70, 70) }, body)
	maxText(hint, 13)

	-- XP "기다리는 중" 진행 막대(초록 블록 세 개가 왼→오른쪽으로 흐른다)
	local track = frame({ Position = UDim2.fromScale(0.2, 0.62), Size = UDim2.fromScale(0.48, 0.16), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, body)
	stroke(track, Color3.fromRGB(150, 150, 150))
	waitBar = frame({ Position = UDim2.fromScale(-0.3, 0.15), Size = UDim2.fromScale(0.3, 0.7), BackgroundTransparency = 1 }, track)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.05, 0) }, waitBar)
	for _ = 1, 3 do
		frame({ Size = UDim2.fromScale(0.28, 1), BackgroundColor3 = C.Progress }, waitBar)
	end
	-- 출발 로딩 때는 왼쪽부터 차오르는 막대
	local fillBox = frame({ Position = UDim2.new(0, 2, 0, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 }, track)
	waitFill = frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Progress, Visible = false }, fillBox)

	waitCancel = xpButton(body, { Name = "Cancel", Position = UDim2.fromScale(0.73, 0.56), Size = UDim2.fromScale(0.23, 0.28), Text = T.Cancel })
	waitClose.Activated:Connect(cancelWait)
	waitCancel.Activated:Connect(cancelWait)

	-- 화면 전체 암전(창이 닫힌 뒤에도 남아야 해서 따로 둔다)
	local fadeGui = new("ScreenGui", { Name = "ClockInFade", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 100 }, player:WaitForChild("PlayerGui"))
	fade = frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 }, fadeGui)
end

----------------------------------------------------------------
-- 열기·닫기
----------------------------------------------------------------
close = function()
	if not isOpen then
		return
	end
	cancelWait() -- 기다리다 창이 닫히면 승인도 거둔다
	isOpen = false
	drawing = false
	local t = TweenService:Create(winScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 })
	t:Play()
	t.Completed:Wait()
	if not isOpen then
		gui.Enabled = false
		ClientState.Set("DocumentOpen", false)
	end
end

function ContractController.Open()
	if isOpen then
		return
	end
	isOpen = true
	busy = false
	ClientState.Set("DocumentOpen", true)
	for _, pg in ipairs(pages) do
		pg.Visible = false
	end
	page = 0
	titleText.Text = T.Browser
	urlText.Text = ""
	statusText.Text = ""
	updateNav()
	gui.Enabled = true
	winScale.Scale = 0.85
	TweenService:Create(winScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.wait(0.15)
	navigate(1)
end

function ContractController.Close()
	close()
end

local function clockIn()
	if waiting or busy or signPoints < MIN_SIGN_POINTS then
		return
	end
	signedOnce = true -- 첫 승인 뒤로 서명은 고정(다시 승인할 땐 [출근]만 누른다)
	waiting = true
	drawing = false
	signedRemote:FireServer(signPoints)
	showWait(true)
	updateSignState()
end

----------------------------------------------------------------
-- 언어
----------------------------------------------------------------
local function localeId()
	local ok, translator = pcall(function()
		return LocalizationService:GetTranslatorForPlayerAsync(player)
	end)
	if ok and translator then
		return translator.LocaleId
	end
	return LocalizationService.RobloxLocaleId
end

-- 조준선 안내도 내 언어로(클라이언트에서 바꾼 속성은 내 화면에만 보인다)
local function localizePrompt(inst)
	if inst:GetAttribute("InteractKind") == KIND then
		inst:SetAttribute("Prompt", T.Prompt)
	end
end

----------------------------------------------------------------
function ContractController.Start()
	T = ContractText.Resolve(localeId())
	buildWindow()
	local portal, link = buildPortal()
	local contract = buildContract()
	pages = { portal, contract }
	applyText()
	buildWaitPopup()
	bindSignature()
	updateSignState()
	gui.Parent = player:WaitForChild("PlayerGui")

	link.Activated:Connect(function()
		navigate(2)
	end)
	backButton.Activated:Connect(function()
		if page == 2 then
			navigate(1)
		end
	end)
	forwardButton.Activated:Connect(function()
		if page == 1 and visitedContract then
			navigate(2)
		end
	end)
	clockButton.Activated:Connect(clockIn)

	clockState:GetAttributeChangedSignal("Ready"):Connect(refreshWait)
	clockState:GetAttributeChangedSignal("Total"):Connect(refreshWait)
	-- 모두 출근: 로딩(막대 채우고 암전) → 서버가 밤을 시작하고 경비실로 옮김 → 창 닫고 밝힌다
	completeRemote.OnClientEvent:Connect(function(phase, duration)
		if phase == "loading" then
			local d = type(duration) == "number" and duration or 1
			if not waitBlocker.Visible then
				showWait(true)
			end
			setLoading(true, d)
			task.delay(math.max(0, d - 0.3), function()
				if loading then
					TweenService:Create(fade, TweenInfo.new(0.3), { BackgroundTransparency = 0 }):Play()
				end
			end)
		elseif phase == "done" then
			loading = false
			waiting = false
			fade.BackgroundTransparency = 0
			showWait(false)
			updateSignState()
			task.spawn(close)
			task.delay(0.35, function()
				TweenService:Create(fade, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
			end)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		if loading then
			loadTime += dt
			waitFill.Size = UDim2.fromScale(math.clamp(loadTime / loadDuration, 0, 1), 1)
		elseif waiting then
			waitTime += dt
			refreshWait()
			local x = (waitTime * 0.6) % 1.6 - 0.3 -- 막대 안을 왼→오른쪽으로
			waitBar.Position = UDim2.fromScale(x, 0.15)
		end
		-- 흐르는 공지(<marquee>)
		if not isOpen or page ~= 1 then
			return
		end
		local x = marqueeText.Position.X.Offset - dt * 90
		if marqueeText.AbsolutePosition.X + marqueeText.AbsoluteSize.X < marquee.AbsolutePosition.X then
			x = 0
		end
		marqueeText.Position = UDim2.new(1, x, 0.1, 0)
	end)

	for _, inst in ipairs(CollectionService:GetTagged(InteractionRules.Tag)) do
		localizePrompt(inst)
	end
	CollectionService:GetInstanceAddedSignal(InteractionRules.Tag):Connect(localizePrompt)

	InteractionController.Interacted:Connect(function(target)
		if target and target:GetAttribute("InteractKind") == KIND then
			ContractController.Open()
		end
	end)

	-- 붙잡히거나 다른 연출이 시작되면 닫는다
	ClientState.Changed:Connect(function(key, value)
		if (key == "Caught" or key == "Cutscene") and value and isOpen then
			task.spawn(close)
		end
	end)
	player.CharacterAdded:Connect(function()
		if isOpen then
			task.spawn(close)
		end
	end)
end

return ContractController
