-- P3-4 근무 지시·가짜 수칙 테스트. 유니티 DutyDispatcher·FakeRuleCatalog를 같은 연산으로 돌린 골든(CoreGolden.inspection.duty)과 비교한다.
-- 골든이 없는 NightRun 연결(지시 문자·완료 보상·조기 퇴근·하루 요약·재시작)은 손 시나리오.
-- 실행: require(game.ServerStorage.DevTools.DutyTests).run()  → {pass, fail, lines}
-- 어긋나면 첫 어긋난 연산 번호와 Luau 쪽 정규화 문자열을 낸다. 유니티 쪽은 tools/nightduty_rbx_coregolden.cs 10절을 같은 시드로 돌려 본다.
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared = RS.Shared.Core
local Server = SSS.Core
local G = require(script.Parent.CoreGolden).inspection.duty

local Vocabulary = require(Shared.Vocabulary)
local NightClock = require(Shared.NightClock)
local F32 = require(Shared.F32)
local NetCompat = require(Shared.NetCompat)
local JudgeSignal = require(Shared.JudgeSignal)
local DutyCatalog = require(Shared.DutyCatalog)
local FakeRuleCatalog = require(Shared.FakeRuleCatalog)
local Dispatcher = require(Server.DutyDispatcher)
local NightRun = require(Server.NightRun)

local F = F32.r
local Space, K, Src = Vocabulary.SpaceId, Vocabulary.SignalKind, Vocabulary.ActionSource
local D = DutyCatalog.D
local DTS = {F(0.1), F(1 / 60), 0.5, 2}

local function H(s)
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = ((h % 256) * 16777216 + h * 403) % 4294967296
	end
	return string.format("%06x", h % 16777216)
end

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

-- ── 1. 지시기 골든 ──────────────────────────────────────
local function run100(v) return math.floor(v * 100 + 0.5) end

