-- P3-1 점검 계층 테스트. 유니티 InspectionBoard·AnomalyAssigner·InspectionCatalog를 같은 연산으로 돌린 골든(CoreGolden.inspection)과 비교하고,
-- 골든이 없는 NightRun 뼈대·보고 센서(InspectionFocus)·시작 붙듦은 손으로 계산한 시나리오로 확인한다.
-- 순차 지시기(InspectionDispatcher)는 CoreGolden.inspection.orders와 비교한다. 골든이 지나지 않는 대기 사유(문자 직후·지시 간격)는 손 시나리오.
-- 실행: require(game.ServerStorage.DevTools.InspectionTests).run()  → {pass, fail, lines}
-- 어긋나면 첫 어긋난 연산 번호와 Luau 쪽 정규화 문자열을 낸다. 유니티 쪽은 tools/nightduty_rbx_coregolden.cs의 RunBoard 등으로 같은 연산을 다시 돌려 본다.
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared = RS.Shared.Core
local Server = SSS.Core
local G = require(script.Parent.CoreGolden).inspection

local Vocabulary = require(Shared.Vocabulary)
local DayFloor = require(Shared.DayFloor)
local Deltas = require(Shared.Deltas)
local NightClock = require(Shared.NightClock)
local F32 = require(Shared.F32)
local Catalog = require(Shared.InspectionCatalog)
local Ledger = require(Shared.InspectionLedger)
local NetCompat = require(Shared.NetCompat)
local EventBus = require(Server.EventBus)
local FearAxisSystem = require(Server.FearAxisSystem)
local BandResolver = require(Server.BandResolver)
local InspectionPlan = require(Server.InspectionPlan)
local InspectionBoard = require(Server.InspectionBoard)
local InspectionFocus = require(Server.InspectionFocus)
local NightRun = require(Server.NightRun)
local Dispatcher = require(Server.InspectionDispatcher)
local JudgeSignal = require(Shared.JudgeSignal)

local F = F32.r
local A, Space = Vocabulary.FearAxis, Vocabulary.SpaceId
local SpaceName = Vocabulary.SpaceIdName
local O, M, St, Rej = Vocabulary.ReportOutcome, Vocabulary.LedgerMark, Vocabulary.InspectionState, Vocabulary.ReportRejection
local AX = {"Auditory", "Illuminance", "Layout", "Trust"}
local SPC = {"None", "Corridor", "Toilet", "Classroom_1_1", "Classroom_1_3", "ScienceRoom", "Library", "SecurityRoom", "Classroom"}

-- ── 도구: 해시 · 난수 ───────────────────────────────────
local function H(s)
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = ((h % 256) * 16777216 + h * 403) % 4294967296
	end
	return string.format("%06x", h % 16777216)
end

