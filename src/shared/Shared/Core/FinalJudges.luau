-- 새 수칙 판정기(유니티 FinalJudges.cs). 수칙 ID → 판정기. 판정 수치는 DT Rule_Table 덤프(CoreData.Program.Judge)에서 읽는다.
-- 이식 범위: 사용 중인 수칙 32장 전부(P3-3a 11장 + P3-3b 21장). 폐기 5장(C1·C5·T3·T5·L5)의 판정기는 옮기지 않는다 — Create가 nil이면 책이 건너뛴다.
-- float는 F32로 맞춘다(문턱·누적). 시간은 판정 시계(ms 정수)로 잰다.
-- Core 순수 모듈 — 월드를 참조하지 않는다. 책(FinalRuleBook)은 judge.Book으로 받는다.
local Core = script.Parent
local F32 = require(Core.F32)
local Vocabulary = require(Core.Vocabulary)
local ProgramCatalog = require(Core.ProgramCatalog)
local SensingRules = require(Core.SensingRules)
local SampleStreak = require(Core.SampleStreak)
local Cues = require(Core.FinalCues)
local Deltas = require(Core.Deltas)
local InspectionCatalog = require(Core.InspectionCatalog)

local F = F32.r
local K, Space, Src = Vocabulary.SignalKind, Vocabulary.SpaceId, Vocabulary.ActionSource

local FinalJudges = {}

-- ── 클래스 도구 ────────────────────────────────────────
local function class(base)
	local c = {}
	c.__index = c
	if base then setmetatable(c, {__index = base}) end
	return c
end

-- DT Rule_Table 판정 수치(float32). 없거나 비면 오류(유니티 DesignData.Judge가 던지는 것과 같다).
local function J(id, column)
	return ProgramCatalog.Judge(id, column)
end
FinalJudges.J = J

-- ── 판정기 바탕(유니티 FinalJudge) ──────────────────────
local FinalJudge = class(nil)
FinalJudge.__name = "FinalJudge"

local function initJudge(self)
	self.Def = nil -- RuleDef (책이 붙인다)
	self.Book = nil -- 판정 책 (책이 붙인다)
	self.Triggered = false -- 그 밤 방아쇠가 한 번 이상 왔는지
	self.Violated = false -- 그 밤 위반했는지(일반 수칙은 첫 위반에서 한 번만 물린다)
	return self
end

-- 지금 상태 한 줄(디버그 콘솔). 진행 중인 에피소드가 없으면 빈 문자열.
function FinalJudge:Status() return "" end
-- 판정 구간의 신호 하나.
function FinalJudge:Observe(s, w) end
-- 진행 중이던 에피소드를 버린다(재시작).
function FinalJudge:ResetEpisode() end
function FinalJudge:Trigger() self.Triggered = true end
-- 일반 수칙 위반의 델타(기본 Deltas.RuleViolation).
function FinalJudge:ViolationDelta() return Deltas.RuleViolation end
function FinalJudge:Violate(reason) self.Book:ReportViolation(self, reason) end
function FinalJudge:Keep(reason) self.Book:ReportThreatKept(self, reason) end

-- 단서 ID가 맞는지(@ 뒤 대상은 무시).
local function isCue(s, kind, cueId)
	if s.Kind ~= kind then return false end
	local id = s.TargetId
	local at = string.find(id, "@", 1, true)
	return (if at then string.sub(id, 1, at - 1) else id) == cueId
end
-- 단서 ID의 @ 뒤 대상. 없으면 빈 문자열.
local function cueTarget(s)
	local at = string.find(s.TargetId, "@", 1, true)
	return if at then string.sub(s.TargetId, at + 1) else ""
end
FinalJudges.IsCue = isCue
FinalJudges.CueTarget = cueTarget

-- ── 단서 에피소드 바탕(유니티 CueEpisodeJudge) ───────────
local CueEpisodeJudge = class(FinalJudge)

local function initCue(self, cueId)
	initJudge(self)
	self.CueId = cueId
	self.Active = false -- 에피소드 진행 중
	self.Settled = false -- 이 에피소드에서 이미 정산했는지(위협 수칙은 에피소드마다 한 번)
	self.StartMs = 0 -- 시작 시각(판정 ms)
	return self
end

function CueEpisodeJudge:Status() return if self.Active then "단서 진행 중 " else "" end

function CueEpisodeJudge:Observe(s, w)
	if isCue(s, K.CueStarted, self.CueId) then
		self.Active = true
		self.Settled = false
		self.StartMs = w.NowMs
		if self:OnStart(s, w) then self:Trigger() else self.Active = false end
		return
	end
	if not self.Active then return end
	if isCue(s, K.SequenceEnded, self.CueId) then
		self:OnEnd(w)
		return
	end
	self:OnSignal(s, w)
end

function CueEpisodeJudge:ResetEpisode()
	self.Active = false
	self.Settled = false
end

-- 시작. false면 이 단서는 이 플레이어에게 해당하지 않는다(방아쇠 아님).
function CueEpisodeJudge:OnStart(s, w) return true end
-- 단서 끝.
function CueEpisodeJudge:OnEnd(w) self.Active = false end
-- 진행 중 신호.
function CueEpisodeJudge:OnSignal(s, w) end

-- 에피소드 실패로 끝낸다.
function CueEpisodeJudge:Fail(reason)
	if self.Settled then return end
	self.Settled = true
	self.Active = false
	self:Violate(reason)
end

-- 에피소드 성공으로 끝낸다(위협 수칙만 신뢰 +3).
function CueEpisodeJudge:Pass(reason)
	if self.Settled then return end
	self.Settled = true
	self.Active = false
	if self.Def.IsThreat then self:Keep(reason) end
