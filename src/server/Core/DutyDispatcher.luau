-- 근무 지시기(유니티 DutyDispatcher.cs를 1:1로 옮김). 언제 어느 지시를 내고, 신호를 보고 끝났는지 판단한다. 델타·문자는 NightRun 쪽.
-- 수치는 CoreData.Duty(유니티 덤프). 시간 셈은 유니티 float(32비트)를 F32.r로 흉내 낸다. 폐기한 지시 종류(CCTV 훑기·유도등·비품 확인)는 없다.
-- 부품 계약(NightSnapshot): SnapshotKey + CaptureState/RestoreState.
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local NightClock = require(Shared.NightClock)
local DutyCatalog = require(Shared.DutyCatalog)
local NetCompat = require(Shared.NetCompat)
local F32 = require(Shared.F32)

local F = F32.r
local D = DutyCatalog.D
local K, Space, Src = Vocabulary.SignalKind, Vocabulary.SpaceId, Vocabulary.ActionSource
local Canonical = Vocabulary.Canonical
local INF = math.huge
local LOG_ID = D.LogDutyId

local Outcome = table.freeze({Issued = "Issued", Done = "Done", Missed = "Missed"})

local Dispatcher = {}
Dispatcher.__index = Dispatcher
Dispatcher.Key = "duty.orders"
Dispatcher.Outcome = Outcome

local function event(def, outcome, tainted)
	return {Def = def, Outcome = outcome, Tainted = tainted == true}
end

-- cost(space) → 걷는 거리(없으면 0). rng: Next(n)이 0..n-1을 주는 난수(nil이면 가장 가까운 것).
function Dispatcher.new(day, cost, rng)
	return setmetatable({
		SnapshotKey = Dispatcher.Key,
		Now = 0,
		Active = nil,
		LogOpen = false,
		IssuedToday = 0,
		IssuedIds = {},        -- 오늘 낸 지시(근무일지 제외) — 다음 밤에 되풀이를 피한다
		RecentlyIssued = nil,  -- function(id) → 지난 밤에 냈는지
		_day = math.max(1, day),
		_cost = cost,
		_rng = rng,
		_finished = {},
		_reserved = {},        -- 85차: 조우 앞 지시로 남겨 둔 것(평소 고르기·남은 지시에서 뺀다 — Force로만)
		_openDoors = {},
		_zones = {},
		_insideNow = {},       -- 지시 전부터 서 있던 구역(구역 신호는 들어간 순간에만 온다)
		_left = 0,
		_tainted = false,
		_signed = false,
		_inZone = false,
		_spaceNow = Space.None,
		_roomSeconds = 0,
		_flashes = 0,
		_carrying = false,
		_firstFlash = 0,
		_lastMessage = -INF,
		_lastEnd = -INF,
	}, Dispatcher)
end

local function count(set)
	local n = 0
	for _ in set do n += 1 end
	return n
end

function Dispatcher:Finished(id) return self._finished[id] == true end
function Dispatcher:Reserve(id) if id ~= nil and id ~= "" then self._reserved[id] = true end end
function Dispatcher:IsReserved(id) return id ~= nil and self._reserved[id] == true end
-- 오늘 그 지시가 나갔는지(진행 중이거나 끝남).
function Dispatcher:WasIssued(id) return id ~= nil and ((self.Active ~= nil and self.Active.Id == id) or self._finished[id] == true) end
function Dispatcher:SecondsLeft() return if self.Active then self._left else 0 end

-- ── 입력 ────────────────────────────────────────────────
function Dispatcher:NoteMessage() self._lastMessage = self.Now end

-- 수칙을 어겼다 — 진행 중인 지시는 완료해도 축을 빼 주지 않는다.
function Dispatcher:NoteViolation()
	if self.Active then self._tainted = true end
end

function Dispatcher:_finish(outcome)
	local def, tainted = self.Active, self._tainted
	self._carrying = false
	self._finished[def.Id] = true
	self.Active = nil
	self._lastEnd = self.Now
	return event(def, outcome, tainted)
