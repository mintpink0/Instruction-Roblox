local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 긴장 디렉터(유니티 TensionDirector). 조우는 편성기가 정해 두고, 디렉터는 시점과 자리만 고른다.
--   조우 = 방아쇠 → 전조(강도 3↑) → 대면(판정 단서) → 대응 창 → 끝 단서 → 결과. 수칙 단서 · 가짜 놀람 · 빈 칸도 여기서.
-- 판정 단서는 TryDequeue로 꺼내 NightRun이 판정 책에 넣고, 보이고 들리는 일은 Emitted를 받는 연출 쪽이 한다.
-- 좌표는 유니티 m. float 연산은 F32로 맞추고 난수 호출 순서도 유니티와 같다(골든 TensionTests).
-- 설정 필드(GazeTargetReady · SightGated …)는 유니티와 같은 이름이며 NightRun·연출 쪽이 넣는다.
local CoreData = require(Shared.CoreData)
local F32 = require(Shared.F32)
local NightClock = require(Shared.NightClock)
local Vocabulary = require(Shared.Vocabulary)
local JudgeSignal = require(Shared.JudgeSignal)
local SensingRules = require(Shared.SensingRules)
local ProgramCatalog = require(Shared.ProgramCatalog)
local EncounterScripts = require(Shared.EncounterScripts)
local NetCompat = require(Shared.NetCompat)
local Signal = require(Shared.Signal)
local NightProgram = require(script.Parent.NightProgram)
local SurpriseBudget = require(script.Parent.SurpriseBudget)
local TensionPacer = require(script.Parent.TensionPacer)
local StagePoints = require(script.Parent.StagePoints)

local E = CoreData.Encounter
local F = F32.r
local Space, K = Vocabulary.SpaceId, Vocabulary.SignalKind
local Run = Vocabulary.EncounterRunState
local Trigger = Vocabulary.EncounterTrigger
local Kind, Phase = Vocabulary.DirectionEventKind, Vocabulary.DirectionPhase
local Placement = Vocabulary.CuePlacement
local Mood, Impulse, PacerState = Vocabulary.DirectorMood, Vocabulary.PacerImpulse, Vocabulary.PacerState
local Band = Vocabulary.Band
local Moods = SurpriseBudget.Moods
local Slot = NightProgram.EncounterSlot
local ZERO = Vector3.zero
local DEG2RAD = F(math.pi / 180)

local SlotName = {}
for name, v in Slot do SlotName[v] = name end

local D = {}
for k, v in E.Director do D[k] = if type(v) == "number" then F(v) else v end

local TensionDirector = {
	Settings = table.freeze(table.clone(D)),
	FakeScares = E.Director.FakeScares,
	FakeGlimpse = E.Director.FakeGlimpse,
	FakeBugs = E.Director.FakeBugs,
	FakeBugsEnabled = E.Director.FakeBugsEnabled,
	BugSpaces = E.Director.BugSpaces,
	ExitSignalRules = E.Director.ExitSignalRules, -- 「나가라」 신호형 수칙 — 그 공간 점검이 남아 있으면 울리지 않는다
}
TensionDirector.__index = TensionDirector

local function newRun(slot, def, script)
	return {
		Slot = slot, Def = def, Script = script,
		State = Run.Waiting, PhaseEnds = 0, FalseCount = 0, RetryAt = 0, Waiting = "",
		Forced = false, Point = ZERO, ConfrontMinute = -1, Rearmed = false, CarriedOver = false, Overlay = false,
		DeepSince = -1, DeepCheckedAt = -math.huge, PresentSince = 0, Seen = false, ExitArmed = false,
		GuidedAt = -1, OpenedAt = -1, SeqWindow = Slot.A, ArmedAt = -1,
	}
end

local function newRuleRun(script)
	return {Script = script, NeedDwell = 0, Running = false, Done = false, EndsAt = 0, SentCue = "", FiredMinute = -1}
end

-- 로그 한 줄(유니티 DirectionEvent.ToString).
function TensionDirector.DescribeEvent(e)
	local head = if e.Kind == Kind.Encounter then Vocabulary.DirectionPhaseName[e.Phase] else Vocabulary.DirectionEventKindName[e.Kind]
	return head .. " " .. e.SourceId
		.. (if e.CueId ~= "" then " [" .. e.CueId .. "]" else "")
		.. (if e.Duration > 0 then (" %.1fs"):format(e.Duration) else "")
		.. (if e.Text ~= "" then " — " .. e.Text else "")
end