end

-- 경과(초, float32).
function CueEpisodeJudge:Elapsed(w)
	return F((w.NowMs - self.StartMs) / 1000)
end

-- ── H2: 연출이 연 문을 닫으면 위반 ──────────────────────
local DoorKeepOpenJudge = class(FinalJudge)
function DoorKeepOpenJudge.new()
	local self = setmetatable(initJudge({}), DoorKeepOpenJudge)
	self._opened = {}
	return self
end
function DoorKeepOpenJudge:Observe(s, w)
	if s.Kind == K.DoorAutoOpenObserved then
		self._opened[s.TargetId] = true
		self:Trigger()
		return
	end
	if s.Kind == K.DoorCommandAccepted and s.Flag and s.Source == Src.Player and self._opened[s.TargetId] then
		self:Violate(s.TargetId .. " 닫음")
	end
end
function DoorKeepOpenJudge:ResetEpisode() self._opened = {} end

-- ── C4: 붉은 불빛 단서 동안 손전등이 grace초 넘게 켜져 있으면 위반 ─
local LightOffJudge = class(CueEpisodeJudge)
function LightOffJudge.new(cueId, graceSeconds)
	local self = setmetatable(initCue({}, cueId), LightOffJudge)
	self._grace = F(graceSeconds)
	self._onFor = 0
	return self
end
function LightOffJudge:OnStart(s, w)
	self._onFor = 0
	return true
end
function LightOffJudge:OnSignal(s, w)
	if s.Kind ~= K.Tick then return end
	if not w.Flashlight then
		self._onFor = 0
		return
	end
	self._onFor = F(self._onFor + F(s.Value))
	if self._onFor > self._grace then self:Fail("초록 불빛 아래에서 손전등을 켬") end
end
function LightOffJudge:ResetEpisode()
	CueEpisodeJudge.ResetEpisode(self)
	self._onFor = 0
end

-- ── S2·L2: 단서(깨지는 소리) 뒤 grace초 안에 그 공간을 나가야 한다 ─
-- 단서 때 그 공간 안에 있었을 때만 해당한다. 유예가 지난 뒤에도 안에 있거나 다시 들어오면 위반.
local LeaveAfterCueJudge = class(CueEpisodeJudge)
function LeaveAfterCueJudge.new(cueId, graceSeconds)
	local self = setmetatable(initCue({}, cueId), LeaveAfterCueJudge)
	self._grace = F(graceSeconds)
	self._inside = false
	self._closed = false
	return self
end
function LeaveAfterCueJudge:Status()
	return if self._closed then "종료된 공간 " else CueEpisodeJudge.Status(self)
end
function LeaveAfterCueJudge:Observe(s, w)
	if self.Def ~= nil and Vocabulary.Canonical(s.Space) == self.Def.Space then
		if s.Kind == K.SpaceEntered then self._inside = true
		elseif s.Kind == K.SpaceExited then self._inside = false end

		if self._closed and s.Kind == K.SpaceEntered and not self.Violated then
			self:Violate("종료된 공간에 다시 들어감")
			return
		end
	end
	CueEpisodeJudge.Observe(self, s, w)
end
function LeaveAfterCueJudge:OnStart(s, w)
	self._inside = self.Def == nil or w.Space == self.Def.Space
	return self._inside -- 듣지 못한 소리로는 벌하지 않는다
end
function LeaveAfterCueJudge:OnEnd(w) end -- 소리가 끝나도 유예는 흐른다.
function LeaveAfterCueJudge:OnSignal(s, w)
	if s.Kind ~= K.Tick or self:Elapsed(w) < self._grace then return end
	self._closed = true
	if self._inside then self:Fail(self._grace .. "초 뒤에도 안에 있음") else self:Pass("유예 안에 나감") end
end
function LeaveAfterCueJudge:ResetEpisode()
	CueEpisodeJudge.ResetEpisode(self)
	self._inside = false
	self._closed = self.Triggered and not self.Active -- 재시작: 방아쇠가 이미 났고 마감이 지났다면 종료 상태 유지
end

-- ── K2: 단서가 가리킨 빈 방 채널을 limit초 넘게 보면 위반 ───
local DontWatchJudge = class(CueEpisodeJudge)
function DontWatchJudge.new(cueId, limitSeconds, reason)
	local self = setmetatable(initCue({}, cueId), DontWatchJudge)
	self._limit = F(limitSeconds)
	self._reason = reason or "빈 방을 오래 봄"
	self._channel = ""
	self._streak = SampleStreak.new()
	return self
end
function DontWatchJudge:OnStart(s, w)
	self._channel = cueTarget(s)
	self._streak:Clear()
	return self._channel ~= ""
end
function DontWatchJudge:OnSignal(s, w)
	if s.Kind ~= K.CctvViewSample then return end
	if self._streak:Feed(s.TargetId == self._channel, s.Value, SensingRules.GazeGapSeconds) >= self._limit then
		self:Fail(self._reason)
	end
end
function DontWatchJudge:ResetEpisode()
	CueEpisodeJudge.ResetEpisode(self)
	self._streak:Clear()
end

-- ── K3·C6: 그 공간에 연속으로 오래 머물면 위반(한 번 들어가면 방아쇠) ─
local DwellSpaceJudge = class(FinalJudge)
function DwellSpaceJudge.new(space, limitSeconds)
	local self = setmetatable(initJudge({}), DwellSpaceJudge)
	self._space = space
	self._limit = F(limitSeconds)
	self._dwell = 0
	self._serial = -1
	return self
