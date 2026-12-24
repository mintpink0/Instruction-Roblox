-- NightRun에 붙이는 부분(유니티 Direction/NightRun.Unavoidable.cs): 회피 불가 역설의 밤 연결(X5).
-- 역설(NightRunParadox)과 같은 편성기가 고른다 — 덱 편성 전에 빈 방 채널·쌍을 고르고(_planUnavoidable), 덱 뒤에 걸렸는지 확인(_confirmUnavoidable),
-- 역설 편성 뒤 진행을 만들어 긴장 디렉터에 문을 건다(_beginUnavoidable). 재입실 금지 공간은 self.Unavoidable.Banned(유니티 BannedSpace).
-- 위반 얼룩(ShowViolationStain·RefreshRuleCards)은 태블릿 표시이고 유니티에서도 꺼져 있어(DT Fx 421901) 옮기지 않았다.
-- 재입실 금지 때 유니티가 내는 RaiseTabletTextChanged는 태블릿 화면(P4) 몫이라 뺐다 — 보고 거절(SpaceClosed)·지시 제외는 Banned로 이어진다.
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local ProgramCatalog = require(Shared.ProgramCatalog)
local ProgramDirector = require(script.Parent.ProgramDirector)
local UnavoidableCatalog = require(script.Parent.UnavoidableCatalog)
local UnavoidableRun = require(script.Parent.UnavoidableRun)
local FinalRuleBook = require(script.Parent.FinalRuleBook)

local A = Vocabulary.FearAxis
local State = Vocabulary.InspectionState
local Step = UnavoidableRun.Step