-- rng: NextDouble()·Next(n)을 가진 난수(테스트·재현용). 비우면 시계로 잡는다.
function TensionDirector.new(program, day, restarts, rng)
	program = program or NightProgram.Empty(day)
	day = math.max(1, day)
	local self = setmetatable({
		_program = program,
		_day = day,
		_restarts = restarts or 0,
		_rng = rng or NetCompat.NetRandom.new(math.floor(os.clock() * 1000) % 2147483647),
		_runs = {}, _rules = {}, _out = {},
		_zones = {}, _zoneSince = {}, _fakeCount = {}, _seenHigh = {}, _held = {},
		_budget = SurpriseBudget.new(day),
		Pacer = TensionPacer.new(day),
		_minute = 0,
		_space = Space.None,
		_exact = Space.None, -- 정규화 전 방(1-1/1-3 교실 구분)
		_spaceSince = 0,
		_hasPose = false, _feet = ZERO, _yaw = 0, _walk = 0,
		_cctvSince = -1, _lastCctvView = -math.huge, _channel = "", _channelSince = -1,
		_lastRuleCue = -math.huge,
		_nextFake = 0, _fakesUsed = 0, _encountersDone = 0,
		_lastNote = "", _gateRule = "", _gazeId = "", _gazeRun = 0,
		_reportHoldId = "", _reportHoldAt = -100, _reportInterruptUntil = -100,
		_reportedId = "", _reportedAt = -100,
		_lastFinishAt = -math.huge, _nextOpenAt = -math.huge,
		Wildcard = "", _wildcardAt = math.huge, _wildcardFiredAt = -1, _wildcardDone = false,

		Now = 0, -- 디렉터 시각(실제 초, Tick의 누적)
		Mood = Mood.Normal,
		Sequential = false, -- 고정 편성의 밤: 시간창·예산·놓침 없이 순서대로 하나씩

		Emitted = Signal.new(), -- (DirectionEvent)
		Missed = Signal.new(),  -- (encounterId) 편성된 조우가 끝내 오지 않았다

		-- 바깥에서 넣는 것(nil·false면 조건을 보지 않는다)
		GazeTargetReady = nil,     -- function(targetId) → bool
		GazeTargetNearRadius = 0,
		GazeTargetPosition = nil,  -- function(targetId) → Vector3?(유니티 m)
		DeepInSpace = nil,         -- function(space, margin) → bool
		EncounterGate = nil,       -- function(run) → bool
		ItemOrdered = nil,         -- function(itemId) → bool
		FakeBlocked = nil,         -- function(feet) → bool
		InspectionPendingIn = nil, -- function(space) → bool
		SightGated = false,
		GazeTargetExitMode = false,
		GazeTargetReportMode = false,
		CctvPersonChannel = "",
		CctvAnyChannel = false,
		EmptyRoomChannel = "",
	}, TensionDirector)

	for _, s in program.Slots do
		local script = EncounterScripts.Find(s.Encounter.Id)
		if script then table.insert(self._runs, newRun(s.Slot, s.Encounter, script)) end
	end
	for _, extra in program.Extras do
		local script = EncounterScripts.Find(extra.Id)
		if script then
			local run = newRun(Slot.A, extra, script)
			run.Overlay = true
			table.insert(self._runs, run)
		end
	end

	-- 고정 편성은 날짜표 순서대로 하나씩 연다(슬롯·겹침 조우 구분 없이).
	self.Sequential = program:Sequential()
	if self.Sequential then
		local order = program.Sequence
		local function indexIn(id) return table.find(order, id) or #order + 1 end
		NetCompat.SortSmall(self._runs, function(a, b) return indexIn(a.Def.Id) - indexIn(b.Def.Id) end)
		for _, r in self._runs do r.SeqWindow = program:WindowOf(r.Def.Id) end
	end

	for _, rule in program.Deck do
		local script = EncounterScripts.FindRuleTrigger(rule.Id)
		if script then
			local run = newRuleRun(script)
			run.NeedDwell = self:_range(script.DwellMin, script.DwellMax)
			table.insert(self._rules, run)
		end
	end

	-- 출근은 조용히 둔다 — 판정이 열린 뒤 첫 가짜 놀람.
	self._nextFake = F(NightClock.RealSecondsAt(NightClock.JudgingStart, day) + self:_range(D.FirstFakeMin, D.FirstFakeMax))
	return self
end

-- ── 읽기 ───────────────────────────────────────────────
function TensionDirector:Runs() return self._runs end
function TensionDirector:RuleRuns() return self._rules end
function TensionDirector:Budget() return self._budget end
function TensionDirector:Space() return self._space end
function TensionDirector:ExactSpace() return self._exact end
function TensionDirector:FakesUsed() return self._fakesUsed end
function TensionDirector:EncountersDone() return self._encountersDone end
function TensionDirector:WildcardDone() return self._wildcardDone end
function TensionDirector:ReportInterrupted() return self.Now < self._reportInterruptUntil end

-- 순서대로 여는 밤에 지금 열 차례인 조우(없으면 nil).
function TensionDirector:Head()
	if not self.Sequential then return nil end
	for _, r in self._runs do
		if r.Forced or self._held[r.Def.Id] then continue end
		if r.State == Run.Done or r.State == Run.Missed then continue end
		if r.Script.IsPresence and (r.State == Run.Active or r.State == Run.Releasing) then continue end
		return r
	end
	return nil
end

-- 그 실행이 지금 열려 있는지(차례이고 쉬는 시간이 지남). 유도 지시는 이때 낸다.
function TensionDirector:HeadOpen(r, minute)
	if not self.Sequential or r == nil or r ~= self:Head() or minute < D.SeqFirstMinute or self.Now < self._nextOpenAt then return false end
	if r.OpenedAt >= 0 then return true end -- 한 번 열렸으면 이어서
	local from = TensionDirector.SlotWindow(r.SeqWindow)
	if minute < from then return false end
	return not (minute >= NightClock.RelaxStart and minute < NightClock.Call2)
end

-- 아직 끝나지 않은 조우가 있는지(강제 실행은 세지 않는다). 조기 퇴근이 본다.
function TensionDirector:EncountersPending()
	for _, r in self._runs do
		if r.Forced then continue end
		if self.Sequential and r.Script.IsPresence and (r.State == Run.Active or r.State == Run.Releasing) then continue end
		if r.State ~= Run.Done and r.State ~= Run.Missed then return true end
	end
	return false
end

function TensionDirector:_busyOf(overlay)
	for _, r in self._runs do
		if r.Overlay ~= overlay then continue end
		if r.State == Run.Foreshadow or r.State == Run.Releasing or r.State == Run.Presenting then return true end
		if r.State == Run.Active and not r.Script.IsPresence then return true end
	end
	return false
end

-- 조우가 전조·대면·마무리 중인지(존재형의 머무름은 세지 않는다).
function TensionDirector:Busy() return self:_busyOf(false) or self:_busyOf(true) end

-- 판정 단서 하나를 꺼낸다(없으면 nil).
function TensionDirector:TryDequeue()
	return table.remove(self._out, 1)
end

-- 슬롯의 시간창(밤 분): from, to.
function TensionDirector.SlotWindow(slot)
	if slot == Slot.A then return NightClock.Call1, NightClock.RelaxStart end
	if slot == Slot.B then return NightClock.Call2, NightClock.SlotCStart end
	return NightClock.SlotCStart, NightClock.JudgingEnd
end

-- ── 바깥에서 알리는 것 ──────────────────────────────────
-- 그 점검 항목을 보고했다(「보고로 시작」 방아쇠).
function TensionDirector:NoteReported(itemId)
	self._reportedId = itemId or ""
	self._reportedAt = self.Now
end

-- 그 점검 대상의 보고 키를 누르기 시작했다(시체 낙하 방아쇠).
function TensionDirector:NoteReportHold(targetId)
	self._reportHoldId = targetId or ""
	self._reportHoldAt = self.Now
end

-- 플레이어가 세워 둔 대역을 봤다. 받았으면 true.
function TensionDirector:NotifySeen(encounterId)
	for _, r in self._runs do
		if r.State == Run.Presenting and r.Def.Id == encounterId then
			r.Seen = true
			return true
		end
	end
	return false
