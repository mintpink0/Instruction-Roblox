--[[
	TabletController — 손에 든 태블릿(내 화면). 정본: PlayerTablet · TabletDocument · ViewmodelSway · TabletZoom(늘 들고 있음).
	자세·자리·글자 크기·문구는 모두 생성 파일 TabletData에서 읽는다. 본문은 서버가 NightHud로 보낸 것만 그린다:
	  "night" {day, minute, live, busy} · "rules" {본문…} · "tablet" 최신순 {n, t, lines = {{text, done}}}
	밤이 살아 있는 동안만 보인다(live = 밤이 열려 있고 붙잡히지 않음). 놀람(Cutscene)·계약서(DocumentOpen) 동안은 숨고,
	다시 나타나면 유니티 OnEnable처럼 수칙 탭의 맨 위로 돌아간다. 숨으면 확대도 풀린다.
	조작(TabletZoom·TabletLimit): 우클릭 = 확대 ↔ 든 상태, Tab = 탭 넘기기, 휠·↑↓ = 본문 굴리기. 뒤의 둘은 든 상태에서도 된다.
	  주요 연출 중(busy)에는 확대가 풀리고 다시 확대되지 않는다. 확대는 ClientState.TabletZoomed(목표)·TabletZoomAmount(진행도)로 알린다.
	Roblox에 맞춘 것:
	  - 시야각이 유니티(50°)보다 넓어 그만큼 가까이 들어 화면에서의 크기를 맞춘다.
	  - 태블릿을 따로 그리는 카메라가 없어, 카메라를 중심으로 자리와 크기를 같은 비율로 줄인다(모습은 같고 벽에 덜 묻힌다).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BatteryRules = require(Shared.Config.BatteryRules)
local ClientState = require(Shared.ClientState)
local DaySummary = require(Shared.Core.DaySummary)
local NightClock = require(Shared.Core.NightClock)
local TabletData = require(Shared.TabletData)
local UnityFrame = require(Shared.UnityFrame)

local PX = 10 -- 화면 단위 1 = 캔버스 10px
local VIEW_SCALE = 0.4 -- 카메라를 중심으로 줄이는 비율
local MIN_CANVAS = 0.4 -- 캔버스를 줄이는 한도. 작게 보이는 화면을 큰 캔버스로 그리면 글자가 자글거린다
local HAN_ADVANCE = 0.626 -- BuilderSans의 한글 한 자 폭 ÷ TextSize(2026-12-30 실측)
local FONT = Font.fromEnum(Enum.Font.BuilderSans)
local BOLD = Font.fromEnum(Enum.Font.BuilderSansBold)

local T = TabletData.Text
local L = TabletData.Layout
local SW = TabletData.Sway
local TAB_ORDER = { "rules", "messages" }
local ZOOM_KEY = Enum.UserInputType.MouseButton2 -- TabletZoom.ZoomKey
local SWITCH_KEY = Enum.KeyCode.Tab -- TabletZoom.SwitchTabKey

local TabletController = {}

local player = Players.LocalPlayer
local model, case, plate, screen
local texts = {}
local bodyClip, track, thumb
local canvasScale -- UIScale. 화면에 보이는 크기에 맞춘 캔버스 배율
local ruler -- 본문과 같은 글 10줄. 글자 크기가 정수로 맞춰지므로 실제 줄 간격을 여기서 잰다
local lineStep = L.Body.LineStep * PX
local night = { day = 1, minute = 0, live = false, busy = false }
local rules, messages = {}, {}
local tab = TAB_ORDER[1]
local scrollLine, totalLines = 0, 1
local shown = false

-- ── 화면 ────────────────────────────────────────────────
local function fill(pattern, ...)
	local args = { ... }
	return (pattern:gsub("{(%d)}", function(i)
		return tostring(args[tonumber(i) + 1])
	end))
end

local function tinted(color, text)
	return `<font color="{color}">{text}</font>`
end

local function newText(name, parent)
	local d = L[name]
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(d.X * PX, d.Y * PX)
	label.Size = UDim2.fromOffset(d.W * PX, d.H * PX)
	label.FontFace = d.Bold and BOLD or FONT
	label.TextSize = d.FullWidth / HAN_ADVANCE * PX
	label.LineHeight = d.LineStep * PX / label.TextSize
	label.TextColor3 = d.Color
	label.TextXAlignment = Enum.TextXAlignment[d.AlignX]
	label.TextYAlignment = Enum.TextYAlignment[d.AlignY]
	label.TextWrapped = d.Wrap
	label.RichText = true
	label.Text = ""
	label.Parent = parent
	texts[name] = label
	return label
end

local function newBar(name, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = screen
	return f
end

local function newPart(name)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

local function build()
	model = Instance.new("Model")
	model.Name = "HeldTablet"
	case = newPart("Case")
	case.Size = TabletData.Case.Size * VIEW_SCALE
	case.Color = Color3.fromRGB(24, 26, 29)
	local P = TabletData.Plate
	plate = newPart("Plate") -- 글 판만 붙이는 투명한 판
	plate.Transparency = 1
	plate.Size = Vector3.new(P.Width * P.UnitStuds * VIEW_SCALE, P.Height * P.UnitStuds * VIEW_SCALE, 0.001)

	screen = Instance.new("SurfaceGui")
	screen.Name = "Screen"
	screen.Face = Enum.NormalId.Back -- +Z(카메라) 쪽
	screen.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	screen.LightInfluence = 0 -- 화면과 글자는 빛을 받지 않는다
	screen.Active = false
	screen.Parent = plate
	canvasScale = Instance.new("UIScale")
	canvasScale.Parent = screen

	local base = Instance.new("Frame")
	base.Name = "Base"
	base.Size = UDim2.fromScale(1, 1)
	base.BackgroundColor3 = TabletData.Screen.Base
	base.BorderSizePixel = 0
	base.ZIndex = 0
	base.Parent = screen

	for _, name in { "Status", "Clock", "Sender", "Document", "DutyBar", "Tabs", "Hint", "Section", "Count", "Disclaimer" } do
		newText(name, screen)
	end
	local b = L.Body
	bodyClip = Instance.new("Frame")
	bodyClip.Name = "BodyClip"
	bodyClip.BackgroundTransparency = 1
	bodyClip.ClipsDescendants = true
	bodyClip.Position = UDim2.fromOffset(b.X * PX, b.Y * PX)
	bodyClip.Parent = screen
	local body = newText("Body", bodyClip)
	body.Size = UDim2.fromOffset(b.W * PX, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	ruler = body:Clone()
	ruler.Name = "Ruler"
	ruler.TextTransparency = 1
	ruler.Text = ("가\n"):rep(9) .. "가"
	ruler.Parent = bodyClip

	track = newBar("ScrollTrack", TabletData.Scroll.Track)
	thumb = newBar("ScrollThumb", TabletData.Scroll.Thumb)
	thumb.ZIndex = 2
	texts.Disclaimer.Text = T.disclaimer
	texts.Sender.Text = fill(T.sender, T.senderName)
end

-- ── 글(TabletDocument.Render) ───────────────────────────
local function nextTab()
	return if tab == TAB_ORDER[1] then TAB_ORDER[2] else TAB_ORDER[1]
end

local function buildRules()
	if #rules == 0 then return T.norules end
	local rows = {}
	for i, text in rules do
		table.insert(rows, `{i}. {DaySummary.RichText(text)}`)
	end
	return table.concat(rows, "\n\n")
end

local function buildMessages()
	if #messages == 0 then return T.nomessages end
	local rows = {}
	for _, m in messages do
		local lines = {}
		for _, l in m.lines do
			local text = DaySummary.RichText(l.text)
			-- 여러 줄 본문은 줄마다 따로 긋는다
			table.insert(lines, if l.done then "<s>" .. text:gsub("\n", "</s>\n<s>") .. "</s>" else text)
		end
		table.insert(rows, tinted(TabletData.Colors.MessageTime, NightClock.Clock(m.t)) .. "  " .. table.concat(lines, "\n"))
	end
	return table.concat(rows, "\n\n")
end

local function renderScroll()
	local S = TabletData.Scroll
	local b = L.Body
	local maxLine = math.max(0, totalLines - S.VisibleLines)
	scrollLine = math.clamp(scrollLine, 0, maxLine)
	texts.Body.Position = UDim2.fromOffset(0, -scrollLine * lineStep)

	local canScroll = maxLine > 0
	track.Visible, thumb.Visible = canScroll, canScroll
	local tabHint = fill(T.keyhint, T.switchKey, T["tab." .. nextTab()])
	texts.Hint.Text = if canScroll then fill(T.hint, T.scroll, tabHint) else tabHint
	if not canScroll then return end
	local x = b.X + b.W + S.ScrollBarGap
	local length = math.clamp(b.H * S.VisibleLines / totalLines, S.ScrollThumbMinLength, b.H)
	track.Position, track.Size = UDim2.fromOffset(x * PX, b.Y * PX), UDim2.fromOffset(S.ScrollBarWidth * PX, b.H * PX)
	thumb.Position = UDim2.fromOffset(x * PX, (b.Y + (b.H - length) * scrollLine / maxLine) * PX)
	thumb.Size = UDim2.fromOffset(S.ScrollBarWidth * PX, length * PX)
end

local function measure()
	if ruler.TextBounds.Y <= 0 then return end -- 아직 그려지지 않았다
	local step = ruler.TextBounds.Y / 10
	totalLines = math.max(1, math.round(texts.Body.TextBounds.Y / step))
	lineStep = step / canvasScale.Scale
	bodyClip.Size = UDim2.fromOffset(L.Body.W * PX, TabletData.Scroll.VisibleLines * lineStep)
	renderScroll()
end

local function renderStatus()
	texts.Status.Text = BatteryRules.StatusText(T.signal, player:GetAttribute("BatteryCharge") or 1, player:GetAttribute("BatterySpare") or 0)
	texts.Clock.Text = NightClock.Clock(night.minute)
end

local function render()
	if not shown then return end -- 다시 나타날 때 그린다
	renderStatus()
	texts.Document.Text = ("%s-%02d · %s"):format(T.documentPrefix, night.day, fill(T.issued, T.issueTime))
	texts.DutyBar.Text = `{fill(T.day, night.day, TabletData.FinalDay)}   {T.shiftStart} - {T.shiftEnd}   {fill(T.points, TabletData.PatrolPoints)}`
	local names = {}
	for _, id in TAB_ORDER do
		local name = T["tab." .. id]
		table.insert(names, if id == tab then `<b>{name}</b>` else tinted(TabletData.Colors.TabDim, name))
	end
	texts.Tabs.Text = table.concat(names, "  ")
	texts.Section.Text = if tab == "messages" then T.inbox else T["tab.rules"]
	texts.Body.Text = if tab == "rules" then buildRules() else buildMessages()
	local count = if tab == "rules" then #rules else #messages
	texts.Count.Text = if count > 0 then fill(T.count, count) else ""
	measure()
end

function TabletController.SetTab(value)
	if tab == value then return end
	tab = value
	scrollLine = 0
	render()
end

function TabletController.SwitchTab()
	TabletController.SetTab(nextTab())
end

-- 본문을 줄 단위로 굴린다. 끝을 넘지 않는다.
function TabletController.ScrollBy(lines)
	scrollLine += lines
	renderScroll()
end

-- ── 확대(TabletZoom) ────────────────────────────────────
local zoomWanted, zoomBlend, zoomVelocity = false, 0, 0

local function setZoom(on)
	zoomWanted = on
	ClientState.Set("TabletZoomed", on)
end

-- 확대 ↔ 든 상태. 주요 연출 중에는 확대하지 않는다.
function TabletController.PressZoom()
	if not shown or ClientState.Get("Paused") or (night.busy and not zoomWanted) then return end
	setZoom(not zoomWanted)
end

-- 화면 판이 화면의 Fill만큼(세로·가로 중 먼저 닿는 쪽) 차지하는 카메라 거리(stud).
local function zoomDistance(camera)
	local P = TabletData.Plate
	local half = math.tan(math.rad(camera.FieldOfView / 2))
	local aspect = camera.ViewportSize.X / camera.ViewportSize.Y
	return math.max(P.Height, P.Width / aspect) * P.UnitStuds / 2 / half / TabletData.Zoom.Fill
end

-- ── 자세와 흔들림(ViewmodelSway) ────────────────────────
local clock, seed = 0, math.random() * 100
local lookRaw, lookOffset, lookVelocity = Vector2.zero, Vector2.zero, Vector2.zero
local lastLook, lastEye = nil, nil
local walkPhase, walkAmount, walkVelocity, walkSpeed = 0, 0, 0, 0

local function smoothStep(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function follow(rate, dt)
	return 1 - math.exp(-rate * dt)
end

-- 유니티 축의 자리(m)와 회전(도)을 돌려준다.
local function sway(camera, dt)
	clock += dt
	local wave = math.sin(clock / SW.BreathSeconds * math.pi * 2)
	local drift = math.clamp(math.noise(seed, clock * 0.15) * 2, -1, 1)
	local px, py = drift * SW.BreathPosition * 0.4, wave * SW.BreathPosition
	local rx, ry, rz = wave * SW.BreathRotation, 0, drift * SW.BreathRotation * 0.6

	-- 시선 지연: 카메라가 실제로 돈 각도(유니티 부호 = Roblox의 반대)
	local x, y = camera:ToOrientation()
	local look = Vector2.new(-math.deg(y), -math.deg(x))
	local delta = look - (lastLook or look)
	lastLook = look
	local yaw = (delta.X + 180) % 360 - 180
	local clamp, scale = SW.LookClamp, SW.LookSpeedScale / dt
	local raw = Vector2.new(math.clamp(-yaw * scale, -clamp, clamp), math.clamp(-delta.Y * scale, -clamp, clamp))
	lookRaw = lookRaw:Lerp(raw, follow(SW.LookInputSmooth, dt))
	lookOffset, lookVelocity = TweenService:SmoothDamp(lookOffset, lookRaw, lookVelocity, 1 / SW.LookFollow, math.huge, dt)
	px += lookOffset.X * SW.LookPosition
	py += lookOffset.Y * SW.LookPosition
	ry -= lookOffset.X * SW.LookRotation
	rx -= lookOffset.Y * SW.LookRotation
	rz += lookOffset.X * SW.LookRotation * 0.6

	-- 걸음
	local eye = camera.Position
	local speed = UnityFrame.ToMeters((eye - (lastEye or eye)).Magnitude) / dt
	lastEye = eye
	walkSpeed += (speed - walkSpeed) * follow(12, dt)
	local target = smoothStep(walkSpeed / SW.WalkFullSpeed)
	walkAmount, walkVelocity = TweenService:SmoothDamp(walkAmount, target, walkVelocity, if target > walkAmount then SW.WalkBlendIn else SW.WalkBlendOut, math.huge, dt)
	walkPhase += dt * SW.WalkFrequency * (0.35 + 0.65 * walkAmount)
	px += math.sin(walkPhase) * SW.WalkPosition * walkAmount
	py += math.sin(walkPhase * 2) * SW.WalkPosition * 0.5 * walkAmount
	rz += math.sin(walkPhase) * SW.WalkRotation * walkAmount
	return Vector3.new(px, py, 0), Vector3.new(rx, ry, rz)
end

local offset = CFrame.identity -- 지금 흔들림(일시정지 중에는 그대로 둔다)
local offsetShift = Vector3.zero

-- 화면에 보이는 높이의 두 배까지만 캔버스를 키운다. distance: 줄이기 전의 카메라 거리(stud).
local function fitCanvas(camera, distance)
	local P = TabletData.Plate
	local seen = camera.ViewportSize.Y * P.Height * P.UnitStuds / (2 * distance * math.tan(math.rad(camera.FieldOfView / 2)))
	-- 본문 글자 크기가 정수로 떨어지는 배율만 쓴다(반올림되면 배율이 바뀔 때 줄바꿈이 달라진다)
	local size = texts.Body.TextSize
	local want = math.clamp(2 * seen / (P.Height * PX), MIN_CANVAS, 1)
	local scale = math.min(size, math.ceil(want * size / 5) * 5) / size
	if math.abs(canvasScale.Scale - scale) < 0.01 and screen.CanvasSize.X == math.round(P.Width * PX * scale) then return end
	canvasScale.Scale = scale
	screen.CanvasSize = Vector2.new(math.round(P.Width * PX * scale), math.round(P.Height * PX * scale))
end

local function wantShown()
	return night.live and not (ClientState.Get("Cutscene") or ClientState.Get("DocumentOpen") or ClientState.Get("Caught"))
end

local function stepZoom(dt)
	if night.busy and zoomWanted then setZoom(false) end
	local target = if zoomWanted then 1 else 0
	if zoomBlend == target then return end
	zoomBlend, zoomVelocity = TweenService:SmoothDamp(zoomBlend, target, zoomVelocity, math.max(0.02, TabletData.Zoom.ZoomSeconds * 0.45), math.huge, dt)
	if math.abs(zoomBlend - target) < 0.002 then
		zoomBlend, zoomVelocity = target, 0
	end
	ClientState.Set("TabletZoomAmount", smoothStep(zoomBlend))
end

local function update(dt)
	local camera = workspace.CurrentCamera
	local want = wantShown()
	if want ~= shown then
		shown = want
		zoomBlend, zoomVelocity = 0, 0
		setZoom(false)
		ClientState.Set("TabletZoomAmount", 0)
		model.Parent = if want then camera else nil
		if want then
			tab, scrollLine = TAB_ORDER[1], 0
			lastLook, lastEye = nil, nil
			render()
		end
	end
	if not shown then return end

	if dt > 0 and not ClientState.Get("Paused") then
		stepZoom(dt)
		if zoomBlend > 0.01 then -- 확대 중에는 흔들리지 않는다(글이 읽히게)
			offsetShift, offset = Vector3.zero, CFrame.identity
			lastLook, lastEye = nil, nil
		else
			local shift, turn = sway(camera.CFrame, dt)
			offsetShift = Vector3.new(UnityFrame.ToStuds(shift.X), UnityFrame.ToStuds(shift.Y), 0)
			offset = CFrame.fromEulerAnglesYXZ(math.rad(-turn.X), math.rad(-turn.Y), math.rad(turn.Z))
		end
	end
	local held = TabletData.Pose.Held
	local at = held.Position + offsetShift
	local nearer = math.tan(math.rad(TabletData.Pose.UnityFieldOfView / 2)) / math.tan(math.rad(camera.FieldOfView / 2))
	at = Vector3.new(at.X, at.Y, at.Z * nearer)
	local distance = zoomDistance(camera)
	-- 넘어가는 동안 배율을 계속 바꾸지 않게, 확대가 조금이라도 남아 있으면 확대한 크기로 그린다
	fitCanvas(camera, if zoomWanted or zoomBlend > 0 then distance else -at.Z)
	-- 확대 자세: 돌리지 않고, 판의 중심이 시선 한가운데에 온다
	local amount = smoothStep(zoomBlend)
	local base = CFrame.new(at) * held.Rotation
	base = base:Lerp(CFrame.new(Vector3.new(0, 0, -distance) - TabletData.Plate.Center), amount)
	local pose = camera.CFrame * CFrame.new(base.Position * VIEW_SCALE) * base.Rotation * offset
	case.CFrame = pose * CFrame.new(TabletData.Case.Center * VIEW_SCALE)
	plate.CFrame = pose * CFrame.new(TabletData.Plate.Center * VIEW_SCALE)
end

-- 키 입력. 태블릿이 안 보이거나 일시정지 중이면 듣지 않는다.
local function onKey(name, inputState, input)
	if not shown or ClientState.Get("Paused") then return Enum.ContextActionResult.Pass end
	local step = TabletData.Scroll.LinesPerScroll
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		if input.Position.Z ~= 0 then TabletController.ScrollBy(if input.Position.Z < 0 then step else -step) end
	elseif inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	elseif name == "NightDutyTabletZoom" then
		TabletController.PressZoom()
	elseif name == "NightDutyTabletTab" then
		TabletController.SwitchTab()
	else
		TabletController.ScrollBy(if input.KeyCode == Enum.KeyCode.Down then step else -step)
	end
	return Enum.ContextActionResult.Sink
end

function TabletController.Start()
	build()
	ContextActionService:BindAction("NightDutyTabletZoom", onKey, false, ZOOM_KEY)
	ContextActionService:BindAction("NightDutyTabletTab", onKey, false, SWITCH_KEY)
	ContextActionService:BindAction("NightDutyTabletScroll", onKey, false, Enum.UserInputType.MouseWheel, Enum.KeyCode.Up, Enum.KeyCode.Down)
	for _, label in { texts.Body, ruler } do
		label:GetPropertyChangedSignal("TextBounds"):Connect(measure)
	end
	for _, name in { "BatteryCharge", "BatterySpare" } do
		player:GetAttributeChangedSignal(name):Connect(renderStatus)
	end
	Shared.Remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		if kind == "night" then
			local reopened = night.day ~= payload.day or payload.minute < night.minute -- 새 밤(유니티는 씬을 새로 연다)
			night = payload
			if reopened then
				setZoom(false)
				tab, scrollLine = TAB_ORDER[1], 0
				render()
			else
				renderStatus()
			end
		elseif kind == "rules" then
			rules = payload
			scrollLine = 0 -- 다시 읽으면(재시작 포함) 맨 위부터
			render()
		elseif kind == "tablet" then
			messages = payload
			render()
		end
	end)
	RunService:BindToRenderStep("NightDutyTablet", Enum.RenderPriority.Camera.Value + 4, update)
end

return TabletController
