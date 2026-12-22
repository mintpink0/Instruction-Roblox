-- NightRun에 붙이는 부분(유니티 NightRun.Orders.cs 46-155·395-420 · NightRun.Lead.cs 49-204 · NightRun.Guide.cs).
-- 조우에 맞춘 점검 보정(PatchPlanForProgram)·묶기(HoldForProgram)·차례에 풀기 · 조우 앞 [근무 지시] · 앞선 지시 문(EncounterGate) ·
-- 고정 편성 밤의 유도 문자(GuideTick)와 03:30 시계 붙듦(ClockHeld).
-- NightRun.luau가 require(...)(NightRun)로 부른다. 수치·문구는 CoreData.Encounter.Guide(유니티 덤프).
-- 아직 없음: PatchPlanForProgram의 무작위 편성 슬롯 분기(Orders.cs 100-134 — Roblox는 BuildRegular가 없어 도달하지 않음, 무작위 편성 이식 때 함께).
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local InspectionCatalog = require(Shared.InspectionCatalog)
local ProgramCatalog = require(Shared.ProgramCatalog)
local EncounterScripts = require(Shared.EncounterScripts)
local DutyCatalog = require(Shared.DutyCatalog)
local NightClock = require(Shared.NightClock)
local NetCompat = require(Shared.NetCompat)
local CoreData = require(Shared.CoreData)
local InspectionPlan = require(script.Parent.InspectionPlan)
local TensionDirector = require(script.Parent.TensionDirector)

local G = CoreData.Encounter.Guide
local Space, Band = Vocabulary.SpaceId, Vocabulary.Band
local State, Run = Vocabulary.InspectionState, Vocabulary.EncounterRunState
local Assignment = InspectionPlan.Assignment
local LADDER, BLIND, TOILET_T2 = "135009", "135023", "135019" -- 유니티 원문 그대로의 항목 ID(사다리 C-3 · 블라인드 L-2 · T-2)

local function exists(rows, id)
	for _, r in rows do
		if r.Id == id then return true end
	end
	return false
end

local function indexOf(rows, id)
	for i, r in rows do
		if r.Id == id then return i end
	end
	return nil
end

local function normal(item) return Assignment.new(item, false, Band.Band0, false) end

-- 그 조우가 제 앞선 지시(블라인드 L-2 · 변기 T-1 · 사다리 C-3 · biology 책/도서관 순찰)를 이미 갖는지 — 그러면 공간 점검을 따로 묶지 않는다.
local function hasBuiltInLead(encounterId, program)
	local s = EncounterScripts.Find(encounterId)
	if s == nil then return false end
	if s.AfterOrder ~= "" or #s.AfterDuty > 0 then return true end
	if encounterId == ProgramCatalog.ToiletGirl and program ~= nil and program:Has(ProgramCatalog.ReverseReportRule) then return true end
	return encounterId == ProgramCatalog.CeilingLegs
end

-- 그 조우를 부를 점검 공간(CCTV 사람 = 경비실).
local function leadSpaceOf(encounterId)
	local s = EncounterScripts.Find(encounterId)
	return if s ~= nil then Vocabulary.Canonical(s.Space) else Space.None
end

local function isBuiltInLeadItem(itemId, reverse)
	return itemId == LADDER or itemId == BLIND or (reverse and itemId == InspectionCatalog.ReverseReportItem)
end

-- 조우 앞 점검 항목이 없으면 정상으로 더하고, 늦은 항목이면 이르게 한다(Lead.cs 49).
local function patchLeadOrders(rows, program)
	local changed = false
	for _, slot in program.Slots do
		local script = EncounterScripts.Find(slot.Encounter.Id)
		local item = script and script.AfterOrder ~= "" and InspectionCatalog.Find(script.AfterOrder)
		if not item then continue end
		local at = indexOf(rows, item.Id)
		if at == nil then
			table.insert(rows, normal(item))
			changed = true
		elseif rows[at].IsLate then
			local was = rows[at]
			rows[at] = Assignment.new(was.Item, was.IsAnomaly, was.Intensity, false)
			changed = true
		end
	end
	return changed