end

function Dispatcher:NoteSigned()
	self._signed = true
	if self.LogOpen then
		self.LogOpen = false
		self._finished[LOG_ID] = true
		local def = DutyCatalog.Find(LOG_ID)
		return def and event(def, Outcome.Done) or nil
	end
	if self.Active == nil or self.Active.Kind ~= "LogSign" then return nil end
	return self:_finish(Outcome.Done)
end

function Dispatcher:Wants(target)
	return self.Active ~= nil and self.Active.Kind == "Pickup" and self.Active.Target == target
end

function Dispatcher:NotePicked(target)
	if target == nil or target == "" or not self:Wants(target) then return nil end
	return self:_finish(Outcome.Done)
end

function Dispatcher:WantsCard(card)
	return self.Active ~= nil and self.Active.Kind == "CardDelivery" and not self._carrying
		and card ~= nil and card ~= "" and self.Active.Target == card
end

function Dispatcher:CarriedCard()
	return if self.Active and self.Active.Kind == "CardDelivery" and self._carrying then self.Active.Target else nil
end

function Dispatcher:NoteCardTaken(card)
	if not self:WantsCard(card) then return false end
	self._carrying = true
	return true
end

function Dispatcher:NoteCardDelivered()
	if self:CarriedCard() == nil then return nil end
	return self:_finish(Outcome.Done)
end

local function leftSpace(s, space)
	if s.Kind == K.SpaceExited then return Canonical(s.Space) == space end
	return s.Kind == K.SpaceEntered and s.Space ~= Space.None and Canonical(s.Space) ~= space
end

