import io, re
from tb5_edit import edit  # 서버 쪽 수정이 먼저 돈다

edit("G:/NCAI_BrokenCompass/horror house/Builds/RobloxTest/tools/nightduty_rbx_tablet.cs", [
('    sb.Append("\\t\\tViolationShown = "',
 '    var hold = System.Text.RegularExpressions.Regex.Matches(srcBridge, "_glitchUntil = Time\\\\.unscaledTime \\\\+ ([0-9.]+)f;");\n'
 '    if (hold.Count != 1) throw new System.Exception("첫 깨짐 길이를 못 찾음 " + hold.Count);\n'
 '    sb.Append("\\t\\tCorruptHoldSeconds = " + F(float.Parse(hold[0].Groups[1].Value, inv)) + ", -- ShowCorruptOnce\\n");\n'
 '    sb.Append("\\t\\tViolationShown = "'),
])

p = "src/client/Controllers/TabletController.luau"
s = io.open(p, encoding="utf-8", newline="").read()
crlf = "\r\n" in s
s = s.replace("\r\n", "\n")
# 글은 모두 setText로 쓴다(깨진 글자를 되돌릴 원래 글을 들고 있게)
s = re.sub(r"^(\t+)texts\.(\w+)\.Text = (.+)$", r'\1setText("\2", \3)', s, flags=re.M)
io.open(p, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)