end
function DwellSpaceJudge:Observe(s, w)
	-- 103차 QA: 판정을 쉬는 동안(이완 구간) 나갔다 들어왔으면 연속이 아니다.
	if w.SpaceSerial ~= self._serial then
		self._serial = w.SpaceSerial
		self._dwell = 0
	end
	if w.Space ~= self._space then
		self._dwell = 0
		return
	end
	if s.Kind ~= K.Tick then return end
	if w.DwellPaused ~= nil and w.DwellPaused(self._space) then return end -- 104차 QA: 그 공간에서 할 일을 하는 중 — 멈춤(0으로 돌리지 않음)
	self:Trigger()
	self._dwell = F(self._dwell + F(s.Value))
	if self._dwell >= self._limit then
		self._dwell = 0
		local name = if self._space == Space.SecurityRoom then "경비실" elseif self._space == Space.Classroom then "교실" else tostring(self._space)
		self:Violate(name .. "에 " .. self._limit .. "초 머묾")
	end
end
function DwellSpaceJudge:ResetEpisode() self._dwell = 0 end

-- ── G1: 복도에서 연속으로 뛰면 위반(짧은 발걸음은 봐준다) ──
local NoRunningJudge = class(FinalJudge)
function NoRunningJudge.new(limitSeconds)
	local self = setmetatable(initJudge({}), NoRunningJudge)
	self._limit = F(limitSeconds)
	self._run = 0
	return self
end
function NoRunningJudge:Observe(s, w)
	if w.Space ~= Space.Corridor then
		self._run = 0
		return
	end
	if not w.Running then self._run = 0 end
	if s.Kind ~= K.Tick then return end
	self:Trigger()
	if not w.Running then return end
	self._run = F(self._run + F(s.Value))
	if self._run >= self._limit then self:Violate("복도에서 뜀") end
end
function NoRunningJudge:ResetEpisode() self._run = 0 end

-- ── G4: 태블릿을 올린 채 걸은 시간이 limit초를 넘으면 위반 ──
local NoWalkingWithTabletJudge = class(FinalJudge)
function NoWalkingWithTabletJudge.new()
	local self = setmetatable(initJudge({}), NoWalkingWithTabletJudge)
	self._limit = J(110035, "Judge_Time") -- DT Rule 110035 G4
	self._step = J(110035, "Judge_Dist") -- DT Rule 110035 G4: 걷기 = 자세 샘플 사이 수평 이동이 이 값(m)을 넘음
	self._last = Vector3.zero
	self._hasLast = false
	self._moving = false
	self._walk = 0
	return self
end
function NoWalkingWithTabletJudge:Observe(s, w)
	if s.Kind == K.PlayerPose then
		self._moving = self._hasLast and SensingRules.HorizontalDistance(s.Point, self._last) > self._step
		self._last = s.Point
		self._hasLast = true
		return
	end
	if s.Kind ~= K.Tick then return end
	if not w.TabletOpen then
		self._walk = 0
		return
	end
	self:Trigger()
	if not self._moving then
		self._walk = 0
		return
	end
	self._walk = F(self._walk + F(s.Value))
	if self._walk >= self._limit then
		self._walk = 0
		self:Violate("태블릿을 보며 걸음")
	end
end
function NoWalkingWithTabletJudge:ResetEpisode()
	self._hasLast = false
	self._moving = false
	self._walk = 0
end

-- ── K5: 전화가 세 번 울린 뒤에 받아야 한다 ────────────────
local AnswerAfterRingsJudge = class(CueEpisodeJudge)
function AnswerAfterRingsJudge.new()
	local self = setmetatable(initCue({}, Cues.PhoneRing), AnswerAfterRingsJudge)
	-- 세 번째 벨이 끝나기 전 = (RingsBeforeAnswer - 1) * RingPeriod + RingSeconds (유니티 EarliestAnswerSeconds)
	local period, ringSeconds = J(110033, "Judge_Time"), J(110033, "Judge_Time2")
	local rings = ProgramCatalog.JudgeInt(110033, "Judge_Count")
	self._earliest = F(F((rings - 1) * period) + ringSeconds)
	return self
end
function AnswerAfterRingsJudge:OnEnd(w)
	if not self.Settled then self:Fail("전화를 받지 않음") end
	self.Active = false
end
function AnswerAfterRingsJudge:OnSignal(s, w)
	if s.Kind ~= K.PhoneAnswered then return end
	if F(self:Elapsed(w) + F(1e-3)) < self._earliest then self:Fail("세 번 울리기 전에 받음") else self:Pass("세 번 울린 뒤 받음") end
end

-- ── G3·K4: 판정 조건이 없는 수칙(기록만) ──────────────────
local RecordOnlyJudge = class(FinalJudge)
function RecordOnlyJudge.new() return setmetatable(initJudge({}), RecordOnlyJudge) end

-- 개발 로그용 수치 표기(float32 꼬리 자리를 자른다).
local function num(v) return string.format("%.7g", v) end
-- 단서 ID의 @ 앞(유니티 ParadoxRun.CueId).
local function cueBase(id)
	local at = string.find(id, "@", 1, true)
	return if at then string.sub(id, 1, at - 1) else id
end

-- ── H1·L4: 기준점 반경 안으로 들어가면 위반. 방아쇠 반경 안으로 오면 방아쇠 ─
local ProximityAvoidJudge = class(FinalJudge)
function ProximityAvoidJudge.new(anchor, radius, triggerRadius)
	local self = setmetatable(initJudge({}), ProximityAvoidJudge)
	self._anchor, self._radius, self._trigger = anchor, F(radius), F(triggerRadius)
	return self
