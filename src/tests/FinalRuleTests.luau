-- 수칙 판정 테스트(P3-3a 11장 + P3-3b 21장 = golden2). 유니티 FinalRuleBook + 이식된 판정기를 시드 4 × 1~3일차 × 연산 300개로 돌린 골든(CoreGolden.inspection.finalRules)과 비교한다.
-- 연산마다 정규화 문자열(연산 # 정산 이벤트 # 축 값·잠금 # 판정기 방아쇠·위반 # 기록 수·판정 시계·공간·공간 일련번호)의 해시 6자리를 잇는다. Reason 문자열은 해시에서 뺀다.
-- 손으로 쓴 시나리오(C6 일차별 시간 · K3 쉼 · 스냅샷)와 덤프 값 점검도 함께 돈다.
-- 새 Core 테스트는 Play 서버에서 돌린다(편집 모드 require 캐시가 낡을 수 있다): require(game.ServerStorage.DevTools.FinalRuleTests).run() → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared = RS.Shared.Core
local Server = SSS.Core
local G = require(script.Parent.CoreGolden).inspection.finalRules

local Vocabulary = require(Shared.Vocabulary)
local JudgeSignal = require(Shared.JudgeSignal)
local Catalog = require(Shared.ProgramCatalog)
local F32 = require(Shared.F32)
local CoreData = require(Shared.CoreData)
local EventBus = require(Server.EventBus)
local FearAxisSystem = require(Server.FearAxisSystem)
local FinalRuleBook = require(Server.FinalRuleBook)
local FinalJudges = require(Shared.FinalJudges)

local K, Space, Src = Vocabulary.SignalKind, Vocabulary.SpaceId, Vocabulary.ActionSource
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

local PORTED = {"110002", "110008", "110010", "110012", "110030", "110031", "110033", "110034", "110035", "110032", "110036"}
local SIG_SPACES = {Space.Corridor, Space.Classroom, Space.Classroom_1_1, Space.SecurityRoom, Space.Library, Space.ScienceRoom}
local TICKS = {{"0.016", 0.016}, {"0.05", 0.05}, {"0.1", 0.1}, {"0.5", 0.5}, {"1", 1}, {"2.5", 2.5}, {"7", 7}, {"0", 0}, {"-0.1", -0.1}, {"12", 12}, {"30", 30}, {"62", 62}, {"76", 76}}
local CUES = {"cue.redlight", "cue.glass", "cue.emptyroom@ch1", "cue.emptyroom", "cue.phone.ring"}
local DOORS = {"door.a", "door.b"}
local CHANS = {"ch1", "ch2"}

local function newBook(day, ids)
	local deck = {}
	for _, id in ids do table.insert(deck, Catalog.Rule(id)) end
	local axes = FearAxisSystem.new(EventBus.new())
	return FinalRuleBook.new(deck, axes, day), axes
end

local function flags(book)
	local out = {}
	for _, j in book:Judges() do
		table.insert(out, (if j.Triggered then "1" else "0") .. (if j.Violated then "1" else "0"))
	end
	return table.concat(out)
end

-- 한 시나리오(유니티 골든 8절과 같은 연산 순서). 반환: 해시 이어 붙인 문자열, 첫 연산들의 정규화 문자열(디버그).
local function runScenario(seed, day, nOps, wantHead)
	st = seed * 7919 + 13 + day * 101
	local book, fe = newBook(day, PORTED)
	book.Anchor = function(id) return if id == "rule.S1.center" then Vector3.new(1, 0, 2) else nil end
	local paused, judging = false, true
	book.World.DwellPaused = function() return paused end
	local evs = {}
	book.Settled:Connect(function(r)
		table.insert(evs, `S:{r.RuleId}:{r.Outcome}:{r.Axis}:{r.Delta}`)
	end)
	local saved = nil
	local chunk, head = {}, {}
	for i = 0, nOps - 1 do
		table.clear(evs)
		local op, sg, tab = "", nil, false
		local pick = R(100)
		if pick < 33 then
			local t = TICKS[R(#TICKS) + 1]
			op = "tick " .. t[1]
			sg = JudgeSignal.Tick(F(t[2]))
		elseif pick < 43 then
			local sp = SIG_SPACES[R(#SIG_SPACES) + 1]
			op = "enter " .. sp
			sg = JudgeSignal.OfSpace(K.SpaceEntered, sp)
		elseif pick < 50 then
			local sp = SIG_SPACES[R(#SIG_SPACES) + 1]
			op = "exit " .. sp
			sg = JudgeSignal.OfSpace(K.SpaceExited, sp)
		elseif pick < 55 then
			local on = R(2) == 0
			op = "flash " .. (if on then 1 else 0)
			sg = JudgeSignal.Flashlight(on)
		elseif pick < 60 then
			local on = R(2) == 0
			op = "run " .. (if on then 1 else 0)
			sg = JudgeSignal.Run(on)
		elseif pick < 64 then
			local on = R(2) == 0
			op = "tab " .. (if on then 1 else 0)
			sg = JudgeSignal.Tab(on)
			tab = true
		elseif pick < 72 then
			local ix = R(6)
			local iz = R(3)
			local yaw = R(360)
			op = `pose {ix} {iz} {yaw}`
			sg = JudgeSignal.Pose(Vector3.new(F(ix * F(0.025)), 0, F(iz * F(0.02))), yaw)
		elseif pick < 79 then
			local c = CUES[R(#CUES) + 1]
			op = "cue " .. c
			sg = JudgeSignal.Cue(c, Vector3.zero)
		elseif pick < 84 then
			local c = CUES[R(#CUES) + 1]
			op = "cueend " .. c
			sg = JudgeSignal.CueEnd(c)
		elseif pick < 87 then
			op = "phone"
			sg = JudgeSignal.PhoneAnswer()
		elseif pick < 90 then
			local d = DOORS[R(#DOORS) + 1]
			op = "dooropen " .. d
			sg = JudgeSignal.Target(K.DoorAutoOpenObserved, d)
		elseif pick < 93 then
			local d = DOORS[R(#DOORS) + 1]
			local close = R(3) ~= 0
			local byPlayer = R(4) ~= 0
			op = `doorcmd {d} {if close then 1 else 0} {if byPlayer then 1 else 0}`
			sg = JudgeSignal.DoorCommand(d, close, if byPlayer then Src.Player else Src.Direction)
		elseif pick < 96 then
			local c = CHANS[R(#CHANS) + 1]
			local t = TICKS[R(7) + 1]
			op = `cctv {c} {t[1]}`
			sg = JudgeSignal.CctvView(c, F(t[2]))
		elseif pick < 97 then
			judging = not judging
			op = "judging " .. (if judging then 1 else 0)
		elseif pick < 98 then
			paused = not paused
			op = "paused " .. (if paused then 1 else 0)
		elseif pick < 99 then
			local w = R(4)
			if w == 0 then
				saved = book:CaptureState()
				op = "capture"
			elseif w == 1 then
				if saved ~= nil then book:RestoreState(saved) end
				op = "restore"
			elseif w == 2 then
				op = "endnight"
				book:EndNight()
			else
				local rid = PORTED[R(#PORTED) + 1]
				local dl = R(5)
				op = `keepreward {rid} {dl}`
				book:SetKeepReward(rid, dl, "r")
			end
		else
			local w = R(2)
			local rid = PORTED[R(#PORTED) + 1]
			if w == 0 then
				op = `mark {rid} {if book:MarkTriggered(rid) then 1 else 0}`
			else
				local v = R(2) == 0
				op = `note {rid} {if v then 1 else 0}`
				book:NoteExternal(rid, v, "n")
			end
		end
		if sg then
			if tab then
				book:Dispatch(sg, false)
			else
				fe.SoftCap = if judging then nil else 95
				fe:BeginFrame()
				book:Dispatch(sg, judging)
				fe:EndFrame()
				fe.SoftCap = nil
			end
		end
		local text = `{op}#{table.concat(evs, " ")}#v={fe:GetValue(0)},{fe:GetValue(1)},{fe:GetValue(2)},{fe:GetValue(3)};lk={if fe.IsLocked then 1 else 0}#{flags(book)}#{#book:Results()},{book.World.NowMs},{book.World.Space},{book.World.SpaceSerial}`
		table.insert(chunk, H(text))
		if wantHead and i < 14 then table.insert(head, text) end
	end
	return table.concat(chunk), head, book
end

local function suiteGolden()
	eq("golden/시나리오 수", #G.h, 12)
	for idx, m in G.meta do
		local got, head = runScenario(m.seed, m.day, m.n, m.seed == 1 and m.day == 3)
		local exp = G.h[idx]
		if got == exp then
			check("golden", true)
		else
			-- 처음 어긋난 연산 번호를 알려 준다.
			local first = 0
			for i = 1, m.n do
				if string.sub(got, (i - 1) * 6 + 1, i * 6) ~= string.sub(exp, (i - 1) * 6 + 1, i * 6) then first = i break end
			end
			check(`golden/seed{m.seed} day{m.day}`, false, `첫 불일치 연산 #{first}`)
		end
	end
	local _, head = runScenario(1, 3, 300, true)
	for i, text in head do
		eq("golden/head " .. i, text, G.head[i])
	end
end

-- ── P3-3b 골든(유니티 골든 11절): 공간 묶음 6 × 시드 8. 연산 순서가 덤프와 같아야 한다 ──
local G2_DECK = {
	{"110001", "110002", "110003", "110004", "110037"}, {"110006", "110007"}, {"110011", "110012", "110013", "110014", "110015"},
	{"110016", "110017", "110019", "110021", "110014"}, {"110022", "110023", "110024", "110025", "110027", "110028"}, {"110029", "110031", "110033"},
}
local G2_SPACES = {
	{Space.Corridor, Space.Classroom, Space.Library}, {Space.Classroom, Space.Classroom_1_1, Space.Corridor},
	{Space.ScienceRoom, Space.Corridor, Space.Toilet}, {Space.Toilet, Space.Corridor, Space.ScienceRoom},
	{Space.Library, Space.Library, Space.Corridor}, {Space.SecurityRoom, Space.SecurityRoom, Space.Corridor},
}
local G2_CUES = {
	{"cue.footsteps", "cue.voice", "cue.follow", "cue.follow.turn", "cue.follow.turn"},
	{"cue.boy.seated", "cue.bell.start", "cue.bell"},
	{"cue.glass", "cue.blackout.science", "cue.blackout.toilet", "cue.hallend"},
	{"cue.flush", "cue.stall.occupied@toilet.stall2", "cue.stall.occupied", "cue.girl.stall", "cue.blackout.toilet"},
	{"cue.pages", "cue.yellowface"},
	{"cue.cctvperson@cctv.ch3", "cue.phone.ring"},
}
local G2_TARGETS = {
	{"x"}, {"rule.C2.boy", "x"}, {"rule.S3.model", "rule.S3.model", "x"},
	{"rule.T4.girl", "rule.T7.mirror", "rule.T7.mirror", "x"}, {"rule.L3.face", "x"}, {"x"},
}
local G2_ZONES = {"toilet.stall1", "toilet.stall2"}
local G2_TICKS = {{"0.05", 0.05}, {"0.1", 0.1}, {"0.1", 0.1}, {"0.5", 0.5}, {"1", 1}, {"2.5", 2.5}, {"7", 7}, {"0", 0}, {"-0.1", -0.1}}
local G2_SAMPLES = {{"0.1", 0.1}, {"0.5", 0.5}, {"1", 1}}
local G2_ANCHORS = {
	["rule.H1.object"] = Vector3.new(3, 0, 0), ["rule.L1.shelf"] = Vector3.new(0, 0, 3),
	["rule.L4.box"] = Vector3.new(-3, 0, 0), ["rule.S1.center"] = Vector3.new(1, 0, 2),
}

local function farPoint(ix, iz)
	return Vector3.new(F((ix - 5) * F(0.7)), 0, F((iz - 3) * F(0.7)))
end

local function pick1(list) return list[R(#list) + 1] end

local function runScenario2(group, seed, nOps)
	st = seed * 7919 + 13 + group * 1009
	local book, fe = newBook(3, G2_DECK[group])
	book.Anchor = function(id) return G2_ANCHORS[id] end
	local spaces, cues, targets = G2_SPACES[group], G2_CUES[group], G2_TARGETS[group]
	local judging = true
	local evs = {}
	book.Settled:Connect(function(r) table.insert(evs, `S:{r.RuleId}:{r.Outcome}:{r.Axis}:{r.Delta}`) end)
	book.ReverseReportArmed:Connect(function(item) table.insert(evs, "RR:" .. item) end)
	book.EncounterRequested:Connect(function(enc) table.insert(evs, "ER:" .. enc) end)
	local saved = nil
	local chunk, head = {}, {}
	for i = 0, nOps - 1 do
		table.clear(evs)
		local op, sg = "", nil
		local pick = if i == nOps - 1 then 100 else R(100)
		if pick < 28 then
			local t = pick1(G2_TICKS)
			op = "tick " .. t[1]
			sg = JudgeSignal.Tick(F(t[2]))
		elseif pick < 36 then
			local sp = pick1(spaces)
			op = "enter " .. sp
			sg = JudgeSignal.OfSpace(K.SpaceEntered, sp)
		elseif pick < 41 then
			local sp = pick1(spaces)
			op = "exit " .. sp
			sg = JudgeSignal.OfSpace(K.SpaceExited, sp)
		elseif pick < 46 then
			local on = R(2) == 0
			op = "flash " .. (if on then 1 else 0)
			sg = JudgeSignal.Flashlight(on)
		elseif pick < 57 then
			local mode = R(2)
			local p
			if mode == 0 then
				local ix = R(6)
				local iz = R(3)
				p = Vector3.new(F(ix * F(0.025)), 0, F(iz * F(0.02)))
				op = `pose0 {ix} {iz}`
			else
				local ix = R(11)
				local iz = R(9)
				p = farPoint(ix, iz)
				op = `pose1 {ix} {iz}`
			end
			local yaw = R(360)
			op ..= " " .. yaw
			sg = JudgeSignal.Pose(p, yaw)
		elseif pick < 67 then
			local c = pick1(cues)
			local ix = R(11)
			local iz = R(9)
			op = `cue {c} {ix} {iz}`
			sg = JudgeSignal.Cue(c, farPoint(ix, iz))
		elseif pick < 73 then
			local c = pick1(cues)
			op = "cueend " .. c
			sg = JudgeSignal.CueEnd(c)
		elseif pick < 80 then
			local t = pick1(targets)
			local d = pick1(G2_SAMPLES)
			op = `gaze {t} {d[1]}`
			sg = JudgeSignal.Gaze(t, F(d[2]))
		elseif pick < 87 then
			local t = pick1(targets)
			local d = pick1(G2_SAMPLES)
			op = `beam {t} {d[1]}`
			sg = JudgeSignal.Beam(t, F(d[2]))
		elseif pick < 89 then
			local isEnter = R(2) == 0
			local z = pick1(G2_ZONES)
			op = `zone {if isEnter then 1 else 0} {z}`
			sg = JudgeSignal.Target(if isEnter then K.ZoneEntered else K.ZoneExited, z)
		elseif pick < 90 then
			local t = pick1(targets)
			op = "caught " .. t
			sg = JudgeSignal.Target(K.EncounterCaught, t)
		elseif pick < 91 then
			op = "cctvleft"
			sg = JudgeSignal.CctvLeft()
		elseif pick < 92 then
			op = "phone"
			sg = JudgeSignal.PhoneAnswer()
		elseif pick < 93 then
			local pt = R(80)
			op = "pitch " .. pt
			sg = JudgeSignal.Pitch(pt)
		elseif pick < 94 then
			local d = pick1(DOORS)
			op = "dooropen " .. d
			sg = JudgeSignal.Target(K.DoorAutoOpenObserved, d)
		elseif pick < 95 then
			local d = pick1(DOORS)
			op = "doorclose " .. d
			sg = JudgeSignal.DoorCommand(d, true, Src.Player)
		elseif pick < 96 then
			judging = R(4) ~= 0
			op = "judging " .. (if judging then 1 else 0)
		elseif pick < 97 then
			if R(2) == 0 then
				saved = book:CaptureState()
				op = "capture"
			else
				if saved ~= nil then book:RestoreState(saved) end
				op = "restore"
			end
		elseif pick < 100 then
			fe:Restore(0, 0, 0, 0)
			op = "relax"
		else
			op = "endnight"
			book:EndNight()
		end
		if sg then
			fe.SoftCap = if judging then nil else 95
			fe:BeginFrame()
			book:Dispatch(sg, judging)
			fe:EndFrame()
			fe.SoftCap = nil
		end
		local text = `{op}#{table.concat(evs, " ")}#v={fe:GetValue(0)},{fe:GetValue(1)},{fe:GetValue(2)},{fe:GetValue(3)};lk={if fe.IsLocked then 1 else 0}#{flags(book)}#{#book:Results()},{book.World.NowMs},{book.World.Space},{book.World.SpaceSerial}`
		table.insert(chunk, H(text))
		if i < 14 then table.insert(head, text) end
	end
	return table.concat(chunk), head
end

local function suiteGolden2()
	local G2 = require(script.Parent.CoreGolden).inspection.finalRules2
	eq("golden2/시나리오 수", #G2.h, 48)
	for idx, m in G2.meta do
		local got, head = runScenario2(m.group, m.seed, m.n)
		local exp = G2.h[idx]
		if got == exp then
			check("golden2", true)
		else
			local first = 0
			for i = 1, m.n do
				if string.sub(got, (i - 1) * 6 + 1, i * 6) ~= string.sub(exp, (i - 1) * 6 + 1, i * 6) then first = i break end
			end
			check(`golden2/group{m.group} seed{m.seed}`, false, `첫 불일치 연산 #{first}`)
		end
		if idx == 1 then
			for i, text in head do eq("golden2/head " .. i, text, G2.head[i]) end
		end
	end
	-- 사용 중인 수칙은 모두 판정기가 있고, 폐기 수칙은 없다.
	for _, r in CoreData.Program.Rules do
		local made = FinalJudges.Create(Catalog.Rule(r.Id), 3) ~= nil
		check("ported/" .. r.Id, made ~= Catalog.IsRetired(r.Id))
	end
end

-- ── 덤프 값 ───────────────────────────────────────────
local function suiteDump()
	local P = CoreData.Program
	eq("dump/C6 일차별 게임 분", Catalog.ClassroomDwellGameMinutes, 24)
	local exp = {90, 75, 60, 60, 60}
	for d = 1, 5 do
		eq("dump/C6 실제 초 " .. d .. "일차", Catalog.ClassroomDwellRealSecondsFor(d), exp[d])
	end
	eq("dump/배속 배열 길이", #P.GameSecondsPerRealByDay, 5)
	for id, v in {["110008"] = {"Judge_Time", 1.5}, ["110012"] = {"Judge_Time", 5}, ["110030"] = {"Judge_Time", 3}, ["110031"] = {"Judge_Time", 45}, ["110034"] = {"Judge_Time", 1}, ["110035"] = {"Judge_Dist", 0.04}} do
		eq("dump/" .. id .. " " .. v[1], Catalog.Judge(id, v[1]), F(v[2]))
	end
	check("dump/없는 값은 오류", not pcall(Catalog.Judge, "110008", "Judge_Dist"))
	local defs = {Catalog.Rule("110024"), Catalog.Rule("110001")}
	check("dump/위협 표식", defs[1] ~= nil and defs[1].IsThreat == true)
	check("dump/일반 표식", defs[2] ~= nil and defs[2].IsThreat == false)
end

-- ── 손으로 쓴 시나리오 ────────────────────────────────
local function tickFor(book, axes, seconds, step)
	local n = math.floor(seconds / step + 0.5)
	for _ = 1, n do
		axes:BeginFrame()
		book:Dispatch(JudgeSignal.Tick(F(step)), true)
		axes:EndFrame()
	end
end
local function enter(book, axes, sp)
	axes:BeginFrame()
	book:Dispatch(JudgeSignal.OfSpace(K.SpaceEntered, sp), true)
	axes:EndFrame()
end

local function suiteHand()
	-- C6: 3일차 60초 — 59초는 무사, 61초에 위반(일반 수칙은 한 번)
	do
		local book, axes = newBook(3, {"110010"})
		enter(book, axes, Space.Classroom)
		tickFor(book, axes, 59, 1)
		eq("hand/C6 59초 무사", #book:Results(), 0)
		tickFor(book, axes, 2, 1)
		eq("hand/C6 위반 기록", #book:Results(), 1)
		eq("hand/C6 델타 12", axes:GetValue(book:Results()[1].Axis), 12)
		tickFor(book, axes, 130, 1)
		eq("hand/C6 일반 수칙은 한 번만", #book:Results(), 1)
	end
	-- C6: 1일차는 90초
	do
		local book, axes = newBook(1, {"110010"})
		enter(book, axes, Space.Classroom)
		tickFor(book, axes, 80, 1)
		eq("hand/C6 1일차 80초 무사", #book:Results(), 0)
		tickFor(book, axes, 11, 1)
		eq("hand/C6 1일차 91초 위반", #book:Results(), 1)
	end
	-- K3: 쉬는 동안은 세지 않는다
	do
		local book, axes = newBook(3, {"110031"})
		local paused = true
		book.World.DwellPaused = function() return paused end
		enter(book, axes, Space.SecurityRoom)
		tickFor(book, axes, 100, 1)
		eq("hand/K3 쉬는 동안 무사", #book:Results(), 0)
		paused = false
		tickFor(book, axes, 44, 1)
		eq("hand/K3 44초 무사", #book:Results(), 0)
		tickFor(book, axes, 2, 1)
		eq("hand/K3 46초 위반", #book:Results(), 1)
	end
	-- 스냅샷: 복원하면 결과가 줄고 방아쇠·위반이 돌아온다. NowMs·World는 그대로, Running=false
	do
		local book, axes = newBook(3, {"110034"})
		book.World.Running = true
		enter(book, axes, Space.Corridor)
		local snap = book:CaptureState()
		axes:BeginFrame()
		book:Dispatch(JudgeSignal.Run(true), true)
		axes:EndFrame()
		tickFor(book, axes, 2, 0.5)
		eq("hand/G1 위반", #book:Results(), 1)
		local nowMs = book.World.NowMs
		book:RestoreState(snap)
		eq("hand/복원 결과 잘림", #book:Results(), 0)
		eq("hand/복원 위반 되돌림", book:Judges()[1].Violated, false)
		eq("hand/복원 NowMs 유지", book.World.NowMs, nowMs)
		eq("hand/복원 Running 끔", book.World.Running, false)
	end
	-- 판정 정지: 상태만 갱신
	do
		local book, axes = newBook(3, {"110034"})
		axes:BeginFrame()
		book:Dispatch(JudgeSignal.OfSpace(K.SpaceEntered, Space.Corridor), false)
		book:Dispatch(JudgeSignal.Run(true), false)
		book:Dispatch(JudgeSignal.Tick(F(5)), false)
		axes:EndFrame()
		eq("hand/정지 중 공간 갱신", book.World.Space, Space.Corridor)
		eq("hand/정지 중 시계 안 감", book.World.NowMs, 0)
		eq("hand/정지 중 판정 안 함", #book:Results(), 0)
	end
	-- 밤 종료 준수 +2 (방아쇠가 왔고 위반이 없는 일반 수칙)
	do
		local book, axes = newBook(3, {"110034"})
		enter(book, axes, Space.Corridor)
		tickFor(book, axes, 1, 0.5)
		book:EndNight()
		local r = book:Results()
		eq("hand/준수 기록", #r, 1)
		eq("hand/준수 종류", r[1] and r[1].Outcome, FinalRuleBook.Outcome.Complied)
		eq("hand/준수 신뢰 +2", axes:GetValue(3), 2)
	end
end

local function suitePurity()
	for _, mod in {Shared.FinalJudges, Shared.FinalCues, Shared.SampleStreak, Shared.ProgramCatalog, Server.FinalRuleBook} do
		local src = mod.Source
		for svc in string.gmatch(src, 'GetService%(%s*["\'](%w+)["\']%s*%)') do
			check("purity/" .. mod.Name, svc == "ReplicatedStorage", "허용 안 되는 서비스 " .. svc)
		end
		check("purity/" .. mod.Name .. "/workspace", not string.find(src, "workspace", 1, true) and not string.find(src, "Workspace", 1, true))
	end
end

local FinalRuleTests = {}

function FinalRuleTests.run()
	pass, fail, lines = 0, 0, {}
	for _, s in {{"golden", suiteGolden}, {"golden2", suiteGolden2}, {"dump", suiteDump}, {"hand", suiteHand}, {"purity", suitePurity}} do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `FinalRuleTests: 통과 {pass} · 실패 {fail}`)
	return {pass = pass, fail = fail, lines = lines}
end

return FinalRuleTests