return function(NightRun)
	-- 회차 시작(유니티 ResetUnavoidable).
	function NightRun:_resetUnavoidable()
		self._plannedUnavoidable = nil
		self.EmptyRoomChannel = -1 -- 그날의 빈 방 채널(0~4, K2). 밤 전이면 -1
		self:_disposeUnavoidable()
	end

	function NightRun:_disposeUnavoidable()
		self.Unavoidable = UnavoidableRun.new(nil) -- 오늘 회피 불가 역설 진행. 없으면 Def = nil
		self._unavoidableArmedAt = -1 -- 103차 QA 4회: 「나가라」 단서가 이번 시도에 울린 분. 없으면 -1
		self._unavoidableBroken = {}
	end

	-- 덱 편성 전(점검 편성 뒤) — 그날의 빈 방 채널과 회피 불가 역설을 고르고 쌍의 수칙을 강제 편성 목록으로 돌려준다.
	function NightRun:_planUnavoidable(inspections)
		self.EmptyRoomChannel = self.Paradoxes:PickEmptyRoomChannel()
		local day = self.Day
		self._plannedUnavoidable = self.Paradoxes:PlanUnavoidable(day, self.Bands.Shown:GetBand(A.Trust), inspections,
			function(id) return self.Director:CanForce(id, day) end,
			function(def) return self:_banSparesEncounters(def) end)
		return if self._plannedUnavoidable ~= nil then self._plannedUnavoidable.Rules else nil
	end

	-- 덱 편성 뒤 — 쌍이 실제로 걸렸는지 확인한다(공간 충돌·조우 예산으로 빠졌으면 그날은 없음).
	function NightRun:_confirmUnavoidable()
		if self._plannedUnavoidable == nil then return end
		if UnavoidableCatalog.Placed(self._plannedUnavoidable, self.Program) then return end
		print("[NightRun] 회피 불가 역설 " .. tostring(self._plannedUnavoidable) .. " 취소 — 쌍을 덱에 편성하지 못함")
		self._plannedUnavoidable = nil
	end

	-- 역설 편성(_planParadox) 뒤 — 진행을 만들고 긴장 디렉터에 문을 건다.
	function NightRun:_beginUnavoidable(plan)
		self.Unavoidable = UnavoidableRun.new(plan.Unavoidable)
		self._unavoidableArmedAt = -1
		self._unavoidableBroken = {}
		local t = self.Tension
		if t == nil then return end
		t.InspectionPendingIn = function(space) return self:_spacePending(space) end
		t.EmptyRoomChannel = if plan.EmptyRoomChannel >= 0 then "cctv.ch" .. plan.EmptyRoomChannel else ""
		t:SetUnavoidable(plan.Unavoidable)
	end

	-- 판정 신호 하나(역설 뒤). 판정 구간에만.
	function NightRun:_unavoidableObserve(signal, judging)
		local run = self.Unavoidable
		if not judging or self:IsCaptured() or run.Def == nil then return end
		if self.Sandbox and not run.Staged then return end -- 71차: 흐름 정지 중에는 스스로 걸지 않는다
		self:_unavoidableApply(run:Observe(signal, self._currentSpace,
			function(space) return self:_issuedSpacePending(space) end,
			function(itemId) return self:_issuedItemPending(itemId) end)) -- 50차: 지시받은 점검만
		if run.ExitArmed and self._unavoidableArmedAt < 0 then self._unavoidableArmedAt = self:NightMinute() end
	end

	-- 새 수칙 정산 — 진짜 회피 불가가 걸린 뒤 쌍의 수칙을 어기면 근무일지 「불가피」.
	function NightRun:_unavoidableSettled(result)
		local def = self.Unavoidable.Def
		if def == nil or not def.Real or not self.Unavoidable.Staged or result.Outcome ~= FinalRuleBook.Outcome.Violated or not def:Has(result.RuleId) then return end
		self._unavoidableBroken[result.RuleId] = true
	end

	-- 재시작(유니티 ParadoxAfterRestore 중 회피 불가 몫): 체크포인트 전에 이미 울린 「나가라」 단서는 되돌린 세계에서도 울린 뒤다.
	function NightRun:_unavoidableAfterRestore(from)
		local keepArmed = self._unavoidableArmedAt >= 0 and from ~= nil and self._unavoidableArmedAt < from.StartMinute
		self.Unavoidable:ResetEpisode(keepArmed)
		if not keepArmed then self._unavoidableArmedAt = -1 end
	end

	function NightRun:_unavoidableApply(step)
		local run = self.Unavoidable
		local def = run.Def
		if step == Step.Staged then
			self.Paradoxes:MarkUnavoidable(def)
			print("[NightRun] 회피 불가 역설 " .. tostring(def) .. ": " .. def.Message)
			self.Bus.MessageSent:Fire({Id = "unavoidable." .. def.Id, CardId = def.Rules[1], Space = def.Space, Text = def.Message, Minute = self:NightMinute()})
			-- 유니티 OrdersNoteMessage: 점검·근무 지시가 문자 바로 뒤에 겹치지 않게
			if self.Orders then self.Orders:NoteMessage() end
			if self.Duties then self.Duties:NoteMessage() end
			if def.ChainEncounter ~= nil and self.Tension ~= nil then self.Tension:ChainEncounter(def.ChainEncounter) end
		elseif step == Step.Banned then
			print("[NightRun] 회피 불가 역설 " .. tostring(def) .. " — " .. tostring(Vocabulary.SpaceIdName[run.Banned]) .. " 당일 재입실 불가")
		end
	end

	-- 104차 검토: 고정 편성 밤에는 그날 조우가 나올 공간에 「재입실 불가」(진짜 「나가라」 쌍)를 걸지 않는다.
	function NightRun:_banSparesEncounters(def)
		if not ProgramDirector.FixedSchedule or def == nil or not def.Real or def.Kind ~= UnavoidableCatalog.Kind.ExitBeforeInspection then return true end
		return not self:FixedEncounterIn(self.Day, def.Space)
	end

	-- 그날 고정 편성의 조우가 그 공간에 있는지.
	function NightRun:FixedEncounterIn(day, space)
		if self.Director == nil then return false end
		local s = Vocabulary.Canonical(space)
		for _, id in self.Director:FixedEncounters(day) do
			local e = ProgramCatalog.Encounter(id)
			if e ~= nil and Vocabulary.Canonical(e.Space) == s then return true end
		end
		return false
	end

	-- 그 공간에 지시받았고 아직 보고하지 않은 점검이 있는지(유니티 NightRun.Orders.IssuedSpacePending).
	function NightRun:_issuedSpacePending(space)
		local plan = self.Board.Plan
		if plan == nil then return false end
		local s = Vocabulary.Canonical(space)
		for _, a in plan.Assignments do
			if Vocabulary.Canonical(a.Item.Space) == s and self.Board:IsIssued(a.Id) and self.Board:StateOf(a.Id) == State.Pending then return true end
		end
		return false
	end

	-- 오늘 그 수칙을 진짜 회피 불가 역설 속에서 어겼는지(근무일지 「불가피」).
	function NightRun:UnavoidableBrokeFor(ruleId)
		return ruleId ~= nil and self._unavoidableBroken[ruleId] == true
	end

	-- 디버그: 오늘 회피 불가 역설을 지금 건다(조건 무시). 편성이 없으면 false.
	function NightRun:DebugStageUnavoidable()
		if not self._nightOpen or self.Unavoidable.Def == nil or self.Unavoidable.Staged then return false end
		self:_unavoidableApply(self.Unavoidable:ForceStage())
		return true
	end
end
