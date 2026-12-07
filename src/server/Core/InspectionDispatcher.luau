-- 점검 순차 지시기(유니티 InspectionDispatcher.cs를 1:1로 옮김). 그날의 총량·이상 수·편성은 그대로 두고 언제 어느 항목을 알려 줄지만 정한다.
-- 규칙 설명의 정본은 유니티 파일 머리 주석. 수치는 CoreData.Dispatch(유니티 덤프)다.
-- 시간·거리 셈은 유니티 float(32비트)를 F32.r로 흉내 낸다. 위치는 유니티 미터다.
-- 부품 계약(NightSnapshot): SnapshotKey + CaptureState/RestoreState(점검판 뒤에 되돌려야 한다).
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local NightClock = require(Shared.NightClock)
local F32 = require(Shared.F32)
local EncounterSlot = require(script.Parent.NightProgram).EncounterSlot

local F = F32.r
local Space, Wing, K = Vocabulary.SpaceId, Vocabulary.Wing, Vocabulary.SignalKind
local State, Kind = Vocabulary.InspectionState, Vocabulary.OrderKind
local Canonical = Vocabulary.Canonical
local D = CoreData.Dispatch
local INF = math.huge

local doorX, depth = {}, {}
for _, row in D.Doors do
	local s = Space[row[1]]
	doorX[s], depth[s] = row[2], row[3]
end

local walkSpeed = F(D.WalkSpeed)
local epsilon = F(0.0001)
local sameWing, otherWing = F(0.8), 1
local QUICK = "보고 뒤 바로"

