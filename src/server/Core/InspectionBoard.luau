local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 하룻밤 점검판(유니티 InspectionBoard): 편성과 보고 상태, 보고 경제의 델타 적용. 보고는 항목당 1회가 원칙이고 정정(Revise)만 예외다.
-- 거리(2m)·응시(1초)·길게 누르기(0.5초)는 센서가 거른 뒤 부른다. 상한(95)은 부르는 쪽이 FearAxisSystem.SoftCap으로 건다.
-- 재시작 때 되돌리는 것(ISnapshotable): 한도 사용량·「가까이」 기록·역보고 표시·지시·묶음·보고 상태·정정용 몫.
-- 부품 계약(NightSnapshot): SnapshotKey 필드 + CaptureState/RestoreState 메서드.
-- 순차 지시(DripMode)는 InspectionDispatcher가 쓴다. 게임에서는 켜고(NightService), 꺼진 기본값은 늦은 공간만 호출 2에 열린다.
local Vocabulary = require(Shared.Vocabulary)
local Deltas = require(Shared.Deltas)
local NightClock = require(Shared.NightClock)
local Plan = require(script.Parent.InspectionPlan).Plan

local State, Outcome, Rejection = Vocabulary.InspectionState, Vocabulary.ReportOutcome, Vocabulary.ReportRejection
local FearAxis, Space = Vocabulary.FearAxis, Vocabulary.SpaceId

local SENSORY = 3
local KEY = "inspection"

local Board = {}
Board.__index = Board
Board.Key = KEY

local function makeReport(itemId, saidAnomaly, outcome, rejection, axis, change)
	return {
		ItemId = itemId or "",
		SaidAnomaly = saidAnomaly,
		Outcome = outcome,
		Rejection = rejection,
		Axis = axis,
		Change = change,
		Accepted = outcome ~= Outcome.Rejected,
	}
end

local function reject(itemId, saidAnomaly, why)
	return makeReport(itemId, saidAnomaly, Outcome.Rejected, why, 0, 0)
end

-- 받지 않은 보고를 만든다(NightRun의 밤·붙잡힘·재입실 금지 거절도 이 모양을 쓴다).
Board.Reject = reject

local function sizeOf(set)
	local n = 0
	for _ in set do n += 1 end
	return n
end

local function cloneApplied(applied)
	local out = {}
	for id, a in applied do out[id] = table.clone(a) end
	return out
end

function Board.new()
	return setmetatable({
		SnapshotKey = KEY,
		DripMode = false,
		Plan = Plan.Empty(0),
		_states = {},
		_relief = {0, 0, 0},
		_startled = {},
		_reverse = {},
		_issued = {},
		_held = {},
		_applied = {},
	}, Board)
end

-- 새 밤의 편성으로 시작한다. 보고 상태·한도·표시·지시를 모두 비운다.
function Board:Begin(plan, drip)
	self.Plan = plan or Plan.Empty(0)
	self.DripMode = drip == true
	table.clear(self._issued)
	table.clear(self._held)
	table.clear(self._states)
	for _, a in self.Plan.Assignments do
		self._states[a.Id] = State.Pending
	end
	self._relief = {0, 0, 0}
	table.clear(self._startled)
	table.clear(self._reverse)
	table.clear(self._applied)
end

-- ── 읽기 ────────────────────────────────────────────────
function Board:StateOf(itemId)
	return (itemId ~= nil and self._states[itemId]) or State.Pending
end

-- 점검 항목 수(묶어 둔 항목 제외).
function Board:Total()
	return self.Plan.Count - sizeOf(self._held)
end

function Board:ReportedCount()
	local n = 0
	for _, s in self._states do
		if s ~= State.Pending then n += 1 end
	end
	return n
end

function Board:RemainingCount()
	return self:Total() - self:ReportedCount()
end

function Board:IsHeld(itemId)
	return itemId ~= nil and self._held[itemId] == true
end

function Board:IsReverse(itemId)
	return itemId ~= nil and self._reverse[itemId] == true
end

function Board:WasStartled(itemId)
	return itemId ~= nil and self._startled[itemId] == true
end

function Board:IsIssued(itemId)
	if itemId == nil or self.Plan:Find(itemId) == nil then return false end
	return not self.DripMode or self._issued[itemId] == true
end

