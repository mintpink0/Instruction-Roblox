-- 새 수칙 판정기(유니티 FinalJudges.cs). 수칙 ID → 판정기. 판정 수치는 DT Rule_Table 덤프(CoreData.Program.Judge)에서 읽는다.
-- P3-3a 이식 범위: 판정기 바탕(FinalJudge·CueEpisodeJudge) + 1일차 풀·경비실 풀·공통 수칙의 판정기
--   H2 110002 DoorKeepOpen · C4 110008 LightOff · C6 110010 DwellSpace(교실) · S2 110012 LeaveAfterCue · K2 110030 DontWatch
--   K3 110031 DwellSpace(경비실) · K5 110033 AnswerAfterRings · G1 110034 NoRunning · G4 110035 NoWalkingWithTablet · G3/K4 110032·110036 RecordOnly
-- 나머지(위협 수칙·역설·CCTV 등)는 P3-3b — Create가 nil을 돌려주면 책이 건너뛴다(유니티: 판정기 없는 수칙은 덱에서 판정만 빠진다).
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

-- ── 수칙 ID → 판정기 ────────────────────────────────────
-- 유니티 FinalJudges.Create(def, day). 모르는 ID(P3-3b 이전)면 nil.
function FinalJudges.Create(def, day)
	if def == nil then return nil end
	day = day or 3
	local id = def.Id
	if id == "110002" then return DoorKeepOpenJudge.new()
	elseif id == "110008" then return LightOffJudge.new(Cues.RedLight, J(110008, "Judge_Time")) -- 52차: 붉은 불빛 아래에서는 손전등을 끈다
	elseif id == "110010" then return DwellSpaceJudge.new(Space.Classroom, ProgramCatalog.ClassroomDwellRealSecondsFor(day)) -- 103차: 게임 24분(실제 1분) · 2026-11-06: 1·2일차 배속에 맞춤
	elseif id == "110012" then return LeaveAfterCueJudge.new(Cues.Glass, J(110012, "Judge_Time")) -- 79차 민: 「5초로 하자」
	elseif id == "110030" then return DontWatchJudge.new(Cues.EmptyRoom, J(110030, "Judge_Time"))
	elseif id == "110031" then return DwellSpaceJudge.new(Space.SecurityRoom, J(110031, "Judge_Time"))
	elseif id == "110033" then return AnswerAfterRingsJudge.new() -- 79차
	elseif id == "110034" then return NoRunningJudge.new(J(110034, "Judge_Time"))
	elseif id == "110035" then return NoWalkingWithTabletJudge.new() -- 79차
	elseif id == "110032" or id == "110036" then return RecordOnlyJudge.new()
	end
	return nil
end

-- 이 단계(P3-3a)에서 판정기가 있는 수칙 ID 목록(검사용).
FinalJudges.PortedIds = table.freeze({"110002", "110008", "110010", "110012", "110030", "110031", "110033", "110034", "110035", "110032", "110036"})

return table.freeze(FinalJudges)