end
function ProximityAvoidJudge:Observe(s, w)
	if s.Kind ~= K.PlayerPose then return end
	local a = self.Book:AnchorOf(self._anchor)
	if not a then return end
	local d = SensingRules.HorizontalDistance(s.Point, a)
	if d < self._trigger then self:Trigger() end
	if d < self._radius then self:Violate(self._anchor .. " 반경 " .. num(self._radius) .. "m 진입") end
end

-- ── L1: 기준점 반경 안에 연속으로 오래 서 있으면 위반 ──────
local DwellNearJudge = class(FinalJudge)
function DwellNearJudge.new(anchor, radius, triggerRadius, limitSeconds)
	local self = setmetatable(initJudge({}), DwellNearJudge)
	self._anchor, self._radius, self._trigger, self._limit = anchor, F(radius), F(triggerRadius), F(limitSeconds)
	self._inside = false
	self._dwell = 0
	return self
end
function DwellNearJudge:Observe(s, w)
	if s.Kind == K.PlayerPose then
		local a = self.Book:AnchorOf(self._anchor)
		if not a then return end
		local d = SensingRules.HorizontalDistance(s.Point, a)
		if d < self._trigger then self:Trigger() end
		self._inside = d < self._radius
		if not self._inside then self._dwell = 0 end
		return
	end
	if s.Kind == K.Tick and self._inside then
		self._dwell = F(self._dwell + F(s.Value))
		if self._dwell >= self._limit then self:Violate(self._anchor .. " 곁 " .. num(self._limit) .. "초") end
	end
end
function DwellNearJudge:ResetEpisode()
	self._inside = false
	self._dwell = 0
end

-- ── H3(위협): 발소리가 시작되면 제한 시간 안에 방으로 들어가 끝난 뒤 여유 시간까지 머문다 ─
local TakeShelterJudge = class(CueEpisodeJudge)
function TakeShelterJudge.new(cueId, limitSeconds, afterSeconds)
	local self = setmetatable(initCue({}, cueId), TakeShelterJudge)
	self._limit, self._after = F(limitSeconds), F(afterSeconds)
	self._sheltered = false
	self._endMs = -1
	return self
end
local function inRoom(w) return w.Space ~= Space.None and w.Space ~= Space.Corridor end
function TakeShelterJudge:OnStart(s, w)
	self._sheltered = inRoom(w)
	self._endMs = -1
	return true
end
function TakeShelterJudge:OnEnd(w)
	if not self._sheltered then
		self:Fail("발소리가 끝날 때까지 대피하지 않음")
		return
	end
	self._endMs = w.NowMs -- 여유 시간 동안 계속 본다(Active 유지).
end
function TakeShelterJudge:OnSignal(s, w)
	if s.Kind == K.SpaceEntered or s.Kind == K.SpaceExited then
		local now = inRoom(w)
		if self._sheltered and not now then
			self:Fail("대피한 방에서 너무 일찍 나옴")
			return
		end
		if now then self._sheltered = true end
		return
	end
	if s.Kind ~= K.Tick then return end
	if not self._sheltered and self:Elapsed(w) >= self._limit then
		self:Fail(num(self._limit) .. "초 안에 대피하지 않음")
		return
	end
	if self._endMs >= 0 and w.NowMs - self._endMs >= self.Book.WorldClass.ToMs(self._after) then self:Pass("발소리 대피") end
end
function TakeShelterJudge:ResetEpisode()
	CueEpisodeJudge.ResetEpisode(self)
	self._endMs = -1
	self._sheltered = false
end

-- ── H4(위협): 부르는 목소리에 응답하지 않는다(돌아봄·정면에 둠·다가감) ─
local DontAnswerJudge = class(CueEpisodeJudge)
function DontAnswerJudge.new(cueId)
	local self = setmetatable(initCue({}, cueId), DontAnswerJudge)
	self._source = Vector3.zero
	self._startAngle = -1
	self._startDistance = -1
	return self
end
function DontAnswerJudge:_angleTo(w)
	local to = Vector3.new(self._source.X - w.Feet.X, 0, self._source.Z - w.Feet.Z)
	if F(F(to.X * to.X) + F(to.Z * to.Z)) < F(0.0001) then return 0 end
	return SensingRules.Angle(w:Forward(), to)
end
function DontAnswerJudge:_baseline(w)
	self._startAngle = self:_angleTo(w)
	self._startDistance = SensingRules.HorizontalDistance(w.Feet, self._source)
end
function DontAnswerJudge:OnStart(s, w)
	self._source = s.Point
	self._startAngle = -1
	self._startDistance = -1
	if w.HasPose then self:_baseline(w) end
	return true
end
function DontAnswerJudge:OnEnd(w) self:Pass("목소리에 응답하지 않음") end
function DontAnswerJudge:OnSignal(s, w)
	if s.Kind ~= K.PlayerPose then return end
	if self._startAngle < 0 then
		self:_baseline(w)
		return
	end
	local now = self:_angleTo(w)
	if F(self._startAngle - now) >= J(110004, "Judge_Angle") then
		self:Fail("목소리 쪽으로 돌아봄")
		return
	end
	if self._startAngle > J(110004, "Judge_Angle3") and now <= J(110004, "Judge_Angle2") then
		self:Fail("목소리를 정면에 둠")
		return
	end
	if F(self._startDistance - SensingRules.HorizontalDistance(w.Feet, self._source)) > J(110004, "Judge_Dist") then
		self:Fail("목소리 쪽으로 다가감")
	end
end

-- ── C2·T7: 대상을 연속으로 오래 응시하면 위반(응시 틈 허용) ─
local DontStareJudge = class(FinalJudge)
function DontStareJudge.new(cueId, target, limitSeconds)
	local self = setmetatable(initJudge({}), DontStareJudge)
	self._cue, self._target, self._limit = cueId, target, F(limitSeconds)
	self._streak = SampleStreak.new()
	return self