end

-- 연출이 대면 단계 밖에서 그 몹을 확실히 봤다고 알린다. 받았으면 true.
function TensionDirector:NotifySeenOutside(encounterId)
	for _, r in self._runs do
		if r.Def.Id ~= encounterId then continue end
		if r.State == Run.Presenting then
			r.Seen = true
			return true
		end
		if r.State ~= Run.Waiting and r.State ~= Run.Foreshadow then continue end
		if r.State == Run.Foreshadow then
			self:_emitEncounter(Phase.Aborted, r, r.Script.Cue, 0, "대면 전에 봄")
		end
		r.ConfrontMinute = self._minute -- 목격한 것으로 센다
		self:_note(r.Def.Id, "대면 단계 밖에서 봄 — 본 것으로 끝냄")
		self:_finish(r)
		return true
	end
	return false
end

-- ── 회피 불가 역설(NightRunUnavoidable이 부른다) ─────────────────────────
function TensionDirector:SetUnavoidable(def)
	table.clear(self._held)
	self._gateRule = ""
	if def == nil then return end
	if def.ChainEncounter and def.ChainEncounter ~= "" then self._held[def.ChainEncounter] = true end
	if def.GateRule and def.GateRule ~= "" then self._gateRule = def.GateRule end
	self:_note(def.Id, "회피 불가 역설 편성(" .. (if def.Real then "진짜" else "가짜") .. ")")
end

-- 그 조우를 지금 곧장 대면으로 건다(진행 중인 다른 조우를 끊지 않는다).
function TensionDirector:ChainEncounter(encounterId)
	local script = EncounterScripts.Find(encounterId)
	local def = ProgramCatalog.Encounter(encounterId)
	if script == nil or def == nil then return false end
	for _, held in self._runs do
		if held.Def.Id == encounterId and held.State == Run.Waiting then
			held.State = Run.Done -- 제 슬롯 몫은 이것으로 갈음
			held.Forced = true    -- 재시작이 되돌리지 않게
			held.ConfrontMinute = self._minute
		end
	end
	local run = newRun(Slot.A, def, script)
	run.Forced = true
	table.insert(self._runs, run)
	self._held[encounterId] = nil
	self:_note(encounterId, "회피 불가 역설 — 겹쳐 건다")
	run.Point = self:_pointFor(script)
	self:_confront(run)
	return true
end

-- ── 입력 ───────────────────────────────────────────────
-- 플레이어 신호(판정 정지 중에도 모두 받는다).
function TensionDirector:Observe(s)
	local kind = s.Kind
	if kind == K.SpaceEntered then
		self._space = Vocabulary.Canonical(s.Space)
		self._exact = s.Space
		self._spaceSince = self.Now
		self._walk = 0
	elseif kind == K.SpaceExited then
		local left = Vocabulary.Canonical(s.Space)
		if self._space == left then
			self._space = Space.None
			self._exact = Space.None
			self._spaceSince = self.Now
		end
		self:_endOnExit(left)
	elseif kind == K.ZoneEntered then
		if not self._zones[s.TargetId] then
			self._zones[s.TargetId] = true
			self._zoneSince[s.TargetId] = self.Now
		end
	elseif kind == K.ZoneExited then
		self._zones[s.TargetId] = nil
	elseif kind == K.PlayerPose then
		if self._hasPose and self._space == Space.Corridor then
			self._walk = F(self._walk + SensingRules.HorizontalDistance(self._feet, s.Point))
		end
		self._feet = s.Point
		self._yaw = s.Value
		self._hasPose = true
	elseif kind == K.CctvViewSample then
		if F(self.Now - self._lastCctvView) > 0.5 then self._cctvSince = self.Now end
		self._lastCctvView = self.Now
		if s.TargetId ~= self._channel then self._channelSince = self.Now end
		self._channel = s.TargetId
	elseif kind == K.CctvChannel then
		if s.TargetId ~= self._channel then self._channelSince = self.Now end
		self._channel = s.TargetId
	elseif kind == K.GazeSample then
		local id = s.TargetId or ""
		if id ~= "" and id == self._gazeId then
			self._gazeRun = F(self._gazeRun + s.Value)
		else
			self._gazeId = id
			self._gazeRun = if id ~= "" then s.Value else 0
		end
	end
end

-- 시간 경과. minute = 밤 시계, dt = 실제 초. 붙잡혔으면 모두 중단한다.
function TensionDirector:Tick(minute, dt, highestSensory, auditoryShown, captured)
	if dt > 0 then self.Now = F(self.Now + dt) end
	self._minute = minute
	self.Mood = Moods.Of(highestSensory, self._restarts)
	self.Pacer:Tick(minute, if dt > 0 then dt else 0, self._space == Space.SecurityRoom, highestSensory)

	if captured then
		self:AbortAll("붙잡힘")
		return
	end

	self:_advanceRuns(minute)
	self:_advanceRules()

	-- 슬롯 조우와 겹침 조우(시체 낙하)는 서로를 막지 않는다.
	self:_tryStartEncounter(minute, auditoryShown, self:_busyOf(false), self:_busyOf(true))
	if not self:Busy() then self:_tryRuleTriggers(minute) end
	if not self:Busy() then self:_tryWildcard(minute) end
	if not self:Busy() then self:_tryFakeScare(minute) end
end

-- ── 조우 ───────────────────────────────────────────────
-- 그 실행의 시간창 — 이월된 실행은 제 슬롯 끝부터 판정 끝까지.
local function runWindow(r)
	local from, to = TensionDirector.SlotWindow(r.Slot)
	if not r.CarriedOver then return from, to end
	return to, NightClock.JudgingEnd
end

function TensionDirector:_slotOpen(r, minute)
	if r.Forced then return true end
	if self.Sequential then
		local open = self:HeadOpen(r, minute)
		if open and r.OpenedAt < 0 then r.OpenedAt = self.Now end
		return open
	end
	-- 응시 방아쇠(시체 낙하)는 그 점검이 지시받은 때를 따른다 — 판정 구간, 이완 제외.
	if r.Script.Trigger == Trigger.GazeTarget then
		return NightClock.IsJudging(minute) and not (minute >= NightClock.RelaxStart and minute < NightClock.Call2)
	end
	if not NightClock.CanStartEncounter(minute) then return false end
	if not NightProgram.SlotActive(r.Slot, self._restarts) then return false end
	if r.Slot == Slot.C and self.Mood == Mood.Danger then return false end
	local from, to = runWindow(r)
	return minute >= from and minute < to