local function byDay(list, day) return list[math.clamp(day, 1, #list)] end

local Dispatcher = {}
Dispatcher.__index = Dispatcher
Dispatcher.Key = "inspection.orders"
Dispatcher.D = D

function Dispatcher.NextAfterReportFor(day) return byDay(D.NextAfterReportByDay, day) end
function Dispatcher.AfterDutyFor(day) return byDay(D.AfterDutyByDay, day) end

-- 시간표의 「흐른 시간」(게임 분) — 이완 구간은 뺀다.
function Dispatcher.ActiveMinutes(minute)
	if minute <= 0 then return 0 end
	return F(math.min(minute, NightClock.RelaxStart) + math.max(0, F(minute - NightClock.Call2)))
end

-- 유니티 TensionDirector.SlotWindow
local function slotWindow(slot)
	if slot == EncounterSlot.A then return NightClock.Call1, NightClock.RelaxStart end
	if slot == EncounterSlot.B then return NightClock.Call2, NightClock.SlotCStart end
	return NightClock.SlotCStart, NightClock.JudgingEnd
end

local function orderText(o)
	return ("#%d %s %s [%s] @%d"):format(o.Index, Vocabulary.OrderKindName[o.Kind], Vocabulary.SpaceIdName[o.Space], table.concat(o.ItemIds, ", "), o.Minute)
end
Dispatcher.OrderText = orderText

-- encounters: { {Slot = , Space = }, ... } — 호출 1에 아껴 둘 공간과 「조우가 걸린 공간」 가산점에 쓴다.
function Dispatcher.new(board, day, encounters)
	assert(board, "board")
	local self = setmetatable({
		SnapshotKey = Dispatcher.Key,
		Now = 0,
		Waiting = "",
		Orders = {},
		Reserved = Space.None,
		_board = board,
		_day = math.max(1, day),
		_encounters = {},
		_later = {},        -- { {Space, From} } 슬롯 B·C 조우 방 → 풀리는 밤 분
		_witness = {},      -- { {Id, At} }
		_issuedAt = {},     -- 항목 → 지시받은 때(Now)
		_call1Done = false,
		_call2Done = false,
		_begunAt = 0,
		_lastIssue = -INF,
		_lastReport = -INF,
		_lastMessage = -INF,
		_busyEndedAt = -INF,
		_hotSince = -1,
		_forcedSince = -1,
		_guardSince = -1,
		_space = Space.None,
		_hasPose = false,
		_x = 0,
		_z = 0,
		_lastOrderSpace = Space.None,
		_banned = Space.None,
	}, Dispatcher)
	for _, e in encounters or {} do
		table.insert(self._encounters, {Slot = e.Slot, Space = Canonical(e.Space)})
	end
	local reserved, fallback = self:_pickReserved()
	self.Reserved = reserved
	self:_pickLater()
	self:_keepOneEarlySpace(fallback)
	return self
end

-- ── 읽기 ────────────────────────────────────────────────
-- 마지막 지시·보고 뒤 흐른 실제 초(둘 다 없으면 밤 시작부터).
function Dispatcher:SinceActivity()
	local last = math.max(self._lastReport, self._lastIssue)
	return F(self.Now - (if last == -INF then self._begunAt else last))
end

function Dispatcher:ReleaseOf(space)
	space = Canonical(space)
	for _, l in self._later do
		if l.Space == space then return l.From end
	end
	return -1
end

function Dispatcher:Allowed(minute)
	local finish = Dispatcher.ActiveMinutes(D.EarlyDeadline)
	local g = math.max(0, math.min(1, F(Dispatcher.ActiveMinutes(minute) / finish)))
	return math.ceil(F(F(self:_earlyTotal() * g) - epsilon)) + 0 -- ceil(-0.0001)은 -0 → +0으로(유니티는 int)
end

-- 지시받고 아직 보고하지 않은 항목 중 가장 오래 미룬 것의 실제 초. 없으면 0.
function Dispatcher:OldestPendingSeconds(banned)
	local board = self._board
	local oldest = 0
	for _, a in board.Plan.Assignments do
		if not board:IsIssued(a.Id) or board:IsHeld(a.Id) or board:StateOf(a.Id) ~= State.Pending then continue end
		if banned ~= Space.None and Canonical(a.Item.Space) == banned then continue end
		local at = self._issuedAt[a.Id]
		if at then oldest = math.max(oldest, F(self.Now - at)) end
	end
	return oldest
end

-- 방금 지시한 공간에 아직 지시하지 않은 항목이 남았다 — 근무 지시는 기다린다.
function Dispatcher:SpaceUnfinished()
	return self._lastOrderSpace ~= Space.None and F(self.Now - self._lastIssue) < D.ContinueWindowSeconds
		and #self:_unissuedIn(self._lastOrderSpace, self._banned) > 0
end

-- 낼 점검이 더 없다(모두 지시했거나 보고함).
function Dispatcher:AllIssued()
	local board = self._board
	for _, a in board.Plan.Assignments do
		if board:StateOf(a.Id) == State.Pending and not board:IsIssued(a.Id) then return false end
	end
	return true
end

-- ── 입력 ────────────────────────────────────────────────
function Dispatcher:Observe(s)
	if s.Kind == K.SpaceEntered then
		self._space = Canonical(s.Space)
		self._guardSince = if self._space == Space.SecurityRoom then self.Now else -1
	elseif s.Kind == K.SpaceExited then
		if self._space == Canonical(s.Space) then
			self._space = Space.None
			self._guardSince = -1
		end
	elseif s.Kind == K.PlayerPose then
		self._x = s.Point.X
		self._z = s.Point.Z
		self._hasPose = true
	end
end

function Dispatcher:NoteReport() self._lastReport = self.Now end
function Dispatcher:NoteMessage() self._lastMessage = self.Now end

-- 묶어 둔 항목을 delay초 뒤 단독 지시로 낸다(T4 목격). 이미 냈거나 묶여 있지 않으면 false.
function Dispatcher:QueueWitness(itemId, delay)
	if itemId == nil or not self._board:IsHeld(itemId) then return false end
	for _, w in self._witness do
		if w.Id == itemId then return false end
	end
	table.insert(self._witness, {Id = itemId, At = F(self.Now + math.max(0, F(delay or D.WitnessDelay)))})
	return true
end

-- ── 시간 ────────────────────────────────────────────────
function Dispatcher:_hold(why)
	self.Waiting = why
	return nil
end

-- input = {Minute, Dt, DirectorBusy, Pacer({IsHot, IsCalm, State} 또는 nil), Banned, DutyActive, DutyTurn, DutyWait}
-- 지시를 냈으면 그 지시(점검판에는 이미 표시함), 아니면 nil.
function Dispatcher:Tick(input)
	local board = self._board
	local dt = F(input.Dt or 0)
	if dt > 0 then self.Now = F(self.Now + dt) end
	local busy = input.DirectorBusy == true
	if busy then self._busyEndedAt = self.Now end
	local banned = input.Banned or Space.None
	self._banned = banned
	local dutyWait = F(input.DutyWait or 0)

	local minute = input.Minute
	local whole = if minute < 0 then -1 else math.floor(minute)
	local known = minute >= 0

	-- 0) 목격 뒤 지시 — 다른 무엇보다 먼저.
	local i = 1
	while i <= #self._witness do
		local w = self._witness[i]
		if self.Now < w.At or F(self.Now - self._lastIssue) < D.ForcedGap then
			i += 1
			continue
		end
		table.remove(self._witness, i)
		if banned ~= Space.None and self:_spaceOf(w.Id) == banned then continue end
		if not board:Release(w.Id) then return nil end
		return self:_issue(Kind.Witness, whole, {w.Id})
	end

	-- 1) 첫 지시.
	if #self.Orders == 0 and not self:AllIssued() then
		if F(self.Now - self._begunAt) < D.OpeningDelay then
			self.Waiting = "첫 지시 대기"
			return nil
		end
		if busy then return self:_hold("조우 중") end
		local first = self:_openingBatch(minute, banned)
		if #first > 0 then return self:_issue(Kind.Opening, whole, first) end
	end

	-- 2) 호출 2 — 마지막 점검 공간.
	if not self._call2Done and known and minute >= NightClock.Call2 then
		local late = self:_lateBatch(banned)
		if #late == 0 then
			self._call2Done = true
		elseif self:_forcedReady(busy, dutyWait) then
			self._call2Done = true
			return self:_issue(Kind.Call2, whole, late)
		else
			return self:_hold("호출 2 — 조우 끝을 기다림")
		end
	end

	-- 3) 호출 1.
	if not self._call1Done and known and minute >= NightClock.Call1 then
		local call = self:_call1Batch(minute, banned)
		if self.Reserved == Space.None and self:_earlyIssued() >= self:Allowed(minute) + 1 then table.clear(call) end
		if #call > 0 and (minute >= D.EarlyDeadline or self:Slack(minute, banned) < D.SlackMin) then
			for _, id in self:_earlyUnissued(minute, banned, true) do
				if not table.find(call, id) then table.insert(call, id) end
			end
		end
		if #call == 0 then
			self._call1Done = true
		elseif self:_forcedReady(busy, dutyWait) then
			self._call1Done = true
			return self:_issue(Kind.Call1, whole, call)
		else
			return self:_hold("호출 1 — 조우 끝을 기다림")
		end
	end

	-- 4) 따라잡기 — 마감이 지났거나 빠듯하다(이완 구간에는 걸지 않는다).
	local relax = known and minute >= NightClock.RelaxStart and minute < NightClock.Call2
	if known and not relax and #self:_earlyUnissued(minute, banned, true) > 0 then
		local deadline = minute >= D.EarlyDeadline
		local tight = self:Slack(minute, banned) < D.SlackMin
		if deadline or tight then
			local last = self.Orders[#self.Orders]
			local chained = last ~= nil and last.Kind == Kind.CatchUp
			if chained and not tight then
				local since = F(self.Now - self._lastIssue)
				if since < D.MinGap then return self:_hold("따라잡기 — 지시 간격") end
				if board:IssuedPendingCountExcept(banned) > 1 and since < D.CatchUpChainGap then return self:_hold("따라잡기 — 앞 지시 보고를 기다림") end
			end
			if not self:_forcedReady(busy, dutyWait) then return self:_hold("따라잡기 — 조우 끝을 기다림") end
			if not self._call1Done and minute >= NightClock.Call1 then self._call1Done = true end
			return self:_issue(Kind.CatchUp, whole, self:_earlyUnissued(minute, banned, true))
		end
	end

	self._forcedSince = -1

	-- 5) 평소 지시.
	if relax then return self:_hold("이완 구간") end

	local beforeCall1 = not self._call1Done
	local pick = self:_bestSpace(minute, banned, beforeCall1)
	if pick == Space.None then
		self.Waiting = "낼 지시 없음"
		self._hotSince = -1
		return nil
	end

	local reason = self:_dueReason(minute, pick, input.Pacer, banned)
	if reason == nil then
		self.Waiting = "때를 기다림"
		self._hotSince = -1
		return nil
	end

	if busy then return self:_hold("조우 중") end
	if input.DutyActive then return self:_hold("근무 지시 진행 중") end
	if input.DutyTurn then return self:_hold("근무 지시 차례") end
	if dutyWait > 0 then return self:_hold("근무 지시 직후") end
	if F(self.Now - self._busyEndedAt) < D.AfterBusy then return self:_hold("조우 직후") end
	if F(self.Now - self._lastMessage) < D.AfterMessage then return self:_hold("문자 직후") end
	local quick = reason == QUICK -- 보고 뒤 바로: 지시 간격·긴장 미룸을 건너뛴다
	if not quick and F(self.Now - self._lastIssue) < D.MinGap then return self:_hold("지시 간격") end
	if not quick and input.Pacer and input.Pacer.IsHot then
		if self._hotSince < 0 then self._hotSince = self.Now end
		if F(self.Now - self._hotSince) < D.HotHoldMax then return self:_hold("긴장 " .. tostring(input.Pacer.State)) end
	end

	self._hotSince = -1
	return self:_issue(Kind.Regular, whole, self:_unissuedIn(pick, banned))