end
function DontStareJudge:Observe(s, w)
	if isCue(s, K.CueStarted, self._cue) then
		self:Trigger()
		return
	end
	if s.Kind ~= K.GazeSample then return end
	local hit = s.TargetId == self._target
	if hit then self:Trigger() end
	if self._streak:Feed(hit, s.Value, SensingRules.GazeGapSeconds) >= self._limit then
		self._streak:Clear()
		self:Violate(self._target .. " " .. num(self._limit) .. "초 응시")
	end
end
function DontStareJudge:ResetEpisode() self._streak:Clear() end

-- ── C3(위협): 단서부터 끝 단서(종)까지 제자리. 시작 때 그 공간에 있어야 해당 ─
local StayStillJudge = class(CueEpisodeJudge)
function StayStillJudge.new(cueId, endCueId)
	local self = setmetatable(initCue({}, cueId), StayStillJudge)
	self._endCue = endCueId
	self._hasAnchor = false
	self._anchor = Vector3.zero
	return self
end
function StayStillJudge:OnStart(s, w)
	if self.Def ~= nil and self.Def.Space ~= Space.None and w.Space ~= self.Def.Space then return false end
	self._hasAnchor = w.HasPose
	self._anchor = w.Feet
	return true
end
function StayStillJudge:OnEnd(w) self:Pass("종이 그칠 때까지 정지") end
function StayStillJudge:OnSignal(s, w)
	if isCue(s, K.CueStarted, self._endCue) then
		self:Pass("종이 울릴 때까지 정지")
		return
	end
	if s.Kind ~= K.PlayerPose then return end
	if not self._hasAnchor then
		self._hasAnchor = true
		self._anchor = s.Point
		return
	end
	if not SensingRules.IsStill(self._anchor, s.Point) then self:Fail("수업 중 움직임") end
end

-- ── S5(위협): 여유 시간 안에 손전등을 끄고 끝날 때까지 불을 끈 채 제자리 ─
local WaitInDarkJudge = class(CueEpisodeJudge)
function WaitInDarkJudge.new(cueId, graceSeconds, alsoIn)
	local self = setmetatable(initCue({}, cueId), WaitInDarkJudge)
	self._grace = F(graceSeconds)
	self._alsoIn = alsoIn or Space.None -- 70차: 수칙 공간 말고도 해당하는 공간(S5는 복도)
	self._settledIn = false
	self._anchor = Vector3.zero
	return self
end
function WaitInDarkJudge:OnStart(s, w)
	if self.Def ~= nil and self.Def.Space ~= Space.None and w.Space ~= self.Def.Space and (self._alsoIn == Space.None or w.Space ~= self._alsoIn) then return false end
	self._settledIn = false
	return true
end
function WaitInDarkJudge:OnEnd(w)
	if not self._settledIn and w.Flashlight then
		self:Fail("불을 끄지 않음")
		return
	end
	self:Pass("불을 끄고 기다림")
end
function WaitInDarkJudge:OnSignal(s, w)
	if s.Kind == K.Tick and not self._settledIn and self:Elapsed(w) >= self._grace then
		if w.Flashlight then
			self:Fail(num(self._grace) .. "초 안에 불을 끄지 않음")
			return
		end
		self._settledIn = true
		self._anchor = w.Feet
		return
	end
	if not self._settledIn then return end
	if s.Kind == K.FlashlightChanged and s.Flag then
		self:Fail("기다리는 중 불을 켬")
		return
	end
	if s.Kind == K.PlayerPose and w.HasPose and not SensingRules.IsStill(self._anchor, s.Point) then self:Fail("기다리는 중 움직임") end
end

-- ── T1: 단서 때 그 공간에 있었다면 제한 시간 안에 나온다 ────
-- 유니티의 noReentry 갈래는 쓰는 수칙이 없어 옮기지 않았다(S2·L2는 LeaveAfterCueJudge).
local ExitWithinJudge = class(CueEpisodeJudge)
function ExitWithinJudge.new(cueId, limitSeconds)
	local self = setmetatable(initCue({}, cueId), ExitWithinJudge)
	self._limit = F(limitSeconds)
	self._inside = false
	return self
end
function ExitWithinJudge:OnStart(s, w)
	self._inside = self.Def == nil or w.Space == self.Def.Space
	return self._inside
end
function ExitWithinJudge:OnEnd(w) end -- 소리가 끝나도 제한 시간은 흐른다.
function ExitWithinJudge:OnSignal(s, w)
	if not self._inside then
		self.Active = false
		return
	end
	if s.Kind == K.SpaceExited and self.Def ~= nil and Vocabulary.Canonical(s.Space) == self.Def.Space then
		self._inside = false
		self:Pass("제한 시간 안에 나옴")
		return
	end
	if s.Kind == K.Tick and self:Elapsed(w) >= self._limit then self:Fail(num(self._limit) .. "초 안에 나오지 않음") end
end
function ExitWithinJudge:ResetEpisode()
	CueEpisodeJudge.ResetEpisode(self)
	self._inside = false
end

-- ── S3: 모형을 손전등으로 연속 비추면 위반 + 첫 위반에 조우 예약 ─
local BeamAvoidJudge = class(FinalJudge)
function BeamAvoidJudge.new(target, limitSeconds, reserveOnViolation)
	local self = setmetatable(initJudge({}), BeamAvoidJudge)
	self._target, self._limit, self._reserve = target, F(limitSeconds), reserveOnViolation
	self._streak = SampleStreak.new()
	return self
