# TB6: 여러 파일의 바뀐 줄만 고친다(줄 끝 방식은 그대로 둔다). uv run python night/tb6_edit.py
import io, re, sys

ROOT = "G:/Instruction-Roblox/Instruction-Roblox/src/"


def edit(path, pairs):
    if path in sys.argv:
        return
    raw = io.open(ROOT + path, encoding="utf-8", newline="").read()
    crlf = raw.count("\r\n") * 2 > raw.count("\n")
    for old, new in pairs:
        pat = "\r?\n".join(re.escape(x) for x in old.split("\n"))
        n = new.replace("\n", "\r\n") if crlf else new
        if len(re.findall(pat, raw)) != 1:
            sys.exit("%s: %d matches: %s" % (path, len(re.findall(pat, raw)), ascii(old[:60])))
        raw = re.sub(pat, lambda m: n, raw)
    io.open(ROOT + path, "w", encoding="utf-8", newline="").write(raw)
    print("ok", path)


edit("server/Services/NightService.luau", [
    ("	  지시 문장 목록은 Remotes.InspectionOrders로 보낸다(임시 HUD — 태블릿 P4에서 교체).\n", ""),
    ("지시 문자·수칙 목록·하루 요약은 Remotes.NightHud(\"log\"·\"rules\"·\"summary\")로 보낸다.",
     "수칙 목록·하루 요약은 Remotes.NightHud(\"rules\"·\"summary\")로 보낸다."),
    (" \"log\"는 같은 목록의 임시 표시(TB6에서 제거).", ""),
    ("	- \"night\" {day, minute, live, busy}: 태블릿을 보일지와 시계, 주요 연출 중인지(확대를 푼다). 바뀔 때만 보낸다.\n",
     "	- \"night\" {day, minute, live, busy, intro}: 태블릿을 보일지와 시계, 주요 연출 중인지(확대를 푼다). 바뀔 때만 보낸다.\n"
     "	  intro = 1일차 태블릿 안내의 번호(TabletIntroHold가 시계를 붙드는 동안만).\n"
     "	- \"glyphs\" 글자 수: 태블릿 글자가 잠깐 깨진다(TabletGlyphs). 신뢰 값은 보내지 않는다.\n"),
    ("local DutyCatalog = require(Core.DutyCatalog)\n",
     "local DutyCatalog = require(Core.DutyCatalog)\n"),
    ("local TabletMessages = require(ServerScriptService.Core.TabletMessages)\n",
     "local TabletMessages = require(ServerScriptService.Core.TabletMessages)\n"
     "local TabletIntroHold = require(ServerScriptService.Core.TabletIntroHold)\n"
     "local TabletGlyphs = require(ServerScriptService.Core.TabletGlyphs)\n"),
    ("tablet = 태블릿 문자함, tracker = 정시 추적기 }", "tablet = 태블릿 문자함, tracker = 정시 추적기, intro = 1일차 안내, glyphs = 글자 깨짐 }"),
    ("local ordersRemote = ReplicatedStorage.Shared.Remotes:WaitForChild(\"InspectionOrders\")\n", ""),
    ("""-- 지금까지 낸 지시를 항목마다 한 줄로(문장은 카탈로그 TabletLine 그대로, 보고했으면 done).
local function pushOrders(player, run)
	local lines = {}
	for _, order in run.Orders and run.Orders.Orders or {} do
		for _, id in order.ItemIds do
			local a = run.Board.Plan:Find(id)
			if a then
				table.insert(lines, { text = a.Item.TabletLine, done = run.Board:StateOf(id) ~= Vocabulary.InspectionState.Pending })
			end
		end
	end
	ordersRemote:FireClient(player, lines)
end

local function pushTablet(player, tablet)
	hudRemote:FireClient(player, "tablet", tablet:View())
	hudRemote:FireClient(player, "log", tablet:LogLines())
end
""", """local function pushTablet(player, tablet)
	hudRemote:FireClient(player, "tablet", tablet:View())
end
"""),
    ("""	if e.sentLive == live and e.sentBusy == busy and e.sentMinute == minute and e.sentDay == e.day then return end
	e.sentLive, e.sentBusy, e.sentMinute, e.sentDay = live, busy, minute, e.day
	hudRemote:FireClient(player, "night", { day = e.day, minute = minute, live = live, busy = busy })
""", """	local intro = if live and e.intro.Active then e.intro.Serial else nil
	if e.sentLive == live and e.sentBusy == busy and e.sentMinute == minute and e.sentDay == e.day and e.sentIntro == intro then return end
	e.sentLive, e.sentBusy, e.sentMinute, e.sentDay, e.sentIntro = live, busy, minute, e.day, intro
	hudRemote:FireClient(player, "night", { day = e.day, minute = minute, live = live, busy = busy, intro = intro })
"""),
    ("""		local function push() pushOrders(player, run) end
		run.Bus.InspectionOrdered:Connect(push)
		run.Bus.InspectionReported:Connect(push)
		run.Bus.NightRestarted:Connect(push)
""", ""),
    ("""		e.tablet = tablet
""", """		e.tablet = tablet
		e.intro = TabletIntroHold.new(run)
		e.glyphs = TabletGlyphs.new(math.random)
"""),
    ("""	e.run:BeginNight(e.day, function() return minuteOf(e) end)
""", """	e.run:BeginNight(e.day, function() return minuteOf(e) end)
	e.intro:Begin()
"""),
    ("""	pushOrders(player, e.run) -- 지난 밤의 목록을 비운다
""", ""),
    ("""	BatteryService.CancelSwap(player)
	local result""", """	BatteryService.CancelSwap(player)
	e.intro:Stop() -- 안내는 그 밤에 한 번만
	local result"""),
    ("""		if signal.Kind == K.TabChanged and signal.Flag then e.tablet:NoteOpened() end
""", """		if signal.Kind == K.TabChanged then
			if signal.Flag then e.tablet:NoteOpened() end
			e.intro:NoteTablet(signal.Flag)
		end
"""),
    ("""			local run = e.run
			if run:IsNightActive() and not run:IsCaptured() then
""", """			local run = e.run
			e.intro:Tick(dt, SensorService.PacketAge(player))
			if run:IsNightActive() and not run:IsCaptured() then
"""),
    ("""			pushNight(player, e)
		end
""", """			pushNight(player, e)
			local glyphs = e.glyphs:Tick(dt, run.Axes:GetValue(Vocabulary.FearAxis.Trust), run:IsNightActive() and not run:IsCaptured())
			if glyphs then hudRemote:FireClient(player, "glyphs", glyphs) end
		end
"""),
])