end

function TensionDirector:_inScriptSpace(s)
	if self._space ~= s.Space then return false end
	return s.ExactSpace == Space.None or self._exact == s.ExactSpace
end

function TensionDirector:_viewingCctv()
	return self._cctvSince >= 0 and F(self.Now - self._lastCctvView) <= 0.5
end

function TensionDirector:_startsByItem(s)
	return self.GazeTargetReportMode and (s.ReportTriggerItem ~= "" or s.OrderTriggerItem ~= "")
end

function TensionDirector:_exitTriggered(r, s)
	if self.GazeTargetPosition == nil or not self._hasPose then return false end
	local at = self.GazeTargetPosition(s.GazeTargetId)
	if at == nil then return false end
	local dist = SensingRules.HorizontalDistance(at, self._feet)
	if dist <= D.ExitInner then
		r.ExitArmed = true
		return false
	end
	return r.ExitArmed and dist >= D.ExitOuter
end

function TensionDirector:_gazeTargetNear(targetId)
	if self.GazeTargetNearRadius <= 0 or self.GazeTargetPosition == nil then return true end
	local at = self.GazeTargetPosition(targetId)
	if at == nil or not self._hasPose then return true end
	return SensingRules.HorizontalDistance(at, self._feet) <= self.GazeTargetNearRadius
end

function TensionDirector:_nearStage(s)
	if s.NearAnchor <= 0 or not self._hasPose or s.StageAnchor == "" then return true end
	local at = StagePoints.TryGet(s.StageAnchor)
	if at == nil then return true end
	return SensingRules.HorizontalDistance(self._feet, at) <= s.NearAnchor
end

function TensionDirector:_deepDwell(r, s, lastCall)
	local deep = self:_inScriptSpace(s)
		and (self.DeepInSpace == nil or self.DeepInSpace(if s.ExactSpace ~= Space.None then s.ExactSpace else s.Space, s.DeepMargin))
	local stale = F(self.Now - r.DeepCheckedAt) > 0.5
	r.DeepCheckedAt = self.Now
	if not deep then
		r.DeepSince = -1
		return false
	end
	if stale or r.DeepSince < 0 then r.DeepSince = self.Now end
	return r.Rearmed or lastCall or F(self.Now - r.DeepSince) >= s.Dwell
end

function TensionDirector:_triggered(r, minute)
	local s = r.Script
	local _, to = runWindow(r)
	local lastCall
	if self.Sequential then
		lastCall = r.GuidedAt >= 0 and F(self.Now - r.GuidedAt) >= D.SeqLenientSeconds -- 유도 지시 뒤 풀어 준다
	else
		lastCall = minute >= F(to - D.LastCallMinutes)
	end

	if self.Sequential and lastCall and s.Trigger == Trigger.GazeTarget and self:_inScriptSpace(s) then return true end

	-- 보고·지시로 시작하는 조우. 유도 뒤에는 그 방에 있기만 해도.
	if self.GazeTargetReportMode and s.ReportTriggerItem ~= "" then
		return (self._reportedId == s.ReportTriggerItem and F(self.Now - self._reportedAt) <= D.ReportedWindow) or (lastCall and self:_inScriptSpace(s))
	end
	if self.GazeTargetReportMode and s.OrderTriggerItem ~= "" then
		return (self.ItemOrdered ~= nil and self.ItemOrdered(s.OrderTriggerItem)) or (lastCall and self:_inScriptSpace(s))
	end

	if not self:_nearStage(s) then return false end
	if s.DeepMargin > 0 and s.Trigger == Trigger.DwellInSpace then return self:_deepDwell(r, s, lastCall) end
	-- 헛예고 뒤에는 그 방에 있기만 하면 된다.
	if r.Rearmed and (s.Trigger == Trigger.DwellInSpace or s.Trigger == Trigger.EnterSpace) then return self:_inScriptSpace(s) end

	local t = s.Trigger
	if t == Trigger.EnterSpace then
		return self:_inScriptSpace(s)
	elseif t == Trigger.DwellInSpace then
		return self:_inScriptSpace(s) and (lastCall or F(self.Now - self._spaceSince) >= s.Dwell)
	elseif t == Trigger.CorridorWalk then
		return self._space == Space.Corridor and (lastCall or self._walk >= s.Dwell)
	elseif t == Trigger.ViewingCctv then
		if not self:_viewingCctv() or F(self.Now - self._cctvSince) < s.Dwell then return false end
		if self.CctvPersonChannel == "" or lastCall or self.CctvAnyChannel then return true end
		return self._channel == self.CctvPersonChannel and F(self.Now - math.max(self._cctvSince, self._channelSince)) >= s.Dwell
	elseif t == Trigger.GazeTarget then
		if self.GazeTargetReady ~= nil and not self.GazeTargetReady(s.GazeTargetId) then return false end
		if self.GazeTargetReportMode then return self._reportHoldId == s.GazeTargetId and F(self.Now - self._reportHoldAt) <= D.ReportHoldWindow end
		if self.GazeTargetExitMode then return self:_exitTriggered(r, s) end
		return self._gazeId == s.GazeTargetId and self._gazeRun >= s.Dwell and self:_gazeTargetNear(s.GazeTargetId)
	end
	return false
end

