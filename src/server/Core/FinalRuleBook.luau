local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 새 수칙 판정 책 + 판정 월드(유니티 FinalRuleBook.cs의 FinalWorld·FinalRuleBook). 그날 편성(NightProgram)의 덱을 판정한다.
-- · 일반 수칙: 첫 위반에서 그 축 +12 한 번. 방아쇠가 한 번 이상 왔고 위반이 없으면 밤 종료에 신뢰 +2.
-- · 위협 수칙: 조우마다 실패 +20 / 성공 신뢰 +3(+12·+2를 더하지 않음).
-- · T4(역보고)는 점검판이 델타를 준다 — 여기서는 기록만(NoteExternal).
-- 판정 구간 밖에서는 World(상태)만 갱신하고 판정하지 않는다(부르는 쪽이 judging으로 알린다). 델타 상한(95)은 부르는 쪽이 건다.
-- 다인 서버: 책은 NightRun(플레이어)마다 하나 — 전역 상태 없음.
-- 스냅샷(ISnapshotable) 키 "final-rules": 방아쇠·위반 여부·결과 수를 되돌린다. 재시작 때 새로 만들지 않는다.
local Vocabulary = require(Shared.Vocabulary)
local Deltas = require(Shared.Deltas)
local F32 = require(Shared.F32)
local Signal = require(Shared.Signal)
local ProgramCatalog = require(Shared.ProgramCatalog)
local FinalJudges = require(Shared.FinalJudges)

local F = F32.r
local K, Space, A = Vocabulary.SignalKind, Vocabulary.SpaceId, Vocabulary.FearAxis

local FinalOutcome = table.freeze({
	Violated = 0, -- 위반(일반 +12 — 밤당 한 번, 위협 +20 — 조우마다)
	ThreatKept = 1, -- 위협 대응 성공(신뢰 +3, 조우마다)
	Complied = 2, -- 밤 종료 준수(방아쇠가 한 번 이상 왔고 위반이 없는 일반 수칙, 신뢰 +2)
	Noted = 3, -- 델타 없는 기록(T4처럼 점검판이 이미 델타를 준 경우)
})
local FinalOutcomeName = table.freeze({[0] = "Violated", [1] = "ThreatKept", [2] = "Complied", [3] = "Noted"})

-- ── 판정 월드(유니티 FinalWorld) ─────────────────────────
local FinalWorld = {}
FinalWorld.__index = FinalWorld

-- 초를 밀리초 정수로(Mathf.RoundToInt(seconds * 1000f): float32 곱, 반올림 중간값은 짝수 쪽).
function FinalWorld.ToMs(seconds)
	local x = F(F(seconds) * 1000)
	local f = math.floor(x)
	local d = x - f
	if d < 0.5 then return f end
	if d > 0.5 then return f + 1 end
	return if f % 2 == 0 then f else f + 1
end

function FinalWorld.new()
	return setmetatable({
		Space = Space.None, -- 현재 공간(옛 교실 값은 교실로 읽는다)
		Flashlight = false,
		Feet = Vector3.zero, -- 발밑 위치(유니티 m, 자세 샘플을 한 번이라도 받았으면 유효)
		Yaw = 0, -- 바라보는 수평 방향(도)
		HasPose = false,
		Running = false,
		Pitch = 0, -- 79차: 올려다본 각도(도, 위 +)
		TabletOpen = false, -- 79차: 태블릿이 올라와 있는지(판정에는 넘기지 않고 상태로만)
		SpaceSerial = 0, -- 103차 QA: 공간이 바뀔 때마다 1씩 오른다(판정을 쉬는 동안의 드나듦도 센다)
		NowMs = 0, -- 판정 시간(ms) — 판정 구간의 Tick 누적
		DwellPaused = nil, -- 104차 QA: function(space) → bool — 머문 시간 판정을 잠시 쉬게 할 공간인지(쌓지도 0으로 돌리지도 않는다)
	}, FinalWorld)
end

-- 바라보는 수평 방향 단위 벡터(float32 sin/cos).
function FinalWorld:Forward()
	local r = F(self.Yaw * F(0.017453292)) -- Mathf.Deg2Rad
	return Vector3.new(F(math.sin(r)), 0, F(math.cos(r)))
end

function FinalWorld:_setSpace(space)
	if self.Space == space then return end
	self.Space = space
	self.SpaceSerial += 1
end