end

function Dispatcher:_forcedReady(busy, dutyWait)
	if self._forcedSince < 0 then self._forcedSince = self.Now end
	if F(self.Now - self._lastIssue) < D.ForcedGap then return false end
	if dutyWait > F(Dispatcher.AfterDutyFor(self._day) - D.ForcedGap) then return false end
	return not busy or F(self.Now - self._forcedSince) >= D.ForcedBusyWaitMax
end

-- 한 통에 담는 만큼(OrderItemsMax)만 낸다 — 가까운 공간의 항목부터, 같으면 편성 순서.
function Dispatcher:_issue(kind, minute, ids)
	local board = self._board
	local keys = {}
	for _, id in ids do
		local space = self:_spaceOf(id)
		local reservedRank = if kind == Kind.Call1 and self.Reserved ~= Space.None and space ~= self.Reserved then 1 else 0
		table.insert(keys, {Id = id, Rank = reservedRank, Cost = self:Cost(space), Index = self:_planIndex(id)})
	end
	table.sort(keys, function(p, q)
		if p.Rank ~= q.Rank then return p.Rank < q.Rank end
		if p.Cost ~= q.Cost then return p.Cost < q.Cost end
		return p.Index < q.Index
	end)

	local issued = {}
	for _, key in keys do
		if #issued >= D.OrderItemsMax then break end
		if board:MarkIssued(key.Id) then
			table.insert(issued, key.Id)
			self._issuedAt[key.Id] = self.Now
		end
	end

	self._forcedSince = -1
	self._hotSince = -1
	if #issued == 0 then return nil end

	local space = Space.None
	for i, id in issued do
		local s = self:_spaceOf(id)
		if i == 1 then
			space = s
		elseif s ~= space then
			space = Space.None
			break
		end
	end

	local order = table.freeze({Index = #self.Orders + 1, Kind = kind, Minute = minute, ItemIds = table.freeze(issued), Space = space})
	table.insert(self.Orders, order)
	self._lastIssue = self.Now
	self._lastOrderSpace = if space ~= Space.None then Canonical(space) else Space.None
	self.Waiting = ""
	return order
end

-- ── 무엇을 낼까 ─────────────────────────────────────────
-- 호출 1에 아껴 둘 공간. 두 번째 반환값 = 편성의 호출 1 항목에서 가져온 대체인지.
function Dispatcher:_pickReserved()
	local plan = self._board.Plan
	for _, e in self._encounters do
		if e.Slot ~= EncounterSlot.A or e.Space == Space.None or e.Space == Space.Corridor then continue end
		for _, a in plan.Assignments do
			if not a.IsLate and Canonical(a.Item.Space) == e.Space then return e.Space, false end
		end
	end

	local callItem = plan.Call1ItemId
	local call = if callItem ~= nil and callItem ~= "" then plan:Find(callItem) else nil
	if call and not call.IsLate then
		local cs = Canonical(call.Item.Space)
		if cs ~= Space.SecurityRoom and cs ~= Space.Corridor and cs ~= Space.None then return cs, true end
	end
	return Space.None, false
end

-- 슬롯 B·C 조우 방 → 그 슬롯이 열리는 분.
function Dispatcher:_pickLater()
	for _, e in self._encounters do
		local s = e.Space
		if e.Slot == EncounterSlot.A or s == Space.None or s == Space.Corridor or s == self.Reserved then continue end
		local early = false
		for _, a in self._board.Plan.Assignments do
			if not a.IsLate and Canonical(a.Item.Space) == s then early = true end
		end
		if not early then continue end
		local from = slotWindow(e.Slot)
		local at = nil
		for _, l in self._later do
			if l.Space == s then at = l break end
		end
		if at == nil then
			table.insert(self._later, {Space = s, From = from})
		elseif from < at.From then
			at.From = from
		end
	end
end

-- 먼저 열릴 공간을 모두 아끼면 01:00까지 점검이 없다 — 하나는 남도록 덜 중요한 것부터 푼다.
function Dispatcher:_keepOneEarlySpace(fallback)
	for _ = 1, 8 do
		if self:_freeEarlySpaces() ~= 0 then break end
		if fallback and self.Reserved ~= Space.None then
			self.Reserved = Space.None
			fallback = false
			continue
		end
		if #self._later == 0 then break end
		local last = 1
		for i = 2, #self._later do
			if self._later[i].From > self._later[last].From then last = i end
		end
		table.remove(self._later, last)
	end
end

function Dispatcher:_freeEarlySpaces()
	local free = {}
	for _, a in self._board.Plan.Assignments do
		if a.IsLate or self._board:IsHeld(a.Id) then continue end
		local s = Canonical(a.Item.Space)
		if s == self.Reserved or self:ReleaseOf(s) >= 0 or table.find(free, s) then continue end
		table.insert(free, s)
	end
	return #free
end

-- 그 방이 아직 슬롯을 기다리는지(밤 시계를 모르면 기다리지 않는다).
function Dispatcher:_waits(space, minute)
	if minute < 0 then return false end
	local at = self:ReleaseOf(space)
	return at >= 0 and minute < at
end

function Dispatcher:_openingBatch(minute, banned)
	local guard = if self.Reserved == Space.SecurityRoom or self:_waits(Space.SecurityRoom, minute) then {} else self:_unissuedIn(Space.SecurityRoom, banned)
	if #guard > 0 then return guard end
	local s = self:_bestSpace(minute, banned, true)
	return if s == Space.None then guard else self:_unissuedIn(s, banned)
end

function Dispatcher:_lateBatch(banned)
	local ids = {}
	for _, a in self._board.Plan.Assignments do
		if a.IsLate and self:_eligible(a, banned) then table.insert(ids, a.Id) end
	end
	return ids
end

function Dispatcher:_call1Batch(minute, banned)
	local ids = if self.Reserved ~= Space.None then self:_unissuedIn(self.Reserved, banned) else {}
	if #ids == 0 then
		local s = self:_bestSpace(minute, banned, false)
		if s ~= Space.None then ids = self:_unissuedIn(s, banned) end
	end
	return ids
end

-- 지금 낼 만한 가장 좋은 공간. keepReserved면 아껴 둔 공간을 뺀다. 늦은 공간은 호출 2 뒤에만.
function Dispatcher:_bestSpace(minute, banned, keepReserved)
	local best, bestScore = Space.None, -INF
	local seen = {}
	for _, a in self._board.Plan.Assignments do
		if (a.IsLate and not self._call2Done) or not self:_eligible(a, banned) then continue end
		local s = Canonical(a.Item.Space)
		if (keepReserved and s == self.Reserved) or self:_waits(s, minute) or seen[s] then continue end
		seen[s] = true
		local score = self:Score(s, minute)
		if score > bestScore then
			bestScore = score
			best = s
		end
	end
	return best
end

-- 공간 점수 = −거리/10 + 1.5(조우가 걸린 공간) + 이어 하기 + 0.8(같은 동) − 1.0(제 동 지시가 밀렸는데 건너편).
function Dispatcher:Score(space, minute)
	local score = F(-self:Cost(space) / 10)
	if self:_armed(space, minute) then score = F(score + 1.5) end
	if space == self._lastOrderSpace then score = F(score + D.ContinueBonus) end
	local here = Vocabulary.WingOf(self:_playerSpaceForWing())
	local there = Vocabulary.WingOf(space)
	if here ~= Wing.Center and there == here then score = F(score + sameWing) end
	if here ~= Wing.Center and there ~= Wing.Center and there ~= here and self:_backlogInWing(here) then score = F(score - otherWing) end
	return score
end

function Dispatcher:_playerSpaceForWing()
	if self._space ~= Space.None then return self._space end
	if not self._hasPose then return Space.SecurityRoom end
	return if self._x < 24 then Space.Library else Space.ScienceRoom
end

function Dispatcher:_backlogInWing(wing)
	local board = self._board
	for _, a in board.Plan.Assignments do
		if Vocabulary.WingOf(a.Item.Space) ~= wing then continue end
		if board:IsIssued(a.Id) and board:StateOf(a.Id) == State.Pending then return true end
	end
	return false
end

function Dispatcher:_armed(space, minute)
	if minute < 0 then return false end
	for _, e in self._encounters do
		if e.Space ~= space then continue end
		local from, to = slotWindow(e.Slot)
		if minute >= F(from - D.ArmedLeadMinutes) and minute < to then return true end
	end
	return false
end

-- 플레이어 자리에서 그 공간까지의 대략 거리(유니티 m) — 복도를 따라 문까지 + 방 깊이.
function Dispatcher:Cost(space)
	space = Canonical(space)
	if space == self._space and space ~= Space.None then return 0 end
	local px = if self._hasPose then self._x else 34
	local pz = if self._hasPose then self._z else 46
	local across = math.abs(F(pz - D.CorridorZ))
	if space == Space.Corridor then return across end
	return F(F(math.abs(F(px - doorX[space])) + across) + depth[space])
end

function Dispatcher:_dueReason(minute, pick, pacer, banned)
	local backlog = self._board:IssuedPendingCountExcept(banned)
	local since = math.max(self._lastReport, self._lastIssue)
	local issued = self:_earlyIssued()
	local allowed = if minute < 0 then 1073741823 else self:Allowed(minute)
	local now = self.Now

	-- 받은 지시를 다 보고했으면 몇 초 뒤 바로 다음(시간표를 보지 않는다).
	if backlog == 0 and self._lastReport >= self._lastIssue and self._lastReport > -INF and F(now - self._lastReport) >= Dispatcher.NextAfterReportFor(self._day) then return QUICK end

	if backlog == 0 then
		if issued < allowed and F(now - since) >= byDay(D.ReliefGapByDay, self._day) then return "시간표 · 숨 돌림" end
		if issued < allowed and self._guardSince >= 0 and self._space == Space.SecurityRoom and F(now - self._guardSince) >= D.GuardRoomIdle then return "시간표 · 경비실" end
		if issued < allowed + 1 and F(now - since) >= byDay(D.IdleMaxByDay, self._day) then return "한가함" end
	end

	if backlog == 1 and issued < allowed + 1 and (pacer == nil or pacer.IsCalm) and F(now - self._lastIssue) >= D.LullGap and self:Cost(pick) <= D.LullRange then return "잔잔함 · 가까움" end
	if issued + 1 < allowed and F(now - self._lastIssue) >= D.LullGap then return "시간표보다 늦음" end
	if backlog <= 1 and issued < allowed + 1 and F(now - self._lastIssue) >= D.MaxQuiet then return "너무 오래 조용함" end
	return nil
end

-- ── 남은 시간 ───────────────────────────────────────────
-- 마감까지 남은 실제 초 − 남은 이완 구간 − 남은 일의 예상 시간.
function Dispatcher:Slack(minute, banned)
	local day = self._day
	local m = math.max(0, minute)
	local left = F(NightClock.RealSecondsAt(D.WorkDeadline, day) - NightClock.RealSecondsAt(m, day))
	if m < NightClock.Call2 then left = F(left - NightClock.RealSecondsAt(F(NightClock.Call2 - math.max(m, NightClock.RelaxStart)), day)) end
	return F(left - self:EstimateWork(banned))
end

-- 남은 일의 예상 실제 초 — 가까운 공간부터 차례로 도는 경로 / 걷기 속도 + 항목당 시간.
function Dispatcher:EstimateWork(banned)
	local spaces = {}
	local items = 0
	for _, a in self._board.Plan.Assignments do
		if not self:_eligible(a, banned, true) then continue end
		items += 1
		local s = Canonical(a.Item.Space)
		if not table.find(spaces, s) then table.insert(spaces, s) end
	end

	local x = if self._hasPose then self._x else 34
	local route = 0
	local at = self._space
	while #spaces > 0 do
		local bestI, bestD = 1, INF
		for i, s in spaces do
			local d = if s == at then 0 else F(math.abs(F(x - doorX[s])) + F(depth[s] * 2))
			if d < bestD then
				bestD = d
				bestI = i
			end
		end
		route = F(route + bestD)
		at = spaces[bestI]
		x = doorX[at]
		table.remove(spaces, bestI)
	end
	return F(F(route / walkSpeed) + F(items * D.SecondsPerItem))
end

-- ── 셈 ──────────────────────────────────────────────────
function Dispatcher:_eligible(a, banned, includeIssuedPending)
	local board = self._board
	if board:StateOf(a.Id) ~= State.Pending then return false end
	if board:IsHeld(a.Id) then return false end
	if banned ~= Space.None and Canonical(a.Item.Space) == banned then return false end
	return includeIssuedPending == true or not board:IsIssued(a.Id)
end

function Dispatcher:_planIndex(itemId)
	for i, a in self._board.Plan.Assignments do
		if a.Id == itemId then return i end
	end
	return INF
end

function Dispatcher:_unissuedIn(space, banned)
	local ids = {}
	for _, a in self._board.Plan.Assignments do
		if Canonical(a.Item.Space) ~= space or not self:_eligible(a, banned) then continue end
		if a.IsLate and not self._call2Done then continue end
		table.insert(ids, a.Id)
	end
	return ids
end

function Dispatcher:_earlyUnissued(minute, banned, includeReserved)
	local ids = {}
	for _, a in self._board.Plan.Assignments do
		if (a.IsLate and not self._call2Done) or not self:_eligible(a, banned) then continue end
		local s = Canonical(a.Item.Space)
		if (not includeReserved and s == self.Reserved) or self:_waits(s, minute) then continue end
		table.insert(ids, a.Id)
	end
	return ids
end

function Dispatcher:_earlyTotal()
	local n = 0
	for _, a in self._board.Plan.Assignments do
		if not a.IsLate and not self._board:IsHeld(a.Id) then n += 1 end
	end
	return n
end

function Dispatcher:_earlyIssued()
	local board = self._board
	local n = 0
	for _, a in board.Plan.Assignments do
		if not a.IsLate and (board:IsIssued(a.Id) or board:StateOf(a.Id) ~= State.Pending) then n += 1 end
	end
	return n
end

function Dispatcher:_spaceOf(itemId)
	local a = self._board.Plan:Find(itemId)
	return if a then Canonical(a.Item.Space) else Space.None
end

-- ── 재시작 ──────────────────────────────────────────────
function Dispatcher:CaptureState()
	return {Orders = #self.Orders, Call1 = self._call1Done, Call2 = self._call2Done, Witness = table.clone(self._witness)}
end

function Dispatcher:RestoreState(s)
	if type(s) ~= "table" then return end
	while #self.Orders > s.Orders do table.remove(self.Orders) end
	self._call1Done = s.Call1
	self._call2Done = s.Call2
	self._witness = {}
	for _, w in s.Witness do
		table.insert(self._witness, {Id = w.Id, At = F(self.Now + D.WitnessDelay)})
	end

	self._begunAt = self.Now
	self._lastIssue = self.Now
	self._lastReport = -INF
	self._lastMessage = -INF
	self._busyEndedAt = -INF
	self._hotSince = -1
	self._forcedSince = -1
	self._guardSince = -1
	self._space = Space.None
	self._hasPose = false
	table.clear(self._issuedAt)
	for _, a in self._board.Plan.Assignments do
		if self._board:IsIssued(a.Id) then self._issuedAt[a.Id] = self.Now end
	end
	self._lastOrderSpace = Space.None
	self.Waiting = ""
end

-- 개발자 모드: 지금 가장 좋은 공간 하나를 조건 없이 지시한다(호출 1 몫은 남긴다). 낼 것이 없으면 nil.
function Dispatcher:ForceNext(minute, banned)
	local s = self:_bestSpace(minute, banned, not self._call1Done)
	if s == Space.None then s = self:_bestSpace(minute, banned, false) end
	if s == Space.None then return nil end
	return self:_issue(Kind.Regular, if minute < 0 then -1 else math.floor(minute), self:_unissuedIn(s, banned))
end

-- 지금 상태 한 줄(개발자 모드).
function Dispatcher:Describe(minute, banned)
	local text = ("지시 %d통 · 시간표 %d/%d · 밀림 %d · 아껴둠 %s · 여유 %d초"):format(
		#self.Orders, self:_earlyIssued(), self:Allowed(minute), self._board:IssuedPendingCount(),
		Vocabulary.SpaceIdName[self.Reserved], math.floor(self:Slack(minute, banned)))
	return if self.Waiting ~= "" then text .. " · " .. self.Waiting else text
end

return Dispatcher
