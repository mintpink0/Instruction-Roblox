-- NightRun에 붙이는 부분(유니티 NightRun.Direction.cs): 긴장 디렉터를 밤에 잇는다.
-- NightRun.luau가 require(...)(NightRun)로 부른다. 연출 알림은 Bus.DirectionEmitted로 나가고 판정 단서는 NightRun:Send로 들어간다.
-- 유도 문자·03:30 붙듦·앞선 지시 문(EncounterGate)·조우에 맞춘 점검 묶기는 NightRunLeads.luau.
-- 아직 없음(그 시스템이 생기는 단계에서): CCTV 자리 채널 · 회피 불가 역설.
--   놓친 조우의 수칙 거두기(Missed)는 고정 편성 밤에는 일어나지 않아 옮기지 않았다.
-- 연출 쪽이 켜는 것(기본 끔 — 유니티 코어 시험 흐름): EncounterSightGating · DeepInSpaceProbe · CorpseOnReport(+보고 키 알림 NoteReportHold).
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local InspectionCatalog = require(Shared.InspectionCatalog)
local ProgramCatalog = require(Shared.ProgramCatalog)
local SensingRules = require(Shared.SensingRules)
local CoreData = require(Shared.CoreData)
local NetCompat = require(Shared.NetCompat)
local F32 = require(Shared.F32)
local FinalCues = require(Shared.FinalCues)
local TensionDirector = require(script.Parent.TensionDirector)

local E = CoreData.Encounter
local A, Space = Vocabulary.FearAxis, Vocabulary.SpaceId
local State, Run = Vocabulary.InspectionState, Vocabulary.EncounterRunState
local Kind, Phase, Impulse = Vocabulary.DirectionEventKind, Vocabulary.DirectionPhase, Vocabulary.PacerImpulse
local NightClock = require(Shared.NightClock)
local WILDCARD = E.Wildcard -- 104차 그날의 빈 칸(DT Day_Table.Wildcard · 390174 · 축별 후보)
local FAKE_QUIET_RADIUS = F32.r(E.FakeQuietRadius)
local CORPSE_ROOM_RADIUS = F32.r(E.CorpseLadderRoomRadius)

-- 출처 ID를 이름으로 줄인다: 「T4:T-1[정상]」 → 「T4」, 「H-2[이상]」 → 「H-2」.
local function displaySource(sourceId)
	if sourceId == nil or sourceId == "" then return "" end
	local colon = string.find(sourceId, ":", 1, true)
	if colon and colon > 1 then return string.sub(sourceId, 1, colon - 1) end
	local cut = string.find(sourceId, "[%[%(]")
	return if cut and cut > 1 then string.sub(sourceId, 1, cut - 1) else sourceId
end