local function runDuty(sc)
	local day, seed = sc.day, sc.seed
	local disp = Dispatcher.new(day, function(space) return (space * 37 + seed * 11) % 7 end,
		if sc.rng == 1 then NetCompat.NetRandom.new(seed * 7919) else nil)
	if sc.recent ~= "" then
		local set = {}
		for _, id in string.split(sc.recent, ",") do set[id] = true end
		disp.RecentlyIssued = function(id) return set[id] == true end
	end

	local real = 0
	local busy, finale, invturn, hold, backlog, since = false, false, false, false, 0, 999
	local snap
	local function minuteOf() return math.floor(NightClock.MinuteAtRealSeconds(real, day)) end

	local out = {}
	for _, op in string.split(sc.ops, ";") do
		local q = string.split(op, " ")
		local c, res, evs = q[1], "", {}
		local function add(e)
			if not e then return end
			local m = minuteOf()
			local text = if e.Outcome == "Issued" then DutyCatalog.MessageText(e.Def, day, m)
				elseif e.Outcome == "Done" then DutyCatalog.DoneText(e.Def, m)
				else DutyCatalog.MissedText(e.Def)
			table.insert(evs, `{e.Def.Id} {e.Outcome} {if e.Tainted then 1 else 0} {text}`)
		end
		local function obs(kind, space, target, flag, value, source)
			add(disp:Observe(JudgeSignal.new(kind, space, target, source or Src.Player, flag, value)))
		end
		if c == "adv" then
			local dt = DTS[tonumber(q[3]) + 1]
			for i = 0, tonumber(q[2]) - 1 do
				local e = disp:Tick({Minute = minuteOf(), Dt = dt, DirectorBusy = busy, InspectionBacklog = backlog, SinceInspection = since, Finale = finale, InspectionTurn = invturn, HoldNew = hold})
				if e then table.insert(evs, "@" .. i); add(e) end
				real = F(real + dt)
			end
		elseif c == "set" then
			busy, backlog, since = q[2] == "1", tonumber(q[3]), tonumber(q[4])
			finale, invturn, hold = q[5] == "1", q[6] == "1", q[7] == "1"
		elseif c == "jump" then
			local t = NightClock.RealSecondsAt(tonumber(q[2]) + 0.5, day) -- +0.5: 덤프와 같게(정각은 float 정밀도에 따라 1분 갈린다)
			if t > real then real = t end
		elseif c == "msg" then disp:NoteMessage()
		elseif c == "viol" then disp:NoteViolation()
		elseif c == "force" then add(disp:Force(q[2]))
		elseif c == "snap" then snap = disp:CaptureState()
		elseif c == "restore" then disp:RestoreState(snap)
		elseif c == "sign" then add(disp:NoteSigned())
		elseif c == "pick" then add(disp:NotePicked(q[2]))
		elseif c == "take" then res = if disp:NoteCardTaken(q[2]) then "1" else "0"
		elseif c == "deliver" then add(disp:NoteCardDelivered())
		elseif c == "door" then obs(K.DoorCommandAccepted, Space.None, q[2], q[3] == "1", 0, if q[4] == "1" then Src.Player else Src.Direction)
		elseif c == "zin" then obs(K.ZoneEntered, Space.None, q[2], false, 0)
		elseif c == "zout" then obs(K.ZoneExited, Space.None, q[2], false, 0)
		elseif c == "enter" then obs(K.SpaceEntered, Space[q[2]], "", false, 0)
		elseif c == "exit" then obs(K.SpaceExited, Space[q[2]], "", false, 0)
		elseif c == "gaze" then for _ = 1, tonumber(q[2]) do obs(K.GazeSample, Space.None, "", false, F(0.1)) end
		elseif c == "flash" then obs(K.FlashlightChanged, Space.None, "", q[2] == "1", 0)
		elseif c == "phone" then obs(K.PhoneAnswered, Space.SecurityRoom, "", false, 0)
		else error("모르는 연산 " .. op) end

		local mm = minuteOf()
		local left = disp:SecondsLeft()
		local mask = {}
		for _, def in DutyCatalog.All do table.insert(mask, if disp:Finished(def.Id) then "1" else "0") end
		local canon = op .. "#" .. res .. table.concat(evs, "|") .. "#"
			.. table.concat({
				run100(disp.Now), if disp.Active then disp.Active.Id else "-", if left == math.huge then "inf" else run100(left),
				if disp.LogOpen then 1 else 0, disp.IssuedToday, disp:CarriedCard() or "-", table.concat(mask),
				disp:Allowed(mm), if disp:CanIssueSoon(mm) then 1 else 0, if disp:Pending(mm) then 1 else 0,
				(if disp:Wants(D.LibraryBookTarget) then "1" else "0") .. (if disp:WantsCard(D.ScienceCardTarget) then "1" else "0") .. (if disp:WantsCard(D.ClassroomCardTarget) then "1" else "0"),
				table.concat(disp.IssuedIds, "+"),
			}, ",")
		table.insert(out, (string.gsub(canon, "\n", "~")))
	end
	return out
end

