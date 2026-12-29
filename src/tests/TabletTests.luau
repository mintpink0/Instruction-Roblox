-- 태블릿 문자함(TabletMessages) 테스트(TB2). 유니티 TabletBridge·TabletMessageList의 동작을 NightRun 손 시나리오로 본다.
-- 사용: require(ServerStorage.DevTools.TabletTests).run()  → {pass, fail, lines}
local Shared = game:GetService("ReplicatedStorage").Shared
local Server = game:GetService("ServerScriptService").Core

local Vocabulary = require(Shared.Core.Vocabulary)
local NightClock = require(Shared.Core.NightClock)
local DutyCatalog = require(Shared.Core.DutyCatalog)
local JudgeSignal = require(Shared.Core.JudgeSignal)
local ParadoxCatalog = require(Shared.Core.ParadoxCatalog)
local TabletData = require(Shared.TabletData)
local NightRun = require(Server.NightRun)
local TabletMessages = require(Server.TabletMessages)
local TabletIntroHold = require(Server.TabletIntroHold)
local TabletGlyphs = require(Server.TabletGlyphs)

local D = DutyCatalog.D
local Space = Vocabulary.SpaceId

local pass, fail, lines = 0, 0, {}
local function check(label, ok, detail)
	if ok then pass += 1 else
		fail += 1
		table.insert(lines, "FAIL " .. label .. (if detail then ": " .. detail else ""))
	end
end
local function eq(label, got, exp)
	check(label, got == exp, `got={tostring(got)} exp={tostring(exp)}`)
end

local function open(day, clock, seed)
	local run = NightRun.new(nil, seed or 77)
	run.InspectionDripEnabled = true
	run.DutiesEnabled = true
	local later = {}
	local tablet = TabletMessages.new(run, function(seconds, fn) table.insert(later, {seconds = seconds, fn = fn}) end)
	run:BeginNight(day, function() return clock.v end)
	run:Send(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceExited, Space.SecurityRoom))
	return run, tablet, later
end

local function capture(run)
	run.Axes:Apply(Vocabulary.FearAxis.Auditory, 100, "test", Space.None)
	run:_closeIfCaptured()
	run:RestartAfterCapture()
end

-- 본문을 유니티 서식(<s>)으로 이어 붙인다.
local function text(m)
	local out = {}
	for _, l in m.lines do table.insert(out, if l.done then `<s>{l.text}</s>` else l.text) end
	return table.concat(out, "\n")
end

local function has(tablet, body)
	for _, m in tablet:View() do
		if text(m) == body then return m end
	end
	return nil
end