function TensionDirector:_tryStartEncounter(minute, auditoryShown, slotBusy, overlayBusy)
	for _, r in self._runs do
		local blocked
		if self.Sequential then
			blocked = slotBusy or overlayBusy
		elseif r.Overlay then
			blocked = overlayBusy
		else
			blocked = slotBusy
		end
		if blocked then continue end
		if r.State ~= Run.Waiting or self.Now < r.RetryAt or not self:_slotOpen(r, minute) then continue end
		if self._held[r.Def.Id] then
			r.Waiting = "회피 불가 역설의 둘째 조우 — 겹칠 때만"
			continue
		end
		if not r.Forced and self.EncounterGate ~= nil and not self.EncounterGate(r) then
			r.Waiting = "앞선 지시 대기"
			continue
		end
		if not self:_triggered(r, minute) then
			r.Waiting = "방아쇠 대기"
			continue
		end

		-- 처음 조건이 갖춰진 때부터 잠깐 뒤 「다시 조건이 맞는 첫 순간」에 시작한다. 응시 순간·보고·지시 조우는 바로.
		if self.Sequential and not r.Forced and r.Script.Trigger ~= Trigger.GazeTarget and not self:_startsByItem(r.Script) then
			if r.ArmedAt < 0 then r.ArmedAt = F(self.Now + self:_range(D.SeqArmMin, D.SeqArmMax)) end
			if self.Now < r.ArmedAt then
				r.Waiting = "발동 직전"
				continue
			end
		end

		if self:_startsByItem(r.Script) then
			r.Waiting = ""
			r.Point = self:_pointFor(r.Script)
			self:_engage(r)
			return
		end
		if r.Script.Trigger == Trigger.GazeTarget then
			self:_begin(r, auditoryShown)
			return
		end

		-- 긴장 절정 중에는 조우를 미룬다 — 단 슬롯 끝 무렵부터는 그대로 건다.
		local _, slotTo = runWindow(r)
		if not r.Forced and not self.Sequential and self.Pacer.State == PacerState.Peak and minute < F(slotTo - D.LastCallMinutes) then
			r.Waiting = "긴장 절정 — 잠시 미룸"
			continue
		end
		if not self.Sequential then
			local ok, why = self._budget:CanStart(r.Def.Intensity, r.Def.IsCross, self.Now)
			if not ok then
				if r.Waiting ~= why then self:_note(r.Def.Id, "예산: " .. why) end
				r.Waiting = why
				continue
			end
		end

		self:_begin(r, auditoryShown)
		return
	end
end

function TensionDirector:_foreshadow(r, length)
	r.State = Run.Foreshadow
	r.PhaseEnds = F(self.Now + length)
	self.Pacer:Impulse(Impulse.Foreshadow)
	self:_emitEncounter(Phase.Foreshadow, r, "", length, "")
end

function TensionDirector:_begin(r, auditoryShown)
	r.Waiting = ""
	r.Point = self:_pointFor(r.Script)

	if r.Def.Intensity < 3 and r.Script.FixedForeshadow <= 0 then
		self:_engage(r)
		return
	end

	local scale = Moods.ForeshadowScale(self.Mood)
	if r.Script.FixedForeshadow > 0 then
		-- 보고 키로 건 시체 낙하는 전조를 줄이고 보고를 잠깐 멈춘다.
		local byReport = self.GazeTargetReportMode and r.Script.Trigger == Trigger.GazeTarget
			and self._reportHoldId == r.Script.GazeTargetId and F(self.Now - self._reportHoldAt) <= D.ReportHoldWindow
		local length = if byReport then D.ReportForeshadow else r.Script.FixedForeshadow
		if byReport then self._reportInterruptUntil = F(self.Now + D.ReportInterruptSeconds) end
		self:_foreshadow(r, length)
		return
	end

	-- 헛예고는 조우마다 한 번까지. 슬롯이 얼마 안 남았거나 이월됐거나 순서대로 여는 밤이면 속이지 않는다.
	local _, winTo = runWindow(r)
	if not r.Forced and not self.Sequential and r.FalseCount == 0 and not r.CarriedOver and self._minute < F(winTo - F(D.LastCallMinutes * 2)) then
		local pFalse = F((if auditoryShown >= Band.Band3 then D.FalseForeshadowChanceHigh else D.FalseForeshadowChance) * Moods.FalseScale(self.Mood))
		if self._rng:NextDouble() < pFalse then
			local d = F(self:_range(D.ForeshadowMin, D.ForeshadowMax) * scale)
			r.FalseCount += 1
			r.RetryAt = F(F(self.Now + d) + D.FalseRetry)
			r.Rearmed = true
			self.Pacer:Impulse(Impulse.FalseForeshadow)
			self:_emitEncounter(Phase.FalseForeshadow, r, "", d, "헛예고")
			return
		end
	end

	local length = if r.Forced then 2 else F(self:_range(D.ForeshadowMin, D.ForeshadowMax) * scale)
	if self._restarts > 0 and r.Def.Intensity >= 4 and self._seenHigh[r.Def.Id] then length = F(length * 0.5) end -- 이미 본 강도 4↑는 절반
	self:_foreshadow(r, length)
end

-- 전조 뒤 — 몹 대역이 있는 조우는 대역부터 세우고 보기를 기다린다(SightGated).
function TensionDirector:_engage(r)
	if not self.SightGated or not r.Script.NeedsSight then
		self:_confront(r)
		return
	end
	if r.Point == ZERO then r.Point = self:_pointFor(r.Script) end
	r.State = Run.Presenting
	r.PresentSince = self.Now
	r.Seen = false
	self:_note(r.Def.Id, "대역을 세움 — 플레이어가 보기를 기다림")
	self:_emitEncounter(Phase.Present, r, r.Script.Cue, D.PresentMaxSeconds, "")
end

function TensionDirector:_withdraw(r)
	self:_emitEncounter(Phase.Aborted, r, r.Script.Cue, 0, "못 보고 지나침")
	self:_note(r.Def.Id, "대역을 " .. tostring(D.PresentMaxSeconds) .. "초 동안 못 봄 — 거두고 다시 기다림")
	r.State = Run.Waiting
	r.RetryAt = F(self.Now + D.PresentRetrySeconds)
	r.Rearmed = true
	r.Point = ZERO
	r.Seen = false
end