end

-- 순서대로 여는 밤 — 제 앞선 지시가 없는 조우마다 그 공간 점검이 하나씩 있도록 정상 항목을 더한다(Guide.cs 63).
local function patchSequentialLeads(rows, program, reverse)
	local changed = false
	local need, order = {}, {}
	for _, id in program.Sequence do
		if hasBuiltInLead(id, program) then continue end
		local space = leadSpaceOf(id)
		if space == Space.None then continue end
		if need[space] == nil then table.insert(order, space) end
		need[space] = (need[space] or 0) + 1
	end

	-- 보고로 시작하는 조우(소년 = 교실 화분 C-1)는 그 항목이 꼭 있어야 한다.
	for _, id in program.Sequence do
		local es = EncounterScripts.Find(id)
		if es == nil or es.ReportTriggerItem == "" or exists(rows, es.ReportTriggerItem) then continue end
		local item = InspectionCatalog.Find(es.ReportTriggerItem)
		if item == nil then continue end
		table.insert(rows, normal(item))
		changed = true
	end

	for _, space in order do
		local have = 0
		for _, r in rows do
			if Vocabulary.Canonical(r.Item.Space) == space and not isBuiltInLeadItem(r.Id, reverse) then have += 1 end
		end
		for _, item in InspectionCatalog.InSpace(space) do
			if have >= need[space] then break end
			if exists(rows, item.Id) or isBuiltInLeadItem(item.Id, reverse) or (reverse and item.Id == TOILET_T2) then continue end
			table.insert(rows, normal(item))
			have += 1
			changed = true
		end
	end
	return changed
end

