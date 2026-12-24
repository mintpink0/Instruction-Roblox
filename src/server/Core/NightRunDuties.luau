-- NightRun에 붙이는 부분(유니티 NightRun.Duties.cs · NightRun.Orders.cs의 번갈아 내기 · NightRun.Final.cs의 표시 덱).
-- 근무 지시(문자·완료 보상·점검 지시와 번갈아) · 조기 퇴근 조건 · 태블릿 수칙 목록(가짜 줄 포함).
-- NightRun.luau가 require(...)(NightRun)로 부른다. 지시 문자는 Bus.DutySent({Id, DutyId, Space, Text, Minute})로 나간다.
-- 조우 앞 지시(W15·W2 예약)는 NightRunLeads.luau.
-- 역설 문자 뒤 쉼(NoteMessage)은 NightRunParadox.luau가 건다.
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local DutyCatalog = require(Shared.DutyCatalog)
local FakeRuleCatalog = require(Shared.FakeRuleCatalog)
local ProgramCatalog = require(Shared.ProgramCatalog)
local NetCompat = require(Shared.NetCompat)
local CoreData = require(Shared.CoreData)
local F32 = require(Shared.F32)
local DutyDispatcher = require(script.Parent.DutyDispatcher)
local InspectionDispatcher = require(script.Parent.InspectionDispatcher)

local F = F32.r
local D = DutyCatalog.D
local A, Space = Vocabulary.FearAxis, Vocabulary.SpaceId
local Outcome = DutyDispatcher.Outcome
local FINALE_DAY = CoreData.Encounter.Finale.Day