function TensionDirector:_confront(r)
	local s = r.Script
	if not r.Forced and not r.Overlay then self._budget:Commit(r.Def.Intensity, self.Now) end
	if r.Def.Intensity >= 4 then self._seenHigh[r.Def.Id] = true end

	local window
	if s.IsPresence then
		if r.Forced then
			window = D.ForcedPresenceSeconds
		elseif self.Sequential then
			window = D.SeqPresenceSeconds
		else
			local _, to = runWindow(r)
			window = F(NightClock.RealSecondsAt(to, self._day) - NightClock.RealSecondsAt(self._minute, self._day))
			if window < 1 then window = 1 end
		end
	else
		window = F(s.Window * Moods.WindowScale(self.Mood))
	end

	r.State = Run.Active
	r.PhaseEnds = F(self.Now + window)
	r.ConfrontMinute = self._minute
	if self.Sequential and s.IsPresence then
		self._lastFinishAt = self.Now -- 존재형이 서는 순간에도 다음 차례는 쉬는 시간 뒤
		self._nextOpenAt = F(self.Now + self:_range(D.SeqRestMin, D.SeqRestMax))
	end
	self.Pacer:Impulse(Impulse.Confront, r.Def.Intensity)
	if s.Placement ~= Placement.None and r.Point == ZERO then r.Point = self:_pointFor(s) end

	self:_emitEncounter(Phase.Confront, r, s.Cue, window, "")
	-- CCTV를 보다 걸린 조우의 단서는 지금 채널을 단다.
	local cue = if s.Trigger == Trigger.ViewingCctv and s.Cue ~= "" and self._channel ~= "" then s.Cue .. "@" .. self._channel else s.Cue
	if s.Cue ~= "" then table.insert(self._out, JudgeSignal.Cue(cue, r.Point)) end
	if s.ExtraCue ~= "" then table.insert(self._out, JudgeSignal.Cue(s.ExtraCue, r.Point)) end
end

function TensionDirector:_release(r)
	local s = r.Script
	if s.ReleaseCue ~= "" then table.insert(self._out, JudgeSignal.Cue(s.ReleaseCue, r.Point)) end
	if s.Cue ~= "" then table.insert(self._out, JudgeSignal.CueEnd(s.Cue)) end
	if s.ExtraCue ~= "" then table.insert(self._out, JudgeSignal.CueEnd(s.ExtraCue)) end
	r.State = Run.Releasing
	r.PhaseEnds = F(self.Now + s.After)
	self:_emitEncounter(Phase.WindowClose, r, s.Cue, s.After, "")
end

function TensionDirector:_finish(r)
	r.State = Run.Done
	if not r.Forced and not r.Script.IsPresence then
		self._lastFinishAt = self.Now
		self._nextOpenAt = F(self.Now + self:_range(D.SeqRestMin, D.SeqRestMax))
	end
	self._encountersDone += 1
	if not r.Forced and not r.Overlay then
		self._budget:EndEncounter(self.Now, self:_range(SurpriseBudget.QuietMin, SurpriseBudget.QuietMax))
	end
	self:_emitEncounter(Phase.Result, r, r.Script.Cue, 0, "")
end

local function pastSlot(r, minute)
	if r.Script.Trigger == Trigger.GazeTarget then return minute >= NightClock.JudgingEnd end
	local _, to = runWindow(r)
	return minute >= to
end

function TensionDirector:_advanceRuns(minute)
	for _, r in self._runs do
		local state = r.State
		if state == Run.Foreshadow then
			if self.Now >= r.PhaseEnds then self:_engage(r) end
		elseif state == Run.Presenting then
			if r.Seen then
				self:_confront(r)
			elseif not self:_startsByItem(r.Script)
				and (F(self.Now - r.PresentSince) >= D.PresentMaxSeconds or (not r.Forced and not self.Sequential and pastSlot(r, minute))) then
				self:_withdraw(r)
			end
		elseif state == Run.Active then
			if self.Now >= r.PhaseEnds then self:_release(r) end
		elseif state == Run.Releasing then
			if self.Now >= r.PhaseEnds then self:_finish(r) end
		elseif state == Run.Waiting then
			if not r.Forced and not self.Sequential and pastSlot(r, minute) then -- 순서대로 여는 밤은 놓침이 없다
				-- 슬롯 A·B에서 못 걸린 조우는 판정 끝까지 넘긴다.
				if not r.CarriedOver and r.Slot ~= Slot.C and r.Script.Trigger ~= Trigger.GazeTarget and minute < NightClock.JudgingEnd then
					r.CarriedOver = true
					r.Rearmed = true
					self:_note(r.Def.Id, "슬롯 " .. SlotName[r.Slot] .. "에 방아쇠가 오지 않음(" .. r.Waiting .. ") — " .. NightClock.Clock(NightClock.JudgingEnd) .. "까지 넘김")
					continue
				end
				r.State = Run.Missed
				self:_note(r.Def.Id, "방아쇠가 끝내 오지 않음(" .. r.Waiting .. ") — 그 수칙을 거둔다")
				self.Missed:Fire(r.Def.Id)
			end
		end
	end
end

function TensionDirector:_pointFor(s)
	if s.StageAnchor ~= "" then
		local fixed = StagePoints.TryGet(s.StageAnchor) -- 씬이 정한 고정 자리
		if fixed then return fixed end
	end
	if not self._hasPose then return ZERO end
	local rad = F(self._yaw * DEG2RAD)
	local fwd = Vector3.new(F(math.sin(rad)), 0, F(math.cos(rad)))
	if s.Placement == Placement.BehindPlayer then return self._feet - fwd * s.Distance end
	if s.Placement == Placement.AheadOfPlayer then return self._feet + fwd * s.Distance end
	if s.Placement == Placement.CeilingAhead then return self._feet + fwd * s.Distance + Vector3.yAxis * 2.4 end
	return self._feet
end

-- ── 수칙 단서 ───────────────────────────────────────────
function TensionDirector:_exitGateBlocks(s)
	if self.InspectionPendingIn == nil or not table.find(TensionDirector.ExitSignalRules, s.RuleId) then return false end
	if s.RuleId == self._gateRule then return false end -- 회피 불가 밤: 점검이 남아도 울린다
	return self.InspectionPendingIn(s.Space)
end

function TensionDirector:_ruleReady(r)
	local s = r.Script
	if self:_exitGateBlocks(s) then return false end
	if s.WhileViewingCctv then
		if self.EmptyRoomChannel ~= "" and self._channel == self.EmptyRoomChannel then return false end
		return self:_viewingCctv() and F(self.Now - self._cctvSince) >= r.NeedDwell
	end
	if s.Zone ~= "" then
		local since = self._zoneSince[s.Zone]
		return self._zones[s.Zone] == true and since ~= nil and F(self.Now - since) >= r.NeedDwell
	end
	return self._space == s.Space and F(self.Now - self._spaceSince) >= r.NeedDwell
end

function TensionDirector:_tryRuleTriggers(minute)
	if not NightClock.IsJudging(minute) then return end
	local gapOk = F(self.Now - self._lastRuleCue) >= D.RuleGap
	for _, r in self._rules do
		if r.Done or r.Running then continue end
		if not gapOk and not r.Script.IgnoreGap then continue end -- 수업 종은 간격을 보지 않는다
		if not self:_ruleReady(r) then continue end
		self:_fireRule(r)
		return
	end