-- 지시받은 항목 수(순차 지시가 꺼져 있으면 전체).
function Board:IssuedCount()
	return if self.DripMode then sizeOf(self._issued) else self:Total()
end

-- 항목이 열렸는지. 순차 지시면 지시를 받은 항목만, 아니면 그날 마지막 점검 공간은 호출 2(02:16)부터. minute < 0은 시계를 모른다는 뜻.
function Board:IsOpen(itemId, minute)
	local a = self.Plan:Find(itemId)
	if a == nil then return false end
	if self.DripMode then return itemId ~= nil and self._issued[itemId] == true end
	return not a.IsLate or minute < 0 or minute >= NightClock.Call2
end

function Board:IssuedPendingCountExcept(banned)
	local n = 0
	for _, a in self.Plan.Assignments do
		if self:IsIssued(a.Id) and self:StateOf(a.Id) == State.Pending then
			if not (banned ~= Space.None and Vocabulary.Canonical(a.Item.Space) == banned) then n += 1 end
		end
	end
	return n
end

function Board:IssuedPendingCount()
	return self:IssuedPendingCountExcept(Space.None)
end

-- 남은 항목 수 — banned 공간(재입실 불가)의 항목은 세지 않는다.
function Board:RemainingCountExcept(banned)
	if banned == Space.None then return self:RemainingCount() end
	local n = 0
	for _, a in self.Plan.Assignments do
		if not self._held[a.Id] and self:StateOf(a.Id) == State.Pending then
			if Vocabulary.Canonical(a.Item.Space) ~= banned then n += 1 end
		end
	end
	return n
end

-- 그 감각 축에서 이번 밤 정확 보고로 뺀 양(0~10).
function Board:ReliefUsed(axis)
	return if axis >= 0 and axis < SENSORY then self._relief[axis + 1] else 0
end

-- ── 지시·묶음·역보고 표시 ────────────────────────────────
-- 지시를 낸다. 편성에 없거나 이미 냈으면 false.
function Board:MarkIssued(itemId)
	if itemId == nil or self.Plan:Find(itemId) == nil then return false end
	if self._issued[itemId] then return false end
	self._issued[itemId] = true
	return true
end

-- 항목을 묶어 둔다(51차) — 지시도 정산도 하지 않고 Total에서 뺀다. 편성에 없거나 이미 지시받았으면 false.
function Board:Hold(itemId)
	if itemId == nil or self.Plan:Find(itemId) == nil or self._issued[itemId] then return false end
	if self._held[itemId] then return false end
	self._held[itemId] = true
	return true
end

function Board:Release(itemId)
	if itemId == nil or not self._held[itemId] then return false end
	self._held[itemId] = nil
	return true
end

-- T4(「변기는 정상입니다.」)가 이 항목에 걸렸는지 켠다. 켜져 있으면 [정상] = 역보고 준수, [이상] = T4 위반으로만 판정한다.
function Board:SetReverseReport(itemId, active)
	if itemId == nil then return end
	self._reverse[itemId] = if active then true else nil
end

-- ── 판정 ────────────────────────────────────────────────
-- 보고를 판정만 한다(부작용 없음). 편성에 없으면 Rejected.
function Board:Classify(itemId, saysAnomaly)
	local a = self.Plan:Find(itemId)
	if a == nil then return Outcome.Rejected end
	if self:IsReverse(itemId) then
		return if saysAnomaly then Outcome.ReverseViolated else Outcome.ReverseKept
	end
	if a.IsAnomaly then
		return if saysAnomaly then Outcome.CorrectAnomaly else Outcome.Missed
	end
	return if saysAnomaly then Outcome.FalseReport else Outcome.CorrectNormal
end

function Board:_check(itemId, minute)
	if self.Plan:Find(itemId) == nil then return Rejection.NotInPlan end
	if self:IsHeld(itemId) then return Rejection.NotOpenYet end
	if self:StateOf(itemId) ~= State.Pending then return Rejection.AlreadyReported end
	if not self:IsOpen(itemId, minute) then return Rejection.NotOpenYet end
	return Rejection.None
end

function Board:CanReport(itemId, minute)
	return self:_check(itemId, minute) == Rejection.None
end