function FinalWorld:Apply(s)
	local kind = s.Kind
	if kind == K.SpaceEntered then
		self:_setSpace(Vocabulary.Canonical(s.Space))
	elseif kind == K.SpaceExited then
		if self.Space == Vocabulary.Canonical(s.Space) then self:_setSpace(Space.None) end
	elseif kind == K.FlashlightChanged then
		self.Flashlight = s.Flag
	elseif kind == K.PlayerPose then
		self.Feet = s.Point
		self.Yaw = s.Value
		self.HasPose = true
	elseif kind == K.Running then
		self.Running = s.Flag
	elseif kind == K.LookPitch then
		self.Pitch = s.Value
	elseif kind == K.TabChanged then
		self.TabletOpen = s.Flag
	end
end

-- ── 판정 책(유니티 FinalRuleBook) ────────────────────────
local FinalRuleBook = {}
FinalRuleBook.__index = FinalRuleBook
FinalRuleBook.Key = "final-rules"
FinalRuleBook.SnapshotKey = FinalRuleBook.Key
FinalRuleBook.Outcome = FinalOutcome
FinalRuleBook.OutcomeName = FinalOutcomeName
FinalRuleBook.WorldClass = FinalWorld

-- deck: RuleDef 목록(그날 덱 순서). axes: FearAxisSystem. day: 1·2일차 배속(C6 판정 시간).
function FinalRuleBook.new(deck, axes, day)
	assert(axes, "axes")
	local self = setmetatable({
		SnapshotKey = FinalRuleBook.Key,
		World = FinalWorld.new(),
		Anchor = nil, -- function(id) → Vector3?(유니티 m). 씬 기준점 위치. 테스트·서비스가 붙인다.
		Settled = Signal.new(), -- (result) 정산 한 건이 났다
		ReverseReportArmed = Signal.new(), -- (itemId) T4 역보고를 걸어야 할 때
		EncounterRequested = Signal.new(), -- (encounterId) 판정이 다음 밤 조우를 요청했다(S3 위반 → 모형 급습, L3 실패 → 정장 남자)
		_judges = {},
		_results = {},
		_axes = axes,
		_keepRewards = {},
		_ended = false,
		_day = day or 3,
	}, FinalRuleBook)
	for _, def in deck or {} do
		self:_attach(def)
	end
	return self
end

function FinalRuleBook:_attach(def)
	local j = FinalJudges.Create(def, self._day)
	if j == nil then return false end -- 판정기 없는 수칙(P3-3b 전)은 건너뛴다
	j.Def = def
	j.Book = self
	table.insert(self._judges, j)
	return true
end

-- 판정기 목록(덱 순).
function FinalRuleBook:Judges() return self._judges end
-- 정산 결과(순서대로).
function FinalRuleBook:Results() return self._results end

-- 판정기를 하나 더 붙인다(디버그 — 덱에 수칙 추가). 판정기가 없거나 이미 있으면 false.
function FinalRuleBook:AddJudge(def)
	if def == nil or self:Judge(def.Id) ~= nil then return false end
	return self:_attach(def)
end

-- 그 수칙의 판정기. 없으면 nil.
function FinalRuleBook:Judge(ruleId)
	for _, j in self._judges do
		if j.Def.Id == ruleId then return j end
	end
	return nil
end

-- 신호 하나. judging이 false면 상태만 갱신한다.
function FinalRuleBook:Dispatch(s, judging)
	if self._ended then return end

	self.World:Apply(s)
	if not judging or self._axes.IsLocked then return end

	if s.Kind == K.Tick then
		self.World.NowMs += FinalWorld.ToMs(s.Value)
	end

	for _, j in self._judges do
		local ok, err = pcall(j.Observe, j, s, self.World)
		if not ok then warn("[FinalRuleBook] " .. tostring(err)) end
		if self._axes.IsLocked then return end
	end
end

-- 밤 종료 정산 — 방아쇠가 왔고 위반이 없는 일반 수칙에 신뢰 +2.
function FinalRuleBook:EndNight()
	if self._ended then return end
	self._ended = true

	for _, j in self._judges do
		local def = j.Def
		if def.IsThreat or not def.HasAxis or not j.Triggered or j.Violated then continue end
		if def.Id == ProgramCatalog.ReverseReportRule then continue end -- 점검판 몫.
		local reward = self._keepRewards[def.Id]
		if reward then
			self:_commit({RuleId = def.Id, Outcome = FinalOutcome.Complied, Axis = A.Trust, Delta = reward[1], Reason = reward[2]})
		else
			self:_commit({RuleId = def.Id, Outcome = FinalOutcome.Complied, Axis = A.Trust, Delta = Deltas.TrustComply, Reason = "밤 종료 준수"})
		end
	end