end

function TensionDirector:_otherChannel()
	local current = -1
	if string.sub(self._channel, 1, 7) == "cctv.ch" then
		current = tonumber(string.match(string.sub(self._channel, 8), "^%d+$")) or 0
	end
	local pick = self._rng:Next(EncounterScripts.CctvChannels - 1)
	if pick >= current and current >= 0 then pick += 1 end
	return "cctv.ch" .. pick
end

function TensionDirector:_fireRule(r)
	local s = r.Script
	local target = s.Target
	if target == "cctv" then target = if self.EmptyRoomChannel ~= "" then self.EmptyRoomChannel else self:_otherChannel() end
	local cue = if target ~= "" then s.Cue .. "@" .. target else s.Cue

	r.SentCue = cue
	r.FiredMinute = self._minute
	self._lastRuleCue = self.Now
	self.Pacer:Impulse(Impulse.RuleCue)
	table.insert(self._out, JudgeSignal.Cue(cue, self._feet))
	self:_emit(Kind.RuleCue, Phase.None, s.RuleId, cue, s.Space, 0, self._feet, s.Duration, "")

	if s.Duration <= 0 and not s.EndOnExit then
		self:_endRule(r)
		return
	end
	r.Running = true
	r.EndsAt = if s.EndOnExit then math.huge else F(self.Now + s.Duration)
end

function TensionDirector:_endRule(r)
	table.insert(self._out, JudgeSignal.CueEnd(r.SentCue))
	r.Running = false
	r.Done = true
	self:_emit(Kind.RuleCueEnd, Phase.None, r.Script.RuleId, r.SentCue, r.Script.Space, 0, self._feet, 0, "")
end

function TensionDirector:_advanceRules()
	for _, r in self._rules do
		if r.Running and self.Now >= r.EndsAt then self:_endRule(r) end
	end
end

function TensionDirector:_endOnExit(left)
	for _, r in self._rules do
		if r.Running and r.Script.EndOnExit and r.Script.Space == left then self:_endRule(r) end
	end
end

-- ── 가짜 놀람 · 그날의 빈 칸 ─────────────────────────────
function TensionDirector:_fakeAllowedHere(id)
	if self._day < (E.FakeStartDay[id] or 1) then return false end
	if id == TensionDirector.FakeGlimpse then return not self:Busy() end
	if id ~= TensionDirector.FakeBugs then return true end
	if not TensionDirector.FakeBugsEnabled then return false end
	if not table.find(TensionDirector.BugSpaces, self._exact) or F(self.Now - self._spaceSince) < D.BugDwellSeconds then return false end
	for _, r in self._runs do
		if r.State == Run.Waiting or r.State == Run.Done or r.State == Run.Missed then continue end
		if Vocabulary.Canonical(r.Script.Space) == self._space then return false end
	end
	return true
end

function TensionDirector:_hasSlotA()
	for _, r in self._runs do
		if r.Slot == Slot.A and not r.Forced then return true end
	end
	return false
end

function TensionDirector:_emitFake(id, text)
	self:_emit(Kind.FakeScare, Phase.None, id, "", self._space, 0, self._feet, 0, text)
end