-- 판정 신호 하나. 지시가 끝나면 사건, 아니면 nil.
function Dispatcher:Observe(s)
	if s.Kind == K.DoorCommandAccepted and s.Source == Src.Player and s.TargetId ~= "" then
		self._openDoors[s.TargetId] = if s.Flag then nil else true -- Flag = 닫기
	end
	if s.Kind == K.ZoneEntered then
		self._insideNow[s.TargetId] = true
	elseif s.Kind == K.ZoneExited then
		self._insideNow[s.TargetId] = nil
	end
	if s.Kind == K.SpaceEntered and s.Space ~= Space.None then
		self._spaceNow = Canonical(s.Space)
	elseif s.Kind == K.SpaceExited and Canonical(s.Space) == self._spaceNow then
		self._spaceNow = Space.None
	end
	local active = self.Active
	if active == nil then return nil end

	local done = false
	local kind = active.Kind
	if kind == "Patrol" then
		if s.Kind == K.ZoneEntered and string.sub(s.TargetId, 1, #D.LibraryZonePrefix) == D.LibraryZonePrefix then
			self._zones[s.TargetId] = true
		elseif count(self._zones) >= D.LibraryZones and leftSpace(s, Space.Library) then
			done = true
		end
	elseif kind == "LightsOutCheck" then
		-- 교실(1-3 공간 또는 문간 구역) 안에 머문 시간. 0.1초마다 오는 응시 샘플 값으로 센다.
		if s.Kind == K.GazeSample and (self._spaceNow == Space.Classroom or self._insideNow[D.ClassroomDoorZone]) then
			self._roomSeconds = F(self._roomSeconds + math.max(0, F(s.Value)))
			done = self._roomSeconds >= D.ClassroomCheckSeconds
		end
	elseif kind == "DoorTidy" then
		done = s.Kind == K.DoorCommandAccepted and next(self._openDoors) == nil
	elseif kind == "ExitFlash" then
		if s.Kind == K.ZoneEntered and s.TargetId == D.ExitZone then
			self._inZone = true
		elseif s.Kind == K.ZoneExited and s.TargetId == D.ExitZone then
			self._inZone = false
			self._flashes = 0
		elseif s.Kind == K.FlashlightChanged and s.Flag and self._inZone then
			if self._flashes == 0 or F(self.Now - self._firstFlash) > D.FlashWindowSeconds then
				self._flashes = 0
				self._firstFlash = self.Now
			end
			self._flashes += 1
			done = self._flashes >= D.FlashCount
		end
	elseif kind == "PhoneAnswer" then
		done = s.Kind == K.PhoneAnswered
	end

	if not done then return nil end
	return self:_finish(Outcome.Done)
end

-- ── 시간 ────────────────────────────────────────────────
function Dispatcher:_closeSilently()
	self._finished[self.Active.Id] = true
	self.Active = nil
	self._lastEnd = self.Now
end

function Dispatcher:_issue(def)
	self.Active = def
	local limit = DutyCatalog.EffectiveSeconds(def)
	self._left = if limit > 0 then limit else INF
	self._tainted = false
	self._roomSeconds = 0
	table.clear(self._zones)
	-- 지시가 올 때 이미 서 있던 구역도 센다.
	for zone in self._insideNow do
		if string.sub(zone, 1, #D.LibraryZonePrefix) == D.LibraryZonePrefix then self._zones[zone] = true end
	end
	self._inZone = def.Kind == "ExitFlash" and self._insideNow[D.ExitZone] == true
	self._flashes = 0
	self._carrying = false
	if def.Kind ~= "LogSign" then
		self.IssuedToday += 1
		table.insert(self.IssuedIds, def.Id)
	end
	return event(def, Outcome.Issued)
end

-- input = { Minute, Dt, DirectorBusy, InspectionBacklog, SinceInspection, Finale, InspectionTurn, HoldNew }
function Dispatcher:Tick(input)
	local dt = F(input.Dt or 0)
	if dt > 0 then self.Now = F(self.Now + dt) end
	local minute = input.Minute
	local known = minute >= 0

	-- 근무일지는 진행 중인 다른 지시와 따로 낸다. 서명할 수 없게 되는 호출 2에는 조용히 닫는다.
	if self.LogOpen and known and minute >= NightClock.Call2 then
		self.LogOpen = false
		self._finished[LOG_ID] = true
	end
	local active = self.Active
	if active and active.Kind ~= "LogSign" and not self.LogOpen and known and not input.Finale
		and minute >= NightClock.RelaxStart and minute < NightClock.Call2 then
		local side = DutyCatalog.Find(LOG_ID)
		if side and not self._signed and not self._finished[side.Id] and DutyCatalog.OnDay(side, self._day) then
			self.LogOpen = true
			return event(side, Outcome.Issued)
		end
	end

	if active then
		if DutyCatalog.EffectiveSeconds(active) <= 0 then
			local closeAt = if active.Kind == "LogSign" then NightClock.Call2 else NightClock.JudgingEnd
			if known and minute >= closeAt then self:_closeSilently() end
			return nil
		end
		if not DutyCatalog.TimeLimitsEnabled and known and minute >= NightClock.JudgingEnd then
			self:_closeSilently()
			return nil
		end
		if dt > 0 and not (input.DirectorBusy and not DutyCatalog.TimeLimitsEnabled) then self._left = F(self._left - dt) end
		if self._left > 0 then return nil end
		return self:_finish(Outcome.Missed)
	end

	if not known or input.Finale then return nil end
	-- 근무일지 — 이완 구간이 열리면.
	if minute >= NightClock.RelaxStart and minute < NightClock.Call2 then
		local log = DutyCatalog.Find(LOG_ID)
		if log == nil or self._signed or self.LogOpen or self._finished[log.Id] or not DutyCatalog.OnDay(log, self._day) then return nil end
		return self:_issue(log)
	end
	if minute < NightClock.JudgingStart or minute >= NightClock.JudgingEnd then return nil end
	if input.DirectorBusy or (input.InspectionBacklog or 0) > 0 or (input.SinceInspection or 0) < DutyCatalog.GapFor(self._day)
		or input.InspectionTurn or input.HoldNew then
		return nil
	end
	if F(self.Now - self._lastMessage) < D.AfterMessage or F(self.Now - self._lastEnd) < D.AfterDuty then return nil end
	if self.IssuedToday >= self:Allowed(minute) then return nil end
	local pick = self:Pick()
	return pick and self:_issue(pick) or nil
end

-- 그 시각까지 낼 수 있는 누적 지시 수.
function Dispatcher:Allowed(minute)
	local n = if minute < NightClock.Call1 then D.AllowedBeforeCall1
		elseif minute < NightClock.Call2 then D.AllowedBeforeCall2
		else D.AllowedAfterCall2
	return math.min(DutyCatalog.DailyCap(self._day), n)
end

function Dispatcher:_open(def)
	if def.Kind == "LogSign" or not DutyCatalog.OnDay(def, self._day) or self._finished[def.Id] or self._reserved[def.Id] then return false end
	return not (def.Kind == "DoorTidy" and next(self._openDoors) == nil)
end

function Dispatcher:_anyOpen()
	for _, def in DutyCatalog.All do
		if self:_open(def) then return true end
	end
	return false
end

function Dispatcher:CanIssueSoon(minute)
	if self.Active or minute < NightClock.JudgingStart or minute >= NightClock.JudgingEnd then return false end
	if minute >= NightClock.RelaxStart and minute < NightClock.Call2 then return false end
	if self.IssuedToday >= self:Allowed(minute) then return false end
	return self:_anyOpen()
end

-- 남은 지시가 있는지(전화 조기 퇴근을 막는다).
function Dispatcher:Pending(minute)
	if self.Active then return true end
	if minute < 0 then return false end
	local log = DutyCatalog.Find(LOG_ID)
	if log and DutyCatalog.OnDay(log, self._day) and not self._signed and not self._finished[log.Id] and minute < NightClock.Call2 then return true end
	if minute >= NightClock.JudgingEnd or self.IssuedToday >= DutyCatalog.DailyCap(self._day) then return false end
	return self:_anyOpen()
end

function Dispatcher:Pick()
	local open = {}
	for _, def in DutyCatalog.All do
		if self:_open(def) then
			table.insert(open, {Cost = if self._cost then self._cost(def.Space) else 0, Def = def})
		end
	end
	if #open == 0 then return nil end
	if self.RecentlyIssued then
		local fresh = {}
		for _, x in open do
			if not self.RecentlyIssued(x.Def.Id) then table.insert(fresh, x) end
		end
		if #fresh > 0 then open = fresh end
	end
	if self._rng == nil then
		local best = open[1]
		for _, x in open do
			if x.Cost < best.Cost then best = x end
		end
		return best.Def
	end
	NetCompat.SortSmall(open, function(a, b) -- .NET List.Sort와 같은 순서(불안정)
		return if a.Cost < b.Cost then -1 elseif a.Cost > b.Cost then 1 else 0
	end)
	return open[self._rng:Next(math.min(D.PickNearest, #open)) + 1].Def
end

-- 개발자 모드: 그 지시를 지금 낸다. 진행 중인 지시가 있으면 nil.
function Dispatcher:Force(id)
	local def = DutyCatalog.Find(id)
	if def == nil or self.Active then return nil end
	return self:_issue(def)
end

-- ── 재시작 ──────────────────────────────────────────────
function Dispatcher:CaptureState()
	return {Finished = table.clone(self._finished), Issued = self.IssuedToday, Signed = self._signed}
end

function Dispatcher:RestoreState(s)
	if type(s) ~= "table" then return end
	self._finished = table.clone(s.Finished)
	self.IssuedToday = s.Issued
	self._signed = s.Signed
	self.Active = nil
	self.LogOpen = false
	self._carrying = false
	table.clear(self._openDoors)
	table.clear(self._insideNow)
	self._spaceNow = Space.None
	self._lastEnd = self.Now
	self._lastMessage = -INF
end

return Dispatcher