edit("client/Controllers/InspectionController.luau", [
    ("""	점검 지시 목록(임시, 태블릿 P4에서 교체): Remotes.InspectionOrders가 보낸 문장을 그대로 오른쪽 위에 쌓고, 보고한 줄에는 취소선만 긋는다.
	같은 자리의 근무 지시 문자·수칙 목록과 가운데 하루 요약은 Remotes.NightHud가 보낸다(역시 임시).
""", """	임시 HUD: 가운데 하루 요약과 오른쪽 위 「[임시] 전화벨」(Remotes.NightHud). 점검 지시·문자·수칙은 태블릿(TabletController)이 보인다.
"""),
    ("local DaySummary = require(ReplicatedStorage.Shared.Core.DaySummary)\n", ""),
    ("-- 임시 HUD: 오른쪽 위에 점검 지시 · 근무 지시 문자(최근 4통) · 수칙, 가운데에 하루 요약.", "-- 임시 HUD: 오른쪽 위에 전화벨, 가운데에 하루 요약."),
    ("		orders = textBlock(column, 18, 1),\n		log = textBlock(column, 15, 2),\n		rules = textBlock(column, 14, 3),\n", ""),
    ("""	remotes:WaitForChild("InspectionOrders").OnClientEvent:Connect(function(lines)
		local rows = {}
		for _, line in lines do
			table.insert(rows, if line.done then "<s>" .. line.text .. "</s>" else line.text)
		end
		setBlock(hud.orders, rows)
	end)
""", ""),
    ("""		local rows = {}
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
""", """		if kind == "summary" then
"""),
    ("좁은 화면에서 요약이 오른쪽 목록을 덮는다. 밤이 끝났으니 목록은 감춘다", "밤이 끝났으니 오른쪽 위는 감춘다"),
])

edit("client/Controllers/BatteryController.luau", [
    ("function BatteryController.ShowNotice(text, seconds)\n	if not ui.notice then\n		return -- HUD가 아직 없으면 알림을 띄울 곳이 없다\n	end\n",
     "function BatteryController.ShowNotice(text, seconds)\n	if not ui.notice or ClientState.Get(\"TabletIntro\") then\n		return -- HUD가 아직 없거나 1일차 태블릿 안내 중에는 띄우지 않는다\n	end\n"),
])

