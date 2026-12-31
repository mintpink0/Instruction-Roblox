--[[
	TabletController — 손에 든 태블릿(내 화면). 정본: PlayerTablet · TabletDocument · ViewmodelSway · TabletZoom(늘 들고 있음).
	자세·자리·글자 크기·문구는 모두 생성 파일 TabletData에서 읽는다. 본문은 서버가 NightHud로 보낸 것만 그린다:
	  "night" {day, minute, live, busy} · "rules" {본문…} · "tablet" 최신순 {n, t, lines = {{text, done}}}
	  "tabletFx" {level, seconds, soft, sounds} 지지직과 소리 키 · "glyphs" 글자 수(TabletGlyphGlitch: 1초 동안 다른 글자로 바뀌었다 돌아온다)
	밤이 살아 있는 동안만 보인다(live = 밤이 열려 있고 붙잡히지 않음). 놀람(Cutscene)·계약서(DocumentOpen) 동안은 숨고,
	다시 나타나면 유니티 OnEnable처럼 수칙 탭의 맨 위로 돌아간다. 숨으면 확대도 풀린다.
	조작(TabletZoom·TabletLimit): 우클릭 = 확대 ↔ 든 상태, Tab = 탭 넘기기, 휠·↑↓ = 본문 굴리기. 뒤의 둘은 든 상태에서도 된다.
	  주요 연출 중(busy)에는 확대가 풀리고 다시 확대되지 않는다. 확대는 ClientState.TabletZoomed(목표)·TabletZoomAmount(진행도)로 알린다.
	알람(TabletAlarm): 처음 보는 일련번호 n만 새 문자다. 메시지 탭을 볼 때까지 떨고 깜빡이고 소리가 반복된다. 메시지 탭을 보는 중이면 소리만 한 번.
	  숨은 동안 온 문자는 안 읽은 점만 남긴다. 숨었다 나타나면 소리 없이 떨림과 글자만 이어진다(유니티 OnDisable).
	지지직(TabletGlitch): 세기 하나로 줄이 옆으로 밀리고, 잡티가 끼고, 세면 글자가 깨진다.
	Roblox에 맞춘 것:
	  - 셰이더를 쓸 수 없어 잡음은 작은 조각들로 어림하고 주사선은 뺐다. 본문 줄은 한 줄씩 자른 사본(strips)을 밀어 보인다.
	  - 시야각이 유니티(50°)보다 넓어 그만큼 가까이 들어 화면에서의 크기를 맞춘다.
	  - 태블릿을 따로 그리는 카메라가 없어, 카메라를 중심으로 자리와 크기를 같은 비율로 줄인다(모습은 같고 벽에 덜 묻힌다).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BatteryRules = require(Shared.Config.BatteryRules)
local ClientState = require(Shared.ClientState)
local DirectionSounds = require(Shared.DirectionSounds)
local FinaleData = require(Shared.FinaleData)
local DaySummary = require(Shared.Core.DaySummary)
local NightClock = require(Shared.Core.NightClock)
local TabletData = require(Shared.TabletData)
local TabletIntro = require(script.Parent.TabletIntro)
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
local AL = TabletData.Alarm
local G = TabletData.Glitch
local TAB_ORDER = { "rules", "messages" }
local ZOOM_KEY = Enum.UserInputType.MouseButton2 -- TabletZoom.ZoomKey
local SWITCH_KEY = Enum.KeyCode.Tab -- TabletZoom.SwitchTabKey
local TEXT_ORDER = { "Status", "Clock", "Alarm", "Sender", "Document", "DutyBar", "Tabs", "Hint", "Section", "Body", "Count", "Disclaimer" }
local ALARM_SOUND = "tablet.alarm" -- 유니티는 컴포넌트에 꽂혀 있어 이름이 없다
local SPECKS = 100 -- 잡음 조각 수
local SPECK_FROM = 0.1 -- 이보다 약하면 잡음이 눈에 띄지 않아 그리지 않는다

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
local clean = {} -- 칸 이름 -> 깨지지 않은 원래 글
local glyphs, glyphsUntil = {}, 0 -- 칸 이름 -> 글자 몇 개가 바뀐 글, 되돌릴 시각
local unread, lastSerial = {}, 0 -- 안 읽은 문자의 일련번호 -> true
local alarm = { active = false, pending = 0, clock = 0, buzzAt = 0, sound = nil }
local glitch = { target = G.Intensity, current = 0, velocity = 0, on = false, untilAt = 0, clock = 0, step = -1, nextCorrupt = 0, corrupted = false, seed = math.random() * 100 }
local backdrop, specks, strips

-- ── 화면 ────────────────────────────────────────────────
local function fill(pattern, ...)
	local args = { ... }
	return (pattern:gsub("{(%d)}", function(i)
		return tostring(args[tonumber(i) + 1])
	end))
end

local function setText(name, value)
	clean[name], glyphs[name] = value, nil -- 글이 새로 쓰이면 바뀐 글자는 잊는다
	texts[name].Text = value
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

	backdrop = Instance.new("Frame")
	backdrop.Name = "Base"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = TabletData.Screen.Base
	backdrop.BorderSizePixel = 0
	backdrop.ZIndex = 0
	backdrop.Parent = screen
	specks = Instance.new("Frame")
	specks.Name = "Specks"
	specks.Size = UDim2.fromScale(1, 1)
	specks.BackgroundTransparency = 1
	specks.ZIndex = 0
	specks.ClipsDescendants = true
	specks.Visible = false
	for _ = 1, SPECKS do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.ZIndex = 0
		f.Parent = specks
	end
	specks.Parent = screen

	for _, name in TEXT_ORDER do
		if name ~= "Body" then newText(name, screen) end
	end
	texts.Alarm.Visible = false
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

	strips = Instance.new("Frame")
	strips.Name = "Strips"
	strips.Size = UDim2.fromScale(1, 1)
	strips.BackgroundTransparency = 1
	strips.Visible = false
	for i = 1, TabletData.Scroll.VisibleLines do
		local row = Instance.new("Frame")
		row.Name = tostring(i)
		row.BackgroundTransparency = 1
		row.ClipsDescendants = true
		local copy = body:Clone()
		copy.Name = "Line"
		copy.Parent = row
		row.Parent = strips
	end
	strips.Parent = screen

	track = newBar("ScrollTrack", TabletData.Scroll.Track)
	thumb = newBar("ScrollThumb", TabletData.Scroll.Thumb)
	thumb.ZIndex = 2
	setText("Disclaimer", T.disclaimer)
	setText("Sender", fill(T.sender, T.senderName))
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
		local content = table.concat(lines, "\n")
		table.insert(rows, tinted(TabletData.Colors.MessageTime, NightClock.Clock(m.t)) .. "  " .. (if m.c then tinted(m.c, content) else content))
	end
	return table.concat(rows, "\n\n")
end

local function renderScroll()
	local S = TabletData.Scroll
	local b = L.Body
	local maxLine = math.max(0, totalLines - S.VisibleLines)
	scrollLine = math.clamp(scrollLine, 0, maxLine)
	texts.Body.Position = UDim2.fromOffset(0, -scrollLine * lineStep)
	glitch.step = -1 -- 밀린 줄도 다시 놓는다

	local canScroll = maxLine > 0
	track.Visible, thumb.Visible = canScroll, canScroll
	local tabHint = fill(T.keyhint, T.switchKey, T["tab." .. nextTab()])
	setText("Hint", if canScroll then fill(T.hint, T.scroll, tabHint) else tabHint)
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
	setText("Status", BatteryRules.StatusText(T.signal, player:GetAttribute("BatteryCharge") or 1, player:GetAttribute("BatterySpare") or 0))
	setText("Clock", NightClock.Clock(night.minute))
end

local function render()
	if not shown then return end -- 다시 나타날 때 그린다
	glitch.nextCorrupt = 0 -- 새로 쓴 글도 바로 이어서 깨진다
	renderStatus()
	setText("Document", ("%s-%02d · %s"):format(T.documentPrefix, night.day, fill(T.issued, T.issueTime)))
	setText("DutyBar", `{fill(T.day, night.day, TabletData.FinalDay)}   {T.shiftStart} - {T.shiftEnd}   {fill(T.points, TabletData.PatrolPoints)}`)
	local names = {}
	local hasUnread = next(unread) ~= nil
	for _, id in TAB_ORDER do
		local name = T["tab." .. id]
		if id == "messages" and hasUnread then name ..= T.unreadMark end
		local alert = id == "messages" and (alarm.active or hasUnread and tab ~= "messages")
		table.insert(names, if alert then tinted(TabletData.Colors.MessageAlert, `<b>{name}</b>`) elseif id == tab then `<b>{name}</b>` else tinted(TabletData.Colors.TabDim, name))
	end
	setText("Tabs", table.concat(names, "  "))
	setText("Section", if tab == "messages" then T.inbox else T["tab.rules"])
	setText("Body", if tab == "rules" then buildRules() else buildMessages())
	local count = if tab == "rules" then #rules else #messages
	setText("Count", if count > 0 then fill(T.count, count) else "")
	measure()
end

local pinned = false -- 메시지 탭과 확대를 고정했는지(TabletDocument.LockTab · TabletZoom.ForceZoom)

function TabletController.SetTab(value)
	if tab == value or pinned then return end
	tab = value
	scrollLine = 0
	if tab == "messages" then unread = {} end
	render()
end

-- 태블릿을 들고 메시지란을 보고 있는지(알람이 「확인」으로 치는 것과 같다).
function TabletController.ShowsMessages()
	return shown and tab == "messages"
end

function TabletController.SwitchTab()
	TabletController.SetTab(nextTab())
end

-- 본문을 줄 단위로 굴린다. 끝을 넘지 않는다.
function TabletController.ScrollBy(lines)
	scrollLine += lines
	renderScroll()
end

-- ── 소리 ────────────────────────────────────────────────
-- 앞에서부터 소리 표에 있는 것 하나를 낸다. 손에 든 기기라 2D다.
local function playSound(keys, volume, looped)
	for _, key in keys do
		local entry = DirectionSounds.FindExact(key)
		if entry then
			local s = Instance.new("Sound")
			s.SoundId = entry.Id
			s.Volume = entry.Volume or volume or 1
			s.Looped = looped == true
			s.Parent = SoundService
			s:Play()
			if not looped then Debris:AddItem(s, 20) end
			return s
		end
	end
	print(("[소리] %s 2D (에셋 없음)"):format(keys[1]))
	return nil
end

-- ── 알람(TabletAlarm) ───────────────────────────────────
local function stopAlarmOutput()
	texts.Alarm.Visible = false
	if alarm.sound then
		alarm.sound:Destroy()
		alarm.sound = nil
	end
end

local function acknowledge()
	if not alarm.active then return end
	alarm.active, alarm.pending = false, 0
	stopAlarmOutput()
	render()
end

-- 문자 하나가 새로 왔다.
local function onArrived()
	if not shown then return end
	if tab == "messages" then
		playSound({ ALARM_SOUND }, AL.Volume)
		return
	end
	alarm.pending += 1
	if alarm.active then return end
	alarm.active = true
	alarm.buzzAt = alarm.clock
	alarm.sound = playSound({ ALARM_SOUND }, AL.Volume, AL.LoopSound)
end

local function onMessages(list)
	messages = list
	local kept, arrived = {}, 0
	for _, m in list do
		if m.n > lastSerial then
			arrived += 1
			kept[m.n] = true
		elseif unread[m.n] then
			kept[m.n] = true
		end
	end
	unread = kept
	if list[1] then lastSerial = math.max(lastSerial, list[1].n) end
	for _ = 1, arrived do onArrived() end
	alarm.pending = math.min(alarm.pending, #list) -- 지워진 문자는 세지 않는다
	render()
end

-- 떨림을 유니티 축의 자리(m)와 회전(도)으로 돌려준다.
local function stepAlarm(dt)
	alarm.clock += dt
	if alarm.active and tab == "messages" then acknowledge() end
	if not alarm.active then return Vector3.zero, Vector3.zero end
	local on = alarm.clock % AL.BlinkSeconds < AL.BlinkSeconds * 0.5
	if on then
		local label = AL.AlarmMessage .. (if alarm.pending > 0 then fill(AL.CountFormat, alarm.pending) else "")
		if clean.Alarm ~= label then setText("Alarm", label) end
	end
	texts.Alarm.Visible = on

	local since = alarm.clock - alarm.buzzAt
	if since > AL.BuzzSeconds then
		if since >= AL.BuzzSeconds + AL.BuzzInterval then alarm.buzzAt = alarm.clock end
		return Vector3.zero, Vector3.zero
	end
	local fade = 1 - since / AL.BuzzSeconds -- 끝으로 갈수록 잦아든다
	local wave = math.sin(since * AL.BuzzFrequency)
	local wave2 = math.sin(since * AL.BuzzFrequency * 1.7 + 1.1)
	return Vector3.new(wave * AL.ShakePosition, wave2 * AL.ShakePosition * 0.6, 0) * fade,
		Vector3.new(wave2 * AL.ShakeRotation * 0.5, 0, wave * AL.ShakeRotation) * fade
end

-- ── 지지직(TabletGlitch · TabletBridge.StepGlitch) ──────
local JUNK = {}
for _, code in utf8.codes(G.CorruptionChars) do
	table.insert(JUNK, (DaySummary.RichText(utf8.char(code))))
end

local function hash(v)
	local p = v * 0.1031 % 1
	p *= p + 33.33
	p *= p + p
	return p % 1
end

local function onEffect(e)
	if not (e.soft and glitch.on) then
		glitch.target, glitch.on, glitch.untilAt = e.level, true, os.clock() + e.seconds
	end
	if e.sounds then playSound(e.sounds) end
end

-- 서식(<…>)과 &…; 를 건드리지 않고 글자 일부를 다른 기호로 바꾼다.
local function corrupt(value, ratio)
	local units, letters, at = {}, {}, 1
	while at <= #value do
		local tag = value:match("^<[^>]*>", at)
		local unit = tag or value:match("^&%a+;", at) or value:match("^" .. utf8.charpattern, at)
		table.insert(units, unit)
		if not tag then table.insert(letters, #units) end
		at += #unit
	end
	for _ = 1, math.round(#letters * ratio) do
		local i = letters[math.random(#letters)]
		if units[i] ~= "\n" and units[i] ~= " " then units[i] = JUNK[math.random(#JUNK)] end
	end
	return table.concat(units)
end

local function shownText(name)
	return glyphs[name] or clean[name]
end

local bodyText = nil -- 깨진 본문. 사본(strips)에만 쓴다(본문 칸은 줄 수를 재는 데 쓰므로 그대로 둔다)

local function restoreText()
	if not glitch.corrupted then return end
	glitch.corrupted, bodyText = false, nil
	for name in clean do
		if name ~= "Body" then texts[name].Text = shownText(name) end
	end
	glitch.step = -1
end

local function stepCorruption()
	if glitch.current <= G.CorruptionFrom then
		restoreText()
		return
	end
	if glitch.clock < glitch.nextCorrupt then return end
	glitch.nextCorrupt = glitch.clock + 0.05 + math.random() * 0.13
	glitch.corrupted = true
	local ratio = (glitch.current - G.CorruptionFrom) / (1 - G.CorruptionFrom) * 0.15
	for name in clean do
		local value = shownText(name)
		if name == "Body" then bodyText = corrupt(value, ratio) else texts[name].Text = corrupt(value, ratio) end
	end
	glitch.step = -1
end

-- 같은 줄은 같은 만큼, 일부 줄만 크게 민다. 화면 단위 px.
local function shiftOf(index, line, step)
	local r = hash(line * 7.13 + step + glitch.seed + (index - 1) * 3.7)
	if glitch.current <= 0.001 or r < 1 - glitch.current * 0.45 then return 0 end
	return (hash(r * 91.7) - 0.5) * 2 * L[TEXT_ORDER[index]].W * G.TextShift * glitch.current * PX
end

local function shiftLines()
	local step = math.floor(glitch.clock * G.TextShiftSpeed)
	if step == glitch.step then return end
	glitch.step = step
	for index, name in TEXT_ORDER do
		local d = L[name]
		if name ~= "Body" then
			texts[name].Position = UDim2.fromOffset(d.X * PX + shiftOf(index, 0, step), d.Y * PX)
			continue
		end
		local rows, moved = {}, glitch.corrupted or glyphs.Body ~= nil
		for i = 1, TabletData.Scroll.VisibleLines do
			rows[i] = shiftOf(index, scrollLine + i - 1, step)
			moved = moved or rows[i] ~= 0
		end
		strips.Visible = moved
		texts.Body.TextTransparency = if moved then 1 else 0
		if not moved then continue end
		for i, shift in rows do
			local row = strips[tostring(i)]
			row.Position = UDim2.fromOffset(0, d.Y * PX + (i - 1) * lineStep)
			row.Size = UDim2.fromOffset(TabletData.Plate.Width * PX, lineStep)
			row.Line.Position = UDim2.fromOffset(d.X * PX + shift, -(scrollLine + i - 1) * lineStep)
			row.Line.Text = bodyText or shownText("Body")
		end
	end
end

-- ── 글자 깨짐(TabletGlyphGlitch) ────────────────────────
local function isHangul(unit)
	local ok, code = pcall(utf8.codepoint, unit)
	return ok and code >= 0xAC00 and code <= 0xD7A3
end

-- 서식(<…>) 밖의 한글이 있는 자리. 반환: 글자 목록, 한글 자리 목록
local function hangulSpots(value)
	local units, spots, at = {}, {}, 1
	while at <= #value do
		local tag = value:match("^<[^>]*>", at)
		local unit = tag or value:match("^" .. utf8.charpattern, at)
		table.insert(units, unit)
		if not tag and isHangul(unit) then table.insert(spots, #units) end
		at += #unit
	end
	return units, spots
end

local function restoreGlyphs()
	if next(glyphs) == nil then return end
	local names = glyphs
	glyphs = {}
	for name in names do
		if name ~= "Body" and not glitch.corrupted then texts[name].Text = clean[name] end
	end
	glitch.step = -1
	shiftLines()
end

local function breakGlyphs(count)
	if not shown or next(glyphs) ~= nil then return end
	local names = {}
	for name, value in clean do
		local _, spots = hangulSpots(value)
		if #spots >= 4 and texts[name].Visible then table.insert(names, name) end
	end
	if #names == 0 then return end
	local pool = TabletData.Glyph.Pool
	local done = 0
	for _ = 1, count * 4 do
		if done >= count then break end
		local name = names[math.random(#names)]
		local units, spots = hangulSpots(shownText(name))
		if #spots == 0 then continue end
		units[spots[math.random(#spots)]] = pool[math.random(#pool)]
		glyphs[name] = table.concat(units)
		done += 1
	end
	for name, value in glyphs do
		if name ~= "Body" then texts[name].Text = value end -- 본문은 사본(strips)에만 쓴다
	end
	glyphsUntil = os.clock() + TabletData.Glyph.Seconds
	glitch.step = -1
	shiftLines()
end

-- 화면 바탕(Custom/TabletScreen): 깜빡임, 달아오름, 잡음.
local function paintScreen()
	local S, g = TabletData.Screen, glitch.current
	local flicker = 1 + (hash(math.floor(glitch.clock * S.FlickerSpeed)) - 0.5) * S.FlickerStrength * g
	local function channel(from, glow)
		return math.clamp(from * flicker + glow * 0.06 * g, 0, 1)
	end
	backdrop.BackgroundColor3 = Color3.new(channel(S.Base.R, S.Glow.R), channel(S.Base.G, S.Glow.G), channel(S.Base.B, S.Glow.B))
	specks.Visible = g > SPECK_FROM
	if not specks.Visible then return end
	for _, f in specks:GetChildren() do
		f.Position = UDim2.fromScale(math.random(), math.random())
		f.Size = UDim2.fromOffset(math.random(5, 60), 5)
		f.BackgroundTransparency = 1 - math.random() * 0.5 * S.NoiseStrength * g
	end
end

local function stepGlitch(dt)
	glitch.clock += dt
	if glitch.on and os.clock() >= glitch.untilAt then
		glitch.on, glitch.target = false, 0
	end
	if glitch.current == 0 and glitch.target == 0 then
		if strips.Visible and glitch.step == -1 then shiftLines() end -- 글자가 바뀐 동안 굴리거나 새로 쓴 본문을 따라간다
		return
	end
	glitch.current, glitch.velocity = TweenService:SmoothDamp(glitch.current, glitch.target, glitch.velocity, G.BlendSeconds, math.huge, dt)
	if glitch.current < 0.001 and glitch.target <= 0 then
		glitch.current, glitch.velocity, glitch.step = 0, 0, -1 -- 밀린 글을 제자리로
	end
	paintScreen()
	stepCorruption()
	shiftLines()
end

-- 화면이 꺼질 때(OnDisable). 남은 지지직은 다시 켜지면 이어진다.
local function clearGlitch()
	restoreText()
	restoreGlyphs()
	glitch.current, glitch.velocity, glitch.step = 0, 0, -1
	paintScreen()
	shiftLines()
end

-- ── 확대(TabletZoom) ────────────────────────────────────
local zoomWanted, zoomBlend, zoomVelocity = false, 0, 0

local function setZoom(on)
	zoomWanted = on
	ClientState.Set("TabletZoomed", on)
end

-- 확대 ↔ 든 상태. 주요 연출 중에는 확대하지 않는다.
function TabletController.PressZoom()
	if not shown or pinned or ClientState.Get("Paused") or (night.busy and not zoomWanted) then return end
	setZoom(not zoomWanted)
end

-- 메시지 탭·확대로 고정한다. 풀어도 확대는 그대로다(우클릭으로 내린다).
function TabletController.Pin(on)
	if on then TabletController.SetTab("messages") end
	pinned = on
end

local shake = 0

-- 손 떨림 세기(0 = 없음, 1 = 기본). 확대 중에도 떤다.
function TabletController.SetShake(amount)
	shake = amount
end

-- 떨림을 유니티 축의 자리(m)와 회전(도)으로 돌려준다(TabletZoom.ApplyShake).
local function handShake()
	if shake <= 0 then return Vector3.zero, Vector3.zero end
	local t = os.clock() * FinaleData.HandShakeSpeed
	local function noise(a, b) return math.clamp(math.noise(a, b) * 2, -1, 1) end
	local x, y, z = noise(t, 0.37), noise(0.71, t), noise(t * 0.8, 5.3)
	return Vector3.new(x, y * 0.7, 0) * FinaleData.HandShakePosition * shake, Vector3.new(y * 0.6, x * 0.4, z) * FinaleData.HandShakeRotation * shake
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
local buzzShift, buzzTurn = Vector3.zero, CFrame.identity -- 알람 떨림과 손 떨림. 확대 중에도 떤다

-- 유니티 축의 자리(m)와 회전(도) → Roblox
local function toRoblox(shift, turn)
	return Vector3.new(UnityFrame.ToStuds(shift.X), UnityFrame.ToStuds(shift.Y), 0),
		CFrame.fromEulerAnglesYXZ(math.rad(-turn.X), math.rad(-turn.Y), math.rad(turn.Z))
end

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
	if pinned then
		if not zoomWanted then setZoom(true) end
	elseif night.busy and zoomWanted then
		setZoom(false)
	end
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
			tab, scrollLine = if pinned then tab else TAB_ORDER[1], 0
			lastLook, lastEye = nil, nil
			render()
		else
			stopAlarmOutput()
			clearGlitch()
		end
	end
	TabletIntro.Step(dt, night, shown, zoomWanted, zoomBlend, plate, TabletController.PressZoom)
	if not shown then return end
	if os.clock() >= glyphsUntil then restoreGlyphs() end

	if dt > 0 and not ClientState.Get("Paused") then
		stepZoom(dt)
		if zoomBlend > 0.01 then -- 확대 중에는 흔들리지 않는다(글이 읽히게)
			offsetShift, offset = Vector3.zero, CFrame.identity
			lastLook, lastEye = nil, nil
		else
			offsetShift, offset = toRoblox(sway(camera.CFrame, dt))
		end
		local alarmShift, alarmTurn = stepAlarm(dt)
		local handShift, handTurn = handShake()
		buzzShift, buzzTurn = toRoblox(alarmShift + handShift, alarmTurn + handTurn)
		stepGlitch(dt)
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
	local pose = camera.CFrame * CFrame.new((base.Position + buzzShift) * VIEW_SCALE) * base.Rotation * offset * buzzTurn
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
			-- 새 밤이나 재시작으로 지워진 문자의 알람은 남기지 않는다
			if (reopened or not night.live) and next(unread) == nil then acknowledge() end
			if night.day ~= payload.day then glitch.target, glitch.on = G.Intensity, false end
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
			onMessages(payload)
		elseif kind == "tabletFx" then
			onEffect(payload)
		elseif kind == "glyphs" then
			breakGlyphs(payload)
		end
	end)
	RunService:BindToRenderStep("NightDutyTablet", Enum.RenderPriority.Camera.Value + 4, update)
end

return TabletController
