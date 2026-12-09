-- P3-2 편성 테스트. 유니티 ProgramDirector(고정 편성)를 시드 40개 × 1~5일차로 돌린 골든(CoreGolden.inspection.program)과 비교한다.
-- 한 밤의 정규화 문자열 = 일차|강제수칙|슬롯|겹침|덱 순서|조우 순서|창|밤새 서 있음|역보고 횟수|본 조우. 시드별 5일 문자열의 해시를 비교한다.
-- 실행: require(game.ServerStorage.DevTools.ProgramTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared = RS.Shared.Core
local Server = SSS.Core
local G = require(script.Parent.CoreGolden).inspection.program

local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local DayFloor = require(Shared.DayFloor)
local NetCompat = require(Shared.NetCompat)
local Catalog = require(Shared.ProgramCatalog)
local JudgeSignal = require(Shared.JudgeSignal)
local FinalCues = require(Shared.FinalCues)
local EventBus = require(Server.EventBus)
local FearAxisSystem = require(Server.FearAxisSystem)
local BandResolver = require(Server.BandResolver)
local InspectionPlan = require(Server.InspectionPlan)
local NightProgram = require(Server.NightProgram)
local ProgramDirector = require(Server.ProgramDirector)
local NightRun = require(Server.NightRun)

local A, Space = Vocabulary.FearAxis, Vocabulary.SpaceId
local P = CoreData.Program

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

local function ids(list)
	local out = {}
	for _, x in list do table.insert(out, x.Id) end
	return table.concat(out, ",")
end

-- 한 시드의 5일 편성. 반환: 정규화 문자열, 만든 편성 목록.
local function runSeed(seed)
	local asg = InspectionPlan.AnomalyAssigner.new(NetCompat.NetRandom.new(seed))
	local dir = ProgramDirector.new(NetCompat.NetRandom.new(seed + 1000))
	st = seed * 104729 + 7
	local txt, programs = {}, {}
	table.insert(txt, `{dir:CorpseDay()}|{dir:CctvDay()}|{dir:RushDay()}|{dir:HallFigureDay()}|{dir:FaceDay()}|{dir:WindowFaceDay()}|{dir:LateBlackoutDay()}\n`)
	for d = 1, 5 do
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
		local forced = {}
		if R(3) == 0 then table.insert(forced, Catalog.AllRules[R(#Catalog.AllRules) + 1].Id) end
		local pr = dir:Build({Day = d, Shown = rs.Shown, Inspections = pl, ForcedRules = forced})
		table.insert(programs, pr)
		local slots = {}
		for _, sl in pr.Slots do table.insert(slots, `{sl.Slot}:{sl.Encounter.Id}{if sl.Reserved then "*" else ""}`) end
		local win = {}
		for _, qid in pr.Sequence do table.insert(win, tostring(pr:WindowOf(qid))) end
		table.insert(txt, `{pr.Day}|{if #forced > 0 then forced[1] else "-"}|{table.concat(slots, ",")}|{ids(pr.Extras)}|{ids(pr.Deck)}|{table.concat(pr.Sequence, ",")}|{table.concat(win, ",")}|{table.concat(pr.Standing, ",")}|{dir:ReverseReportAssigned()}|{table.concat(dir:SeenEncounters(), ",")}\n`)
	end
	return table.concat(txt), programs
end

-- ── 1. 시드 40개 골든 ───────────────────────────────────
local function suiteGolden()
	local texts = {}
	for seed = 1, G.n do
		local joined, programs = runSeed(seed)
		texts[seed] = joined
		eq(`program/seed {seed}`, H(joined), G.h[seed])
		for _, pr in programs do
			check(`program/캠프 수칙 {seed}/{pr.Day}`, pr:Has(Catalog.CampRule))
		end
	end
	for i, expected in G.head do
		eq(`program/head {i}`, string.gsub(texts[i], "\n", " / "), expected)
	end
end

-- ── 2. 카탈로그 · 날짜표 구조 ───────────────────────────
local function suiteCatalog()
	eq("catalog/수칙 수", #Catalog.AllRules, 37)
	eq("catalog/조우 수", #Catalog.AllEncounters, 16)
	eq("catalog/폐기 수칙", #P.Retired, 5)
	for _, id in P.Retired do check("catalog/폐기 " .. id, Catalog.IsRetired(id)) end
	check("catalog/C5 폐기라 문 조우도 폐기", Catalog.IsEncounterRetired(Catalog.PhantomDoor))
	check("catalog/시체 낙하는 폐기 아님", not Catalog.IsEncounterRetired(Catalog.CeilingLegs))
	-- 공간별 수칙은 카탈로그 순으로 묶인다.
	eq("catalog/복도 수칙", ids(Catalog.RulesIn(Space.Corridor)), "110001,110002,110003,110004,110037")
	eq("catalog/경비실 수칙(경비실 정규화)", ids(Catalog.RulesIn(Space.SecurityRoom)), "110029,110030,110031,110032,110033")
	-- 날짜표
	eq("table/마지막 날", P.LastDay, 5)
	for d = 1, P.LastDay do
		eq(`table/일차 {d} 수칙 수`, ProgramDirector.RulesFor(d), P.RulesFor[d])
	end
	-- 고정 편성: 2일차는 과학실 소등 자리가 이른 소등, 4일차 복도 끝·5일차 급습은 밤새 서 있음
	local dir = ProgramDirector.new(NetCompat.NetRandom.new(1))
	eq("table/1일차 조우 없음", #dir:FixedEncounters(1), 0)
	eq("table/2일차", table.concat(dir:FixedEncounters(2), ","), "120016,120009,120012")
	eq("table/4일차 서 있는 자", table.concat(ProgramDirector.FixedStanding(4), ","), Catalog.HallEndFigure)
	eq("table/5일차 서 있는 자", table.concat(ProgramDirector.FixedStanding(5), ","), Catalog.ModelRush)
	eq("table/클라이맥스 2일차", ProgramDirector.ClimaxOf(2), Catalog.CeilingLegs)
	eq("table/클라이맥스 1일차 없음", ProgramDirector.ClimaxOf(1), nil)
	dir:SetBlackouts(Catalog.ToiletBlackout, 5)
	eq("table/이른 소등을 화장실로", table.concat(dir:FixedEncounters(2), ","), "120016,120010,120012")
	eq("table/늦은 소등은 과학실", dir:LateBlackout(), Catalog.ScienceBlackout)
	eq("table/늦은 소등 날", dir:LateBlackoutDay(), 5)
	-- 창 분할(표 + 옛 규칙)
	for n = 1, 6 do eq(`windows/{n}`, table.concat(NightProgram.SplitWindows(n), ","), table.concat(P.Windows[n], ",")) end
	eq("windows/0", #NightProgram.SplitWindows(0), 0)
	eq("windows/7(옛 규칙)", table.concat(NightProgram.SplitWindows(7), ","), "0,0,0,1,1,2,2")
	check("windows/C 슬롯은 재시작이 잦으면 닫힘", NightProgram.SlotActive(NightProgram.EncounterSlot.C, 0) and not NightProgram.SlotActive(NightProgram.EncounterSlot.C, 99))
	-- 회피 불가 강제 수칙
	local d2 = ProgramDirector.new(NetCompat.NetRandom.new(2))
	check("force/CCTV 날 경비실 수칙 K1", d2:CanForce("110029", 3) and not d2:CanForce("110029", 2))
	check("force/CCTV 날엔 다른 경비실 수칙 안 됨", not d2:CanForce("110030", 3) and d2:CanForce("110030", 2))
	check("force/묶인 수칙은 그날 조우가 있을 때만", d2:CanForce("110003", 3) and not d2:CanForce("110003", 2))
	check("force/없는 수칙", not d2:CanForce("999999", 2))
end

-- ── 3. 재현 · 상태 · 순수성 ─────────────────────────────
local function suiteBehavior()
	-- 같은 시드는 같은 편성, 초기화하면 다시 처음부터(난수 상태는 이어지므로 같은 수열이 아니라 같은 상태 규칙만 본다).
	local a = select(1, runSeed(7))
	local b = select(1, runSeed(7))
	eq("behavior/시드 재현", H(a), H(b))
	local dir = ProgramDirector.new(NetCompat.NetRandom.new(3))
	local bus = EventBus.new()
	local fe = FearAxisSystem.new(bus)
	local rs = BandResolver.new(fe, bus)
	dir:Build({Day = 2, Shown = rs.Shown})
	check("behavior/본 조우가 쌓임", #dir:SeenEncounters() > 0)
	dir:Reset()
	eq("behavior/Reset 뒤 본 조우 없음", #dir:SeenEncounters(), 0)
	eq("behavior/Reset 뒤 역보고 0", dir:ReverseReportAssigned(), 0)
	-- 1일차는 조우 없이 덱뿐(4장), 경비실 한 장
	local p1 = dir:Build({Day = 1, Shown = rs.Shown})
	eq("behavior/1일차 조우 없음", #p1.Slots, 0)
	eq("behavior/1일차 덱 4장", #p1.Deck, ProgramDirector.RulesFor(1))
	local sec = 0
	for _, r in p1.Deck do
		if r.Space == Space.SecurityRoom then sec += 1 end
	end
	eq("behavior/1일차 경비실 한 장", sec, 1)
	check("behavior/1일차 덱 끝은 G1", p1.Deck[#p1.Deck].Id == Catalog.CommonRule)
	-- 5일차 경비실 고정(K4)
	local p5 = dir:Build({Day = 5, Shown = rs.Shown})
	check("behavior/5일차 K4 고정", p5:Has(Catalog.FinaleRule))
	check("behavior/5일차 모형 급습 서 있음", p5:IsStanding(Catalog.ModelRush))
end

-- ── 4. NightRun 연결 ────────────────────────────────────
local function suiteNightRun()
	local box = {v = 20}
	local run = NightRun.new(nil, 9)
	local seenPrograms = 0
	run.Bus.ProgramBuilt:Connect(function() seenPrograms += 1 end)

	-- 같은 시드로 직접 만든 편성기(점검 배정기 → 편성기 순서, 축 값 0)와 같은 편성이 나온다.
	local asg = InspectionPlan.AnomalyAssigner.new(NetCompat.NetRandom.new(9))
	local dir = ProgramDirector.new(NetCompat.NetRandom.new(1009))
	for day = 1, 4 do
		run:BeginNight(day, function() return box.v end)
		local bus = EventBus.new()
		local fe = FearAxisSystem.new(bus)
		local rs = BandResolver.new(fe, bus)
		rs:SetDayFloor(DayFloor.Of(day))
		rs:BeginNight()
		local pl = asg:Build(day, rs.Shown)
		local exp = dir:Build({Day = day, Shown = rs.Shown, Inspections = pl, ForcedRules = {}})
		check(`nightrun/편성 확정 {day}`, run.Program ~= nil and run.Program.Day == day)
		eq(`nightrun/덱 {day}`, ids(run.Program.Deck), ids(exp.Deck))
		eq(`nightrun/조우 {day}`, table.concat(run.Program.Sequence, ","), table.concat(exp.Sequence, ","))
	end
	eq("nightrun/ProgramBuilt 신호", seenPrograms, 4)

	-- 재시작해도 편성은 다시 뽑지 않는다.
	local before = run.Program
	local deckBefore = ids(before.Deck)
	run.Axes:Apply(A.Layout, 100, "x", Space.None)
	check("nightrun/붙잡힘", run:IsCaptured())
	run:RestartAfterCapture()
	check("nightrun/재시작 뒤 같은 편성", run.Program == before and ids(run.Program.Deck) == deckBefore)
	eq("nightrun/재시작은 신호를 다시 안 보냄", seenPrograms, 4)

	-- 1일차로 새 회차를 시작하면 편성기가 초기화된다(본 조우 기억이 비어 있다).
	run:BeginNight(1, function() return box.v end)
	eq("nightrun/새 회차 1일차 덱 4장", #run.Program.Deck, ProgramDirector.RulesFor(1))
	eq("nightrun/새 회차는 본 조우 없음", #run.Director:SeenEncounters(), 0)

	-- 104차: 밤새 서 있던 조우(TriggerStanding) — 그날 서 있는 것만 · 한 시도에 한 번 · 재시작하면 다시.
	local s = NightRun.new(nil, 9)
	s:BeginNight(4, function() return box.v end)
	check("standing/4일차 급습은 서 있지 않음", not s:TriggerStanding(Catalog.ModelRush))
	s:BeginNight(5, function() return box.v end)
	check("standing/5일차 급습 곧바로", s:TriggerStanding(Catalog.ModelRush))
	check("standing/두 번째는 거절", not s:TriggerStanding(Catalog.ModelRush))
	s.Axes:Apply(A.Layout, 100, "x", Space.None)
	check("standing/붙잡힘 중 거절", not s:TriggerStanding(Catalog.ModelRush))
	s:RestartAfterCapture()
	check("standing/재시작하면 다시", s:TriggerStanding(Catalog.ModelRush))

	-- 85차: 창밖 노란 얼굴을 2초 이어서 보면 달아난다(유니티 EightyFifthPassTests 157~169) · 재시작하면 다시.
	local w = NightRun.new(nil, 9)
	w:BeginNight(2, function() return box.v end)
	local function gaze(id, n)
		for _ = 1, n do w:Send(JudgeSignal.Gaze(id, 0.1)) end
	end
	gaze(FinalCues.WindowFaceTarget, 19)
	check("window/1.9초는 그대로", not w:WindowFaceFled())
	gaze("", 1)
	eq("window/눈을 떼면 처음부터", w:WindowGazeSeconds(), 0)
	gaze(FinalCues.WindowFaceTarget, 19)
	check("window/다시 1.9초", not w:WindowFaceFled())
	gaze(FinalCues.WindowFaceTarget, 2)
	check("window/2초 달아남", w:WindowFaceFled())
	w.Axes:Apply(A.Layout, 100, "x", Space.None)
	w:RestartAfterCapture()
	check("window/재시작하면 다시", not w:WindowFaceFled() and w:WindowGazeSeconds() == 0)
end

local function suitePurity()
	for _, mod in {Server.NightProgram, Server.ProgramDirector, Server.NightRun, Shared.ProgramCatalog} do
		local src = mod.Source
		for svc in string.gmatch(src, 'GetService%(%s*["\'](%w+)["\']%s*%)') do
			check("purity/" .. mod.Name, svc == "ReplicatedStorage", "허용 안 되는 서비스 " .. svc)
		end
		check("purity/" .. mod.Name .. "/workspace", not string.find(src, "workspace", 1, true) and not string.find(src, "Workspace", 1, true))
	end
end

local ProgramTests = {}

function ProgramTests.run()
	pass, fail, lines = 0, 0, {}
	for _, s in {{"golden", suiteGolden}, {"catalog", suiteCatalog}, {"behavior", suiteBehavior}, {"nightrun", suiteNightRun}, {"purity", suitePurity}} do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `ProgramTests: 통과 {pass} · 실패 {fail}`)
	return {pass = pass, fail = fail, lines = lines}
end

return ProgramTests