end
function BeamAvoidJudge:Observe(s, w)
	if s.Kind == K.SpaceEntered and self.Def ~= nil and Vocabulary.Canonical(s.Space) == self.Def.Space then
		self:Trigger()
		return
	end
	if s.Kind ~= K.BeamSample then return end
	if self._streak:Feed(s.TargetId == self._target, s.Value, SensingRules.GazeGapSeconds) >= self._limit then
		self._streak:Clear()
		local first = not self.Violated
		self:Violate("모형을 비춤")
		if first and self._reserve then self.Book:RequestEncounter(self._reserve) end
	end
end
function BeamAvoidJudge:ResetEpisode() self._streak:Clear() end

-- ── S1: 들어온 쪽(기준점 X)과 나간 쪽이 다르면 통로로 쓴 것 ──
local NoPassageJudge = class(FinalJudge)
function NoPassageJudge.new(center)
	local self = setmetatable(initJudge({}), NoPassageJudge)
	self._center = center
	self._entrySide = 0
	return self
end
function NoPassageJudge:_side(w)
	if not w.HasPose then return 0 end
	local c = self.Book:AnchorOf(self._center)
	if not c then return 0 end
	return if w.Feet.X >= c.X then 1 else -1
end
function NoPassageJudge:Observe(s, w)
	if self.Def == nil then return end
	if s.Kind == K.SpaceEntered and Vocabulary.Canonical(s.Space) == self.Def.Space then
		self._entrySide = self:_side(w)
		if self._entrySide ~= 0 then self:Trigger() end
		return
	end
	if s.Kind == K.SpaceExited and Vocabulary.Canonical(s.Space) == self.Def.Space then
		local exit = self:_side(w)
		if self._entrySide ~= 0 and exit ~= 0 and exit ~= self._entrySide then self:Violate("과학실을 가로질러 나감") end
		self._entrySide = 0
	end
end
function NoPassageJudge:ResetEpisode() self._entrySide = 0 end

-- ── L3(위협): 단서 동안 대상을 비춘다. 붙잡히면 실패 ────────
-- 유니티의 조우 예약 인자는 L3가 null이라 옮기지 않았다.
local KeepBeamJudge = class(CueEpisodeJudge)
function KeepBeamJudge.new(cueId, target, acquireSeconds, gapSeconds)
	local self = setmetatable(initCue({}, cueId), KeepBeamJudge)
	self._target, self._acquire, self._gap = target, F(acquireSeconds), F(gapSeconds)
	self._lastLitMs = -1
	return self
end
function KeepBeamJudge:OnStart(s, w)
	self._lastLitMs = -1
	return true
end
function KeepBeamJudge:OnEnd(w)
	if self._lastLitMs < 0 then self:Fail("끝까지 비추지 못함") else self:Pass("끝까지 비춤") end
end
function KeepBeamJudge:OnSignal(s, w)
	if s.Kind == K.BeamSample and s.TargetId == self._target then
		self._lastLitMs = w.NowMs
		return
	end
	if s.Kind == K.EncounterCaught and s.TargetId == self._target then
		self:Fail("붙잡힘")
		return
	end
	if s.Kind ~= K.Tick then return end
	if self._lastLitMs < 0 then
		if self:Elapsed(w) >= self._acquire then self:Fail(num(self._acquire) .. "초 안에 비추지 못함") end
		return
	end
	if w.NowMs - self._lastLitMs > self.Book.WorldClass.ToMs(self._gap) then self:Fail("빛이 떨어짐") end
end

-- ── T2: 단서 동안 구역(단서 ID의 @ 뒤)에 들어가면 위반 ──────
-- 유니티의 고정 구역 갈래는 폐기된 C5만 써서 옮기지 않았다.
local ZoneForbiddenJudge = class(CueEpisodeJudge)
function ZoneForbiddenJudge.new(cueId)
	local self = setmetatable(initCue({}, cueId), ZoneForbiddenJudge)
	self._zone = ""
	return self
end
function ZoneForbiddenJudge:OnStart(s, w)
	self._zone = cueTarget(s)
	return self._zone ~= ""
end
function ZoneForbiddenJudge:OnSignal(s, w)
	if s.Kind == K.ZoneEntered and s.TargetId == self._zone then self:Fail(self._zone .. " 진입") end
end

-- ── K1: 단서 동안(사람이 사라질 때까지) CCTV를 그만보면 위반 ─
local KeepWatchingJudge = class(CueEpisodeJudge)
function KeepWatchingJudge.new(cueId)
	return setmetatable(initCue({}, cueId), KeepWatchingJudge)
end
function KeepWatchingJudge:OnSignal(s, w)
	if s.Kind == K.CctvLeft then self:Fail("사람이 지나가기 전 CCTV를 그만봄") end
end

-- ── T4: 여자아이를 봤으면 역보고(T-1)를 건다. 델타는 점검판이 준다 ─
local ReverseReportJudge = class(FinalJudge)
function ReverseReportJudge.new()
	local self = setmetatable(initJudge({}), ReverseReportJudge)
	self._watching = false
	self._armed = false
	self._seen = 0
	return self
end
function ReverseReportJudge:_arm()
	self._armed = true
	self.Book:ArmReverseReport(InspectionCatalog.ReverseReportItem)
end
function ReverseReportJudge:Observe(s, w)
	if isCue(s, K.CueStarted, Cues.GirlStall) then
		self:Trigger()
		self._watching = true
		self._seen = 0
		return
	end
	if isCue(s, K.SequenceEnded, Cues.GirlStall) then
		if self._watching and not self._armed and Vocabulary.Canonical(w.Space) == Space.Toilet then self:_arm() end
		self._watching = false
		return
	end
	if not self._watching or self._armed or s.Kind ~= K.GazeSample or s.TargetId ~= Cues.GirlTarget then return end
	self._seen = F(self._seen + F(s.Value))
	if self._seen < J(110019, "Judge_Time") then return end
	self:_arm()