-- 정확 보고 −5, 축마다 밤당 −10까지. 실제로 뺀 양을 돌려준다.
function Board:_relieve(axes, axis, source)
	local slot = axis
	if slot < 0 or slot >= SENSORY then return 0 end
	local room = Deltas.ReliefCapPerAxisPerNight - self._relief[slot + 1]
	local amount = math.min(Deltas.CorrectReportRelief, math.max(0, room))
	if amount <= 0 then return 0 end
	local before = axes:GetValue(axis)
	axes:Lower(axis, amount, source)
	local lowered = before - axes:GetValue(axis)
	self._relief[slot + 1] += amount -- 0에 붙어 덜 빠졌어도 한도는 쓴 것으로 본다.
	return lowered
end

local function raise(axes, axis, delta, source, space)
	local before = axes:GetValue(axis)
	axes:Apply(axis, delta, source, space)
	return axes:GetValue(axis) - before
end

-- 보고를 받아 판정하고 델타를 적용한다.
function Board:Report(itemId, saysAnomaly, minute, axes, space)
	assert(axes, "axes")
	if axes.IsLocked then return reject(itemId, saysAnomaly, Rejection.Captured) end

	local why = self:_check(itemId, minute)
	if why ~= Rejection.None then return reject(itemId, saysAnomaly, why) end

	local a = self.Plan:Find(itemId)
	local outcome = self:Classify(itemId, saysAnomaly)
	self._states[itemId] = if saysAnomaly then State.ReportedAnomaly else State.ReportedNormal

	local source = itemId .. (if saysAnomaly then "[이상]" else "[정상]")
	local axis = a.Item.Axis
	local reliefSlot = a.Item.Axis
	local reliefBefore = if reliefSlot >= 0 and reliefSlot < SENSORY then self._relief[reliefSlot + 1] else 0
	local change = 0
	if outcome == Outcome.CorrectAnomaly then
		change = 0 - self:_relieve(axes, axis, source) -- 0에서 빼면 -0이 되지 않게
	elseif outcome == Outcome.Missed then
		change = raise(axes, axis, Deltas.MissedAnomaly, source, space)
	elseif outcome == Outcome.FalseReport then
		change = raise(axes, axis, Deltas.FalseReport, source, space)
	elseif outcome == Outcome.ReverseKept then
		axis = FearAxis.Trust
		change = raise(axes, axis, Deltas.TrustReverseReport, "T4:" .. source, space)
	elseif outcome == Outcome.ReverseViolated then
		axis = FearAxis.Layout -- 103차(축 균형): 배치 고정 — 항목 축(T-1 = 청각)으로 보내면 청각이 넘친다.
		change = raise(axes, axis, Deltas.RuleViolation, "T4:" .. source, space)
	end

	local relief = if reliefSlot >= 0 and reliefSlot < SENSORY then self._relief[reliefSlot + 1] - reliefBefore else 0
	self._applied[itemId] = {Axis = axis, Change = change, ReliefSlot = reliefSlot, Relief = relief}
	return makeReport(itemId, saysAnomaly, outcome, Rejection.None, axis, change)
end

function Board:CanRevise(itemId, minute)
	return self.Plan:Find(itemId) ~= nil and self:StateOf(itemId) ~= State.Pending and not self:IsReverse(itemId) and self:IsOpen(itemId, minute)
end

-- 60차: 이미 보고한 항목의 판정을 바꾼다. 지난 보고가 수치에 남긴 몫(정확 보고 −5와 그 한도, 놓침·오보)을 되돌린 뒤 새 판정으로 다시 보고한다.
-- 같은 판정·T4 역보고가 걸린 항목·열리지 않은 항목은 받지 않는다. 몇 번이든 바꿀 수 있다.
function Board:Revise(itemId, saysAnomaly, minute, axes, space)
	assert(axes, "axes")
	if axes.IsLocked then return reject(itemId, saysAnomaly, Rejection.Captured) end
	local a = self.Plan:Find(itemId)
	if a == nil then return reject(itemId, saysAnomaly, Rejection.NotInPlan) end
	local state = self:StateOf(itemId)
	if state == State.Pending then return reject(itemId, saysAnomaly, Rejection.NotReported) end
	if (state == State.ReportedAnomaly) == saysAnomaly or self:IsReverse(itemId) then
		return reject(itemId, saysAnomaly, Rejection.CannotRevise)
	end
	if not self:IsOpen(itemId, minute) then return reject(itemId, saysAnomaly, Rejection.NotOpenYet) end

	local prev = self._applied[itemId]
	if prev then
		local undo = itemId .. "(정정)"
		if prev.Change > 0 then
			axes:Lower(prev.Axis, prev.Change, undo)
		elseif prev.Change < 0 then
			axes:Apply(prev.Axis, -prev.Change, undo, space)
		end
		if prev.ReliefSlot >= 0 and prev.ReliefSlot < SENSORY then
			self._relief[prev.ReliefSlot + 1] = math.max(0, self._relief[prev.ReliefSlot + 1] - prev.Relief)
		end
		self._applied[itemId] = nil
	end

	self._states[itemId] = State.Pending
	return self:Report(itemId, saysAnomaly, minute, axes, space)