edit("client/Controllers/DeskStarterController.luau", [
    ("local BatterySpots = require(Shared.BatterySpots)\n", "local BatterySpots = require(Shared.BatterySpots)\nlocal ClientState = require(Shared.ClientState)\n"),
    ("-- 겨눈 책상 물품(없으면 nil).\nfunction DeskStarterController.AimedItem(camera)\n",
     "-- 겨눈 책상 물품(없으면 nil). 1일차 태블릿 안내 중에는 외곽선도 줍기도 없다.\nfunction DeskStarterController.AimedItem(camera)\n	if ClientState.Get(\"TabletIntro\") then return nil end\n"),
    ("		local eye = workspace.CurrentCamera.CFrame.Position\n", "		local eye = workspace.CurrentCamera.CFrame.Position\n		local intro = ClientState.Get(\"TabletIntro\")\n"),
    ("			c.outline.Enabled = (c.model", "			c.outline.Enabled = not intro and (c.model"),
])

edit("shared/Shared/ClientState.luau", [
    ("	Cutscene         주요", "	TabletIntro      1일차 태블릿 안내를 아직 거두지 않음 — 책상 손전등·배터리의 외곽선·줍기·알림을 가림. TabletIntro가 쓴다\n	Cutscene         주요"),
    ("	TabletZoomAmount = 0,\n", "	TabletZoomAmount = 0,\n	TabletIntro = false,\n"),
])

edit("tests/RbxCheck.luau", [
    ("	need(shared and shared:FindFirstChild(\"Remotes\"), \"Shared.Remotes\", \"InspectionOrders\") -- 없으면 NightService가 WaitForChild에서 멈춘다\n", ""),
])
edit("tests/PlaceSteps.luau", [
    (" { \"InspectionOrders\", \"RemoteEvent\" },", ""),
])

edit("client/Controllers/TabletController.luau", [
    ("""	  "tabletFx" {level, seconds, soft, sounds} 지지직과 소리 키
""", """	  "tabletFx" {level, seconds, soft, sounds} 지지직과 소리 키 · "glyphs" 글자 수(TabletGlyphGlitch: 1초 동안 다른 글자로 바뀌었다 돌아온다)
"""),
    ("local TabletData = require(Shared.TabletData)\n", "local TabletData = require(Shared.TabletData)\nlocal TabletIntro = require(script.Parent.TabletIntro)\n"),
    ("local unread, lastSerial = {}, 0", "local glyphs, glyphsUntil = {}, 0 -- 칸 이름 -> 글자 몇 개가 바뀐 글, 되돌릴 시각\nlocal unread, lastSerial = {}, 0"),
    ("""local function setText(name, value)
	clean[name] = value
""", """local function setText(name, value)
	clean[name], glyphs[name] = value, nil -- 글이 새로 쓰이면 바뀐 글자는 잊는다
"""),
    ("local bodyText = nil -- 깨진 본문.", "local function shownText(name)\n	return glyphs[name] or clean[name]\nend\n\nlocal bodyText = nil -- 깨진 본문."),
    ("	for name, value in clean do texts[name].Text = value end\n	glitch.step = -1\n", "	for name in clean do\n		if name ~= \"Body\" then texts[name].Text = shownText(name) end\n	end\n	glitch.step = -1\n"),
    ("""	for name, value in clean do
		if name == "Body" then""", """	for name in clean do
		local value = shownText(name)
		if name == "Body" then"""),
    ("local rows, moved = {}, glitch.corrupted\n", "local rows, moved = {}, glitch.corrupted or glyphs.Body ~= nil\n"),
    ("row.Line.Text = bodyText or clean.Body\n", "row.Line.Text = bodyText or shownText(\"Body\")\n"),
    ("""-- 화면 바탕(Custom/TabletScreen)""", """-- ── 글자 깨짐(TabletGlyphGlitch) ────────────────────────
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

-- 화면 바탕(Custom/TabletScreen)"""),
    ("	if glitch.current == 0 and glitch.target == 0 then return end\n",
     "	if glitch.current == 0 and glitch.target == 0 then\n		if glyphs.Body and glitch.step == -1 then shiftLines() end -- 그 사이 굴린 본문을 따라간다\n		return\n	end\n"),
    ("local function clearGlitch()\n	restoreText()\n", "local function clearGlitch()\n	restoreText()\n	restoreGlyphs()\n"),
    ("	if not shown then return end\n\n	if dt > 0", "	TabletIntro.Step(dt, night, shown, zoomWanted, zoomBlend, plate, TabletController.PressZoom)\n	if not shown then return end\n	if os.clock() >= glyphsUntil then restoreGlyphs() end\n\n	if dt > 0"),
    ("""			onEffect(payload)
		end
""", """			onEffect(payload)
		elseif kind == "glyphs" then
			breakGlyphs(payload)
		end
"""),
])