end
function ReverseReportJudge:ResetEpisode()
	self._watching = false
	self._seen = 0
end

-- ── S4: 정전 단서 뒤 유예가 지난 뒤 그 공간에서 손전등이 켜져 있으면 위반 ─
local BlackoutLightOffJudge = class(FinalJudge)
function BlackoutLightOffJudge.new(graceSeconds)
	local self = setmetatable(initJudge({}), BlackoutLightOffJudge)
	self._grace = F(graceSeconds)
	self._cue = ""
	self._space = Space.None
	self._startMs = 0
	return self
end
function BlackoutLightOffJudge:Status() return if self._cue ~= "" then "정전 중 " else "" end
function BlackoutLightOffJudge:Observe(s, w)
	if s.Kind == K.CueStarted then
		local id = cueBase(s.TargetId)
		local sp = if id == Cues.ScienceBlackout then Space.ScienceRoom elseif id == Cues.ToiletBlackout then Space.Toilet else Space.None
		if sp == Space.None or w.Space ~= sp then return end -- 겪지 않은 정전으로는 벌하지 않는다
		self._cue, self._space, self._startMs = id, sp, w.NowMs
		self:Trigger()
		return
	end
	if self._cue == "" then return end
	if s.Kind == K.SequenceEnded and cueBase(s.TargetId) == self._cue then
		self._cue = ""
		return
	end
	if s.Kind == K.SpaceExited and Vocabulary.Canonical(s.Space) == self._space then
		self._cue = ""
		return
	end
	if s.Kind ~= K.Tick or w.NowMs - self._startMs < self.Book.WorldClass.ToMs(self._grace) then return end
	if w.Flashlight and w.Space == self._space then
		self._cue = ""
		self:Violate("정전 중 손전등을 켬")
	end
end
function BlackoutLightOffJudge:ResetEpisode() self._cue = "" end

-- ── L6: 손전등을 켠 채 천장을 오래 향하면 위반 ──────────────
local BeamUpwardJudge = class(FinalJudge)
function BeamUpwardJudge.new()
	local self = setmetatable(initJudge({}), BeamUpwardJudge)
	self._pitch = J(110027, "Judge_Angle")
	self._limit = J(110027, "Judge_Time")
	self._up = 0
	return self
end
function BeamUpwardJudge:Observe(s, w)
	if self.Def == nil or w.Space ~= self.Def.Space then
		self._up = 0
		return
	end
	if s.Kind ~= K.Tick then return end
	self:Trigger()
	if not w.Flashlight or w.Pitch < self._pitch then
		self._up = 0
		return
	end
	self._up = F(self._up + F(s.Value))
	if self._up >= self._limit then
		self._up = 0
		self:Violate("손전등을 천장으로 향함")
	end
end
function BeamUpwardJudge:ResetEpisode() self._up = 0 end

-- ── L7: 그 공간에서 뒷걸음질한 시간이 연속 한도를 넘으면 위반 ─
local NoBackwardWalkJudge = class(FinalJudge)
function NoBackwardWalkJudge.new()
	local self = setmetatable(initJudge({}), NoBackwardWalkJudge)
	self._limit = J(110028, "Judge_Time")
	self._step = J(110028, "Judge_Dist")
	-- -Mathf.Cos(각 * Deg2Rad)
	self._backDot = -F(math.cos(F(J(110028, "Judge_Angle") * F(0.017453292))))
	self._last = Vector3.zero
	self._hasLast = false
	self._backing = false
	self._back = 0
	return self
end
-- 수평 단위 벡터(유니티 normalized: 길이 1e-5 이하면 0).
local function flatUnit(x, z)
	local m = F(math.sqrt(F(F(x * x) + F(z * z))))
	if m <= 1e-5 then return 0, 0 end
	return F(x / m), F(z / m)
end
function NoBackwardWalkJudge:_isBackward(forward, move)
	if F(F(forward.X * forward.X) + F(forward.Z * forward.Z)) < F(1e-6) or F(F(move.X * move.X) + F(move.Z * move.Z)) < F(1e-6) then return false end
	local fx, fz = flatUnit(forward.X, forward.Z)
	local mx, mz = flatUnit(move.X, move.Z)
	return F(F(fx * mx) + F(fz * mz)) <= self._backDot
end
function NoBackwardWalkJudge:Observe(s, w)
	if s.Kind == K.PlayerPose then
		local move = s.Point - self._last
		self._backing = self._hasLast and SensingRules.HorizontalDistance(s.Point, self._last) > self._step and self:_isBackward(w:Forward(), move)
		self._last = s.Point
		self._hasLast = true
		return
	end
	if s.Kind ~= K.Tick then return end
	if self.Def == nil or w.Space ~= self.Def.Space then
		self._back = 0
		return
	end
	self:Trigger()
	if not self._backing then
		self._back = 0
		return
	end
	self._back = F(self._back + F(s.Value))
	if self._back >= self._limit then
		self._back = 0
		self:Violate("도서관에서 뒷걸음질")
	end
end
function NoBackwardWalkJudge:ResetEpisode()
	self._hasLast = false
	self._backing = false
	self._back = 0
end

-- ── H5: 따라오는 발소리 동안 뒤돌아본 횟수가 한도 이상이면 위반 ─
local FollowTurnJudge = class(CueEpisodeJudge)
function FollowTurnJudge.new()
	local self = setmetatable(initCue({}, Cues.Follow), FollowTurnJudge)
	self._turnLimit = ProgramCatalog.JudgeInt(110037, "Judge_Count")
	self._turns = 0
	return self