local st = 1
local function R(n)
	st = bit32.bxor(st, bit32.lshift(st, 13))
	st = bit32.bxor(st, bit32.rshift(st, 17))
	st = bit32.bxor(st, bit32.lshift(st, 5))
	return st % n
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
local function eqTrace(label, canon, expHex)
	local got = table.create(#canon)
	for i, s in canon do got[i] = H(s) end
	if table.concat(got) == expHex then return check(label, true) end
	local bad = #got + 1
	for i = 1, #got do
		if got[i] ~= expHex:sub(i * 6 - 5, i * 6) then bad = i break end
	end
	check(label, false, `연산 {bad}/{#got}에서 첫 어긋남(기대 {#expHex // 6}개): {canon[bad] or "(없음)"}`)
end

-- ── 1. 카탈로그 ─────────────────────────────────────────
local function suiteCatalog()
	local cat = {}
	for _, name in SPC do
		local ids = {}
		for _, item in Catalog.InSpace(Space[name]) do table.insert(ids, item.Id) end
		table.insert(cat, name .. ":" .. table.concat(ids, ",") .. "\n")
	end
	for _, item in Catalog.All do
		table.insert(cat, item.Id .. "|" .. Catalog.ReportWord(item.Id, false) .. "|" .. Catalog.ReportWord(item.Id, true) .. "\n")
	end
	local text = table.concat(cat)
	eq("catalog/해시", H(text), G.catalog.h)
	eq("catalog/길이", utf8.len(text), G.catalog.len)

	eq("catalog/항목 수", #Catalog.All, 27)
	check("catalog/폐기 항목 Find는 남는다", Catalog.Find("135019") ~= nil and Catalog.IsRetired("135019"))
	local toilet = {}
	for _, item in Catalog.InSpace(Space.Toilet) do table.insert(toilet, item.Id) end
	eq("catalog/폐기 항목은 InSpace에서 빠진다", table.concat(toilet, ","), "135018,135020,135021")
	eq("catalog/Classroom_1_1은 교실로 센다", #Catalog.InSpace(Space.Classroom_1_1), #Catalog.InSpace(Space.Classroom))
	eq("catalog/FindByTarget(표식)", Catalog.FindByTarget("inspect.H-1").Id, "135001")
	eq("catalog/FindByTarget(ID)", Catalog.FindByTarget("135027").Name, "경비실 화분")
	eq("catalog/ItemOfTarget(모르는 표식)", Catalog.ItemOfTarget("inspect.zzz"), "zzz")
	eq("catalog/TargetOf(없는 ID)", Catalog.TargetOf("999"), "inspect.999")
	eq("catalog/사다리는 있음/없음", Catalog.ReportWord("135009", true) .. Catalog.ReportWord("135009", false), "없음있음")
	check("catalog/Find(nil)은 nil", Catalog.Find(nil) == nil)
end

-- ── 2. 보고 점검판 ──────────────────────────────────────
local function mkPlan(day, spec)
	local list = {}
	for _, e in string.split(spec, ",") do
		local q = string.split(e, ":")
		table.insert(list, InspectionPlan.Assignment.new(Catalog.Find(q[1]), q[2] == "a", tonumber(q[3]), q[4] == "1"))
	end
	return InspectionPlan.Plan.new(day, list, Space.None, "")
end

local function runBoard(ops)
	local fear = FearAxisSystem.new(EventBus.new())
	local board = InspectionBoard.new()
	local snap, snapAx = nil, {0, 0, 0, 0}
	local out = {}
	for _, op in ops do
		local p = string.split(op, " ")
		local c, res = p[1], ""
		if c == "plan" then board:Begin(mkPlan(tonumber(p[2]), p[3]), p[4] == "1")
		elseif c == "apply" then fear:Apply(Vocabulary.FearAxis[p[2]], tonumber(p[3]), "x", Space.None)
		elseif c == "soft" then fear.SoftCap = if p[2] == "null" then nil else tonumber(p[2])
		elseif c == "restoreAx" then fear:Restore(tonumber(p[2]), tonumber(p[3]), tonumber(p[4]), tonumber(p[5]))
		elseif c == "issue" then res = if board:MarkIssued(p[2]) then "1" else "0"
		elseif c == "hold" then res = if board:Hold(p[2]) then "1" else "0"
		elseif c == "release" then res = if board:Release(p[2]) then "1" else "0"
		elseif c == "reverse" then board:SetReverseReport(p[2], p[3] == "1")
		elseif c == "report" or c == "revise" then
			local fn = if c == "report" then board.Report else board.Revise
			local r = fn(board, p[2], p[3] == "1", tonumber(p[4]), fear, Vocabulary.SpaceId[p[5]])
			res = `{r.ItemId}|{if r.SaidAnomaly then 1 else 0}|{r.Outcome}|{r.Rejection}|{r.Axis}|{r.Change}`
		elseif c == "startle" then res = if board:Startle(p[2], fear, Vocabulary.SpaceId[p[3]]) then "1" else "0"
		elseif c == "settle" then
			local s = board:Settle(fear, p[2] == "1")
			res = `{s.Unfinished}|{s.UnfinishedAnomalies}|{table.concat(s.UnfinishedByAxis, ",")}`
		elseif c == "snap" then
			snap = board:CaptureState()
			for i = 0, 3 do snapAx[i + 1] = fear:GetValue(i) end
		elseif c == "restore" then
			if snap then
				board:RestoreState(snap)
				fear:Restore(snapAx[1], snapAx[2], snapAx[3], snapAx[4])
			end
		end

		local sb = {op, "#", res, "#"}
		for _, a in board.Plan.Assignments do
			local id = a.Id
			table.insert(sb, `{id}={board:StateOf(id)}{if board:IsIssued(id) then 1 else 0}{if board:IsHeld(id) then 1 else 0}{if board:IsReverse(id) then 1 else 0}{if board:WasStartled(id) then 1 else 0}:`)
			for _, m in {-1, 100, 135, 136, 140} do
				table.insert(sb, `{if board:IsOpen(id, m) then 1 else 0}{if board:CanRevise(id, m) then 1 else 0}`)
			end
			table.insert(sb, ";")
		end
		table.insert(sb, `rl={board:ReliefUsed(A.Auditory)},{board:ReliefUsed(A.Illuminance)},{board:ReliefUsed(A.Layout)}`)
		table.insert(sb, `;ax={fear:GetValue(0)},{fear:GetValue(1)},{fear:GetValue(2)},{fear:GetValue(3)}`)
		table.insert(sb, `;lk={if fear.IsLocked then 1 else 0}`)
		table.insert(sb, `;n={board:Total()},{board:ReportedCount()},{board:RemainingCount()},{board:IssuedCount()},{board:IssuedPendingCount()},{board:RemainingCountExcept(Space.Toilet)},{board:IssuedPendingCountExcept(Space.Toilet)},{board:RemainingCountExcept(Space.None)}`)
		table.insert(out, table.concat(sb))
	end
	return out
end

local BD_IDS = {"135027", "135025", "135007", "135013", "135009", "135018", "999999"}
local BD_MIN = {-1, 100, 135, 136, 140}
local BD_SP = {"Corridor", "Toilet", "ScienceRoom"}
local function genBoardOps(seed, n, spec)
	st = seed
	local o = {`plan 2 {spec} {R(2)}`}
	for _ = 1, n do
		local id = BD_IDS[R(7) + 1]
		local m = BD_MIN[R(5) + 1]
		local sp = BD_SP[R(3) + 1]
		local k = R(14)
		if k == 0 or k == 1 then table.insert(o, `report {id} {R(2)} {m} {sp}`)
		elseif k == 2 then table.insert(o, `revise {id} {R(2)} {m} {sp}`)
		elseif k == 3 then table.insert(o, `startle {id} {sp}`)
		elseif k == 4 then local a = AX[R(4) + 1]; table.insert(o, `apply {a} {R(40)}`)
		elseif k == 5 then table.insert(o, `issue {id}`)
		elseif k == 6 then table.insert(o, `hold {id}`)
		elseif k == 7 then table.insert(o, `release {id}`)
		elseif k == 8 then table.insert(o, `reverse {id} {R(2)}`)
		elseif k == 9 then table.insert(o, `settle {R(2)}`)
		elseif k == 10 then table.insert(o, "snap")
		elseif k == 11 then table.insert(o, "restore")
		elseif k == 12 then
			local cap = if R(2) == 0 then "null" else tostring(50 + R(50))
			table.insert(o, `soft {cap}`)
		else
			if R(4) == 0 then
				local d = 2 + R(2)
				local drip = R(2)
				table.insert(o, `plan {d} {spec} {drip}`)
			else
				local a = AX[R(4) + 1]
				table.insert(o, `apply {a} {R(15)}`)
			end
		end
	end
	return o
end

local function suiteBoard()
	local B = G.board
	eqTrace("board/hand", runBoard(B.hand.ops), B.hand.h)
	local ops = genBoardOps(B.fuzz.seed, B.fuzz.n, B.spec)
	eq("board/fuzz/ops 수", #ops, B.fuzz.n + 1)
	for i, s in B.fuzz.head do eq(`board/fuzz/head/{i}`, ops[i], s) end
	eqTrace("board/fuzz", runBoard(ops), B.fuzz.h)
end

-- ── 3. 이상 배정기(시드 40개) ───────────────────────────
local function suiteAssigner()
	local Asg = InspectionPlan.AnomalyAssigner
	local texts = {}
	for seed = 1, G.assigner.n do
		local asg = Asg.new(NetCompat.NetRandom.new(seed))
		st = seed * 7919 + 13
		local start = if seed % 3 == 0 then 3 else 1
		local txt = {}
		for d = start, start + 2 do
			local bus = EventBus.new()
			local fe = FearAxisSystem.new(bus)
			local rs = BandResolver.new(fe, bus)
			fe.ValueChanged:Connect(function(a) rs:OnValueChanged(a) end)
			rs:SetDayFloor(DayFloor.Of(d))
			rs:BeginNight()
			fe:Apply(A.Auditory, R(70), "x", Space.None)
			fe:Apply(A.Illuminance, R(70), "x", Space.None)
			fe:Apply(A.Layout, R(70), "x", Space.None)
			local pl = asg:Build(d, rs.Shown)
			local parts, sps, seen, usedL = {}, {}, {}, {}
			for _, a in pl.Assignments do
				table.insert(parts, `{a.Id}:{if a.IsAnomaly then "a" else "n"}:{a.Intensity}:{if a.IsLate then 1 else 0}`)
			end
			for _, s in pl.Spaces do table.insert(sps, SpaceName[s]) end
			for _, s in asg:SeenSpaces() do table.insert(seen, SpaceName[s]) end
			table.sort(seen)
			for _, it in Catalog.All do
				local u = asg:TimesUsed(it.Id)
				if u > 0 then table.insert(usedL, `{it.Id}={u}`) end
			end
			table.sort(usedL)
			table.insert(txt, `{pl.Day}|{pl.Count}|{pl:AnomalyCount()}|{SpaceName[pl.LateSpace]}|{pl.Call1ItemId}|{table.concat(parts, ",")}|{table.concat(sps, ",")}|{table.concat(seen, ",")}|{table.concat(usedL, ",")}\n`)
		end
		local joined = table.concat(txt)
		texts[seed] = joined
		eq(`assigner/seed {seed}`, H(joined), G.assigner.h[seed])
	end
	for i, expected in G.assigner.head do
		eq(`assigner/head {i}`, string.gsub(texts[i], "\n", " / "), expected)
	end

	-- 같은 시드는 같은 편성(재현), 다른 시드는 달라질 수 있다.
	local function once(seed)
		local bus = EventBus.new()
		local fe = FearAxisSystem.new(bus)
		local rs = BandResolver.new(fe, bus)
		local a = Asg.new(NetCompat.NetRandom.new(seed))
		local ids = {}
		for _, x in a:Build(1, rs.Shown).Assignments do table.insert(ids, x.Id) end
		return table.concat(ids, ",")
	end
	eq("assigner/시드 재현", once(5), once(5))
end

-- ── 4. 장부 · .NET 호환 ─────────────────────────────────
local function suiteLedger()
	eq("ledger/CorrectAnomaly", Ledger.MarkOf(O.CorrectAnomaly), M.Correct)
	eq("ledger/CorrectNormal", Ledger.MarkOf(O.CorrectNormal), M.Correct)
	eq("ledger/ReverseKept", Ledger.MarkOf(O.ReverseKept), M.Correct)
	eq("ledger/Missed", Ledger.MarkOf(O.Missed), M.Missed)
	eq("ledger/FalseReport", Ledger.MarkOf(O.FalseReport), M.FalseReport)
	eq("ledger/ReverseViolated", Ledger.MarkOf(O.ReverseViolated), M.FalseReport)
	eq("ledger/Rejected는 미완료", Ledger.MarkOf(O.Rejected), M.Unfinished)
	eq("ledger/라벨", Ledger.Label(M.Correct) .. Ledger.Label(M.FalseReport) .. Ledger.Label(M.Missed) .. Ledger.Label(M.Unfinished), "정확오보놓침미완료")

	local plan = mkPlan(2, "135027:n:0:0,135007:a:2:0,135013:a:1:0,135009:n:0:0")
	local rows = Ledger.Build(plan, {["135027"] = O.CorrectNormal, ["135007"] = O.Missed, ["135013"] = O.Rejected})
	eq("ledger/Build 수", #rows, 4)
	eq("ledger/Build 순서·판정", rows[1].Item.Id .. rows[1].Mark .. rows[2].Item.Id .. rows[2].Mark .. rows[3].Mark .. rows[4].Mark, "135027" .. M.Correct .. "135007" .. M.Missed .. M.Unfinished .. M.Unfinished)
	eq("ledger/Build(nil 편성)", #Ledger.Build(nil, {}), 0)

	-- List.Sort 작은 배열 경로: 3개 정렬 네트워크는 안정적이지 않다(.NET 실제 동작).
	local l = {{k = 1, n = "a"}, {k = 1, n = "b"}, {k = 0, n = "c"}}
	NetCompat.SortSmall(l, function(x, y) return x.k - y.k end)
	eq("netcompat/3개 네트워크", l[1].n .. l[2].n .. l[3].n, "cba")
	local l4 = {{k = 1, n = "a"}, {k = 1, n = "b"}, {k = 0, n = "c"}, {k = 1, n = "d"}}
	NetCompat.SortSmall(l4, function(x, y) return x.k - y.k end)
	eq("netcompat/4개 삽입 정렬은 안정", l4[1].n .. l4[2].n .. l4[3].n .. l4[4].n, "cabd")
	local r1, r2 = NetCompat.NetRandom.new(12345), NetCompat.NetRandom.new(12345)
	local same = true
	for _ = 1, 20 do
		local x, y = r1:Next(1000), r2:Next(1000)
		if x ~= y or x < 0 or x >= 1000 then same = false end
	end
	check("netcompat/같은 시드는 같은 수열·범위", same)
	-- 큰 시드(32비트 넘침)까지 유니티 System.Random과 같은 수열.
	for i, seed in G.netRandom.seeds do
		local r = NetCompat.NetRandom.new(seed)
		local t = table.create(G.netRandom.n)
		for k = 1, G.netRandom.n do t[k] = r:Next(1000000) .. "," end
		eq(`netcompat/System.Random 시드 {seed}`, H(table.concat(t)), G.netRandom.h[i])
	end
end

-- ── 5. NightRun 뼈대 ────────────────────────────────────
local function newRun(day, minuteBox, seed)
	local run = NightRun.new(nil, seed or 77)
	run:BeginNight(day, function() return minuteBox.v end)
	return run
end

local function suiteNightRun()
	local box = {v = 20}
	local run = newRun(1, box)
	local plan = run.Board.Plan
	check("run/밤이 열림", run:IsNightActive() and run.Day == 1 and not run:IsCaptured())
	eq("run/1일차 점검 수", plan.Count, 5)
	eq("run/1일차 맨 앞은 경비실 화분", plan.Assignments[1].Id, Catalog.TutorialOpening)
	eq("run/1일차 이상 수", plan:AnomalyCount(), 2)
	check("run/판정 시간창(00:20)", run:IsJudgingNow() == NightClock.IsJudging(20))

	local planned = 0
	run.Bus.InspectionPlanned:Connect(function() planned += 1 end)
	local reported = {}
	run.Bus.InspectionReported:Connect(function(r) table.insert(reported, r) end)

	-- 정상 항목을 [정상]으로: 변화 없음
	local r1 = run:ReportInspection("inspect.K-3", false)
	check("run/정상 보고 받음", r1.Accepted and r1.Outcome == O.CorrectNormal and r1.Change == 0)
	eq("run/두 번째 보고는 거절", run:ReportInspection("135027", false).Rejection, Rej.AlreadyReported)
	eq("run/장부에 판정", run.Outcomes["135027"], O.CorrectNormal)

	-- 이상 항목: 놓침 +8, 정정으로 되돌리고 정확 보고 −5(0에 붙어 0)
	local moveItem = Catalog.Find(Catalog.TutorialMove)
	local v0 = run.Axes:GetValue(moveItem.Axis)
	local r2 = run:ReportInspection(Catalog.TutorialMove, false)
	check("run/놓침 +8", r2.Outcome == O.Missed and r2.Change == Deltas.MissedAnomaly and run.Axes:GetValue(moveItem.Axis) == v0 + Deltas.MissedAnomaly)
	local r3 = run:ReviseInspection(Catalog.TutorialMove, true)
	check("run/정정 → 정확 보고", r3.Accepted and r3.Outcome == O.CorrectAnomaly and run.Axes:GetValue(moveItem.Axis) == v0)
	eq("run/같은 판정 정정은 거절", run:ReviseInspection(Catalog.TutorialMove, true).Rejection, Rej.CannotRevise)
	eq("run/이벤트 수(보고·정정)", #reported, 3)
	eq("run/없는 항목", run:ReportInspection("999999", false).Rejection, Rej.NotInPlan)

	-- 늦은 항목은 호출 2(136) 전에 닫혀 있다
	local late
	for _, a in plan.Assignments do if a.IsLate then late = a end end
	check("run/1일차에 늦은 항목이 하나", late ~= nil)
	if late then
		eq("run/늦은 항목은 02:16 전 거절", run:ReportInspection(late.Id, false).Rejection, Rej.NotOpenYet)
		box.v = 140
		check("run/02:16 뒤에는 받는다", run:ReportInspection(late.Id, false).Accepted)
		box.v = 20
	end

	-- 가까이: 한 번만 +6
	local run2 = newRun(1, {v = 20})
	local startled = 0
	run2.Bus.InspectionStartled:Connect(function() startled += 1 end)
	local opening = Catalog.Find(Catalog.TutorialOpening)
	check("run/가까이 첫 호출", run2:InspectionStartle(opening.Id))
	check("run/가까이 두 번째는 무시", not run2:InspectionStartle(opening.Id))
	eq("run/가까이 이벤트 1번", startled, 1)
	eq("run/가까이 +6", run2.Axes:GetValue(opening.Axis), Deltas.InspectionRuleViolation)
	check("run/지시 안 받은 항목(편성 밖)은 무시", not run2:InspectionStartle("999999"))

	-- 04:00 정산: 미완료마다 경고, 이상 항목은 +8
	local run3 = newRun(1, {v = 230})
	local ended = nil
	run3.Bus.DayEnded:Connect(function(s) ended = s end)
	local count = run3.Board.Plan.Count
	check("run/정산 true", run3:RequestEndNight())
	check("run/DayEnded 한 번", ended ~= nil and ended.Day == 1 and ended.Reported == 0 and ended.Total == count)
	eq("run/경고 도장", run3.Ledger.Count, count % 3)
	eq("run/처벌 대기", run3.Ledger.PendingPunishments, count // 3)
	check("run/밤이 닫힘", not run3:IsNightActive() and not run3:RequestEndNight())
	local allUnfinished = true
	for _, m in ended.Marks do if m.Mark ~= M.Unfinished then allUnfinished = false end end
	check("run/결과 표시는 모두 미완료", allUnfinished)
	local anomalyAxisTotal = 0
	for _, a in run3.Board.Plan.Assignments do if a.IsAnomaly then anomalyAxisTotal += Deltas.MissedAnomaly end end
	eq("run/미완료 이상 항목 +8 합", run3.Axes:GetValue(0) + run3.Axes:GetValue(1) + run3.Axes:GetValue(2), anomalyAxisTotal)

	-- 붙잡힘 → 재시작: 편성은 그대로, 밤 시작 뒤의 보고는 지워진다
	local run4 = newRun(2, {v = 20}, 5)
	local plan4 = run4.Board.Plan
	local first = plan4.Assignments[1]
	check("run/2일차 첫 보고", run4:ReportInspection(first.Id, first.IsAnomaly).Accepted)
	check("run/보고 한 건", run4.Board:ReportedCount() == 1)
	run4.Axes:Apply(A.Auditory, 100, "test", Space.None)
	check("run/붙잡힘", run4:IsCaptured())
	eq("run/붙잡힌 뒤 보고 거절", run4:ReportInspection(plan4.Assignments[2].Id, false).Rejection, Rej.Captured)
	run4:_closeIfCaptured()
	check("run/붙잡히면 밤이 닫힘", not run4:IsNightActive() and run4.LastSummary ~= nil and run4.LastSummary.Outcome == Vocabulary.NightOutcome.Captured)
	local restartEvents = 0
	run4.Bus.NightRestarted:Connect(function() restartEvents += 1 end)
	local res = run4:RestartAfterCapture()
	eq("run/재시작 종류", res.Kind, Vocabulary.RestartKind.FromNightStart)
	eq("run/재시작 횟수", res.Restarts, 1)
	check("run/재시작 뒤 열림", run4:IsNightActive() and not run4:IsCaptured())
	check("run/편성은 그대로", rawequal(run4.Board.Plan, plan4))
	eq("run/밤 시작 뒤 보고는 지워짐", run4.Board:ReportedCount(), 0)
	eq("run/재시작 이벤트", restartEvents, 1)
	eq("run/재시작 축 값", run4.Axes:GetValue(A.Auditory), 0)
	eq("run/잠기지 않은 상태에서 재시작은 None", run4:RestartAfterCapture().Kind, Vocabulary.RestartKind.None)

	-- 체크포인트: 이완 구간(02:16 전)에서만 서명
	local box5 = {v = 30}
	local run5 = newRun(2, box5, 9)
	check("run/판정 중에는 서명 못 함", not run5:SignCheckpoint())
	box5.v = NightClock.RelaxStart + 1
	check("run/이완 구간에서 서명", run5:SignCheckpoint())
end

-- ── 6. 보고 센서(InspectionFocus) ───────────────────────
local STEP = F(0.1)
local function suiteFocus()
	local box = {v = 20}
	local run = newRun(1, box)
	local opening = Catalog.Find(Catalog.TutorialOpening)
	local target = opening.TargetId
	local distance = 1.5
	local function dist(t) return if t == target then distance else nil end
	local f = InspectionFocus.new()
	local ticks, focuses = {}, {}
	f.ReadyTicked:Connect(function(id) table.insert(ticks, id) end)
	f.FocusChanged:Connect(function(id) table.insert(focuses, id) end)

	for i = 1, 9 do f:Sample(run, dist, target, STEP) end
	eq("focus/9샘플(0.9초)은 아직", f.Focus, "")
	f:Sample(run, dist, target, STEP)
	eq("focus/10샘플(1초)에 켜짐", f.Focus, opening.Id)
	eq("focus/틱 한 번", table.concat(ticks, ","), opening.Id)
	eq("focus/포커스 이벤트", table.concat(focuses, ","), opening.Id)
	f:Sample(run, dist, target, STEP)
	eq("focus/계속 응시해도 틱은 한 번", #ticks, 1)

	-- 2m 밖으로 나가면 처음부터
	distance = 2.5
	f:Sample(run, dist, target, STEP)
	eq("focus/2m 밖이면 해제", f.Focus, "")
	distance = 1.5
	for _ = 1, 9 do f:Sample(run, dist, target, STEP) end
	eq("focus/다시 9샘플은 아직", f.Focus, "")

	-- 보고: 포커스가 있어야 한다
	f:Sample(run, dist, target, STEP)
	eq("focus/다시 켜짐", f.Focus, opening.Id)
	local rep = f:TryReport(run, false)
	check("focus/보고 받음", rep.Accepted and rep.ItemId == opening.Id and rep.Outcome == O.CorrectNormal)
	eq("focus/보고 뒤 포커스 해제", f.Focus, "")
	local none = f:TryReport(run, false)
	check("focus/포커스 없으면 거절", not none.Accepted and none.Rejection == Rej.NotOpenYet)

	-- 정정: 다시 겨누면 보고한 항목도 포커스가 된다. 같은 판정은 거절, 다른 판정은 정정
	for _ = 1, 10 do f:Sample(run, dist, target, STEP) end
	eq("focus/보고한 항목도 다시 겨누면 포커스", f.Focus, opening.Id)
	eq("focus/같은 판정은 거절", f:TryReport(run, false).Rejection, Rej.CannotRevise)
	local rev = f:TryReport(run, true)
	check("focus/정정 받음(오보 +7)", rev.Accepted and rev.Outcome == O.FalseReport and run.Axes:GetValue(opening.Axis) == Deltas.FalseReport)

	-- 가까이(0.8m, 0.3초): 항목마다 한 번만 +6 — 새 밤으로 시작
	local box2 = {v = 20}
	local run2 = newRun(1, box2)
	local f2 = InspectionFocus.new()
	local startled = 0
	run2.Bus.InspectionStartled:Connect(function() startled += 1 end)
	local d2 = 0.7
	local function dist2(t) return if t == target then d2 else nil end
	f2:Sample(run2, dist2, target, STEP)
	f2:Sample(run2, dist2, target, STEP)
	eq("focus/2샘플은 가까이 아님", startled, 0)
	f2:Sample(run2, dist2, target, STEP)
	eq("focus/3샘플(0.3초)에 가까이", startled, 1)
	eq("focus/가까이 +6", run2.Axes:GetValue(opening.Axis), Deltas.InspectionRuleViolation)
	for _ = 1, 5 do f2:Sample(run2, dist2, target, STEP) end
	eq("focus/가까이는 한 번만", startled, 1)

	-- 응시가 끊기면(0.2초 넘게) 처음부터
	local run3 = newRun(1, {v = 20})
	local f3 = InspectionFocus.new()
	for _ = 1, 5 do f3:Sample(run3, dist, target, STEP) end
	for _ = 1, 3 do f3:Sample(run3, dist, "", STEP) end -- 0.3초 끊김
	for _ = 1, 5 do f3:Sample(run3, dist, target, STEP) end
	eq("focus/0.3초 끊기면 누적 초기화", f3.Focus, "")

	-- 늦은 항목: 02:16 전에는 준비돼도 포커스가 아니다
	local run4 = newRun(1, {v = 20})
	local box4 = run4._clockMinutes
	local lateAssign
	for _, a in run4.Board.Plan.Assignments do if a.IsLate then lateAssign = a end end
	if lateAssign then
		local lt = lateAssign.Item.TargetId
		local f4 = InspectionFocus.new()
		local function dist4(t) return if t == lt then 1.0 else nil end
		for _ = 1, 12 do f4:Sample(run4, dist4, lt, STEP) end
		eq("focus/02:16 전 늦은 항목은 포커스 아님", f4.Focus, "")
		run4._clockMinutes = function() return NightClock.Call2 end
		f4:Sample(run4, dist4, lt, STEP)
		eq("focus/02:16에 열림", f4.Focus, lateAssign.Id)
	else
		check("focus/1일차에 늦은 항목이 있다", false)
	end

	-- 밤이 아니면 포커스를 비운다
	run:RequestEndNight()
	f:Sample(run, dist, target, STEP)
	eq("focus/밤이 닫히면 포커스 없음", f.Focus, "")
end

-- ── 7. 순차 지시기(골든: nightduty_rbx_coregolden.cs 9절) ──
local DTS = {F(0.1), F(1 / 60), 0.5, 2}
local function r100(v) return math.floor(v * 100 + 0.5) end

local function runOrders(sc)
	local day = sc.day
	local list = {}
	for _, e in string.split(sc.spec, ",") do
		local q = string.split(e, ":")
		table.insert(list, InspectionPlan.Assignment.new(Catalog.Find(q[1]), q[2] == "a", tonumber(q[3]), q[4] == "1"))
	end
	local board = InspectionBoard.new()
	board:Begin(InspectionPlan.Plan.new(day, list, Space[sc.late], sc.call1), true)
	if sc.hold ~= "" then board:Hold(sc.hold) end
	local enc = {}
	if sc.enc ~= "" then
		for _, e in string.split(sc.enc, ",") do
			local q = string.split(e, ":")
			table.insert(enc, {Slot = tonumber(q[1]), Space = Space[q[2]]})
		end
	end
	local disp = Dispatcher.new(board, day, enc)
	local fear = FearAxisSystem.new(EventBus.new())

	local real, known, floorMin = 0, true, true
	local busy, dutyActive, dutyTurn, dutyWait, pacer, banned = false, false, false, 0, nil, Space.None
	local ds, bs
	local function minuteOf()
		if not known then return -1 end
		local m = NightClock.MinuteAtRealSeconds(real, day)
		return if floorMin then math.floor(m) else m
	end

	local out = {}
	for _, op in string.split(sc.ops, ";") do
		local q = string.split(op, " ")
		local c, res, issued = q[1], "", {}
		if c == "adv" then
			local dt = DTS[tonumber(q[3]) + 1]
			for i = 0, tonumber(q[2]) - 1 do
				local o = disp:Tick({Minute = minuteOf(), Dt = dt, DirectorBusy = busy, Pacer = pacer, Banned = banned, DutyActive = dutyActive, DutyTurn = dutyTurn, DutyWait = dutyWait})
				if o then table.insert(issued, i .. ":" .. Dispatcher.OrderText(o)) end
				real = F(real + dt)
			end
		elseif c == "pose" then disp:Observe(JudgeSignal.Pose(Vector3.new(tonumber(q[2]) / 10, 0, tonumber(q[3]) / 10), 0))
		elseif c == "enter" then disp:Observe(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceEntered, Space[q[2]]))
		elseif c == "exit" then disp:Observe(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceExited, Space[q[2]]))
		elseif c == "report" then
			local rep = board:Report(q[2], q[3] == "1", math.floor(minuteOf()), fear, Space.None)
			res = if rep.Accepted then "1" else "0"
			if rep.Accepted then disp:NoteReport() end
		elseif c == "set" then
			busy, dutyActive, dutyTurn = q[2] == "1", q[3] == "1", q[4] == "1"
			dutyWait = F(tonumber(q[5]) / 10)
			pacer = if q[6] == "0" then nil else {IsHot = q[7] == "1", IsCalm = q[8] == "1", State = "?"}
			banned = Space[q[9]]
		elseif c == "jump" then
			local t = NightClock.RealSecondsAt(tonumber(q[2]), day)
			if t > real then real = t end
		elseif c == "clock" then known, floorMin = q[2] == "1", q[3] == "1"
		elseif c == "msg" then disp:NoteMessage()
		elseif c == "hold" then res = if board:Hold(q[2]) then "1" else "0"
		elseif c == "release" then res = if board:Release(q[2]) then "1" else "0"
		elseif c == "witness" then
			local d = tonumber(q[3])
			res = if disp:QueueWitness(q[2], if d < 0 then nil else F(d / 10)) then "1" else "0"
		elseif c == "force" then
			local o = disp:ForceNext(minuteOf(), banned)
			if o then table.insert(issued, Dispatcher.OrderText(o)) end
		elseif c == "snap" then ds, bs = disp:CaptureState(), board:CaptureState()
		elseif c == "restore" then
			board:RestoreState(bs)
			disp:RestoreState(ds)
		end

		local mm = minuteOf()
		local line = {op, "#", res, table.concat(issued, "|"), "#", table.concat({
			#disp.Orders, board:IssuedCount(), board:IssuedPendingCount(), r100(disp:SinceActivity()), disp.Reserved,
			if disp:SpaceUnfinished() then 1 else 0, if disp:AllIssued() then 1 else 0, disp:Allowed(mm),
			r100(disp:Slack(mm, banned)), r100(disp:EstimateWork(banned)), r100(disp:OldestPendingSeconds(banned)),
		}, ","), "#"}
		for s = 1, 8 do
			table.insert(line, `{r100(disp:ReleaseOf(s))}/{r100(disp:Cost(s))}/{r100(disp:Score(s, mm))};`)
		end
		table.insert(out, table.concat(line))
	end
	return out
end

local function suiteOrders()
	for i, sc in G.orders.scen do
		local out = runOrders(sc)
		if i == 1 then
			for n, expected in G.orders.head do
				if out[n] ~= expected then
					check("orders/첫 시나리오 원문 " .. n, false, `got={out[n]} exp={expected}`)
					break
				end
			end
		end
		eqTrace("orders/시나리오 " .. i, out, sc.h)
		task.wait()
	end

	-- 골든이 지나지 않는 대기 사유. 밤 시계를 모름(-1)으로 두면 호출·따라잡기 없이 평소 지시만 본다.
	local board = InspectionBoard.new()
	board:Begin(mkPlan(1, "135027:n:0:0,135007:a:1:0,135013:a:1:0,135006:n:0:0"), true)
	local disp = Dispatcher.new(board, 1, {})
	local function advance(seconds)
		local got
		for _ = 1, math.floor(seconds * 2 + 0.5) do
			got = disp:Tick({Minute = -1, Dt = 0.5}) or got
		end
		return got
	end
	eq("orders/8초 전에는 첫 지시 없음", advance(7.5), nil)
	local first = advance(0.5)
	check("orders/첫 지시는 경비실 화분", first ~= nil and first.ItemIds[1] == Catalog.TutorialOpening)
	board:Report(Catalog.TutorialOpening, false, 0, FearAxisSystem.new(EventBus.new()), Space.None)
	disp:NoteReport()
	disp:Observe(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceEntered, Space.SecurityRoom))
	eq("orders/경비실 10초: 지시 간격 안이라 대기", advance(10), nil)
	eq("orders/대기 사유 지시 간격", disp.Waiting, "지시 간격")
	disp:NoteMessage()
	eq("orders/문자 직후 대기", advance(0.5), nil)
	eq("orders/대기 사유 문자 직후", disp.Waiting, "문자 직후")
	check("orders/문자에서 12초 뒤 발송", advance(12) ~= nil and #disp.Orders == 2)
end

-- ── 8. NightRun: 시작 붙듦 · 순차 지시 · 재시작 ────────────
local function suiteStartHold()
	local function drip(minute)
		local run = NightRun.new(nil, 77)
		run.InspectionDripEnabled = true
		local orders = {}
		run.Bus.InspectionOrdered:Connect(function(o) table.insert(orders, o) end)
		run:BeginNight(1, function() return minute end)
		return run, orders
	end
	local function tick(run, seconds)
		for _ = 1, math.floor(seconds * 2 + 0.5) do run:Tick(0.5) end
	end

	local plain = newRun(1, {v = 0})
	check("hold/순차 지시를 끄면 전 항목이 지시된 상태", plain.Orders == nil and plain.Board:IssuedCount() == plain.Board.Plan.Count)

	local run, orders = drip(0)
	check("hold/밤 시작은 붙듦", run:StartHeld() and run:ClockHeld())
	eq("hold/지시 전에는 점검판이 비어 있음", run.Board:IssuedCount(), 0)
	tick(run, 20)
	check("hold/붙듦 중에는 지시 없음", #orders == 0 and run:StartHeld())
	run:Send(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceEntered, Space.SecurityRoom))
	check("hold/경비실에 들어서는 것은 출발이 아님", run:StartHeld())
	run:Send(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceExited, Space.SecurityRoom))
	check("hold/경비실을 나서면 풀림", not run:StartHeld() and not run:ClockHeld())
	tick(run, 7.5)
	eq("hold/풀린 뒤 8초 전에는 없음", #orders, 0)
	tick(run, 0.5)
	eq("hold/8초에 첫 지시", #orders, 1)
	eq("hold/지시한 만큼만 점검판에 오름", run.Board:IssuedCount(), 1)

	check("hold/지시받은 항목 보고", run:ReportInspection(orders[1].ItemIds[1], false).Accepted)
	tick(run, 14.5)
	eq("hold/보고 뒤 15초 전에는 없음", #orders, 1)
	tick(run, 0.5)
	eq("hold/보고 뒤 15초에 다음 지시", #orders, 2)

	run.Axes:Apply(A.Auditory, 100, "test", Space.None)
	run:_closeIfCaptured()
	run:RestartAfterCapture()
	check("hold/재시작 뒤 지시·점검판 되돌림", #run.Orders.Orders == 0 and run.Board:IssuedCount() == 0)
	check("hold/재시작 뒤 다시 붙듦", run:StartHeld())

	local run2, orders2 = drip(0)
	tick(run2, 59.5)
	check("hold/60초 전에는 붙듦", run2:StartHeld() and #orders2 == 0)
	tick(run2, 0.5)
	check("hold/60초 상한에 풀림", not run2:StartHeld())
	tick(run2, 8)
	eq("hold/상한 뒤 첫 지시", #orders2, 1)

	-- 1일차 태블릿: 잡아 둔 붙듦은 놓을 때까지 풀리지 않는다(OneHundredFourthScheduleTests)
	local pinned, orders4 = drip(0)
	pinned:HoldStartUntilReleased()
	pinned:Send(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceExited, Space.SecurityRoom))
	pinned:Send(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceEntered, Space.Corridor))
	tick(pinned, 120)
	check("hold/잡아 두면 나서도·상한이 지나도 붙듦", pinned:StartHeld() and pinned:ClockHeld() and #orders4 == 0)
	pinned:ReleaseStartHold()
	check("hold/놓으면 시작", not pinned:StartHeld() and pinned.ShiftStarted)
	pinned:HoldStartUntilReleased()
	check("hold/시작한 뒤에는 잡지 않음", not pinned.StartHoldPinned)
	pinned:BeginNight(1, function() return 0 end)
	check("hold/새로 연 밤에는 풀려 있음", not pinned.StartHoldPinned and pinned:StartHeld())
	pinned:Send(JudgeSignal.OfSpace(Vocabulary.SignalKind.SpaceExited, Space.SecurityRoom))
	check("hold/평소처럼 나서면 시작", not pinned:StartHeld())

	local run3 = drip(30)
	check("hold/00:00이 아니면 붙듦 없음", not run3:StartHeld())
	check("hold/개발자 강제 지시", run3:DebugIssueOrder() and run3.Board:IssuedCount() == 1)
end

-- ── 9. 불변 검사: 새 Core 모듈이 월드를 참조하지 않는다 ───
local function suitePurity()
	for _, mod in {Server.InspectionPlan, Server.InspectionBoard, Server.InspectionFocus, Server.InspectionDispatcher, Server.NightRun, Shared.InspectionCatalog, Shared.InspectionLedger, Shared.NetCompat} do
		local src = mod.Source
		for svc in string.gmatch(src, 'GetService%(%s*["\'](%w+)["\']%s*%)') do
			check("purity/" .. mod.Name, svc == "ReplicatedStorage", "허용 안 되는 서비스 " .. svc)
		end
		check("purity/" .. mod.Name .. "/workspace", not string.find(src, "workspace", 1, true) and not string.find(src, "Workspace", 1, true))
	end
end

local InspectionTests = {}

function InspectionTests.run()
	pass, fail, lines = 0, 0, {}
	local suites = {
		{"catalog", suiteCatalog}, {"board", suiteBoard}, {"assigner", suiteAssigner}, {"ledger", suiteLedger},
		{"nightrun", suiteNightRun}, {"focus", suiteFocus}, {"orders", suiteOrders}, {"starthold", suiteStartHold}, {"purity", suitePurity},
	}
	for _, s in suites do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `InspectionTests: 통과 {pass} · 실패 {fail}`)
	return {pass = pass, fail = fail, lines = lines}
end

return InspectionTests