function TensionDirector:_tryFakeScare(minute)
	if not NightClock.IsJudging(minute) or self.Now < self._nextFake then return end
	-- 1일차는 첫 조우의 결과를 본 뒤(또는 호출 2 뒤)에만. 슬롯 A에 조우가 없으면 호출 1 뒤부터.
	if self._day <= 1 and self._encountersDone == 0 and minute < (if self:_hasSlotA() then NightClock.Call2 else NightClock.Call1) then return end

	local cap = TensionPacer.FakeCap(self._day) + Moods.ExtraFakes(self.Mood)
	if self._fakesUsed >= cap then
		self._nextFake = F(self.Now + D.FakeGapMin)
		return
	end
	if not self.Pacer:AllowsFake() then return end
	if self.FakeBlocked ~= nil and self.FakeBlocked(self._feet) then return end -- 점검 대상 가까이에서는 미룬다

	local open = {}
	for _, id in TensionDirector.FakeScares do
		if self:_fakeAllowedHere(id) and (self._fakeCount[id] or 0) < D.FakePerId then table.insert(open, id) end
	end
	self._nextFake = F(self.Now + self:_range(D.FakeGapMin, D.FakeGapMax))
	if #open == 0 then return end

	local pick = open[self._rng:Next(#open) + 1]
	self._fakeCount[pick] = (self._fakeCount[pick] or 0) + 1
	self._fakesUsed += 1
	self.Pacer:Impulse(Impulse.Fake)
	self:_emitFake(pick, "")
end

-- atMinute(게임 분) 뒤 처음 걸 수 있을 때 한 번.
function TensionDirector:SetWildcard(fakeId, atMinute)
	self.Wildcard = fakeId or ""
	self._wildcardAt = atMinute
	self._wildcardFiredAt = -1
	self._wildcardDone = self.Wildcard == ""
	if self.Wildcard ~= "" then self:_note(self.Wildcard, "그날의 빈 칸 — " .. NightClock.Clock(atMinute) .. " 뒤") end
end

function TensionDirector:_tryWildcard(minute)
	if self._wildcardDone or self.Wildcard == "" or minute < self._wildcardAt or not NightClock.IsJudging(minute) then return end
	if not self:_fakeAllowedHere(self.Wildcard) then return end
	if self.FakeBlocked ~= nil and self.FakeBlocked(self._feet) then return end
	self._wildcardDone = true
	self._wildcardFiredAt = minute
	self.Pacer:Impulse(Impulse.Fake)
	self:_note(self.Wildcard, "그날의 빈 칸")
	self:_emitFake(self.Wildcard, "빈 칸")
end

-- ── 중단·재시작·디버그 ─────────────────────────────────
-- 진행 중인 조우·단서를 끝 단서 없이 즉시 거둔다(붙잡힘·04:00).
function TensionDirector:AbortAll(reason)
	for _, r in self._runs do
		if r.State ~= Run.Foreshadow and r.State ~= Run.Active and r.State ~= Run.Releasing and r.State ~= Run.Presenting then continue end
		r.State = Run.Done
		self:_emitEncounter(Phase.Aborted, r, r.Script.Cue, 0, reason)
	end
	for _, r in self._rules do
		if not r.Running then continue end
		r.Running = false
		r.Done = true
		self:_emit(Kind.RuleCueEnd, Phase.Aborted, r.Script.RuleId, r.SentCue, r.Script.Space, 0, self._feet, 0, reason)
	end
	table.clear(self._out)
end

-- 밤 재시작 — startMinute 이후에 일어난 조우·단서는 다시 기다리고, 그 전에 끝난 것은 그대로 둔다.
function TensionDirector:ResetToRest(restarts, startMinute)
	self:AbortAll("재시작")
	self._restarts = restarts
	self._budget = SurpriseBudget.new(self._day)
	self.Pacer:Reset()

	for _, r in self._runs do
		local before = r.ConfrontMinute >= 0 and r.ConfrontMinute < startMinute
		if before and not r.Forced then
			r.State = Run.Done
			if not r.Overlay then self._budget:Commit(r.Def.Intensity, -math.huge) end
			continue
		end
		if r.Forced then continue end
		r.State = Run.Waiting
		r.RetryAt = 0
		r.Rearmed = false
		r.CarriedOver = false
		r.Waiting = ""
		r.ConfrontMinute = -1
		r.Point = ZERO
		r.Seen = false
		r.ExitArmed = false
		r.DeepSince = -1
		r.GuidedAt = -1
		r.OpenedAt = -1
		r.ArmedAt = -1
	end

	self._lastFinishAt = -math.huge
	self._nextOpenAt = -math.huge
	-- 체크포인트 전에 이미 걸린 빈 칸은 다시 걸지 않는다.
	if self._wildcardFiredAt >= 0 and self._wildcardFiredAt < startMinute then
		self._wildcardDone = true
	else
		self._wildcardDone = self.Wildcard == ""
		self._wildcardFiredAt = -1
	end

	for _, r in self._rules do
		if r.FiredMinute >= 0 and r.FiredMinute < startMinute then continue end
		r.Done = false
		r.Running = false
		r.FiredMinute = -1
		r.NeedDwell = self:_range(r.Script.DwellMin, r.Script.DwellMax)
	end

	table.clear(self._fakeCount)
	self._fakesUsed = 0
	self._encountersDone = 0
	self._lastRuleCue = -math.huge
	self._nextFake = F(self.Now + self:_range(F(D.FakeGapMin * 0.5), F(D.FakeGapMax * 0.5)))
	self._space = Space.None
	self._exact = Space.None
	table.clear(self._zones)
	self._walk = 0
	self._hasPose = false
end

-- 디버그: 그 조우를 지금 바로 시작한다(전조 2초). 진행 중인 조우는 먼저 중단한다.
function TensionDirector:ForceEncounter(encounterId)
	local script = EncounterScripts.Find(encounterId)
	local def = ProgramCatalog.Encounter(encounterId)
	if script == nil or def == nil then return false end
	self:AbortAll("디버그 강제 실행")
	local run = newRun(Slot.A, def, script)
	run.Forced = true
	table.insert(self._runs, run)
	self:_note(encounterId, "디버그 강제 실행")
	self:_begin(run, Band.Band0)
	return true
end

-- 밤새 서 있는 조우를 곧바로 시작한다(다른 조우가 진행 중이면 false).
function TensionDirector:StartNow(encounterId)
	local script = EncounterScripts.Find(encounterId)
	local def = ProgramCatalog.Encounter(encounterId)
	if script == nil or def == nil or self:Busy() then return false end
	local run = newRun(Slot.C, def, script)
	run.Forced = true
	table.insert(self._runs, run)
	run.Point = self:_pointFor(script)
	self:_note(encounterId, "밤새 서 있던 것 — 곧바로")
	self:_engage(run)
	return true
end

function TensionDirector:ForceFake(fakeId)
	if not table.find(TensionDirector.FakeScares, fakeId) then return false end
	self:_note(fakeId, "디버그 강제 실행")
	self:_emitFake(fakeId, "")
	return true
end

function TensionDirector:FireRuleNow(ruleId)
	local script = EncounterScripts.FindRuleTrigger(ruleId)
	if script == nil then return false end
	local run = nil
	for _, r in self._rules do
		if r.Script.RuleId == ruleId then run = r end
	end
	if run == nil then
		run = newRuleRun(script)
		table.insert(self._rules, run)
	end
	if run.Running then self:_endRule(run) end
	run.Done = false
	self:_fireRule(run)
	return true
end

function TensionDirector:EndRuleNow(ruleId)
	for _, r in self._rules do
		if r.Script.RuleId == ruleId and r.Running then
			self:_endRule(r)
			return true
		end
	end
	return false
end

-- 대면 중인 그 조우의 창을 지금 닫는다(연출이 먼저 끝났을 때).
function TensionDirector:CloseWindowNow(encounterId)
	for _, r in self._runs do
		if r.Def.Id == encounterId and r.State == Run.Active then
			r.PhaseEnds = self.Now
			return true
		end
	end
	return false
end

function TensionDirector:SkipPhase()
	for _, r in self._runs do
		if r.State == Run.Foreshadow or r.State == Run.Active or r.State == Run.Releasing then r.PhaseEnds = self.Now end
	end
end

-- ── 도구 ───────────────────────────────────────────────
function TensionDirector:_note(source, text)
	local key = source .. "|" .. text
	if key == self._lastNote then return end
	self._lastNote = key
	self:_emit(Kind.Note, Phase.None, source, "", self._space, 0, ZERO, 0, text)
end

function TensionDirector:_emit(kind, phase, source, cue, space, intensity, point, duration, text)
	self.Emitted:Fire(table.freeze({
		Kind = kind, Phase = phase, SourceId = source or "", CueId = cue or "", Space = space,
		Intensity = intensity, Point = point, Duration = duration, Text = text or "",
	}))
end

function TensionDirector:_emitEncounter(phase, r, cue, duration, text)
	self:_emit(Kind.Encounter, phase, r.Def.Id, cue, r.Script.Space, r.Def.Intensity, r.Point, duration, text)
end

function TensionDirector:_range(min, max)
	return F(min + F(F(self._rng:NextDouble()) * F(max - min)))
end

return table.freeze(TensionDirector)