end
function FollowTurnJudge:ViolationDelta() return Deltas.FollowViolation end
function FollowTurnJudge:Status() return if self.Active then "뒤돌아봄 " .. self._turns .. "/" .. self._turnLimit else "" end
function FollowTurnJudge:OnStart(s, w)
	self._turns = 0
	return true
end
function FollowTurnJudge:OnEnd(w) self:Pass("뒤돌아보지 않거나 한 번만 봄") end
function FollowTurnJudge:OnSignal(s, w)
	if not isCue(s, K.CueStarted, Cues.FollowTurn) then return end
	self._turns += 1
	if self._turns >= self._turnLimit then self:Fail("뒤돌아봄 " .. self._turns .. "번") end
end

-- ── 수칙 ID → 판정기 ────────────────────────────────────
-- 유니티 FinalJudges.Create(def, day). 모르는 ID·폐기 수칙이면 nil.
function FinalJudges.Create(def, day)
	if def == nil then return nil end
	day = day or 3
	local id = def.Id
	if id == "110001" then return ProximityAvoidJudge.new(Cues.H1Object, J(110001, "Judge_Dist"), J(110001, "Judge_Dist2"))
	elseif id == "110002" then return DoorKeepOpenJudge.new()
	elseif id == "110003" then return TakeShelterJudge.new(Cues.Footsteps, J(110003, "Judge_Time"), J(110003, "Judge_Time2"))
	elseif id == "110004" then return DontAnswerJudge.new(Cues.Voice)
	elseif id == "110037" then return FollowTurnJudge.new() -- H5
	elseif id == "110006" then return DontStareJudge.new(Cues.BoySeated, Cues.BoyTarget, J(110006, "Judge_Time"))
	elseif id == "110007" then return StayStillJudge.new(Cues.BellStart, Cues.Bell)
	elseif id == "110008" then return LightOffJudge.new(Cues.RedLight, J(110008, "Judge_Time")) -- 52차: 붉은 불빛 아래에서는 손전등을 끈다
	elseif id == "110010" then return DwellSpaceJudge.new(Space.Classroom, ProgramCatalog.ClassroomDwellRealSecondsFor(day)) -- 103차: 게임 24분(실제 1분) · 2026-11-06: 1·2일차 배속에 맞춤
	elseif id == "110011" then return NoPassageJudge.new(Cues.S1Center)
	elseif id == "110012" then return LeaveAfterCueJudge.new(Cues.Glass, J(110012, "Judge_Time")) -- 79차 민: 「5초로 하자」
	elseif id == "110013" then return BeamAvoidJudge.new(Cues.ModelTarget, J(110013, "Judge_Time"), ProgramCatalog.ModelRush)
	elseif id == "110014" then return BlackoutLightOffJudge.new(J(110014, "Judge_Time")) -- 79차: T3 합침
	elseif id == "110015" then return WaitInDarkJudge.new(Cues.HallEnd, J(110015, "Judge_Time"), Space.Corridor)
	elseif id == "110016" then return ExitWithinJudge.new(Cues.Flush, J(110016, "Judge_Time"))
	elseif id == "110017" then return ZoneForbiddenJudge.new(Cues.StallOccupied)
	elseif id == "110019" then return ReverseReportJudge.new()
	elseif id == "110021" then return DontStareJudge.new(nil, Cues.MirrorTarget, J(110021, "Judge_Time")) -- 79차
	elseif id == "110022" then return DwellNearJudge.new(Cues.L1Shelf, J(110022, "Judge_Dist"), J(110022, "Judge_Dist2"), J(110022, "Judge_Time"))
	elseif id == "110023" then return LeaveAfterCueJudge.new(Cues.Pages, J(110023, "Judge_Time"))
	elseif id == "110024" then return KeepBeamJudge.new(Cues.YellowFace, Cues.FaceTarget, J(110024, "Judge_Time"), J(110024, "Judge_Time"))
	elseif id == "110025" then return ProximityAvoidJudge.new(Cues.L4Box, J(110025, "Judge_Dist"), J(110025, "Judge_Dist2"))
	elseif id == "110027" then return BeamUpwardJudge.new() -- 79차
	elseif id == "110028" then return NoBackwardWalkJudge.new() -- 80차
	elseif id == "110029" then return KeepWatchingJudge.new(Cues.CctvPerson)
	elseif id == "110030" then return DontWatchJudge.new(Cues.EmptyRoom, J(110030, "Judge_Time"))
	elseif id == "110031" then return DwellSpaceJudge.new(Space.SecurityRoom, J(110031, "Judge_Time"))
	elseif id == "110033" then return AnswerAfterRingsJudge.new() -- 79차
	elseif id == "110034" then return NoRunningJudge.new(J(110034, "Judge_Time"))
	elseif id == "110035" then return NoWalkingWithTabletJudge.new() -- 79차
	elseif id == "110032" or id == "110036" then return RecordOnlyJudge.new()
	end
	return nil
end

-- 판정기가 있는 수칙 ID 목록(검사용, ID 순).
FinalJudges.PortedIds = table.freeze({
	"110001", "110002", "110003", "110004", "110006", "110007", "110008", "110010", "110011", "110012", "110013", "110014",
	"110015", "110016", "110017", "110019", "110021", "110022", "110023", "110024", "110025", "110027", "110028", "110029",
	"110030", "110031", "110032", "110033", "110034", "110035", "110036", "110037",
})

return table.freeze(FinalJudges)