edit(p, [
("""lines = {{text, done}}}
	밤이""", """lines = {{text, done}}}
	  "tabletFx" {level, seconds, soft, sounds} 지지직과 소리 키
	밤이"""),
("""	Roblox에 맞춘 것:
""", """	알람(TabletAlarm): 처음 보는 일련번호 n만 새 문자다. 메시지 탭을 볼 때까지 떨고 깜빡이고 소리가 반복된다. 메시지 탭을 보는 중이면 소리만 한 번.
	  숨은 동안 온 문자는 안 읽은 점만 남긴다. 숨었다 나타나면 소리 없이 떨림과 글자만 이어진다(유니티 OnDisable).
	지지직(TabletGlitch): 세기 하나로 줄이 옆으로 밀리고, 잡티가 끼고, 세면 글자가 깨진다.
	Roblox에 맞춘 것:
	  - 셰이더를 쓸 수 없어 잡음은 작은 조각들로 어림하고 주사선은 뺐다. 본문 줄은 한 줄씩 자른 사본(strips)을 밀어 보인다.
"""),
("""local ContextActionService = game:GetService("ContextActionService")
""", """local ContextActionService = game:GetService("ContextActionService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
"""),
("""local DaySummary = require(""", """local DirectionSounds = require(Shared.DirectionSounds)
local DaySummary = require("""),
("""local SW = TabletData.Sway
""", """local SW = TabletData.Sway
local AL = TabletData.Alarm
local G = TabletData.Glitch
"""),
("""local SWITCH_KEY = Enum.KeyCode.Tab -- TabletZoom.SwitchTabKey
""", """local SWITCH_KEY = Enum.KeyCode.Tab -- TabletZoom.SwitchTabKey
local TEXT_ORDER = { "Status", "Clock", "Alarm", "Sender", "Document", "DutyBar", "Tabs", "Hint", "Section", "Body", "Count", "Disclaimer" }
local ALARM_SOUND = "tablet.alarm" -- 유니티는 컴포넌트에 꽂혀 있어 이름이 없다
local SPECKS = 100 -- 잡음 조각 수
local SPECK_FROM = 0.1 -- 이보다 약하면 잡음이 눈에 띄지 않아 그리지 않는다
"""),
("""local shown = false
""", """local shown = false
local clean = {} -- 칸 이름 -> 깨지지 않은 원래 글
local unread, lastSerial = {}, 0 -- 안 읽은 문자의 일련번호 -> true
local alarm = { active = false, pending = 0, clock = 0, buzzAt = 0, sound = nil }
local glitch = { target = G.Intensity, current = 0, velocity = 0, on = false, untilAt = 0, clock = 0, step = -1, nextCorrupt = 0, corrupted = false, seed = math.random() * 100 }
local backdrop, specks, strips
"""),
("""local function tinted(""", """local function setText(name, value)
	clean[name] = value
	texts[name].Text = value
end

local function tinted("""),
("""	local base = Instance.new("Frame")
	base.Name = "Base"
	base.Size = UDim2.fromScale(1, 1)
	base.BackgroundColor3 = TabletData.Screen.Base
	base.BorderSizePixel = 0
	base.ZIndex = 0
	base.Parent = screen

	for _, name in { "Status", "Clock", "Sender", "Document", "DutyBar", "Tabs", "Hint", "Section", "Count", "Disclaimer" } do
		newText(name, screen)
	end
""", """	backdrop = Instance.new("Frame")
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
"""),
("""	track = newBar(""", """	strips = Instance.new("Frame")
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

	track = newBar("""),
("""	texts.Body.Position = UDim2.fromOffset(0, -scrollLine * lineStep)
""", """	texts.Body.Position = UDim2.fromOffset(0, -scrollLine * lineStep)
	glitch.step = -1 -- 밀린 줄도 다시 놓는다
"""),
("""	for _, id in TAB_ORDER do
		local name = T["tab." .. id]
		table.insert(names, if id == tab then""", """	local hasUnread = next(unread) ~= nil
	for _, id in TAB_ORDER do
		local name = T["tab." .. id]
		if id == "messages" and hasUnread then name ..= T.unreadMark end
		local alert = id == "messages" and (alarm.active or hasUnread and tab ~= "messages")
		table.insert(names, if alert then tinted(TabletData.Colors.MessageAlert, `<b>{name}</b>`) elseif id == tab then"""),
("""	tab = value
	scrollLine = 0
	render()
""", """	tab = value
	scrollLine = 0
	if tab == "messages" then unread = {} end
	render()
"""),
("""-- ── 확대(TabletZoom) ─""", """-- ── 소리 ────────────────────────────────────────────────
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
		if units[i] ~= "\\n" and units[i] ~= " " then units[i] = JUNK[math.random(#JUNK)] end
	end
	return table.concat(units)
end

local bodyText = nil -- 깨진 본문. 사본(strips)에만 쓴다(본문 칸은 줄 수를 재는 데 쓰므로 그대로 둔다)

local function restoreText()
	if not glitch.corrupted then return end
	glitch.corrupted, bodyText = false, nil
	for name, value in clean do texts[name].Text = value end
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
	for name, value in clean do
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
		local rows, moved = {}, glitch.corrupted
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
			row.Line.Text = bodyText or clean.Body
		end
	end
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
	if glitch.current == 0 and glitch.target == 0 then return end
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
	glitch.current, glitch.velocity, glitch.step = 0, 0, -1
	paintScreen()
	shiftLines()
end

-- ── 확대(TabletZoom) ─"""),
("""local offsetShift = Vector3.zero
""", """local offsetShift = Vector3.zero
local buzzShift, buzzTurn = Vector3.zero, CFrame.identity -- 알람 떨림. 확대 중에도 떤다

-- 유니티 축의 자리(m)와 회전(도) → Roblox
local function toRoblox(shift, turn)
	return Vector3.new(UnityFrame.ToStuds(shift.X), UnityFrame.ToStuds(shift.Y), 0),
		CFrame.fromEulerAnglesYXZ(math.rad(-turn.X), math.rad(-turn.Y), math.rad(turn.Z))
end
"""),
("""			local shift, turn = sway(camera.CFrame, dt)
			offsetShift = Vector3.new(UnityFrame.ToStuds(shift.X), UnityFrame.ToStuds(shift.Y), 0)
			offset = CFrame.fromEulerAnglesYXZ(math.rad(-turn.X), math.rad(-turn.Y), math.rad(turn.Z))
		end
""", """			offsetShift, offset = toRoblox(sway(camera.CFrame, dt))
		end
		buzzShift, buzzTurn = toRoblox(stepAlarm(dt))
		stepGlitch(dt)
"""),
("""			lastLook, lastEye = nil, nil
			render()
		end
""", """			lastLook, lastEye = nil, nil
			render()
		else
			stopAlarmOutput()
			clearGlitch()
		end
"""),
("CFrame.new(base.Position * VIEW_SCALE) * base.Rotation * offset", "CFrame.new((base.Position + buzzShift) * VIEW_SCALE) * base.Rotation * offset * buzzTurn"),
("""			night = payload
			if reopened then
				setZoom(false)
""", """			if night.day ~= payload.day then glitch.target, glitch.on = G.Intensity, false end
			night = payload
			if reopened then
				setZoom(false)
				if next(unread) == nil then acknowledge() end -- 되돌리면서 지워진 문자의 알람은 남기지 않는다
"""),
("""			messages = payload
			render()
""", """			onMessages(payload)
		elseif kind == "tabletFx" then
			onEffect(payload)
"""),
("\tif not shown then return end -- 다시 나타날 때 그린다\n",
 "\tif not shown then return end -- 다시 나타날 때 그린다\n\tglitch.nextCorrupt = 0 -- 새로 쓴 글도 바로 이어서 깨진다\n"),
])
print("done")