end

-- 밤 종료 준수 보상을 바꾼다(10단계 — 역설 문자를 받고도 지킴 +3, 변조본을 보고도 원본대로 지킴 +3). 재시작 스냅샷에 들지 않는다.
function FinalRuleBook:SetKeepReward(ruleId, delta, reason)
	if ruleId == nil or ruleId == "" then return end
	self._keepRewards[ruleId] = {delta, reason or ""}
end

-- 그 수칙의 밤 종료 준수 보상(바꾸지 않았으면 Deltas.TrustComply).
function FinalRuleBook:KeepRewardOf(ruleId)
	local r = ruleId ~= nil and self._keepRewards[ruleId]
	return if r then r[1] else Deltas.TrustComply
end

-- 방아쇠가 온 것으로 표시한다(역설 문자를 받은 것 자체가 그 수칙의 시험이다). 판정기가 없으면 false.
function FinalRuleBook:MarkTriggered(ruleId)
	local j = self:Judge(ruleId)
	if j == nil then return false end
	j.Triggered = true
	return true
end

-- 점검판이 델타를 이미 준 결과를 수칙 기록에 남긴다(T4 역보고 → 준수/위반).
function FinalRuleBook:NoteExternal(ruleId, violated, reason)
	local j = self:Judge(ruleId)
	if j == nil then return end
	j.Triggered = true
	if violated then j.Violated = true end
	self:_addResult({RuleId = ruleId, Outcome = FinalOutcome.Noted, Axis = A.Trust, Delta = 0, Reason = reason or ""})
end

-- ── 판정기가 부르는 것 ──────────────────────────────────
function FinalRuleBook:ReportViolation(j, reason)
	j.Triggered = true
	if j.Def.IsThreat then
		j.Violated = true
		self:_commit({RuleId = j.Def.Id, Outcome = FinalOutcome.Violated, Axis = j.Def.Axis, Delta = Deltas.ThreatFailure, Reason = reason})
		return
	end
	if j.Violated then return end -- 일반 수칙은 첫 위반에서 한 번만.
	j.Violated = true
	self:_commit({RuleId = j.Def.Id, Outcome = FinalOutcome.Violated, Axis = j.Def.Axis, Delta = j:ViolationDelta(), Reason = reason})
end

function FinalRuleBook:ReportThreatKept(j, reason)
	j.Triggered = true
	self:_commit({RuleId = j.Def.Id, Outcome = FinalOutcome.ThreatKept, Axis = A.Trust, Delta = Deltas.TrustThreatSuccess, Reason = reason})
end

function FinalRuleBook:ArmReverseReport(itemId)
	self.ReverseReportArmed:Fire(itemId)
end

function FinalRuleBook:RequestEncounter(encounterId)
	self.EncounterRequested:Fire(encounterId)
end

function FinalRuleBook:AnchorOf(id)
	if self.Anchor == nil then return nil end
	return self.Anchor(id)
end

function FinalRuleBook:_commit(r)
	if r.Delta > 0 then
		self._axes:Apply(r.Axis, r.Delta, r.RuleId, self.World.Space)
	end
	self:_addResult(r)
end

function FinalRuleBook:_addResult(r)
	table.insert(self._results, r)
	self.Settled:Fire(r) -- 구독자 하나의 오류가 나머지를 막지 않는다(Signal)
end

-- ── 스냅샷(ISnapshotable) ───────────────────────────────
-- 방아쇠·위반 여부·결과 수만 싣는다. 배열은 복사한다(Luau 테이블은 참조라 이후 변화가 스냅샷에 새면 안 된다).
function FinalRuleBook:CaptureState()
	local s = {ResultCount = #self._results, Triggered = table.create(#self._judges, false), Violated = table.create(#self._judges, false)}
	for i, j in self._judges do
		s.Triggered[i] = j.Triggered
		s.Violated[i] = j.Violated
	end
	return s
end

-- 재시작: 방아쇠·위반을 되돌리고 진행 중이던 에피소드를 버린다. 결과는 스냅샷 수까지 자른다. NowMs·World는 그대로(Running만 false).
function FinalRuleBook:RestoreState(s)
	if type(s) ~= "table" then return end
	for i, j in self._judges do
		if i > #s.Triggered then break end
		j.Triggered = s.Triggered[i]
		j.Violated = s.Violated[i]
		j:ResetEpisode()
	end
	for i = #self._results, s.ResultCount + 1, -1 do
		table.remove(self._results, i)
	end
	self._ended = false
	self.World.Running = false
end

return FinalRuleBook