end

-- 점검 수칙 「가까이」 위반 — 그 항목의 축 +6(항목마다 한 번). 실제로 적용했으면 true.
function Board:Startle(itemId, axes, space)
	if axes == nil or axes.IsLocked then return false end
	local a = self.Plan:Find(itemId)
	if a == nil or self._startled[itemId] then return false end
	self._startled[itemId] = true
	axes:Apply(a.Item.Axis, Deltas.InspectionRuleViolation, itemId .. "(가까이)", space)
	return true
end

-- 04:00 정산. 미완료 항목마다 경고 1(수를 돌려준다 — 경고 장부에는 부르는 쪽이 넣는다), 이상이 있던 항목은 그 축 +8.
-- penalize가 false면(결근) 경고도 델타도 없는 미완료로 끝낸다.
function Board:Settle(axes, penalize)
	local unfinished, anomalies = 0, 0
	local byAxis = {0, 0, 0}
	for _, a in self.Plan.Assignments do
		if self:StateOf(a.Id) ~= State.Pending then continue end
		if not self:IsIssued(a.Id) then continue end -- 순차 지시: 지시받지 못한 항목은 미완료로 세지 않는다
		if self:IsHeld(a.Id) then continue end        -- 51차: 묶인 채 끝난 항목도 세지 않는다

		unfinished += 1
		local ax = a.Item.Axis
		if ax >= 0 and ax < #byAxis then byAxis[ax + 1] += 1 end
		if not a.IsAnomaly then continue end

		anomalies += 1
		if penalize and axes then
			axes:Apply(a.Item.Axis, Deltas.MissedAnomaly, a.Id .. "(미완료)", a.Item.Space)
		end
	end
	return {
		Unfinished = if penalize then unfinished else 0,
		UnfinishedAnomalies = anomalies,
		UnfinishedByAxis = if penalize then byAxis else {0, 0, 0},
	}
end

-- ── 스냅샷(재시작) ───────────────────────────────────────
function Board:CaptureState()
	return {
		ReliefUsed = table.clone(self._relief),
		Startled = table.clone(self._startled),
		Reverse = table.clone(self._reverse),
		Issued = table.clone(self._issued),
		Held = table.clone(self._held),
		Applied = cloneApplied(self._applied),
		States = table.clone(self._states),
	}
end

function Board:RestoreState(s)
	if type(s) ~= "table" then return end
	for i = 1, SENSORY do self._relief[i] = s.ReliefUsed[i] or self._relief[i] end
	self._startled = table.clone(s.Startled)
	self._reverse = table.clone(s.Reverse)

	-- 92차: 보고도 스냅샷으로 되돌린다 — 체크포인트·밤 시작 뒤의 보고는 지워지고 그 전 보고만 남는다. 스냅샷에 없는 항목은 그대로.
	if s.States then
		for id in table.clone(self._states) do
			local was = s.States[id]
			if was ~= nil then self._states[id] = was end
		end
	end

	-- 지시는 스냅샷으로 돌아가되, 이미 보고한 항목은 지시받은 채로 남는다.
	self._issued = if s.Issued then table.clone(s.Issued) else {}
	self._held = if s.Held then table.clone(s.Held) else {}

	-- 60차: 스냅샷 뒤의 보고는 수치가 되돌아갔으니 그 몫도 지운다.
	self._applied = if s.Applied then cloneApplied(s.Applied) else {}
	for id, st in self._states do
		if st ~= State.Pending then self._issued[id] = true end
	end
end

return Board
