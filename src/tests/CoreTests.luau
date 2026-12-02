-- P1 Core 골든 테스트. 유니티 Core를 같은 연산으로 돌린 정규화 문자열의 FNV-1a 24비트 해시와 비교한다.
-- 실행: require(game.ServerStorage.DevTools.CoreTests).run()  → {pass, fail, lines}
-- 어긋나면 첫 어긋난 연산 번호와 Luau 쪽 정규화 문자열을 낸다. 유니티 쪽은 tools/nightduty_rbx_coregolden.cs의 RunFear 등으로 같은 연산을 다시 돌려 본다.
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared = RS.Shared.Core
local Server = SSS.Core
local Golden = require(script.Parent.CoreGolden)

local F32 = require(Shared.F32)
local Vocabulary = require(Shared.Vocabulary)
local Bands = require(Shared.Bands)
local Deltas = require(Shared.Deltas)
local DayFloor = require(Shared.DayFloor)
local NightClock = require(Shared.NightClock)
local BodyRules = require(Shared.BodyRules)
local DaySummary = require(Shared.DaySummary)
local RestartPolicy = require(Shared.RestartPolicy)
local SensingRules = require(Shared.SensingRules)
local ReportReadiness = require(Shared.ReportReadiness)
local EventBus = require(Server.EventBus)
local FearAxisSystem = require(Server.FearAxisSystem)
local BandResolver = require(Server.BandResolver)
local WarningLedger = require(Server.WarningLedger)
local NightSnapshot = require(Server.NightSnapshot)
local Tracker = require(Server.NightClockTracker)

local F = F32.r
local AxisName, SpaceName, PhaseName = Vocabulary.FearAxisName, Vocabulary.SpaceIdName, Vocabulary.NightPhaseName
local AX = {"Auditory", "Illuminance", "Layout", "Trust"}
local SPC = {"None", "Corridor", "Toilet", "Classroom_1_1", "Classroom_1_3", "ScienceRoom", "Library", "SecurityRoom", "Classroom"}

-- ── 도구: 해시 · 난수 · 반올림 ────────────────────────────
local function H(s)
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = ((h % 256) * 16777216 + h * 403) % 4294967296 -- h * 16777619 mod 2^32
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

local function P4(p) return math.floor(p * 10000 + 0.5) end
local function roundEven(x)
	local f = math.floor(x)
	local d = x - f
	if d > 0.5 then return f + 1 end
	if d < 0.5 then return f end
	return if f % 2 == 0 then f else f + 1
end
local function join(sep, list) return table.concat(list, sep) end
local function map(n0, n1, fn)
	local o = {}
	for i = n0, n1 do table.insert(o, fn(i)) end
	return o
end
local function num(x) return tostring(x) end

-- ── 결과 모으기 ────────────────────────────────────────
local pass, fail, lines = 0, 0, {}
local function check(label, ok, detail)
	if ok then pass += 1 else
		fail += 1
		table.insert(lines, "FAIL " .. label .. (if detail then ": " .. detail else ""))
	end
