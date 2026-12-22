-- 긴장 디렉터 테스트(P3-3b 조우 시점 로직). 유니티 TensionDirector를 편성 80개 × 연산 600개로 돌린 골든(CoreGolden.inspection.tension)과 비교한다.
-- 연산마다 정규화 문자열(연산 # 연출 알림 # 판정 단서 # 디렉터·예산·조절기·조우 실행·수칙 단서 상태)을 만들고 20연산마다 해시 하나를 낸다.
-- 연산 생성(R 호출 순서)은 nightduty_rbx_coregolden.cs 12절과 같아야 한다. 손 시나리오는 대본 데이터와 NightRun 연결을 본다.
-- Play 서버에서 돌린다: require(game.ServerStorage.DevTools.TensionTests).run() → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared = RS.Shared.Core
local Server = SSS.Core
local G = require(script.Parent.CoreGolden).inspection.tension

local Vocabulary = require(Shared.Vocabulary)
local JudgeSignal = require(Shared.JudgeSignal)
local Catalog = require(Shared.ProgramCatalog)
local EncounterScripts = require(Shared.EncounterScripts)
local NetCompat = require(Shared.NetCompat)
local F32 = require(Shared.F32)
local NightProgram = require(Server.NightProgram)
local TensionDirector = require(Server.TensionDirector)
local StagePoints = require(Server.StagePoints)
local NightRun = require(Server.NightRun)

local K, Space, A = Vocabulary.SignalKind, Vocabulary.SpaceId, Vocabulary.FearAxis
local Phase, Kind = Vocabulary.DirectionPhase, Vocabulary.DirectionEventKind
local F = F32.r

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
local function pick1(list) return list[R(#list) + 1] end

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

-- ── 1. 유니티 골든 ─────────────────────────────────────
local function M(v)
	if v == math.huge then return "inf" end
	if v == -math.huge then return "-inf" end
	return string.format("%d", math.floor(v * 1000 + 0.5))
end
local function V(p) return M(p.X) .. "," .. M(p.Y) .. "," .. M(p.Z) end
local function B(b) return if b then "1" else "0" end

local function add(list, s)
	if s ~= nil and s ~= "" and not table.find(list, s) then table.insert(list, s) end
end

local T_SPACES = {Space.Corridor, Space.Corridor, Space.Classroom, Space.Classroom_1_3, Space.Toilet, Space.ScienceRoom, Space.Library, Space.SecurityRoom}
local T_TICKS = {0, F(0.1), 0.5, 0.5, 1, 1, 2.5, 7, 20}
local T_MINS = {0, 0, 0.25, 0.5, 0.5, 1, 1.5, 2}
local T_SAMPLES = {F(0.1), 0.5, 1}
local CHANNELS = {"cctv.ch0", "cctv.ch1", "cctv.ch2", "cctv.ch3", ""}

local function lists()
	local L = {enc = {}, zone = {}, gaze = {}, report = {}, order = {}, anchor = {}, rule = {}}
	for _, s in EncounterScripts.All do
		if Catalog.Encounter(s.Id) then table.insert(L.enc, s.Id) end
		add(L.zone, s.Zone)
		add(L.gaze, s.GazeTargetId)
		add(L.report, s.ReportTriggerItem)
		add(L.order, s.OrderTriggerItem)
		add(L.anchor, s.StageAnchor)
	end
	for _, s in EncounterScripts.RuleTriggers do
		add(L.zone, s.Zone)
		table.insert(L.rule, s.RuleId)
	end
	table.insert(L.gaze, "x")
	table.insert(L.report, "x")
	table.insert(L.order, "x")
	return L
end

-- 편성 하나를 돌리며 연산마다의 정규화 문자열을 sink(i, 문자열)에 넘긴다.
local function runSeed(L, seed, nOps, sink)
	local fakes = TensionDirector.FakeScares
	st = seed * 15485863 + 11
	local day = 1 + R(5)
	local seq = seed % 2 == 0
	local restarts = if R(3) == 0 then 1 + R(2) else 0
	local pool = table.clone(L.enc)
	local slots, order = {}, {}
	local n = 2 + R(4)
	for _ = 1, n do
		local id = table.remove(pool, R(#pool) + 1)
		local sl = R(3)
		table.insert(slots, NightProgram.SlotEncounter(sl, Catalog.Encounter(id), false))
		table.insert(order, id)
	end
	local extras = {}
	if R(2) == 0 then
		local id = table.remove(pool, R(#pool) + 1)
		table.insert(extras, Catalog.Encounter(id))
		table.insert(order, id)
	end
	local sequence, windows = nil, nil
	if seq then
		for i = #order - 1, 1, -1 do
			local j = R(i + 1)
			order[i + 1], order[j + 1] = order[j + 1], order[i + 1]
		end
		sequence = order
		windows = NightProgram.SplitWindows(#order)
	end
	local rpool = table.clone(L.rule)
	local deck = {}
	local m = R(6)
	for _ = 1, m do
		local id = table.remove(rpool, R(#rpool) + 1)
		local def = Catalog.Rule(id)
		if def then table.insert(deck, def) end
	end
	StagePoints.Clear()
	for _, a in L.anchor do
		if R(3) == 0 then continue end
		local ix = R(7)
		local iz = R(7)
		StagePoints.Set(a, Vector3.new((ix - 3) * 1.5, 0, (iz - 3) * 1.5))
	end
	local ready, deep, gate, blocked, insp = true, true, true, false, false
	local ordered = ""
	local program = NightProgram.new(day, slots, deck, extras, sequence, windows)
	local d = TensionDirector.new(program, day, restarts, NetCompat.NetRandom.new(seed))
	d.SightGated = R(2) == 0
	d.GazeTargetReportMode = R(2) == 0
	d.GazeTargetExitMode = R(2) == 0
	d.GazeTargetNearRadius = if R(2) == 0 then 3 else 0
	if R(3) ~= 0 then
		d.GazeTargetPosition = function(id)
			local at = table.find(L.gaze, id)
			if at == nil or id == "x" then return nil end
			return Vector3.new(at - 1, 0, 1)
		end
	end
	if R(2) == 0 then d.GazeTargetReady = function() return ready end end
	if R(2) == 0 then d.DeepInSpace = function() return deep end end
	if R(3) == 0 then d.EncounterGate = function() return gate end end
	if R(2) == 0 then d.ItemOrdered = function(id) return id == ordered end end
	if R(2) == 0 then d.FakeBlocked = function() return blocked end end
	if R(2) == 0 then d.InspectionPendingIn = function() return insp end end
	local evs = {}
	d.Emitted:Connect(function(e)
		table.insert(evs, `{e.Kind}:{e.Phase}:{e.SourceId}:{e.CueId}:{e.Space}:{e.Intensity}:{V(e.Point)}:{M(e.Duration)}:{e.Text}`)
	end)
	d.Missed:Connect(function(id) table.insert(evs, "MISS:" .. id) end)

	local minute = 0
	for i = 0, nOps - 1 do
		table.clear(evs)
		local op
		local pick = R(100)
		if pick < 45 or pick >= 97 then
			local dt = pick1(T_TICKS)
			local dm = pick1(T_MINS)
			if pick >= 97 then dt = 20 end
			minute = F(minute + dm)
			local hi = R(100)
			local aud = R(5)
			local cap = R(200) == 0
			op = `tick {M(dt)} {M(minute)} {hi} {aud} {B(cap)}`
			d:Tick(minute, dt, hi, aud, cap)
		elseif pick < 53 then
			local sp = pick1(T_SPACES)
			op = "enter " .. sp
			d:Observe(JudgeSignal.OfSpace(K.SpaceEntered, sp))
		elseif pick < 57 then
			local sp = pick1(T_SPACES)
			op = "exit " .. sp
			d:Observe(JudgeSignal.OfSpace(K.SpaceExited, sp))
		elseif pick < 61 then
			local enter = R(3) ~= 0
			local z = pick1(L.zone)
			op = `zone {B(enter)} {z}`
			d:Observe(JudgeSignal.Target(if enter then K.ZoneEntered else K.ZoneExited, z))
		elseif pick < 70 then
			local ix = R(11)
			local iz = R(11)
			local yaw = R(360)
			op = `pose {ix} {iz} {yaw}`
			d:Observe(JudgeSignal.Pose(Vector3.new((ix - 5) * F(0.9), 0, (iz - 5) * F(0.9)), yaw))
		elseif pick < 73 then
			local c = pick1(CHANNELS)
			op = "view " .. c
			d:Observe(JudgeSignal.CctvView(c, 0.5))
		elseif pick < 75 then
			local c = pick1(CHANNELS)
			op = "channel " .. c
			d:Observe(JudgeSignal.Channel(c))
		elseif pick < 81 then
			local t = pick1(L.gaze)
			local dt = pick1(T_SAMPLES)
			op = `gaze {t} {M(dt)}`
			d:Observe(JudgeSignal.Gaze(t, dt))
		elseif pick < 83 then
			local t = pick1(L.report)
			op = "reported " .. t
			d:NoteReported(t)
		elseif pick < 84 then
			local t = pick1(L.gaze)
			op = "hold " .. t
			d:NoteReportHold(t)
		elseif pick < 87 then
			local w = R(7)
			if w == 0 then ready = R(2) == 0
			elseif w == 1 then deep = R(2) == 0
			elseif w == 2 then gate = R(4) ~= 0
			elseif w == 3 then ordered = pick1(L.order)
			elseif w == 4 then blocked = R(4) == 0
			elseif w == 5 then insp = R(2) == 0
			else
				d.CctvPersonChannel = pick1(CHANNELS)
				d.CctvAnyChannel = R(4) == 0
				d.EmptyRoomChannel = pick1(CHANNELS)
			end
			op = `flag {w} {B(ready)}{B(deep)}{B(gate)}{ordered}{B(blocked)}{B(insp)}{d.CctvPersonChannel}{B(d.CctvAnyChannel)}{d.EmptyRoomChannel}`
		elseif pick < 90 then
			local id = pick1(L.enc)
			local runs = d:Runs()
			if #runs > 0 and R(3) ~= 0 then id = pick1(runs).Def.Id end
			local outside = R(2) == 0
			local ok
			if outside then ok = d:NotifySeenOutside(id) else ok = d:NotifySeen(id) end
			op = `seen {B(outside)} {id} {B(ok)}`
		elseif pick < 92 then
			local w = R(9)
			local enc = pick1(L.enc)
			local rid = pick1(L.rule)
			local ok = true
			if w == 0 then ok = d:ForceEncounter(enc)
			elseif w == 1 then ok = d:StartNow(enc)
			elseif w == 2 then ok = d:ForceFake(pick1(fakes))
			elseif w == 3 then ok = d:FireRuleNow(rid)
			elseif w == 4 then ok = d:EndRuleNow(rid)
			elseif w == 5 then
				local runs = d:Runs()
				if #runs > 0 then enc = pick1(runs).Def.Id end
				ok = d:CloseWindowNow(enc)
			elseif w == 6 then d:SkipPhase()
			elseif w == 7 then ok = d:ChainEncounter(enc)
			else
				local kind = R(7)
				local strength = R(6)
				d.Pacer:Impulse(kind, strength)
			end
			op = `debug {w} {enc} {rid} {B(ok)}`
		elseif pick < 93 then
			local f = ""
			if R(4) ~= 0 then f = pick1(fakes) end
			local at = F(minute + R(60))
			op = `wild {f} {M(at)}`
			d:SetWildcard(f, at)
		elseif pick < 94 then
			if R(3) == 0 then
				local rs = R(3)
				local from = math.max(0, math.floor(minute) - R(60))
				minute = from
				op = `reset {rs} {M(from)}`
				d:ResetToRest(rs, from)
			else
				op = "noop"
			end
		else
			local head = d:Head()
			op = "guide " .. (if head then head.Def.Id else "-")
			if head and head.GuidedAt < 0 then head.GuidedAt = d.Now end
		end

		local sig = {}
		while true do
			local q = d:TryDequeue()
			if q == nil then break end
			table.insert(sig, `{q.Kind}:{q.TargetId}:{V(q.Point)}`)
		end
		local p = d.Pacer
		local sb = {
			op, "#", table.concat(evs, " "), "#", table.concat(sig, " "), "#",
			`{M(d.Now)},{d.Mood},{d:Space()},{d:ExactSpace()},{d:FakesUsed()},{d:EncountersDone()},`,
			`{B(d:WildcardDone())}{B(d:ReportInterrupted())}{B(d:Busy())}{B(d:EncountersPending())},{d:Budget():Usage()},{M(d:Budget().QuietUntil)}`,
			`;{M(p.Intensity)},{M(p.Pressure)},{p.State},{M(p.Floor)},{M(p.Now)}`,
		}
		for _, r in d:Runs() do
			table.insert(sb, `|{r.Def.Id},{r.State},{M(r.PhaseEnds)},{r.FalseCount},{M(r.RetryAt)},{r.Waiting},`)
			table.insert(sb, `{B(r.Forced)}{B(r.Rearmed)}{B(r.CarriedOver)}{B(r.Overlay)}{B(r.Seen)}{B(r.ExitArmed)},{V(r.Point)},`)
			table.insert(sb, `{M(r.ConfrontMinute)},{M(r.DeepSince)},{M(r.PresentSince)},{M(r.OpenedAt)},{M(r.GuidedAt)},{M(r.ArmedAt)},{r.SeqWindow}`)
		end
		for _, r in d:RuleRuns() do
			table.insert(sb, `/{r.Script.RuleId},{B(r.Running)}{B(r.Done)},{M(r.EndsAt)},{r.SentCue},{M(r.FiredMinute)},{M(r.NeedDwell)}`)
		end
		sink(i, table.concat(sb))
	end
end

local function suiteGolden()
	local L = lists()
	local at, bad = 0, 0
	local started = os.clock()
	for seed = 1, G.seeds do
		local chunk = {}
		runSeed(L, seed, G.ops, function(i, s)
			if seed == 1 and G.head[i + 1] and bad == 0 and s ~= G.head[i + 1] then
				bad += 1
				table.insert(lines, `첫 어긋남 seed 1 op {i}\n  got={s}\n  exp={G.head[i + 1]}`)
			end
			table.insert(chunk, s)
			table.insert(chunk, "\n")
			if i % 20 == 19 then
				at += 1
				local h = H(table.concat(chunk))
				check(`golden/seed {seed} op {i - 19}~{i}`, h == G.h[at])
				table.clear(chunk)
			end
		end)
		if os.clock() - started > 2 then
			task.wait()
			started = os.clock()
		end
	end
	eq("golden/해시 수", at, #G.h)
	StagePoints.Clear()
end

-- 어긋난 곳을 볼 때: 그 편성의 from~to 연산 정규화 문자열.
local function trace(seed, from, to)
	local out = {}
	runSeed(lists(), seed, to + 1, function(i, s)
		if i >= from then table.insert(out, i .. " " .. s) end
	end)
	StagePoints.Clear()
	return out
end

-- ── 2. 대본 데이터 ─────────────────────────────────────
local function suiteDump()
	check("dump/조우 대본", #EncounterScripts.All > 0)
	check("dump/수칙 단서 대본", #EncounterScripts.RuleTriggers > 0)
	for _, s in EncounterScripts.All do
		check("dump/조우 정의 " .. s.Id, Catalog.Encounter(s.Id) ~= nil)
	end
	for _, s in EncounterScripts.RuleTriggers do
		check("dump/수칙 정의 " .. s.RuleId, Catalog.Rule(s.RuleId) ~= nil)
	end
	eq("dump/없는 조우", EncounterScripts.Find("000000"), nil)
end

-- ── 3. NightRun 연결(손 시나리오) ─────────────────────────
local function newRun(day, corpseOnReport)
	local clock = {v = 0}
	local run = NightRun.new(nil, 77)
	run.CorpseOnReport = corpseOnReport == true
	local events, cues = {}, {}
	run.Bus.DirectionEmitted:Connect(function(e) table.insert(events, e) end)
	run.Send = function(self, signal) -- 판정에 들어가는 단서를 엿본다
		if signal.Kind == K.CueStarted or signal.Kind == K.SequenceEnded then table.insert(cues, signal) end
		NightRun.Send(self, signal)
	end
	run:BeginNight(day, function() return clock.v end)
	return run, events, cues, clock
end

local function has(events, kind, phase, source)
	for _, e in events do
		if e.Kind == kind and (phase == nil or e.Phase == phase) and (source == nil or e.SourceId == source) then return true end
	end
	return false
end

local function sentCue(cues, kind, cueId)
	for _, s in cues do
		if s.Kind == kind and string.split(s.TargetId, "@")[1] == cueId then return true end
	end
	return false
end

local function suiteNightRun()
	for day = 1, 5 do
		local run = newRun(day)
		local t = run.Tension
		check(`run/{day}일차 디렉터`, t ~= nil)
		if t == nil then continue end
		local expected = 0
		for _, s in run.Program.Slots do
			if EncounterScripts.Find(s.Encounter.Id) then expected += 1 end
		end
		for _, e in run.Program.Extras do
			if EncounterScripts.Find(e.Id) then expected += 1 end
		end
		eq(`run/{day}일차 조우 수`, #t:Runs(), expected)
		eq(`run/{day}일차 순차`, t.Sequential, run.Program:Sequential())
		eq(`run/{day}일차 남은 조우`, run:EncountersPending(), expected > 0)
		if expected > 0 then check(`run/{day}일차 조기 퇴근 막힘`, not run:CanEndShiftEarly()) end

		-- 편성된 조우를 하나씩 강제해 판정 단서가 NightRun:Send까지 가는지.
		local ids = {}
		for _, r in t:Runs() do table.insert(ids, r.Def.Id) end
		for _, id in ids do
			local script = EncounterScripts.Find(id)
			local run2, events, cues = newRun(day)
			check(`run/{day} {id} 강제`, run2:DebugForceEncounter(id))
			for _ = 1, 4 do
				if has(events, Kind.Encounter, Phase.Result, id) then break end
				run2:DebugSkipDirectionPhase()
			end
			check(`run/{day} {id} 대면`, has(events, Kind.Encounter, Phase.Confront, id))
			check(`run/{day} {id} 결과`, has(events, Kind.Encounter, Phase.Result, id))
			if script.Cue ~= "" then
				check(`run/{day} {id} 단서`, sentCue(cues, K.CueStarted, script.Cue))
				check(`run/{day} {id} 끝 단서`, sentCue(cues, K.SequenceEnded, script.Cue))
			end
		end

		-- 덱의 수칙 단서.
		for _, rule in run.Program.Deck do
			local script = EncounterScripts.FindRuleTrigger(rule.Id)
			if script == nil then continue end
			local run2, events, cues = newRun(day)
			check(`run/{day} {rule.Id} 수칙 단서`, run2:DebugFireRuleCue(rule.Id))
			check(`run/{day} {rule.Id} 알림`, has(events, Kind.RuleCue, nil, rule.Id))
			check(`run/{day} {rule.Id} 판정 입력`, sentCue(cues, K.CueStarted, script.Cue))
		end
	end

	-- 판정 시간대에는 디렉터가 낸 단서가 수칙 판정기를 발동시킨다.
	do
		local triggered = {}
		for day = 1, 5 do
			local probe = newRun(day)
			for _, rule in probe.Program.Deck do
				local script = EncounterScripts.FindRuleTrigger(rule.Id)
				if script == nil then continue end
				local run, _, _, clock = newRun(day)
				clock.v = 90
				run:Send(JudgeSignal.OfSpace(K.SpaceEntered, script.Space))
				run:DebugFireRuleCue(rule.Id)
				for _, j in run.Final:Judges() do
					if j.Triggered then triggered[rule.Id] = true end
				end
			end
		end
		check("run/단서 → 수칙 판정 발동", next(triggered) ~= nil)
		local ids = {}
		for id in triggered do table.insert(ids, id) end
		table.sort(ids)
		table.insert(lines, "참고 판정 발동 수칙: " .. table.concat(ids, " "))
	end

	-- 자동 연출을 끄면 스스로 걸지 않는다.
	do
		local run, events, _, clock = newRun(2)
		run.DirectorAutoRun = false
		for _, sp in {Space.Corridor, Space.Toilet, Space.Library, Space.ScienceRoom, Space.Classroom_1_3} do
			run:Send(JudgeSignal.OfSpace(K.SpaceEntered, sp))
			clock.v += 20
			for _ = 1, 120 do run:Tick(0.5) end
		end
		check("run/자동 끔", not has(events, Kind.Encounter) and not has(events, Kind.FakeScare) and not has(events, Kind.RuleCue))
	end

	-- 붙잡히면 진행 중인 조우를 거둔다.
	do
		local run, events = newRun(2)
		local id = run.Tension:Runs()[1].Def.Id
		run:DebugForceEncounter(id)
		run.Axes:Apply(A.Auditory, 100, "test", Space.Corridor)
		run:Tick(0.5)
		check("run/붙잡힘 중단", has(events, Kind.Encounter, Phase.Aborted, id))
		run:Send(JudgeSignal.Pose(Vector3.zero, 0)) -- 밤 닫기는 신호·판정 중 Tick에서(유니티와 같음)
		check("run/붙잡힘 뒤 강제 거절", not run:DebugForceEncounter(id))
	end

	-- 보고 키 홀드 → 디렉터(사다리 보고 도중 시체 낙하)
	do
		local run = newRun(2, true)
		check("run/보고 방아쇠 켬", run.Tension.GazeTargetReportMode)
		run:NoteReportHold("135009") -- 사다리
		check("run/보고 홀드 전달", run.Tension._reportHoldId == "inspect.C-3", run.Tension._reportHoldId)
		run:NoteReportHold("")
		check("run/포커스 없는 홀드 무시", run.Tension._reportHoldId == "inspect.C-3")
		check("run/평소에는 보고 중단 아님", not run:ReportInterrupted())
		run.Tension._reportInterruptUntil = run.Tension.Now + 1
		check("run/낙하 중 보고 중단", run:ReportInterrupted())
		check("run/끄면 옛 방식", not newRun(2).Tension.GazeTargetReportMode)
	end

	-- 104차 그날의 빈 칸(유니티 NightRun.Direction.cs PlanWildcard): 1일차 없음 · 고정 편성 밤 01:00 + 0~390174분 · 최고 감각 축 후보 · 재시작 유지.
	do
		local W = require(Shared.CoreData).Encounter.Wildcard
		local call1 = require(Shared.NightClock).Call1
		local function inPool(id, axis)
			for _, f in NightRun.WildcardPool(axis) do if f == id then return true end end
			return false
		end
		for day = 1, 5 do
			local t = newRun(day).Tension
			if t == nil then continue end
			local want = W.ByDay[day] and t.Sequential
			eq(`wildcard/{day}일차 걸림`, t.Wildcard ~= "", want)
			if want then
				check(`wildcard/{day}일차 후보(동점 → 청각)`, inPool(t.Wildcard, A.Auditory), t.Wildcard)
				check(`wildcard/{day}일차 시각`, t._wildcardAt >= call1 and t._wildcardAt <= call1 + W.Window, tostring(t._wildcardAt))
			end
		end
		check("wildcard/1일차 DT 없음", W.ByDay[1] == false)
		eq("wildcard/조도 후보", NightRun.WildcardPool(A.Illuminance)[1], "fake.flashlight.flicker")

		local run = newRun(2)
		eq("wildcard/동점은 청각", run:HighestSensory(), A.Auditory)
		run.Axes:Apply(A.Layout, 20, "test", Space.None)
		run.Axes:Apply(A.Illuminance, 20, "test", Space.None)
		eq("wildcard/동점은 조도 > 배치", run:HighestSensory(), A.Illuminance)
		run.Axes:Apply(A.Layout, 10, "test", Space.None)
		eq("wildcard/최고 축 배치", run:HighestSensory(), A.Layout)
		for i = 1, 8 do
			run:_planWildcard()
			check(`wildcard/배치 후보 {i}`, inPool(run.Tension.Wildcard, A.Layout), run.Tension.Wildcard)
		end

		local run2 = newRun(2)
		local t2 = run2.Tension
		local id, at = t2.Wildcard, t2._wildcardAt
		check("wildcard/재시작 전 걸림", t2.Sequential and id ~= "")
		run2.Axes:Apply(A.Auditory, 100, "test", Space.None)
		run2:_closeIfCaptured()
		local r = run2:RestartAfterCapture()
		check("wildcard/재시작함", r.Restarts == 1, tostring(r.Restarts))
		check("wildcard/재시작해도 같은 디렉터", run2.Tension == t2)
		check("wildcard/재시작해도 빈 칸 유지", t2.Wildcard == id and t2._wildcardAt == at and not t2:WildcardDone(), `{t2.Wildcard} {t2._wildcardAt}`)
	end
end

-- ── 4. 층 규칙 ─────────────────────────────────────────
local function suitePurity()
	for _, mod in {Shared.EncounterScripts, Server.TensionDirector, Server.TensionPacer, Server.SurpriseBudget, Server.StagePoints, Server.NightRunDirection} do
		local src = mod.Source
		for svc in string.gmatch(src, 'GetService%(%s*["\'](%w+)["\']%s*%)') do
			check("purity/" .. mod.Name, svc == "ReplicatedStorage", "허용 안 되는 서비스 " .. svc)
		end
		check("purity/" .. mod.Name .. "/workspace", not string.find(src, "workspace", 1, true) and not string.find(src, "Workspace", 1, true))
	end
end

local TensionTests = {trace = trace}

function TensionTests.run()
	pass, fail, lines = 0, 0, {}
	for _, s in {{"golden", suiteGolden}, {"dump", suiteDump}, {"nightrun", suiteNightRun}, {"purity", suitePurity}} do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `TensionTests: 통과 {pass} · 실패 {fail}`)
	return {pass = pass, fail = fail, lines = lines}
end

return TensionTests