return function(NightRun)
	NightRun.HasBuiltInLead = hasBuiltInLead

	-- 편성된 조우·수칙이 요구하는 점검을 맞춘 편성을 돌려준다(바꿀 것이 없으면 같은 객체, Orders.cs 46).
	function NightRun.PatchPlanForProgram(plan, program)
		if plan == nil or program == nil or plan.Count == 0 then return plan end
		local corpse = program:HasEncounter(ProgramCatalog.CeilingLegs)
		local reverse = program:Has(ProgramCatalog.ReverseReportRule)

		local rows = table.clone(plan.Assignments)
		local changed = false
		if corpse and plan:Find(LADDER) == nil then
			table.insert(rows, normal(InspectionCatalog.Find(LADDER)))
			changed = true
		end

		if patchLeadOrders(rows, program) then changed = true end -- 85차: 창밖 노란 얼굴 날 블라인드(L-2)

		-- 104차: CCTV 사람 날은 K-1(CCTV 전 채널)이 있어야 플레이어가 CCTV를 본다.
		if program:HasEncounter(ProgramCatalog.CctvPerson) and not exists(rows, InspectionCatalog.FirstInspection) then
			table.insert(rows, normal(InspectionCatalog.Find(InspectionCatalog.FirstInspection)))
			changed = true
		end

		if reverse then
			local t1 = InspectionCatalog.ReverseReportItem
			local at = indexOf(rows, t1)
			if at == nil then
				table.insert(rows, normal(InspectionCatalog.Find(t1)))
				changed = true
			elseif rows[at].IsAnomaly or rows[at].IsLate then
				rows[at] = normal(rows[at].Item)
				changed = true
			end
			local kept = {}
			for _, r in rows do
				if r.Id ~= TOILET_T2 then table.insert(kept, r) end
			end
			if #kept ~= #rows then
				rows = kept
				changed = true
			end
		end

		if program:Sequential() then
			if patchSequentialLeads(rows, program, reverse) then changed = true end
		end
		-- 무작위 편성 밤의 슬롯 분기(Orders.cs 100-134)는 무작위 편성 이식 때 함께 옮긴다(지금은 도달하지 않음).
		return if changed then InspectionPlan.Plan.new(plan.Day, rows, plan.LateSpace, plan.Call1ItemId) else plan
	end

	function NightRun:_initLeads(seed)
		self._leadItems = {}  -- 조우 ID → 묶어 둔 그 공간 점검 항목(밤 시작에만 정한다 — 재시작에서 안 바뀜)
		self._guides = {}     -- 조우 ID → {OpenedAt, SentAt, CardId, Struck}
		self._guideSerial = 0
		self.LeadDuty = nil   -- 오늘 문간 노란 얼굴 앞에 낼 [근무 지시]
		self._leadRoll = NetCompat.NetRandom.new(if seed then seed + 4000 else Random.new():NextInteger(1, 2147483646))
	end

	function NightRun:_dripFor(plan)
		return self.InspectionDripEnabled and plan ~= nil and plan.Count > 0
	end

	-- 밤 시작(재시작 제외): 묶어 둔다 — 조우 앞 항목 · 조우마다 그 공간 점검 · T4 날 변기(Orders.cs 143).
	function NightRun:_holdForProgram(plan, program)
		if plan == nil or program == nil then return end
		self:_holdLeadOrders(plan, program)
		self:_holdSequentialLeads(plan, program)
		if not program:Has(ProgramCatalog.ReverseReportRule) then return end
		self.Board:Hold(InspectionCatalog.ReverseReportItem)
	end

	function NightRun:_holdLeadOrders(plan, program)
		if not self:_dripFor(plan) then return end
		for _, slot in program.Slots do
			local script = EncounterScripts.Find(slot.Encounter.Id)
			if script ~= nil and script.AfterOrder ~= "" then self.Board:Hold(script.AfterOrder) end
		end
		-- 104차: 고정 편성 밤의 시체 낙하 — 사다리 점검(C-3)을 묶어 두었다가 그 차례에 낸다.
		if program:Sequential() and program:HasEncounter(ProgramCatalog.CeilingLegs) and plan:Find(LADDER) ~= nil then self.Board:Hold(LADDER) end
	end

	function NightRun:_holdSequentialLeads(plan, program)
		table.clear(self._leadItems)
		if plan == nil or program == nil or not program:Sequential() or not self:_dripFor(plan) then return end
		local board = self.Board
		local reverse = program:Has(ProgramCatalog.ReverseReportRule)
		local used, shown = {}, {}
		for _, id in program.Sequence do
			if hasBuiltInLead(id, program) then continue end
			local space = leadSpaceOf(id)
			local pick = nil
			local k1 = InspectionCatalog.FirstInspection
			if id == ProgramCatalog.CctvPerson and plan:Find(k1) ~= nil and not board:IsHeld(k1) then pick = k1 end
			local es = EncounterScripts.Find(id)
			if pick == nil and es ~= nil and es.ReportTriggerItem ~= "" and plan:Find(es.ReportTriggerItem) ~= nil
				and not board:IsHeld(es.ReportTriggerItem) and not used[es.ReportTriggerItem] then
				pick = es.ReportTriggerItem -- 104차: 소년 ← 교실 화분
			end
			if pick == nil then
				for _, a in plan.Assignments do
					if Vocabulary.Canonical(a.Item.Space) ~= space or used[a.Id] or board:IsHeld(a.Id) or isBuiltInLeadItem(a.Id, reverse) then continue end
					pick = a.Id
					break
				end
			end
			if pick == nil or not board:Hold(pick) then continue end
			used[pick] = true
			self._leadItems[id] = pick
			table.insert(shown, id .. "←" .. pick)
		end
		if #shown > 0 then print("[NightRun] 조우 차례에 낼 점검 — " .. table.concat(shown, " · ")) end
	end

	-- ── 앞선 지시 ───────────────────────────────────────────
	-- 고정 편성 밤의 시체 낙하는 사다리 점검(C-3)을 묶어 두었다가 차례에 낸다.
	function NightRun:_sequentialCorpseLead()
		local p = self.Program
		return p ~= nil and p:Sequential() and p:HasEncounter(ProgramCatalog.CeilingLegs)
	end

	-- 그 조우의 앞선 점검 항목(묶어 두었다가 차례에 내는 것). 없으면 "".
	function NightRun:_leadItemOf(r)
		if r == nil or r.Script == nil then return "" end
		if r.Script.AfterOrder ~= "" then return r.Script.AfterOrder end
		if r.Def.Id == ProgramCatalog.CeilingLegs and self:_sequentialCorpseLead() then return LADDER end
		return self._leadItems[r.Def.Id] or ""
	end

	-- 그 조우에 앞선 지시(점검 항목·근무 지시)가 있는지 — 있으면 그것을 먼저 내고 유도 문자는 늦춘다.
	function NightRun:_hasOwnLead(r)
		if r == nil or r.Script == nil then return false end
		if r.Script.AfterOrder ~= "" or #r.Script.AfterDuty > 0 then return true end
		if self._leadItems[r.Def.Id] then return true end
		if r.Def.Id == ProgramCatalog.ToiletGirl and self.Program ~= nil and self.Program:Has(ProgramCatalog.ReverseReportRule) then return true end
		return r.Def.Id == ProgramCatalog.CeilingLegs and self:_sequentialCorpseLead()
	end

	-- CCTV 사람 차례에 앞선 지시 K-1이 나가 있고 아직 보고 전이면 같은 말의 유도 문자를 따로 내지 않는다.
	function NightRun:_leadSaysSame(r)
		if r == nil or r.Def.Id ~= ProgramCatalog.CctvPerson then return false end
		local lead = self:_leadItemOf(r)
		if lead == "" then return false end
		local b = self.Board
		return b:IsIssued(lead) and not b:IsHeld(lead) and b:StateOf(lead) == State.Pending
	end

	-- CCTV 사람 조우의 앞선 지시(K-1)가 나가 있는지(보고 뒤 포함) — 참이면 디렉터가 채널을 가리지 않는다.
	function NightRun:CctvLeadIssued()
		local lead = self._leadItems[ProgramCatalog.CctvPerson]
		return lead ~= nil and self.Board:IsIssued(lead) and not self.Board:IsHeld(lead)
	end

	-- 차례가 왔는지(순서대로 여는 밤) 또는 슬롯 LeadMinutes분 앞인지(Lead.cs 114).
	function NightRun:_leadDue(r, minute)
		local t = self.Tension
		if t ~= nil and t.Sequential then return r.State ~= Run.Waiting or t:HeadOpen(r, minute) end
		local from = TensionDirector.SlotWindow(r.Slot)
		return r.State ~= Run.Waiting or r.CarriedOver or minute >= from - G.LeadMinutes
	end

	-- 묶어 둔 조우 앞 점검 항목을 차례에 단독 지시로 낸다(한 번, Lead.cs 90).
	function NightRun:_releaseLeadOrders(minute)
		local orders = self.Orders
		if orders == nil or minute < 0 then return end
		if self.Tension == nil then
			if self.Program == nil then return end
			for _, slot in self.Program.Slots do
				local script = EncounterScripts.Find(slot.Encounter.Id)
				if script ~= nil and script.AfterOrder ~= "" and self.Board:IsHeld(script.AfterOrder) then orders:QueueWitness(script.AfterOrder, 0) end
			end
			return
		end
		for _, r in self.Tension:Runs() do
			local item = self:_leadItemOf(r)
			if item == "" or not self.Board:IsHeld(item) then continue end
			if self:_leadDue(r, minute) then orders:QueueWitness(item, 0) end
		end
	end

	-- T4 날 묶어 둔 변기(T-1)를 여자아이 차례(슬롯 LeadMinutes분 앞)에 단독 지시로 낸다(한 번, Orders.cs 395).
	function NightRun:_releaseToiletOrder(minute)
		local t1 = InspectionCatalog.ReverseReportItem
		if self.Orders == nil or minute < 0 or not self.Board:IsHeld(t1) or self.Program == nil or not self.Program:Has(ProgramCatalog.ReverseReportRule) then return end
		local due = true -- 소녀가 편성에 없으면 곧바로
		local t = self.Tension
		if t ~= nil then
			for _, r in t:Runs() do
				if r.Def.Id ~= ProgramCatalog.ToiletGirl then continue end
				if t.Sequential then
					due = r.State ~= Run.Waiting or t:HeadOpen(r, minute)
					break
				end
				local from = TensionDirector.SlotWindow(r.Slot)
				due = r.State ~= Run.Waiting or r.CarriedOver or minute >= from - G.LeadMinutes
				break
			end
		end
		if due then self.Orders:QueueWitness(t1, 0) end
	end

	-- ── 조우 앞 [근무 지시](Lead.cs 125-191) ─────────────────
	-- 밤 시작(재시작 제외) — 조우 앞 [근무 지시]를 하나 정하고 후보를 평소 지시에서 뺀다.
	function NightRun:_chooseLeadDuty()
		self.LeadDuty = nil
		if self.Duties == nil or self.Program == nil then return end
		for _, slot in self.Program.Slots do
			local script = EncounterScripts.Find(slot.Encounter.Id)
			if script == nil or #script.AfterDuty == 0 then continue end
			local ok = {}
			for _, id in script.AfterDuty do
				if DutyCatalog.Find(id) == nil then continue end
				table.insert(ok, id)
				self.Duties:Reserve(id)
			end
			if #ok == 0 then continue end
			self.LeadDuty = ok[self._leadRoll:Next(#ok) + 1]
			print("[NightRun] 조우 앞 근무 지시 — " .. slot.Encounter.Id .. " ← " .. self.LeadDuty)
			return
		end
	end

	local function leadEncounterOver(r) return r.State == Run.Done or r.State == Run.Missed end

	-- 조우 앞 [근무 지시]를 낼 때가 됐고 아직 나가지 않았는지.
	function NightRun:_leadDutyDue(minute)
		local duties = self.Duties
		if duties == nil or self.LeadDuty == nil or minute < 0 or duties:WasIssued(self.LeadDuty) then return false end
		if minute >= NightClock.JudgingEnd then return false end -- 판정 끝 뒤에는 내자마자 닫힌다
		if self.Tension == nil then return true end
		for _, r in self.Tension:Runs() do
			if r.Script == nil or #r.Script.AfterDuty == 0 then continue end
			if leadEncounterOver(r) then return false end -- 조우가 이미 지나갔으면 「조우 앞」 지시는 늦었다
			return self:_leadDue(r, minute)
		end
		return true
	end

	-- 조우 앞 [근무 지시]가 아직 나가지 않았고 판정 끝 전인지(조기 퇴근을 막는다).
	function NightRun:_leadDutyPending(minute)
		local duties = self.Duties
		if duties == nil or self.LeadDuty == nil or duties:WasIssued(self.LeadDuty) or minute < 0 or minute >= NightClock.JudgingEnd then return false end
		if self.Tension ~= nil then
			for _, r in self.Tension:Runs() do
				if r.Script == nil or #r.Script.AfterDuty == 0 then continue end
				return not leadEncounterOver(r)
			end
		end
		return true
	end

	-- 조우 앞 [근무 지시]를 차례에 낸다(진행 중인 다른 지시가 있으면 끝날 때까지 기다린다).
	function NightRun:_releaseLeadDuty(minute)
		if not self:_leadDutyDue(minute) or self.Finale.Active or self.Duties.Active ~= nil then return end
		self:_announceDuty(self.Duties:Force(self.LeadDuty))
	end

	-- 그 조우의 앞선 지시가 나갔는지(TensionDirector.EncounterGate, Lead.cs 196).
	function NightRun:_leadGateOpen(r)
		local s = r and r.Script
		if s == nil or r.CarriedOver then return true end
		if r.GuidedAt >= 0 then return true end -- 유도 문자를 보낸 뒤에는 앞선 지시를 기다리지 않는다
		local plan = self.Board.Plan
		if s.AfterOrder ~= "" and self.Orders ~= nil and plan ~= nil and plan:Find(s.AfterOrder) ~= nil and not self.Board:IsIssued(s.AfterOrder) then return false end
		if #s.AfterDuty > 0 and self.Duties ~= nil and self.LeadDuty ~= nil and not self.Duties:WasIssued(self.LeadDuty) then return false end
		return true
	end

	-- ── 유도 문자 · 03:30 붙듦(Guide.cs) ─────────────────────
	-- 고정 편성 밤에 밤 시계를 붙들어야 하는지 — 시작 붙듦, 또는 조우가 남았고 03:30에 닿았다.
	function NightRun:ClockHeld()
		if not self._nightOpen or self:IsCaptured() then return false end
		if self:StartHeld() then return true end
		local t = self.Tension
		if t == nil or not t.Sequential then return false end
		-- 자동 연출을 끈 개발자 모드·샌드박스·피날레에서는 조우가 새로 시작하지 않는다 — 붙들면 영영 안 풀린다.
		if not self.DirectorAutoRun or self.Sandbox or self.Finale.Active then return false end
		return self:NightMinute() >= G.HoldMinute and self:EncountersPending()
	end

	-- 그 조우의 유도 문자(공간 이름만 — 무엇이 나오는지는 말하지 않는다).
	function NightRun.GuideText(encounterId)
		return G.Texts[encounterId] or ""
	end

	function NightRun:_resetGuides()
		table.clear(self._guides)
	end

	local function sendGuide(self, r, state)
		if state.CardId == nil or state.Struck then
			self._guideSerial += 1
			state.CardId = G.CardPrefix .. self._guideSerial
		end
		state.Struck = false
		state.SentAt = self.Tension.Now
		if r.GuidedAt < 0 then r.GuidedAt = self.Tension.Now end
		local text = NightRun.GuideText(r.Def.Id)
		print(("[NightRun] 조우 유도 — %s · %s (기다림: %s)"):format(r.Def.Id, text, r.Waiting))
		self:_sendDutyMessage(state.CardId .. ".Issued", state.CardId, r.Script.Space, text)
		self:_pacerImpulse(Vocabulary.PacerImpulse.Order)
	end

	-- 매 틱 — 차례가 온 조우를 유도한다(고정 편성 밤만).
	function NightRun:_guideTick()
		local t = self.Tension
		if t == nil or not t.Sequential then return end
		if not self.DirectorAutoRun or self.Sandbox then return end -- 자동 연출이 꺼지면 유도도 하지 않는다
		local now, minute = t.Now, self:NightMinute()

		-- 시작한 조우의 유도 문자는 지운다(취소선).
		for _, r in t:Runs() do
			local g = self._guides[r.Def.Id]
			if g == nil or g.Struck or g.CardId == nil or r.State == Run.Waiting then continue end
			g.Struck = true
			self:_sendDutyMessage(g.CardId .. ".Done", g.CardId, r.Script.Space, "-")
		end

		local head = t:Head()
		if head == nil or head.State ~= Run.Waiting or not t:HeadOpen(head, minute) then return end
		local state = self._guides[head.Def.Id]
		if state == nil then
			state = {OpenedAt = -1, SentAt = -1, CardId = nil, Struck = false}
			self._guides[head.Def.Id] = state
		end
		local ownLead = self:_hasOwnLead(head)
		if state.OpenedAt < 0 then
			state.OpenedAt = now
			print("[NightRun] 조우 차례 — " .. head.Def.Id .. (if ownLead then " (앞선 지시 먼저)" else ""))
		end
		if state.SentAt < 0 then
			if ownLead and now - state.OpenedAt < G.GraceSeconds then return end
			if self:_leadSaysSame(head) then return end
			sendGuide(self, head, state)
		end
		-- 유도 문자는 한 번만(재촉 없음).
	end
end