end
local function eqStr(label, got, exp)
	if got == exp then return check(label, true) end
	local n = math.min(#got, #exp)
	local at = n + 1
	for i = 1, n do
		if got:byte(i) ~= exp:byte(i) then at = i break end
	end
	check(label, false, `첫 차이 {at} (길이 {#got}/{#exp}) got=…{got:sub(math.max(1, at - 12), at + 24)} exp=…{exp:sub(math.max(1, at - 12), at + 24)}`)
end
local function eqList(label, got, exp)
	eqStr(label, table.concat(got, "|"), table.concat(exp, "|"))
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

-- ── 1. FearAxisSystem + BandResolver ───────────────────
local PATROL = {1, 2, 3, 4, 5}
local WORLD = {0, 1, 2}

local function runFear(ops, crit)
	local bus = EventBus.new()
	local fear = FearAxisSystem.new(bus)
	local res = BandResolver.new(fear, bus)
	local ev = {}
	local function add(s) table.insert(ev, s) end
	fear.ValueChanged:Connect(function(a, b, c) add(`VC:{AxisName[a]}:{b}>{c}`) end)
	fear.ValueChanged:Connect(function(a) res:OnValueChanged(a) end)
	fear.Raised:Connect(function(a, amt, src) add(`RS:{AxisName[a]}:{amt}:{src}`) end)
	fear.Terminated:Connect(function(c) add(`TERM:{AxisName[c.Axis]}:{c.SourceId}:{SpaceName[c.Space]}`) end)
	bus.BandChanged:Connect(function(sp, a, f, t) add(`BC:{SpaceName[sp]}:{AxisName[a]}:{f}>{t}`) end)
	bus.BandProgress:Connect(function(sp, a, p) add(`BP:{SpaceName[sp]}:{AxisName[a]}:{P4(p)}`) end)
	if not crit then
		bus.Captured:Connect(function(a) add(`CAP:{AxisName[a]}`) end)
	else
		bus.AxisCritical:Connect(function(a) add(`CRIT:{AxisName[a]}`) end)
	end

	local out = {}
	for _, op in ops do
		table.clear(ev)
		local p = string.split(op, " ")
		local c = p[1]
		if c == "apply" then fear:Apply(Vocabulary.FearAxis[p[2]], tonumber(p[3]), p[4], Vocabulary.SpaceId[p[5]])
		elseif c == "lower" then fear:Lower(Vocabulary.FearAxis[p[2]], tonumber(p[3]), "x")
		elseif c == "begin" then fear:BeginFrame()
		elseif c == "end" then fear:EndFrame()
		elseif c == "soft" then fear.SoftCap = if p[2] == "null" then nil else tonumber(p[2])
		elseif c == "hard" then fear.HardCap = if p[2] == "null" then nil else tonumber(p[2])
		elseif c == "restore" then fear:Restore(tonumber(p[2]), tonumber(p[3]), tonumber(p[4]), tonumber(p[5]))
		elseif c == "floor" then res:SetDayFloor(tonumber(p[2]))
		elseif c == "night" then res:BeginNight()
		elseif c == "rreach" then res:RestoreReached({tonumber(p[2]), tonumber(p[3]), tonumber(p[4])})
		elseif c == "bcast" then res:BroadcastAll()
		end
		local sh = {}
		for _, sp in PATROL do
			for _, a in WORLD do table.insert(sh, res:GetShown(sp, a)) end
		end
		local s = op .. "#" .. join(" ", ev) .. "#"
			.. "v=" .. join(",", map(0, 3, function(i) return fear:GetValue(i) end))
			.. ";lk=" .. (if fear.IsLocked then 1 else 0)
			.. ";ca=" .. (if fear.IsLocked then `{AxisName[fear.Cause.Axis]}|{fear.Cause.SourceId}|{SpaceName[fear.Cause.Space]}` else "-")
			.. ";tg=" .. join(",", map(0, 3, function(i) return res:Target(i) end))
			.. ";pk=" .. join(",", map(0, 2, function(i) return res:Peak(i) end))
			.. ";ro=" .. join(",", map(0, 2, function(i) return if res:RoseTonight(i) then 1 else 0 end))
			.. ";sh=" .. join(",", sh)
			.. ";rc=" .. join(",", res:ReachedCopy())
			.. ";fl=" .. res:DayFloorBand()
		table.insert(out, s)
	end
	return out
end

local function ap(maxDelta, i)
	local a = AX[R(4) + 1]
	local d = 1 + R(maxDelta)
	local sp = SPC[R(9) + 1]
	return `apply {a} {d} f{i} {sp}`
end

local function genFearOps(seed, n)
	st = seed
	local ops = {}
	local function add(s) table.insert(ops, s) end
	for i = 0, n - 1 do
		local r = R(100)
		if r < 40 then add(ap(35, i))
		elseif r < 48 then
			local a = AX[R(4) + 1]
			local d = 1 + R(20)
			add(`lower {a} {d}`)
		elseif r < 52 then add(`floor {R(5)}`)
		elseif r < 56 then add("night")
		elseif r < 64 then
			local a, b, c, d = R(101), R(101), R(101), R(101)
			add(`restore {a} {b} {c} {d}`)
		elseif r < 67 then
			local a, b, c = R(101), R(101), R(101)
			add(`rreach {a} {b} {c}`)
		elseif r < 72 then
			add("begin")
			local k = 1 + R(3)
			for _ = 1, k do add(ap(60, i)) end
			add("end")
		elseif r < 76 then add("soft " .. (if R(3) == 0 then "null" else tostring(80 + R(25))))
		elseif r < 80 then add("hard " .. (if R(3) == 0 then "null" else tostring(80 + R(25))))
		elseif r < 82 then add("bcast")
		else add(ap(80, i))
		end
	end
	return ops
end

local function suiteFear()
	for _, h in Golden.fearHand do
		eqTrace("fear/" .. h.name, runFear(h.ops, h.crit), h.h)
	end
	for _, f in Golden.fearFuzz do
		local ops = genFearOps(f.seed, f.n)
		local label = "fear/fuzz" .. f.seed
		check(label .. "/생성", #ops == f.count, `개수 {#ops}/{f.count}`)
		eqList(label .. "/head", table.move(ops, 1, 10, 1, {}), f.head)
		eqTrace(label, runFear(ops, f.crit), f.h)
	end
end

-- ── 2. Bands · DayFloor ───────────────────────────────
local function suiteBands()
	local B = Golden.bands
	for b = 0, 4 do
		eqStr("bands/progress" .. b, join(",", map(-2, 102, function(v) return P4(Bands.Progress(v, b)) end)), B.progress[b + 1])
	end
	for a = 0, 3 do
		eqStr("bands/ofAxis" .. a, join("", map(-2, 102, function(v) return Bands.OfAxis(a, v) end)), B.ofAxis[a + 1])
	end
	eqStr("bands/ofTrust", join("", map(-2, 102, Bands.OfTrust)), B.ofTrust)
	eqStr("bands/bounds", join(";", map(-1, 5, function(b) return `{Bands.LowerBound(b)},{Bands.UpperBound(b)},{Bands.TrustLowerBound(b)}` end)), B.bounds)
	eqStr("bands/higher", join("", map(0, 24, function(i) return Bands.Higher(i // 5, i % 5) end)), B.higher)

	-- 일차 하한: 유니티 덤프의 byDay(0..8) = 0,0,1,1,2,3,3,3,3
	eqStr("dayFloor", join(",", map(0, 8, DayFloor.Of)), "0,0,1,1,2,3,3,3,3")
	check("deltas/WarningsForPunishment", Deltas.WarningsForPunishment == 3 and Deltas.SoftCap == 95)
end

-- ── 3. NightClock · 추적기 ────────────────────────────
local function runTracker(ops)
	local tr = Tracker.new()
	local ev = {}
	tr.PhaseChanged:Connect(function(a, b) table.insert(ev, `PC:{PhaseName[a]}>{PhaseName[b]}`) end)
	tr.Call1:Connect(function() table.insert(ev, "C1") end)
	tr.Call2:Connect(function() table.insert(ev, "C2") end)
	tr.ResidualAlert:Connect(function() table.insert(ev, "RA") end)
	tr.ShiftEnded:Connect(function() table.insert(ev, "SE") end)
	tr.HourStruck:Connect(function(h) table.insert(ev, `HS:{h}`) end)
	local out = {}
	for _, op in ops do
		table.clear(ev)
		local p = string.split(op, " ")
		local m = F(tonumber(p[2]))
		if p[1] == "reset" then tr:Reset(m) else tr:Advance(m) end
		table.insert(out, op .. "#" .. join(" ", ev) .. "#m=" .. roundEven(tr.Minute * 100) .. ";ph=" .. PhaseName[tr:Phase()])
	end
	return out
end

local function fmtR(x) return tostring(x) end

local function genTrOps(seed, n)
	st = seed
	local cur = 0
	local ops = {}
	for _ = 1, n do
		local r = R(100)
		if r < 6 then
			cur = R(1000) * 0.25
			table.insert(ops, "reset " .. fmtR(cur))
		elseif r < 16 then
			local v = cur - R(20) * 0.25
			table.insert(ops, "adv " .. fmtR(v))
		else
			cur += R(60) * 0.25
			table.insert(ops, "adv " .. fmtR(cur))
		end
	end
	return ops
end

local function suiteClock()
	local C = Golden.clock
	local parts = {}
	for i = 0, 500 do
		local mn = F(i * 0.5)
		local flags = (if NightClock.IsJudging(mn) then 1 else 0) + (if NightClock.CanStartEncounter(mn) then 2 else 0) + (if NightClock.CanSignCheckpoint(mn) then 4 else 0)
		table.insert(parts, NightClock.PhaseAt(mn) .. flags)
	end
	eqStr("clock/phase", table.concat(parts), C.phase)

	local mins = {-5, 0, 0.5, 59.9, 60, 61.2, 125.5, 239.999, 240, 300}
	eqStr("clock/clock", join(",", map(1, #mins, function(i) return NightClock.Clock(F(mins[i])) end)), C.clock)

	local realMins = {0, 60, 136, 240}
	local realSecs = {0, 100, 450, 600, 900}
	for i, mn in realMins do
		eqStr("clock/realAt" .. i, join(",", map(0, 6, function(d) return roundEven(NightClock.RealSecondsAt(F(mn), d) * 1000) end)), C.realAt[i])
	end
	for i, s in realSecs do
		eqStr("clock/minAt" .. i, join(",", map(0, 6, function(d) return roundEven(NightClock.MinuteAtRealSeconds(F(s), d) * 1000) end)), C.minAt[i])
	end
	eqStr("clock/realAtDefault", join(",", map(1, 4, function(i) return roundEven(NightClock.RealSecondsAt(F(realMins[i])) * 1000) end)), C.realAtDefault)
	eqStr("clock/minAtDefault", join(",", map(1, 5, function(i) return roundEven(NightClock.MinuteAtRealSeconds(F(realSecs[i])) * 1000) end)), C.minAtDefault)

	eqTrace("clock/trackerHand", runTracker(C.trackerHand.ops), C.trackerHand.h)
	local ops = genTrOps(C.trackerFuzz.seed, C.trackerFuzz.n)
	eqList("clock/trackerFuzz/head", table.move(ops, 1, 8, 1, {}), C.trackerFuzz.head)
	eqTrace("clock/trackerFuzz", runTracker(ops), C.trackerFuzz.h)
end

-- ── 4. RestartPolicy ──────────────────────────────────
local function suiteRestart()
	local R_ = Golden.restart
	local rv = {0, 1, 9, 10, 11, 25, 39, 40, 41, 49, 50, 51, 60, 75, 89, 90, 99, 100}
	for i, v in rv do
		eqStr("restart/restored" .. v, join(",", map(-1, 7, function(k) return RestartPolicy.RestoredValue(v, k) end)), R_.restoredValue[i])
	end
	for i, k in map(-1, 8, function(k) return k end) do
		local f = (if RestartPolicy.IsAbsence(k) then 1 else 0) .. (if RestartPolicy.SlotCAllowed(k) then 1 else 0) .. (if RestartPolicy.HalveFakeForewarnings(k) then 1 else 0)
			.. (if RestartPolicy.SwapCapturedRule(k) then 1 else 0) .. (if RestartPolicy.CanLeaveVoluntarily(k) then 1 else 0)
		eqStr("restart/flags k=" .. k, f, R_.flags[i])
	end
	eqStr("restart/absenceValue", join(",", map(1, #rv, function(i) return RestartPolicy.AbsenceValue(rv[i]) end)), R_.absenceValue)
end

-- ── 5. WarningLedger ──────────────────────────────────
local function runLedger(ops)
	local lg = WarningLedger.new()
	local ev = {}
	lg.Changed:Connect(function(c, p) table.insert(ev, `CH:{c}:{p}`) end)
	local out = {}
	for _, op in ops do
		table.clear(ev)
		local p = string.split(op, " ")
		local ret = ""
		local c = p[1]
		if c == "add" then ret = tostring(lg:Add(tonumber(p[2])))
		elseif c == "take" then ret = if lg:TryTakePunishment() then "1" else "0"
		elseif c == "restore" then lg:Restore(tonumber(p[2]), tonumber(p[3]))
		elseif c == "snap" then
			lg:RestoreFromSnapshot({Warnings = tonumber(p[2]), PendingPunishments = tonumber(p[3]), PunishmentsTaken = tonumber(p[4])})
		end
		table.insert(out, `{op}#{join(" ", ev)}#ret={ret};c={lg.Count};p={lg.PendingPunishments};t={lg.TotalTaken}`)
	end
	return out
end

local function genLgOps(seed, n)
	st = seed
	local ops = {}
	for _ = 1, n do
		local r = R(100)
		if r < 35 then table.insert(ops, `add {R(8)}`)
		elseif r < 65 then table.insert(ops, "take")
		elseif r < 80 then
			local a = R(7) - 1
			local b = R(5) - 1
			table.insert(ops, `restore {a} {b}`)
		else
			local a, b, c = R(5), R(5), R(5)
			table.insert(ops, `snap {a} {b} {c}`)
		end
	end
	return ops
end

local function suiteLedger()
	local L = Golden.ledger
	eqTrace("ledger/hand", runLedger(L.hand.ops), L.hand.h)
	local ops = genLgOps(L.fuzz.seed, L.fuzz.n)
	eqList("ledger/fuzz/head", table.move(ops, 1, 8, 1, {}), L.fuzz.head)
	eqTrace("ledger/fuzz", runLedger(ops), L.fuzz.h)
end

-- ── 6. NightSnapshot ──────────────────────────────────
local function suiteSnapshot()
	local out = {}
	for _, c in {{1, 0, 0}, {3, 136, 1}, {5, 0, 0}} do
		local bus = EventBus.new()
		local fear = FearAxisSystem.new(bus)
		local res = BandResolver.new(fear, bus)
		fear.ValueChanged:Connect(function(a) res:OnValueChanged(a) end)
		local lg = WarningLedger.new()
		local A, S = Vocabulary.FearAxis, Vocabulary.SpaceId
		fear:Apply(A.Auditory, 30 + c[1] * 7, "s", S.Corridor)
		fear:Apply(A.Layout, 10 * c[1], "s", S.Toilet)
		fear:Apply(A.Trust, 12, "s", S.Toilet)
		fear:Lower(A.Auditory, 6, "s")
		lg:Add(c[1] + 1)
		lg:TryTakePunishment()
		local sn = NightSnapshot.Take(c[1], c[2], c[3] == 1, fear, res, lg)
		table.insert(out, `{sn.Day}|{sn.StartMinute}|{if sn.IsCheckpoint then 1 else 0}|{sn.Warnings}|{sn.PendingPunishments}|{sn.PunishmentsTaken}|{join(",", map(0, 3, function(i) return sn:Value(i) end))}|{join(",", sn:ReachedCopy())}|{sn:Reached(2)}|{sn:Reached(9)}`)
	end
	eqList("snapshot", out, Golden.snapshot)

	-- 부품 저장·복원(유니티엔 골든 없음: 직접 검사)
	local box = {n = 5}
	local part = {SnapshotKey = "box", CaptureState = function(self) return self.n end, RestoreState = function(self, s) self.n = s end}
	local bus = EventBus.new()
	local fear = FearAxisSystem.new(bus)
	local res = BandResolver.new(fear, bus)
	local sn = NightSnapshot.Take(1, 0, false, fear, res, nil, {setmetatable(box, {__index = part})})
	box.n = 9
	sn:RestoreParts({setmetatable(box, {__index = part})})
	check("snapshot/parts", box.n == 5 and sn:HasPart("box") and not sn:HasPart("x"))
end

-- ── 7. BodyRules · DaySummary ─────────────────────────
local function suiteBody()
	local B = Golden.body
	eqStr("body/tier", join("", map(-1, 101, BodyRules.Tier)), B.tier)
	eqStr("body/weakened", join(",", map(-1, 5, BodyRules.Weakened)), B.weakened)
	local bvals = {0, 60, 69, 70, 71, 84, 85, 99}
	local cr = {}
	for _, b in bvals do
		for _, a in bvals do
			for al = 0, 3 do table.insert(cr, BodyRules.CrossedBoundaries(b, a, al)) end
		end
	end
	eqStr("body/crossed", table.concat(cr), B.crossed)
	eqStr("body/blinkCover", join(",", map(-1, 21, function(i) return roundEven(BodyRules.BlinkCover(F(i * F(0.05))) * 1000) end)), B.blinkCover)
	local function b01(x) return if x then 1 else 0 end
	local outside = {}
	for _, t in {-1, 5, 9} do
		table.insert(outside, "[" .. join(",", {BodyRules.HeartRate(t), b01(BodyRules.EarPressure(t)), b01(BodyRules.Tinnitus(t)), b01(BodyRules.PulseShake(t)),
			num(BodyRules.BreathInterval(t)), BodyRules.EchoCount(t), num(BodyRules.EchoSpread(t)), b01(BodyRules.EchoLate(t))}) .. "]")
	end
	eqList("body/outside", outside, B.outside)

	local fm = {-1, 0, 5, 59, 60, 61, 239, 240, 1439, 1440, 1441, 3000}
	eqList("daySummary", map(1, #fm, function(i) return DaySummary.FormatMinutes(fm[i]) end), Golden.daySummary.out)
end

-- ── 8. ReportReadiness · 기하 ─────────────────────────
local function runReady(ops)
	local rr = ReportReadiness.new()
	local out = {}
	for _, op in ops do
		local p = string.split(op, " ")
		local changed, near = false, false
		if p[1] == "reset" then rr:Reset()
		else changed, near = rr:Feed(F(tonumber(p[2])), p[3] == "1", F(tonumber(p[4]))) end
		table.insert(out, `{op}#{if changed then 1 else 0}{if near then 1 else 0}{if rr.Ready then 1 else 0}#g={P4(rr:GazeProgress())}`)
	end
	return out
end

local function genRdOps(seed, n)
	st = seed
	local ops = {}
	for _ = 1, n do
		local r = R(100)
		if r < 2 then
			table.insert(ops, "reset")
		else
			local k = R(40) -- 유니티 (R(40) / 10.0f).ToString("R") — 0.1 단위라 최단 표기는 "정수" 또는 "정수.한자리"
			local d = if k % 10 == 0 then tostring(k // 10) else string.format("%d.%d", k // 10, k % 10)
			local dt = if R(10) == 0 then "0.05" elseif R(10) == 0 then "0.2" else "0.1"
			local g = if R(3) ~= 0 then 1 else 0
			table.insert(ops, `feed {d} {g} {dt}`)
		end
	end
	return ops
end

local function suiteReady()
	local D = Golden.ready
	eqTrace("ready/hand", runReady(D.hand.ops), D.hand.h)
	local ops = genRdOps(D.fuzz.seed, D.fuzz.n)
	eqList("ready/fuzz/head", table.move(ops, 1, 8, 1, {}), D.fuzz.head)
	eqTrace("ready/fuzz", runReady(ops), D.fuzz.h)

	-- 기하: 시드 99, 80건
	st = Golden.geometry.seed
	local canon = {}
	local half05, q25, s05 = F(0.5), F(0.25), F(0.05)
	for _ = 1, Golden.geometry.n do
		local v = {}
		for q = 1, 15 do v[q] = R(21) - 10 end
		local o = Vector3.new(F(v[1] * half05), F(v[2] * q25), F(v[3] * half05))
		local f = Vector3.new(F(v[4] * half05), F(v[5] * q25), F(v[6] * half05))
		if f.X * f.X + f.Y * f.Y + f.Z * f.Z < 1e-6 then f = Vector3.new(1, 0, 0) end
		local pt = Vector3.new(F(v[7] * half05), F(v[8] * q25), F(v[9] * half05))
		local now = Vector3.new(F(v[10] * s05), F(v[11] * q25), F(v[12] * s05))
		local half = 5 + R(40)
		local range = 1 + R(12)
		local s = (if SensingRules.InCone(o, f, pt, half) then 1 else 0) .. (if SensingRules.InBeam(o, f, pt, range) then 1 else 0)
			.. (if SensingRules.IsStill(o, now) then 1 else 0) .. ":" .. roundEven(SensingRules.HorizontalDistance(o, pt) * 100)
		table.insert(canon, s)
	end
	eqTrace("geometry", canon, Golden.geometry.h)
end

-- ── 9. 불변 검사: Core는 연출·월드를 참조하지 않는다 ─────
local ALLOWED_SERVICES = {ReplicatedStorage = true}
local function suitePurity()
	local n = 0
	for _, folder in {Shared, Server} do
		for _, mod in folder:GetChildren() do
			if mod:IsA("ModuleScript") then
				n += 1
				local src = mod.Source
				for svc in string.gmatch(src, 'GetService%(%s*["\'](%w+)["\']%s*%)') do
					check("purity/" .. mod.Name, ALLOWED_SERVICES[svc] == true, "허용 안 되는 서비스 " .. svc)
				end
				check("purity/" .. mod.Name .. "/workspace", not string.find(src, "workspace", 1, true) and not string.find(src, "Workspace", 1, true))
			end
		end
	end
	check("purity/모듈 수", n >= 20, "모듈 " .. n)
end

local CoreTests = {}

function CoreTests.run()
	pass, fail, lines = 0, 0, {}
	local suites = {
		{"fear", suiteFear}, {"bands", suiteBands}, {"clock", suiteClock}, {"restart", suiteRestart}, {"ledger", suiteLedger},
		{"snapshot", suiteSnapshot}, {"body", suiteBody}, {"ready", suiteReady}, {"purity", suitePurity},
	}
	for _, s in suites do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `CoreTests: 통과 {pass} · 실패 {fail}`)
	return {pass = pass, fail = fail, lines = lines}
end

return CoreTests