return function(NightRun)
	-- ── 상태 ────────────────────────────────────────────────
	-- 새 회차: 지난 지시·신뢰 줄·번갈아 차례를 비우고 가짜 수칙의 시작 줄·자리를 새로 고른다(유니티 StartNewRun).
	function NightRun:_newRunDuties()
		self.Duties = nil
		self._dutyCarry = false
		self._trustLinesShown = 0
		self._lastInstruction = nil
		self._lastInstructionAt = 0
		self._instructionClock = 0
		self._lastDutyAt = -math.huge
		self.FakeRunOffset = self._dutyRng:Next(#FakeRuleCatalog.Lines)
		self.FakeSlotOffset = self._dutyRng:Next(997)
	end

	-- seed가 있으면 재현 가능(테스트).
	function NightRun:_initDuties(seed)
		self.DutiesEnabled = false -- 게임 구동기(NightService)가 켠다
		self._dutyRng = NetCompat.NetRandom.new(if seed then seed + 2000 else Random.new():NextInteger(1, 2147483646))
		self._stallNagSerial = 0
		self._sinceStallNag = math.huge
		self._shiftReadyAnnounced = false
		self._dutyTrustTonight = 0
		self._dutyRelief = {0, 0, 0}
		self:_newRunDuties()
		-- 축·장부와 함께 되돌리는 밤 집계(유니티 NightTallies).
		self._tallies = {
			SnapshotKey = "night.tallies",
			CaptureState = function()
				return {
					TrustLines = self._trustLinesShown,
					DutyTrust = self._dutyTrustTonight,
					DutyRelief = table.clone(self._dutyRelief),
					WarnByAxis = table.clone(self.WarnByAxis),
					Violations = table.clone(self.ViolationMinutes),
				}
			end,
			RestoreState = function(_, s)
				self._trustLinesShown = s.TrustLines
				self._dutyTrustTonight = s.DutyTrust
				self._dutyRelief = table.clone(s.DutyRelief)
				self.WarnByAxis = table.clone(s.WarnByAxis)
				self.ViolationMinutes = table.clone(s.Violations)
				self._sinceStallNag = math.huge
			end,
		}
	end

	-- 밤 편성 뒤(재시작 제외) 지시기를 만든다. 지난 밤에 낸 지시는 다른 지시가 남아 있으면 내지 않는다.
	function NightRun:_beginDuties()
		self._shiftReadyAnnounced = false
		self._sinceStallNag = math.huge
		self._dutyTrustTonight = 0
		self._dutyRelief = {0, 0, 0}
		local last = {}
		if self._dutyCarry and self.Duties then
			for _, id in self.Duties.IssuedIds do last[id] = true end
		end
		self.Duties = nil
		if self.DutiesEnabled then
			local cost = function(space) return if self.Orders then self.Orders:Cost(space) else 0 end
			self.Duties = DutyDispatcher.new(self.Day, cost, NetCompat.NetRandom.new(self._dutyRng:Next(2147483646)))
			self.Duties.RecentlyIssued = function(id) return last[id] == true end
		end
		self._dutyCarry = true
		self:_chooseLeadDuty() -- 85차: 문간 노란 얼굴 앞 지시(NightRunLeads)
	end

	-- 재시작: 번갈아 낼 차례를 비운다(유니티 OrdersAfterRestore).
	function NightRun:_dutiesAfterRestore()
		self._lastInstruction = nil
		self._lastDutyAt = -math.huge
		self._shiftReadyAnnounced = false
	end

	-- ── 점검 지시와 번갈아 ───────────────────────────────────
	function NightRun:_noteInstruction(duty)
		self._lastInstruction = if duty then "Duty" else "Inspection"
		self._lastInstructionAt = self._instructionClock
		if duty then self._lastDutyAt = self._instructionClock end
	end

	function NightRun:_tickInstructionClock(realSeconds)
		if realSeconds > 0 then self._instructionClock = F(self._instructionClock + F(realSeconds)) end
	end

	-- 근무 지시 차례: 지난 지시가 점검이었고, 근무 지시를 곧 낼 수 있고, 오래 기다리지 않았다.
	function NightRun:_dutyTurnNow(minute)
		if self.Duties == nil or self._lastInstruction ~= "Inspection" then return false end
		if self.Orders and self.Orders:SpaceUnfinished() then return false end
		if F(self._instructionClock - self._lastInstructionAt) > F(D.TurnWaitMax + DutyCatalog.GapFor(self.Day)) then return false end
		return self.Duties:CanIssueSoon(minute)
	end

	-- 점검 지시 차례: 지난 지시가 근무 지시였고 오래 기다리지 않았다(근무 지시기가 쉰다).
	function NightRun:_inspectionTurnNow()
		if self.Orders == nil or self._lastInstruction ~= "Duty" then return false end
		if F(self._instructionClock - self._lastInstructionAt) > D.TurnWaitMax then return false end
		return not self.Orders:AllIssued()
	end

	-- 점검 지시기 입력에 근무 지시 쪽 사정을 싣는다.
	function NightRun:_fillDutyInput(input)
		local active = self.Duties and self.Duties.Active
		input.DutyActive = active ~= nil and DutyCatalog.EffectiveSeconds(active) > 0 -- 제한 없는 지시는 점검을 막지 않는다
		input.DutyTurn = self:_dutyTurnNow(input.Minute)
		input.DutyWait = math.max(0, F(InspectionDispatcher.AfterDutyFor(self.Day) - F(self._instructionClock - self._lastDutyAt)))
		return input
	end

	-- ── 문자 · 보상 ─────────────────────────────────────────
	function NightRun:_sendDutyMessage(id, dutyId, space, text)
		self.Bus.DutySent:Fire({Id = id, DutyId = dutyId, Space = space, Text = text, Minute = self:NightMinute()})
	end

	-- 지시 완료의 축 감소(축마다 밤당 상한).
	function NightRun:_lowerByDuty(def)
		local i = def.Axis + 1
		if self._dutyRelief[i] == nil then return end
		local amount = math.min(D.Relief, D.ReliefCapPerAxis - self._dutyRelief[i])
		if amount <= 0 then return end
		self.Axes:Lower(def.Axis, amount, "duty." .. def.Id)
		self._dutyRelief[i] += amount
	end

	-- 지시 완료 신뢰(밤 상한 안에서). 준 양.
	function NightRun:_grantDutyTrust(def)
		local want = math.min(DutyCatalog.TrustFor(def), D.TrustCapPerNight - self._dutyTrustTonight)
		if want <= 0 then return 0 end
		if not self.Axes:Apply(A.Trust, want, "duty." .. def.Id, def.Space) then return 0 end
		self._dutyTrustTonight += want
		return want
	end

	-- 「근무 평가에 반영되었습니다.」 줄은 회차에 몇 번만.
	function NightRun:_takeTrustLine()
		if self._trustLinesShown >= D.TrustLinesPerRun then return false end
		if self._trustLinesShown >= 1 and self.Day < D.TrustLineSecondDay then return false end
		self._trustLinesShown += 1
		return true
	end

	function NightRun:_announceDuty(ev)
		if ev == nil then return false end
		local def = ev.Def
		local minute = self:NightMinute()
		local text
		if ev.Outcome == Outcome.Issued then
			text = DutyCatalog.MessageText(def, self.Day, minute)
			if def.Kind ~= "LogSign" then self:_noteInstruction(true) end
			self:_pacerImpulse(Vocabulary.PacerImpulse.Order)
		elseif ev.Outcome == Outcome.Done then
			self:_campNoteDone() -- 104차: 지시를 하나 끝내면 경비실 체류 0으로
			if not ev.Tainted then self:_lowerByDuty(def) end
			text = DutyCatalog.DoneText(def, minute)
			if not ev.Tainted and self:_grantDutyTrust(def) > 0 and self:_takeTrustLine() then text ..= "\n" .. D.TrustLine end
		else
			if DutyCatalog.TimeLimitsEnabled then self.Ledger:Add(1) end
			text = DutyCatalog.MissedText(def)
		end
		self:_sendDutyMessage(`duty.{def.Id}.{ev.Outcome}`, def.Id, def.Space, text)
		return true
	end

	-- ── 틱 · 신호 ───────────────────────────────────────────
	function NightRun:_dutiesTick(realSeconds)
		if self.Duties == nil or self:IsCaptured() or self.Sandbox then return end
		local backlog = self.Board:IssuedPendingCountExcept(self.Unavoidable.Banned)
		-- 지시받은 점검을 너무 미루면 기다리지 않고 다음 근무 지시를 낸다(독촉 문자는 유니티에서 꺼져 있다).
		local stalled = backlog > 0 and not self.Finale.Active and self.Orders ~= nil and self.Orders:OldestPendingSeconds(self.Unavoidable.Banned) >= D.InspectionStallSeconds
		if self._sinceStallNag < math.huge then self._sinceStallNag = F(self._sinceStallNag + F(realSeconds)) end
		if D.StallNagEnabled and stalled and self._sinceStallNag >= D.StallNagRepeatSeconds then
			self._sinceStallNag = 0
			self._stallNagSerial += 1
			self:_sendDutyMessage("inspection.nag." .. self._stallNagSerial, nil, Space.None, (string.gsub(D.StallNagText, "{0}", tostring(backlog))))
			self:_pacerImpulse(Vocabulary.PacerImpulse.Order)
		end
		local minute = self:NightMinute()
		self:_releaseLeadDuty(minute) -- 85차
		self:_announceDuty(self.Duties:Tick({
			Minute = minute,
			Dt = realSeconds,
			DirectorBusy = self:DirectorBusy(),
			InspectionBacklog = if stalled then 0 else backlog,
			SinceInspection = if stalled or self.Orders == nil then math.huge else self.Orders:SinceActivity(),
			Finale = self.Finale.Active,
			InspectionTurn = not stalled and self:_inspectionTurnNow(),
			HoldNew = self:_leadDutyDue(minute) or (not stalled and self.Orders ~= nil and self.Orders:SpaceUnfinished()), -- 85차: 조우 앞 지시를 낼 때는 새 평소 지시를 쉰다
		}))
	end

	function NightRun:_dutiesObserve(signal)
		if self.Duties == nil or self:IsCaptured() then return end
		self:_announceDuty(self.Duties:Observe(signal))
	end

	-- 모든 지시를 마쳐 조기 퇴근할 수 있게 된 순간 한 번 알린다. 다시 막히면 다음에 또 알린다.
	function NightRun:_shiftReadyTick()
		if not self:CanEndShiftEarly() then
			self._shiftReadyAnnounced = false
			return
		end
		if self._shiftReadyAnnounced then return end
		self._shiftReadyAnnounced = true
		if self.Duties == nil then return end
		self:_sendDutyMessage(D.ShiftReadyId, D.ShiftReadyId, Space.SecurityRoom, D.ShiftReadyText)
	end

	-- ── 퇴근 조건 ───────────────────────────────────────────
	function NightRun:DutiesPending()
		local minute = self:NightMinute()
		return self.Duties ~= nil and (self.Duties:Pending(minute) or self:_leadDutyPending(minute)) -- 85차: 조우 앞 지시가 아직이면 남은 것
	end

	-- 전화로 일찍 끝낼 수 있는지: 점검표를 전부 보고했고 남은 근무 지시·조우가 없다.
	function NightRun:CanEndShiftEarly()
		return self._nightOpen and not self:IsCaptured() and self.Board:Total() > 0
			and self.Board:RemainingCountExcept(self.Unavoidable.Banned) == 0 and not self:DutiesPending() and not self:EncountersPending()
	end

	function NightRun:InstructionsPending()
		return self._nightOpen and (self.Board:RemainingCountExcept(self.Unavoidable.Banned) > 0 or self:DutiesPending())
	end

	-- ── 지시 물건 ───────────────────────────────────────────
	local function open(self)
		return if self._nightOpen and not self:IsCaptured() then self.Duties else nil
	end

	function NightRun:DutyWants(target)
		local d = open(self)
		return d ~= nil and d:Wants(target)
	end

	function NightRun:DutyWantsCard(card)
		local d = open(self)
		return d ~= nil and d:WantsCard(card)
	end

	function NightRun:DutyCardCarried()
		local d = open(self)
		return d and d:CarriedCard() or nil
	end

	function NightRun:PickUpDutyItem(target)
		local d = open(self)
		if d == nil or not self:_announceDuty(d:NotePicked(target)) then return false end
		if self.Tension then self.Tension:NoteReported(target) end
		return true
	end

	function NightRun:TakeDutyCard(card)
		local d = open(self)
		return d ~= nil and d:NoteCardTaken(card)
	end

	function NightRun:DeliverDutyCard()
		local d = open(self)
		return d ~= nil and self:_announceDuty(d:NoteCardDelivered())
	end

	-- 개발자 모드: 그 지시를 지금 낸다.
	function NightRun:DebugIssueDuty(id)
		return self._nightOpen and self.Duties ~= nil and self:_announceDuty(self.Duties:Force(id))
	end

	-- 재시작 뒤에도 그 지시의 문자가 남아야 하는지(되돌린 스냅샷에서 끝난 지시만).
	function NightRun:DutyRecordStands(dutyId)
		return self.Duties ~= nil and dutyId ~= nil and self.Duties:Finished(dutyId)
	end

	-- ── 태블릿 수칙 목록 ────────────────────────────────────
	-- 그날 덱 순서에 판정 없는 가짜 줄을 끼운다. {Id, Space, Text, Fake}. Fake는 클라이언트로 보내지 않는다.
	function NightRun:DisplayDeck()
		local list = {}
		if self.Program == nil then return list end
		-- 변조·검은 줄(10단계)은 태블릿에 보이는 글만 바꾼다 — 판정은 원본(def.Text)으로 한다(유니티 RuleCardText).
		local paradox = self.Paradox.Plan
		for _, def in self.Program.Deck do
			table.insert(list, {Id = def.Id, Space = def.Space, Text = self:ShownRuleText(def.Id, paradox:DisplayTextOf(def.Id) or def.Text), Fake = false})
		end
		for k = 0, FakeRuleCatalog.CountFor(self.Day) - 1 do
			local text = FakeRuleCatalog.ForDay(self.Day, k, self.FakeRunOffset)
			if text == nil then continue end
			local at = FakeRuleCatalog.SlotFor(self.Day, #list, k, self.FakeSlotOffset) + 1
			table.insert(list, at, {Id = FakeRuleCatalog.IdForDay(self.Day, k, self.FakeRunOffset), Space = Space.None, Text = text, Fake = true})
		end
		if self.Day >= FINALE_DAY then
			local blank = ProgramCatalog.Rule(ProgramCatalog.FinaleBlankRule)
			if blank then table.insert(list, {Id = blank.Id, Space = blank.Space, Text = if self.FinaleBlankFilled then CoreData.Encounter.Finale.BlankFilledText else blank.Text, Fake = false}) end
		end
		return list
	end

	-- 근무일지 줄(유니티 BuildDutyLog): 덱 순서대로 어김/준수/해당 없음 · 역설 「지시를 따름」(+「확인함 → …」). 「불가피」는 NightRunUnavoidable.
	function NightRun:_buildDutyLog()
		local log = {}
		if self.Program == nil then return log end
		for i, def in self.Program.Deck do
			local judge = self.Final and self.Final:Judge(def.Id)
			table.insert(log, {
				Number = i, RuleId = def.Id, Space = def.Space, Text = self:ShownRuleText(def.Id, def.Text),
				Verdict = if judge == nil or not judge.Triggered then "NotTriggered" elseif judge.Violated then "Violated" else "Complied",
				Instructed = self:ParadoxSentFor(def.Id), Note = self:ParadoxNoteFor(def.Id), Unavoidable = self:UnavoidableBrokeFor(def.Id),
			})
		end
		return log
	end
end