local function suiteOrders()
	local clock = {v = 20}
	local run, tablet = open(1, clock)
	check("지시/첫 지시", run:DebugIssueOrder())
	local order = run.Orders.Orders[1]
	local first = tablet:View()[1]
	eq("지시/한 통", #tablet:View(), 1)
	eq("지시/줄 수 = 항목 수", #first.lines, #order.ItemIds)
	eq("지시/받은 시각", first.t, 20)
	clock.v = 25
	local a = run.Board.Plan:Find(order.ItemIds[1])
	eq("지시/본문", first.lines[1].text, a.Item.TabletLine)
	run:ReportInspection(a.Id, a.IsAnomaly)
	local after = tablet:View()[1]
	check("보고/그 줄만 취소선", after.lines[1].done and (after.lines[2] == nil or not after.lines[2].done))
	check("보고/새 문자가 아님", after.n == first.n and after.t == 20 and #tablet:View() == 1)

	check("지시/둘째 지시", run:DebugIssueOrder())
	local view = tablet:View()
	check("지시/최신순", #view == 2 and view[1].n > view[2].n and view[2].n == first.n)
	capture(run)
	eq("재시작/되돌린 지시는 지움", #tablet:View(), #run.Orders.Orders)
	run:DebugIssueOrder()
	check("재시작/다시 낸 지시는 새 문자", tablet:View()[1].n > view[1].n)
end

local function suiteDuties()
	local clock = {v = 20}
	local run, tablet = open(1, clock)
	local pickup = DutyCatalog.Find("130009")
	run:DebugIssueDuty("130009")
	local body = DutyCatalog.MessageText(pickup, 1, 20)
	local issued = has(tablet, body)
	check("근무/지시 문자", issued ~= nil)
	run:PickUpDutyItem(D.LibraryBookTarget)
	local done = has(tablet, `<s>{body}</s>\n{D.TrustLine}`)
	check("근무/완료 = 취소선 + 신뢰 줄", done ~= nil and issued ~= nil and done.n == issued.n)
	eq("근무/완료 답장은 따로 없음", #tablet:View(), 1)

	run.Bus.DutySent:Fire({Id = "duty.130006.Missed", DutyId = "130006", Text = "미완료"})
	check("근무/미완료 답장은 새 문자", has(tablet, "미완료") ~= nil and #tablet:View() == 2)
	run.Bus.DutySent:Fire({Id = "duty.130007.Done", DutyId = "130007", Text = "답장"})
	eq("근무/지시 없던 완료는 무시", #tablet:View(), 2)

	-- 체크포인트에 담긴 완료는 재시작 뒤에도 남고 나머지는 지운다.
	clock.v = NightClock.RelaxStart + 1
	check("근무/서명", run:SignCheckpoint())
	run.Bus.DutySent:Fire({Id = D.ShiftReadyId, DutyId = D.ShiftReadyId, Text = D.ShiftReadyText})
	tablet:NoteHour(2)
	capture(run)
	check("재시작/끝낸 지시는 남음", has(tablet, `<s>{body}</s>\n{D.TrustLine}`) ~= nil)
	check("재시작/되돌린 답장·퇴근 안내는 지움", has(tablet, "미완료") == nil and has(tablet, D.ShiftReadyText) == nil)
	check("재시작/정시는 남음", has(tablet, TabletData.HourText[2]) ~= nil)
	tablet:Clear()
	eq("새 밤/비움", #tablet:View(), 0)
end

local function suiteGuide()
	local run, tablet = open(1, {v = 20})
	local function send(outcome, body) run.Bus.DutySent:Fire({Id = "guide.1." .. outcome, DutyId = "guide.1", Text = body}) end
	send("Issued", "유도")
	local old = tablet:View()[1].n
	send("Issued", "유도")
	check("유도/다시 내면 옛 것을 지움", #tablet:View() == 1 and tablet:View()[1].n > old)
	send("Done", "-")
	eq("유도/취소선만", text(tablet:View()[1]), "<s>유도</s>")
end

local function suiteParadox()
	local run, tablet, later, id
	for seed = 1, 20 do
		run, tablet, later = open(3, {v = 20}, seed)
		for _, def in run.Program.Deck do
			local e = ParadoxCatalog.Find(def.Id)
			if e and e.HasMessage and run.Final:Judge(def.Id) and not def.IsThreat then id = def.Id break end
		end
		if id then break end
	end
	check("역설/발송", id ~= nil and run:DebugSendParadox(id))
	run.Bus.MessageSent:Fire({Id = "paradox.ack." .. id, CardId = id, Text = NightRun.ParadoxAck})
	run.Bus.MessageSent:Fire({Id = "unavoidable.x", CardId = id, Text = "회피 불가"})
	eq("역설/세 통", #tablet:View(), 3)
	for _, m in tablet:View() do
		local keys = {}
		for k in m do table.insert(keys, k) end
		table.sort(keys)
		eq("역설/보내는 값은 번호·시각·본문뿐", table.concat(keys, ","), "lines,n,t")
	end
	run:DebugSafeRead()
	check("역설/끝나도 잠깐 남음", #tablet:View() == 3 and #later == 1 and later[1].seconds == TabletData.Glitch.EndRemoveDelay)
	if later[1] then later[1].fn() end
	check("역설/그 문자만 지움", #tablet:View() == 2 and has(tablet, NightRun.ParadoxAck) ~= nil and has(tablet, "회피 불가") ~= nil)
end

local function suiteHour()
	local run, tablet = open(1, {v = 61})
	tablet:NoteHour(1)
	local m = tablet:View()[1]
	check("정시/본문과 시각", text(m) == TabletData.HourText[1] and m.t == 60)
	tablet:NoteHour(1)
	check("정시/같은 정시는 하나", #tablet:View() == 1 and tablet:View()[1].n > m.n)
	tablet:NoteHour(2)
	eq("정시/다른 정시는 따로", #tablet:View(), 2)
	check("정시/밤은 그대로", run:IsNightActive())
end

-- 지지직 신호(TabletBridge의 글리치와 소리).
local function suiteEffects()
	local G = TabletData.Glitch
	local run, tablet, later, id
	for seed = 1, 20 do
		run, tablet, later = open(3, {v = 20}, seed)
		for _, def in run.Program.Deck do
			local e = ParadoxCatalog.Find(def.Id)
			if e and e.HasMessage and run.Final:Judge(def.Id) and not def.IsThreat then id = def.Id break end
		end
		if id then break end
	end
	local got = {}
	tablet.Effect:Connect(function(e) table.insert(got, e) end)
	tablet:NoteHour(1)
	run:DebugIssueOrder()
	eq("지지직/정시·지시에는 없음", #got, 0)
	run:DebugSendParadox(id)
	check("지지직/역설 문자", #got == 1 and got[1].level == G.MessageGlitch and got[1].seconds == G.GlitchHoldSeconds and got[1].sounds == nil)
	run:DebugSafeRead()
	check("지지직/안전한 읽기 = 약하게 진동", #got == 3 and got[2].level == G.ConfirmGlitch and got[2].soft and got[2].sounds[1] == "tablet.buzz")
	check("지지직/역설 끝 = 세게", #got == 3 and got[3].level == G.EndGlitch and got[3].seconds == G.EndGlitchSeconds and got[3].sounds[1] == "tablet.corrupt")
	run.Bus.ParadoxEnded:Fire(id)
	eq("지지직/끝은 한 번만", #got, 3)
	if later[1] then later[1].fn() end
	eq("지지직/문자를 지울 때는 없음", #got, 3)
	for _, e in got do
		for k in e do check("지지직/까닭은 보내지 않음", k == "level" or k == "seconds" or k == "soft" or k == "sounds", k) end
	end

	-- 처음 확대할 때의 깨짐: 변조·검게 지운 줄이 있는 편성마다 한 번
	table.clear(got)
	run.Paradox = {Plan = {Tampered = nil, Blacked = nil}}
	tablet:NoteOpened()
	eq("깨짐/변조가 없으면 없음", #got, 0)
	run.Paradox = {Plan = {Tampered = "110001"}}
	tablet:NoteOpened()
	tablet:NoteOpened()
	check("깨짐/변조가 있으면 한 번", #got == 1 and got[1].seconds == G.CorruptHoldSeconds and got[1].sounds[1] == "tablet.corrupt")
	run.Paradox = {Plan = {Blacked = "110001"}}
	tablet:NoteOpened()
	eq("깨짐/새 편성이면 다시", #got, 2)
end

-- 1일차 안내의 시계 붙듦(TabletIntroCallout의 끝나는 조건).
local function suiteIntro()
	local limit = TabletData.Intro.GiveUpSeconds
	local function start(day)
		local run = NightRun.new(nil, 77)
		local intro = TabletIntroHold.new(run)
		run:BeginNight(day, function() return 0 end)
		intro:Begin()
		return run, intro
	end
	local run, intro = start(2)
	check("안내/2일차에는 없음", not intro.Active and not run.StartHoldPinned and run:StartHeld())

	run, intro = start(1)
	check("안내/1일차는 붙듦", intro.Active and intro.Serial == 1 and run.StartHoldPinned)
	intro:NoteTablet(false)
	check("안내/확대 전의 내림 신호는 무시", intro.Active)
	intro:NoteTablet(true)
	for _ = 1, 20 do intro:Tick(limit, 0.1) end
	check("안내/읽는 동안에는 제한 없음", intro.Active and run:StartHeld())
	intro:NoteTablet(false)
	check("안내/내리면 시계가 흐름", not intro.Active and not run:ClockHeld())
	intro:NoteTablet(true)
	check("안내/그 밤에는 다시 없음", not intro.Active and intro.Serial == 1)

	run, intro = start(1)
	intro:Tick(limit, 0.1)
	check("안내/확대를 기다림", intro.Active)
	intro:Tick(0.1, 0.1)
	check("안내/끝내 확대하지 못하면 풂", not intro.Active and not run:StartHeld())

	run, intro = start(1)
	intro:NoteTablet(true)
	intro:Tick(0.1, limit + 0.1)
	check("안내/클라 소식이 끊기면 풂", not intro.Active and not run:StartHeld())

	run, intro = start(1)
	intro:NoteTablet(true)
	run.Axes:Apply(Vocabulary.FearAxis.Auditory, 100, "test", Space.None)
	run:_closeIfCaptured()
	intro:Tick(0.1, 0.1)
	run:RestartAfterCapture()
	check("안내/붙잡히면 끝, 재시작 뒤 평소 규칙", not intro.Active and not run.StartHoldPinned and run:StartHeld())
end

-- 글자 깨짐의 개수와 간격(TabletGlyphGlitch.CountFor·GapFor의 값).
local function suiteGlyphs()
	check("글자/구간 0에는 없음", TabletGlyphs.Plan(9) == nil)
	for _, row in { { 10, 2, 20, 40 }, { 14, 2, 18, 36 }, { 18, 3, 12, 25 }, { 21, 3, 10.875, 22.75 }, { 22, 4, 10.5, 22 }, { 26, 4, 8, 16 }, { 34, 5, 7, 14 }, { 42, 6, 4, 8 }, { 71, 7, 3.5, 7 }, { 100, 8, 3, 6 } } do
		local count, min, max = TabletGlyphs.Plan(row[1])
		check(`글자/신뢰 {row[1]}`, count == row[2] and math.abs(min - row[3]) < 1e-6 and math.abs(max - row[4]) < 1e-6, `{count} {min} {max}`)
	end
	local glyphs = TabletGlyphs.new(function() return 0 end)
	local function advance(seconds, trust, live)
		local hits = 0
		for _ = 1, seconds * 2 do
			if glyphs:Tick(0.5, trust, live) then hits += 1 end
		end
		return hits
	end
	eq("글자/첫 간격 전에는 없음", advance(20, 10, true), 0)
	eq("글자/간격마다 한 번", advance(20, 10, true), 1)
	eq("글자/밤이 아니면 없음", advance(60, 100, false), 0)
	eq("글자/다시 처음부터 기다림", advance(3, 100, true), 0)
end

local TabletTests = {}

function TabletTests.run()
	pass, fail, lines = 0, 0, {}
	for name, fn in {orders = suiteOrders, duties = suiteDuties, guide = suiteGuide, paradox = suiteParadox, hour = suiteHour, effects = suiteEffects, intro = suiteIntro, glyphs = suiteGlyphs} do
		local ok, err = pcall(fn)
		if not ok then check(name .. "/오류", false, tostring(err)) end
	end
	table.insert(lines, 1, `TabletTests: 통과 {pass} · 실패 {fail}`)
	return {pass = pass, fail = fail, lines = lines}
end

return TabletTests