local function suiteDispatcher()
	for i, sc in G.scen do
		local out = runDuty(sc)
		if i == 1 then
			for n, expected in G.head do
				if out[n] ~= expected then
					check("duty/첫 시나리오 원문 " .. n, false, `got={out[n]} exp={expected}`)
					break
				end
			end
		end
		local got = table.create(#out)
		for n, s in out do got[n] = H(s) end
		if table.concat(got) == sc.h then
			check("duty/시나리오 " .. sc.seed, true)
		else
			local at = 0
			for n = 1, #out do
				if got[n] ~= string.sub(sc.h, (n - 1) * 6 + 1, n * 6) then at = n break end
			end
			check("duty/시나리오 " .. sc.seed, false, `첫 어긋남 {at}: {out[at]}`)
		end
	end
end

-- ── 2. 가짜 수칙 골든 ───────────────────────────────────
local function suiteFake()
	local parts = {}
	for _, offset in {0, 1, 2, 4, 7} do
		for day = 1, 5 do
			table.insert(parts, `{offset}.{day}:{FakeRuleCatalog.CountFor(day)};`)
			for k = 0, 2 do
				table.insert(parts, `{FakeRuleCatalog.IdForDay(day, k, offset) or "-"}={FakeRuleCatalog.ForDay(day, k, offset) or "-"};`)
			end
		end
	end
	for _, slot in {0, 1, 5, 13, 996, 1003} do
		for day = 1, 5 do
			for cards = 0, 10 do
				for k = 0, 2 do table.insert(parts, FakeRuleCatalog.SlotFor(day, cards, k, slot) .. ",") end
			end
		end
	end
	local s = table.concat(parts)
	eq("fake/길이", #s, G.fake.len)
	eq("fake/해시", H(s), G.fake.h)
end

-- ── 3. NightRun 연결(손 시나리오) ─────────────────────────
local A, Kind = Vocabulary.FearAxis, Vocabulary.SignalKind

local function newRun(day, clock)
	local run = NightRun.new(nil, 77)
	run.InspectionDripEnabled = true
	run.DutiesEnabled = true
	local msgs, orders = {}, {}
	run.Bus.DutySent:Connect(function(m) table.insert(msgs, m) end)
	run.Bus.InspectionOrdered:Connect(function(o) table.insert(orders, o) end)
	run:BeginNight(day, function() return clock.v end)
	run:Send(JudgeSignal.OfSpace(Kind.SpaceExited, Space.SecurityRoom)) -- 시작 붙듦 해제
	return run, msgs, orders
end

local function tick(run, seconds)
	for _ = 1, math.floor(seconds * 2 + 0.5) do run:Tick(0.5) end
end

local function countId(msgs, id)
	local n = 0
	for _, m in msgs do if m.Id == id then n += 1 end end
	return n
end

local function suiteDeck()
	local run = newRun(1, {v = 0})
	local list = run:DisplayDeck()
	local real, fake = {}, 0
	for _, c in list do
		check("deck/본문 있음 " .. c.Id, type(c.Text) == "string" and c.Text ~= "")
		if c.Fake then fake += 1 else table.insert(real, c.Id) end
	end
	eq("deck/1일차 가짜 2줄", fake, 2)
	local ids = {}
	for _, def in run.Program.Deck do table.insert(ids, def.Id) end
	eq("deck/진짜 수칙은 덱 순서 그대로", table.concat(real, " "), table.concat(ids, " "))

	local run2 = newRun(2, {v = 0})
	local any = false
	for _, c in run2:DisplayDeck() do any = any or c.Fake end
	check("deck/2일차는 가짜 없음", not any)
end

local function suiteReward()
	local clock = {v = 20}
	local run, msgs = newRun(1, clock)
	local pickup = DutyCatalog.Find("130009")
	run.Axes:Apply(pickup.Axis, 20, "test", Space.None)
	check("reward/지시 전에는 책을 바라지 않음", not run:DutyWants(D.LibraryBookTarget) and not run:PickUpDutyItem(D.LibraryBookTarget))
	check("reward/지시 내기", run:DebugIssueDuty("130009"))
	eq("reward/지시 문자", msgs[1].Text, DutyCatalog.MessageText(pickup, 1, 20))
	check("reward/책 줍기", run:DutyWants(D.LibraryBookTarget) and run:PickUpDutyItem(D.LibraryBookTarget))
	eq("reward/축 감소", run.Axes:GetValue(pickup.Axis), 20 - D.Relief)
	eq("reward/신뢰", run.Axes:GetValue(A.Trust), D.TrustPlain)
	eq("reward/완료 답장에 평가 줄", msgs[2].Text, DutyCatalog.DoneText(pickup, 20) .. "\n" .. D.TrustLine)

	local card = DutyCatalog.Find("130006")
	run.Axes:Apply(card.Axis, 20, "test", Space.None)
	local before = run.Axes:GetValue(card.Axis)
	run:DebugIssueDuty("130006")
	check("reward/카드는 집기 전에 넣을 수 없음", run:DutyWantsCard(D.ScienceCardTarget) and not run:DeliverDutyCard())
	check("reward/카드 집기", run:TakeDutyCard(D.ScienceCardTarget))
	eq("reward/든 카드", run:DutyCardCarried(), D.ScienceCardTarget)
	run:_onFinalSettled({RuleId = "test", Outcome = require(Server.FinalRuleBook).Outcome.Violated})
	check("reward/카드 넣기", run:DeliverDutyCard())
	eq("reward/위반이 끼면 축 감소 없음", run.Axes:GetValue(card.Axis), before)
	eq("reward/위반이 끼면 신뢰 없음", run.Axes:GetValue(A.Trust), D.TrustPlain)

	run:DebugIssueDuty("130007")
	run:TakeDutyCard(D.ClassroomCardTarget)
	run:DeliverDutyCard()
	check("reward/둘째 평가 줄은 1일차에 없음", not string.find(msgs[#msgs].Text, D.TrustLine, 1, true))
end

-- 강제 지시로 안 나가는 항목(지시기가 골라 주지 않는 때)은 시간을 흘려 받는다.
local function reportAll(run)
	for _ = 1, 1200 do
		run:DebugIssueOrder()
		for _, a in run.Board.Plan.Assignments do
			if run.Board:IsIssued(a.Id) then run:ReportInspection(a.Id, a.IsAnomaly) end
		end
		if run.Board:RemainingCountExcept(Space.None) == 0 then break end
		run:Tick(0.5)
	end
end

local function suiteShiftEnd()
	local clock = {v = 150}
	local run, msgs = newRun(1, clock)
	local summary
	run.Bus.DayEnded:Connect(function(s) summary = s end)
	check("end/점검이 남으면 퇴근 불가", not run:CanEndShiftEarly() and run:InstructionsPending())
	reportAll(run)
	eq("end/점검 전부 보고", run.Board:RemainingCountExcept(Space.None), 0)
	check("end/근무 지시가 남으면 퇴근 불가", run:DutiesPending() and not run:CanEndShiftEarly())
	clock.v = NightClock.JudgingEnd + 1
	if run.Duties.Active then tick(run, 0.5) end
	check("end/판정 끝에는 퇴근 가능", run:CanEndShiftEarly() and not run:InstructionsPending())
	tick(run, 2)
	eq("end/퇴근 안내 한 번", countId(msgs, D.ShiftReadyId), 1)
	run:_onFinalSettled({RuleId = "test", Outcome = require(Server.FinalRuleBook).Outcome.Violated})
	check("end/퇴근", run:RequestEndNight() and summary ~= nil)
	eq("end/근무일지 줄 수 = 덱", #summary.DutyLog, #run.Program.Deck)
	eq("end/점검 보고 수", summary.Reported, summary.Total)
	eq("end/위반 시각", table.concat(summary.ViolationMinutes, ","), tostring(clock.v))
	check("end/판정 없던 줄은 해당 없음", summary.DutyLog[1].Verdict == "NotTriggered" and summary.DutyLog[1].Text ~= "")
end

local function suiteRestart()
	local clock = {v = 20}
	local run = newRun(1, clock)
	local function capture()
		run.Axes:Apply(A.Auditory, 100, "test", Space.None)
		run:_closeIfCaptured()
		return run:RestartAfterCapture()
	end
	run:DebugIssueDuty("130009")
	run:PickUpDutyItem(D.LibraryBookTarget)
	check("restart/끝난 지시", run:DutyRecordStands("130009"))
	capture()
	check("restart/밤 시작으로 되돌리면 지시 기록 없음", not run:DutyRecordStands("130009") and run.Duties.IssuedToday == 0)
	eq("restart/지시 신뢰 집계 되돌림", run._dutyTrustTonight, 0)

	run:DebugIssueDuty("130009")
	run:PickUpDutyItem(D.LibraryBookTarget)
	clock.v = NightClock.RelaxStart + 1
	check("restart/서명", run:SignCheckpoint())
	check("restart/서명은 밤당 한 번", not run:CanSignCheckpointNow() and not run:SignCheckpoint())
	capture()
	check("restart/체크포인트 전에 끝난 지시는 남음", run:DutyRecordStands("130009"))
	eq("restart/신뢰 집계도 남음", run._dutyTrustTonight, D.TrustPlain)
end

local function suiteLog()
	local clock = {v = NightClock.RelaxStart + 1}
	local run, msgs = newRun(1, clock)
	tick(run, 1)
	eq("log/이완 구간에 근무일지 지시", countId(msgs, "duty.130004.Issued"), 1)
	run:SignCheckpoint()
	eq("log/서명하면 완료 답장", countId(msgs, "duty.130004.Done"), 1)
end

-- 밤 하나를 실제 배속으로 흘린다: 지시받은 점검은 바로 보고하고, 물건 지시는 바로 끝낸다.
local function suiteNight()
	for day = 1, 3 do
		local real, clock = 0, {v = 0}
		local run, msgs, orders = newRun(day, clock)
		local dutiesIssued, reported = 0, {}
		while real < NightClock.RealSecondsPerNightFor(day) and run:IsNightActive() do
			real += 0.5
			clock.v = math.floor(NightClock.MinuteAtRealSeconds(real, day))
			run:Tick(0.5)
			for _, order in orders do
				for _, id in order.ItemIds do
					local a = run.Board.Plan:Find(id)
					if not reported[id] and a and real % 20 == 0 then
						reported[id] = run:ReportInspection(id, a.IsAnomaly).Accepted
					end
				end
			end
			if real % 30 == 0 and run.Duties.Active then
				local d = run.Duties.Active
				if d.Kind == "Pickup" then run:PickUpDutyItem(d.Target)
				elseif d.Kind == "CardDelivery" then run:TakeDutyCard(d.Target); run:DeliverDutyCard()
				else run.Duties:_finish("Done") end
			end
		end
		-- 유도 문자(guide.N)도 같은 문자 채널로 나가지만 근무 지시가 아니다.
		for _, m in msgs do if string.find(m.Id, "%.Issued$") and m.DutyId ~= "130004" and string.sub(m.DutyId, 1, 6) ~= "guide." then dutiesIssued += 1 end end
		check(`night/{day}일차 점검 지시가 나감`, #orders >= 2, tostring(#orders))
		check(`night/{day}일차 근무 지시가 상한까지`, dutiesIssued >= 1 and dutiesIssued <= DutyCatalog.DailyCap(day), tostring(dutiesIssued))
		eq(`night/{day}일차 점검 전부 지시`, run.Board:IssuedCount(), run.Board:Total())
		table.insert(lines, `  {day}일차: 점검 지시 {#orders}통 · 근무 지시 {dutiesIssued}건 · 조기 퇴근 {tostring(run:CanEndShiftEarly())}`)
	end
end

-- ── 불변 검사: 새 Core 모듈이 월드를 참조하지 않는다 ───────
local function suitePurity()
	for _, mod in {Server.DutyDispatcher, Server.NightRunDuties, Shared.DutyCatalog, Shared.FakeRuleCatalog} do
		local src = mod.Source
		for svc in string.gmatch(src, 'GetService%(%s*["\'](%w+)["\']%s*%)') do
			check("purity/" .. mod.Name, svc == "ReplicatedStorage", "허용 안 되는 서비스 " .. svc)
		end
		check("purity/" .. mod.Name .. "/workspace", not string.find(src, "workspace", 1, true) and not string.find(src, "Workspace", 1, true))
	end
end

local DutyTests = {}

function DutyTests.run()
	pass, fail, lines = 0, 0, {}
	local suites = {
		{"dispatcher", suiteDispatcher}, {"fake", suiteFake}, {"deck", suiteDeck}, {"reward", suiteReward},
		{"shiftend", suiteShiftEnd}, {"restart", suiteRestart}, {"log", suiteLog}, {"night", suiteNight}, {"purity", suitePurity},
	}
	for _, s in suites do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `DutyTests: 통과 {pass} · 실패 {fail}`)
	return {pass = pass, fail = fail, lines = lines}
end

return DutyTests