return function(NightRun)
	function NightRun:_initDirection(seed)
		self.Tension = nil           -- 오늘의 긴장 디렉터. 재시작해도 새로 만들지 않고 ResetToRest로 되감는다
		self.DirectorAutoRun = true  -- 끄면 새 조우·단서·가짜 놀람을 스스로 걸지 않는다(개발자 모드)
		self.EncounterSightGating = false
		self.DeepInSpaceProbe = nil  -- function(space, margin) → bool
		self.CorpseOnReport = false
		self._directionRng = NetCompat.NetRandom.new(if seed then seed + 3000 else Random.new():NextInteger(1, 2147483646))
		self._wildcardRng = NetCompat.NetRandom.new(if seed then seed + 4000 else Random.new():NextInteger(1, 2147483646)) -- 유니티 s_wildcardRoll(따로 굴림)
		self._flushingDirection = false
		self._standingFired = {}      -- 밤새 서 있던 조우를 걸었는지(그 시도 안에서)
		-- 감각 축이 오르면 긴장도에 싣는다(디버그·처벌 제외).
		self.Axes.Raised:Connect(function(axis, amount, sourceId)
			if self.Tension == nil or amount <= 0 or axis == A.Trust then return end
			local name = displaySource(sourceId)
			if name == "" or name == "debug" or name == "처벌" then return end
			self.Tension.Pacer:Impulse(Impulse.Violation)
		end)
	end

	function NightRun:_disposeDirection()
		local t = self.Tension
		if t == nil then return end
		t.Emitted:Clear()
		self.Tension = nil
	end

	-- 그날 편성이 정해진 직후(재시작 제외).
	function NightRun:_beginDirection()
		self:_disposeDirection()
		if self.Program == nil then return end
		local t = TensionDirector.new(self.Program, self.Day, self.RestartsTonight, NetCompat.NetRandom.new(self._directionRng:Next(2147483646)))
		self.Tension = t
		t.Emitted:Connect(function(e) self:_onDirectionEmitted(e) end)
		t.GazeTargetReady = function(target) -- 그 점검이 지시받았고 아직 보고 전
			return target ~= nil and target ~= "" and self:_issuedItemPending(InspectionCatalog.ItemOfTarget(target))
		end
		t.GazeTargetPosition = function(target)
			local f = self.AnchorProvider
			return if f and target ~= nil and target ~= "" then f(target) else nil
		end
		if self.CorpseOnReport then
			t.GazeTargetReportMode = true
			t.ItemOrdered = function(id) return self.Board:IsIssued(id) and not self.Board:IsHeld(id) end
		else
			-- 시체가 떨어지는 곳 반반: 사다리 방 안에서 사다리를 볼 때 / 사다리 곁에서 나오는 길에.
			local ladderRoom = self._directionRng:NextDouble() < 0.5
			t.GazeTargetNearRadius = if ladderRoom then CORPSE_ROOM_RADIUS else 0
			t.GazeTargetExitMode = not ladderRoom
		end
		t.SightGated = self.EncounterSightGating
		t.EncounterGate = function(r) return self:_leadGateOpen(r) end -- 85차: 블라인드 지시 → 창밖 노란 얼굴 · biology 책/도서관 순찰 지시 → 문간 노란 얼굴
		t.DeepInSpace =function(space, margin) return self.DeepInSpaceProbe == nil or self.DeepInSpaceProbe(space, margin) end
		t.FakeBlocked = function(feet) return self:_fakeBlockedAt(feet) end
		t.InspectionPendingIn = function(space) return self:_spacePending(space) end
		self:_planWildcard() -- 104차: 그날의 빈 칸
	end

	-- 가장 높은 감각 축. 동점이면 청각 > 조도 > 배치.
	function NightRun:HighestSensory()
		local axes = self.Axes
		local best, bestValue = A.Auditory, axes:GetValue(A.Auditory)
		for _, a in {A.Illuminance, A.Layout} do
			local v = axes:GetValue(a)
			if v > bestValue then best, bestValue = a, v end
		end
		return best
	end

	-- 104차: 그날 빈 칸 후보 — 가장 높은 감각 축마다(DT 덤프 Encounter.Wildcard.Pool, 축 순서).
	function NightRun.WildcardPool(axis)
		return WILDCARD.Pool[axis + 1] or WILDCARD.Pool[#WILDCARD.Pool]
	end

	-- 104차: 고정 편성 밤(2일차부터)에 가장 높은 감각 축의 후보 중 하나를 01:00 + 0~390174분 사이 한 번.
	-- 재시작은 _beginDirection을 다시 부르지 않으므로 그 밤의 빈 칸이 유지된다(디렉터 ResetToRest가 발동 여부를 되감음).
	function NightRun:_planWildcard()
		local t = self.Tension
		local byDay = WILDCARD.ByDay
		if t == nil or not t.Sequential or not byDay[math.clamp(self.Day, 1, #byDay)] then return end -- DT Day_No ≥ day 첫 행, 없으면 마지막 행
		local axis = self:HighestSensory()
		local pool = NightRun.WildcardPool(axis)
		local pick = pool[self._wildcardRng:Next(#pool) + 1]
		local at = F32.r(NightClock.Call1 + F32.r(F32.r(self._wildcardRng:NextDouble()) * F32.r(WILDCARD.Window)))
		t:SetWildcard(pick, at)
		print(`[NightRun] 그날의 빈 칸 — {pick} (가장 높은 축 {axis}, {NightClock.Clock(at)} 뒤)`)
	end

	-- 점검 항목의 보고 키를 누르기 시작했다(사다리 보고 도중 시체 낙하의 방아쇠). InspectionFocus가 부른다.
	function NightRun:NoteReportHold(itemId)
		if self.Tension == nil or itemId == nil or itemId == "" then return end
		self.Tension:NoteReportHold(InspectionCatalog.TargetOf(itemId))
	end

	-- 보고 도중 시체가 떨어져 보고를 잠깐 멈춰야 하는지.
	function NightRun:ReportInterrupted()
		return self.Tension ~= nil and self.Tension:ReportInterrupted()
	end

	function NightRun:_issuedItemPending(itemId)
		local plan = self.Board.Plan
		local a = plan and itemId and plan:Find(itemId)
		return a ~= nil and self.Board:StateOf(a.Id) == State.Pending and self.Board:IsIssued(itemId)
	end

	-- 그 공간에 아직 보고하지 않은(묶이지 않은) 점검이 있는지 — 「나가라」 신호형 수칙의 문.
	function NightRun:_spacePending(space)
		local plan = self.Board.Plan
		if plan == nil then return false end
		local s = Vocabulary.Canonical(space)
		for _, a in plan.Assignments do
			if Vocabulary.Canonical(a.Item.Space) == s and self.Board:StateOf(a.Id) == State.Pending and not self.Board:IsHeld(a.Id) then return true end
		end
		return false
	end

	-- 발밑이 지시받은 점검 대상 가까이인지(가짜 놀람을 미룬다).
	function NightRun:_fakeBlockedAt(feet)
		local plan, anchor = self.Board.Plan, self.AnchorProvider
		if plan == nil or anchor == nil then return false end
		for _, a in plan.Assignments do
			if not self:_issuedItemPending(a.Id) then continue end
			local p = anchor(InspectionCatalog.TargetOf(a.Id))
			if p and SensingRules.HorizontalDistance(feet, p) <= FAKE_QUIET_RADIUS then return true end
		end
		return false
	end

	function NightRun:_onDirectionEmitted(e)
		self.Bus.DirectionEmitted:Fire(e)
		self:_armToiletAfterGirl(e)
	end

	-- 화장실 여자아이 조우가 시작되면 그 칸 변기(T-1)를 역보고 상태로(역보고 수칙이 있는 밤만).
	function NightRun:_armToiletAfterGirl(e)
		if e.Kind ~= Kind.Encounter or e.SourceId ~= ProgramCatalog.ToiletGirl then return end
		if e.Phase ~= Phase.Present and e.Phase ~= Phase.Confront and e.Phase ~= Phase.WindowClose and e.Phase ~= Phase.Result then return end
		if self.Program == nil or not self.Program:Has(ProgramCatalog.ReverseReportRule) then return end
		local t1 = InspectionCatalog.ReverseReportItem
		if self.Board.Plan == nil or self.Board.Plan:Find(t1) == nil or self.Board:IsReverse(t1) then return end
		self:_onReverseReportArmed(t1)
	end

	-- 디렉터 시간 경과. 판정 정지 구간에도 흐른다(슬롯·단서는 디렉터가 시각으로 거른다).
	function NightRun:_directionTick(realSeconds)
		local t = self.Tension
		if t == nil then return end
		t.SightGated = self.EncounterSightGating -- 연출 쪽이 늦게 서도 따라간다
		t.CctvAnyChannel = self:CctvLeadIssued() -- 2026-11-06: K-1이 나가 있으면 CCTV 사람은 어느 채널에서든
		local axes = self.Axes
		local highest = math.max(axes:GetValue(A.Auditory), axes:GetValue(A.Illuminance), axes:GetValue(A.Layout))
		local auditory = self.Bands.Shown:GetBand(A.Auditory)
		-- 자동 연출을 꺼도 진행 중인 단계는 흐르게 — 시각을 「판정 밖」(-1)으로 넘겨 새 조우·단서만 막는다.
		local minute = if self.DirectorAutoRun and not self.Sandbox and not self.Finale.Active then self:NightMinute() else -1
		t:Tick(minute, F32.r(realSeconds), highest, auditory, self:IsCaptured())
		self:_flushDirection()
	end

	-- 디렉터가 낸 판정 단서를 판정 책에 넣는다(재진입 방지).
	function NightRun:_flushDirection()
		if self.Tension == nil or self._flushingDirection then return end
		self._flushingDirection = true
		local ok, err = pcall(function()
			while self.Tension do
				local s = self.Tension:TryDequeue()
				if s == nil then break end
				self:Send(s)
			end
		end)
		self._flushingDirection = false
		if not ok then error(err, 0) end
	end

	-- 밤을 닫는다(진행 중인 조우·단서는 끝 단서 없이 거둔다).
	function NightRun:_closeNight()
		if self.Finale.Active then self.Finale:End() end
		if self.Tension then self.Tension:AbortAll("밤 닫힘") end
		self._nightOpen = false
	end

	function NightRun:EncountersPending()
		return self._nightOpen and self.Tension ~= nil and self.Tension:EncountersPending()
	end

	function NightRun:DirectorBusy()
		return self.Tension ~= nil and self.Tension:Busy()
	end

	-- 점검 지시기가 읽는 긴장 조절기 상태.
	function NightRun:_pacerView()
		local t = self.Tension
		if t == nil then return nil end
		local p = t.Pacer
		return {IsHot = p:IsHot(), IsCalm = p:IsCalm(), State = Vocabulary.PacerStateName[p.State]}
	end

	function NightRun:_pacerImpulse(kind)
		if self.Tension then self.Tension.Pacer:Impulse(kind) end
	end


	-- ── 연출 쪽이 알리는 것 ─────────────────────────────────
	function NightRun:EncounterSeen(encounterId)
		return self.Tension ~= nil and self.Tension:NotifySeen(encounterId)
	end

	function NightRun:EndEncounterWindow(encounterId)
		return self.Tension ~= nil and encounterId ~= nil and encounterId ~= "" and self.Tension:CloseWindowNow(encounterId)
	end

	-- 104차: 그날 밤새 서 있는 것인지(4일차 복도 끝 모형 · 5일차 모형 급습 — NightProgram.Standing).
	function NightRun:IsStandingTonight(encounterId)
		return self._nightOpen and self.Program ~= nil and self.Program:IsStanding(encounterId)
	end

	-- 104차: 밤새 서 있던 조우를 곧바로 건다(연출 쪽 — 복도 끝 모형이 손전등을 받으면).
	-- 그날 서 있는 것이 아니거나 이미 걸었거나 다른 조우가 진행 중이면 false. 걸었다는 기억은 밤 시작·재시작마다 비운다(_beginCore).
	function NightRun:TriggerStanding(encounterId)
		if not self._nightOpen or self:IsCaptured() or self.Tension == nil or self.Finale.Active or not self:IsStandingTonight(encounterId) then return false end
		if self._standingFired[encounterId] then return false end
		if not self.Tension:StartNow(encounterId) then return false end
		self._standingFired[encounterId] = true
		self:_flushDirection()
		print("[NightRun] 밤새 서 있던 " .. encounterId .. " — 곧바로")
		return true
	end

	-- ── 창밖 노란 얼굴 응시(유니티 NightRun.Lead.cs 208~229, 85차) ──
	-- 창밖 노란 얼굴(FinalCues.WindowFaceTarget)을 이어서 WindowFleeSeconds초 보면 달아난다(그 밤 — 밤 시작·재시작마다 비운다).
	NightRun.WindowFleeSeconds = 2

	function NightRun:WindowFaceFled() return self._windowFled == true end
	function NightRun:WindowGazeSeconds() return self._windowGaze or 0 end

	function NightRun:_resetWindowGaze()
		self._windowGaze = 0
		self._windowFled = false
	end

	function NightRun:_windowGazeObserve(s)
		if s.Kind ~= Vocabulary.SignalKind.GazeSample or self._windowFled then return end
		if s.TargetId ~= FinalCues.WindowFaceTarget then
			self._windowGaze = 0
			return
		end
		self._windowGaze = F32.r((self._windowGaze or 0) + math.max(0, s.Value))
		if self._windowGaze < NightRun.WindowFleeSeconds then return end
		self._windowFled = true
		print("[NightRun] 창밖 노란 얼굴을 " .. NightRun.WindowFleeSeconds .. "초 응시 — 달아남")
		-- 2026-11-06: 달아나게 만들었다면 본 것이다 — 조우가 아직 대면 전이어도 끝낸다.
		if self.Tension ~= nil then self.Tension:NotifySeenOutside(ProgramCatalog.SuitMan) end
	end

	-- ── 개발자 모드 ─────────────────────────────────────────
	local function debugRun(self, method, id)
		if not self._nightOpen or self.Tension == nil then return false end
		local ok = self.Tension[method](self.Tension, id)
		self:_flushDirection()
		return ok
	end

	function NightRun:DebugForceEncounter(id) return debugRun(self, "ForceEncounter", id) end
	function NightRun:DebugForceFake(id) return debugRun(self, "ForceFake", id) end
	function NightRun:DebugFireRuleCue(ruleId) return debugRun(self, "FireRuleNow", ruleId) end
	function NightRun:DebugEndRuleCue(ruleId) return debugRun(self, "EndRuleNow", ruleId) end

	-- 진행 중인 조우를 다음 단계로 넘긴다.
	function NightRun:DebugSkipDirectionPhase()
		if not self._nightOpen or self.Tension == nil then return false end
		self.Tension:SkipPhase()
		self:_directionTick(0)
		return true
	end
end
