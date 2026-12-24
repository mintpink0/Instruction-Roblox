-- NightRun에 붙이는 부분: 경비실 버티기(유니티 NightRun.Camp.cs) · 현관 나무 응시(NightRun.Stare.cs의 AddLobbyTreeStare) · 5일차 피날레 판정(NightRun.Ending.cs).
-- NightRun.luau가 require(...)(NightRun)로 부른다. 연출은 서비스 쪽이 맡는다(DirectionService).
-- 고정 몹 응시(FixedMobStare)는 시간만 센다 — 모형 목 꺾임이 읽는다. 유니티는 Send가 세지만 여기서는 연출 쪽이 샘플마다 StareObserve를 부른다(복도 끝 모형은 응시 신호에 잡히지 않는다).
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local ProgramCatalog = require(Shared.ProgramCatalog)
local Bands = require(Shared.Bands)
local CoreData = require(Shared.CoreData)
local ParadoxCatalog = require(Shared.ParadoxCatalog)
local GuardRoomLoiter = require(script.Parent.GuardRoomLoiter)
local FinaleWatch = require(script.Parent.FinaleWatch)
local FixedMobStare = require(script.Parent.FixedMobStare)

local E = CoreData.Encounter
local A, Space, K = Vocabulary.FearAxis, Vocabulary.SpaceId, Vocabulary.SignalKind
local Run = Vocabulary.EncounterRunState
local Stage, Ending = GuardRoomLoiter.Stage, FinaleWatch.Ending

return function(NightRun)
	function NightRun:_initCamp()
		self.CampEnabled = true
		self._loiter = GuardRoomLoiter.new()
		self.Stare = FixedMobStare.new()
		self._campInside, self._campFar = false, false
		self.LobbyStareEnabled = false -- 게임 구동기(NightService)가 켠다(유니티 FixedMobStareEnabled)
		self.Finale = FinaleWatch.new()
		self.LastFinaleEnding = Ending.None
		self.FinaleBlankFilled = false
	end

	-- ── 경비실 버티기 ───────────────────────────────────────
	function NightRun:_resetCamp()
		self._loiter:Reset()
		self.Stare:Reset()
		self._campInside, self._campFar = false, false
	end

	-- 연출 쪽이 샘플마다 알린다 — 경비실 안인지 · 문에서 떨어진 밖인지.
	function NightRun:SetCampPresence(inside, farOutside)
		self._campInside, self._campFar = inside, farOutside
	end

	function NightRun:CampSeconds() return self._loiter.Seconds end

	-- 경비실 조우(CCTV 사람 등)가 예고~정리 중인지.
	function NightRun:_guardRoomEncounterLive()
		if self.Tension == nil then return false end
		for _, r in self.Tension:Runs() do
			if Vocabulary.Canonical(r.Def.Space) ~= Space.SecurityRoom then continue end
			if r.State == Run.Foreshadow or r.State == Run.Active or r.State == Run.Presenting or r.State == Run.Releasing then return true end
		end
		return false
	end

	-- 104차 QA: CCTV로 확인하라는 역설이 와서 아직 안전하게 읽지 않았다(경비실 모니터를 봐야 한다).
	function NightRun:_cctvParadoxPending()
		local p = self.Paradox
		return p.Sent and not p.SafeRead and not self._paradoxEnded and p:Pattern() == ParadoxCatalog.SafeReadPattern.Cctv
	end

	-- 경비실에서 할 일이 있는지(서명 시간 · 경비실 지시 · 경비실 점검 · CCTV 역설 · 경비실 수칙 단서).
	-- forCamp 거짓이면 K3 판정용 — K3를 겨눈 CCTV 역설은 남아 버티게 만드는 함정이라 빼고 본다(유니티 ExemptFor).
	function NightRun:_exemptFor(forCamp)
		if self:CanSignCheckpointNow() then return true end
		local duty = self.Duties and self.Duties.Active
		if duty and Vocabulary.Canonical(duty.Space) == Space.SecurityRoom then return true end
		if self.Board:IssuedPendingCount() > self.Board:IssuedPendingCountExcept(Space.SecurityRoom) then return true end
		if self:_cctvParadoxPending() and (forCamp or self.Paradox.RuleId ~= ProgramCatalog.CampRule) then return true end
		if self.Tension then
			for _, r in self.Tension:RuleRuns() do
				if r.Running and Vocabulary.Canonical(r.Script.Space) == Space.SecurityRoom then return true end
			end
		end
		return false
	end

	function NightRun:_campExempt() return self:_exemptFor(true) end

	-- 104차 QA: K3 머문 시간 판정을 쉬는지 — 경비실에서 할 일이 있는 동안. 버티기 장치와 달리 한도가 없다.
	function NightRun:_guardRoomDwellPaused(space)
		return Vocabulary.Canonical(space) == Space.SecurityRoom and (self:_exemptFor(false) or self:_guardRoomEncounterLive())
	end

	function NightRun:_campHasWork()
		if self.Board:IssuedPendingCountExcept(self.Unavoidable.Banned) > 0 then return true end
		if self.Duties and self.Duties.Active then return true end
		return self:EncountersPending()
	end

	-- 세는 때인지: 출근 뒤 · 밤 진행 · 자동 연출 · 피날레·경비실 조우 아님 · 밀린 일이나 남은 조우가 있음.
	function NightRun:CampCounting()
		if not self.CampEnabled or not self._nightOpen or self:IsCaptured() or not self.ShiftStarted
			or self.Sandbox or not self.DirectorAutoRun or self.Finale.Active then return false end
		return not self:_guardRoomEncounterLive() and self:_campHasWork()
	end

	-- 지금 연출할 단계(GuardRoomLoiter.Stage).
	function NightRun:CampStage()
		if not self.CampEnabled or not self._nightOpen then return Stage.None end
		local s = self._loiter:CurrentStage()
		-- 경비실에서 CCTV 일을 하는 동안 얼굴로 채널을 가리지 않는다 — 면제 한도를 다 썼으면 그대로 보인다.
		if s == Stage.CctvFace and (self:_guardRoomEncounterLive() or (self._loiter:ExemptLeft() > 0 and self:_campExempt())) then return Stage.Flicker end
		return s
	end

	function NightRun:_campTick(dt)
		self._loiter:Tick(dt, self._campInside, self._campFar, self:CampCounting(), self:_campExempt(), self.Day)
	end

	function NightRun:_campObserve(signal)
		if signal.Kind ~= K.SpaceEntered then return end
		local c = Vocabulary.Canonical(signal.Space)
		if c ~= Space.None and c ~= Space.SecurityRoom and c ~= Space.Corridor then self._loiter:NoteOtherSpace() end
	end

	function NightRun:_campNoteDone() self._loiter:NoteDutyDone() end

	function NightRun:ConsumeCampCapture() return self.CampEnabled and self._loiter:ConsumeCapture() end
	function NightRun:DeferCampCapture() self._loiter:DeferCapture() end

	-- 개발·시험: 체류 시간을 이만큼 더한다(세는 조건과 상관없이).
	function NightRun:DebugAddCampSeconds(seconds)
		for _ = 1, math.ceil(seconds / 0.5) do self._loiter:Tick(0.5, true, false, true, false, math.max(self.Day, 1)) end
	end

	-- 조우·연출이 플레이어를 바로 붙잡는다 — 그 축을 100으로 올린다.
	function NightRun:CaptureByEncounter(axis, sourceId)
		if not self._nightOpen or self:IsCaptured() then return end
		print(("[NightRun] 조우가 붙잡음 — 축 %d · %s"):format(axis, sourceId))
		local cap = self.Axes.SoftCap
		self.Axes.SoftCap = nil
		self.Axes:Apply(axis, Bands.Max - self.Axes:GetValue(axis), sourceId, self:CurrentSpace())
		self.Axes.SoftCap = cap
		self:_closeIfCaptured()
	end

	-- ── 고정 몹 응시(64차) ─────────────────────────────────
	function NightRun:StareObserve(gazeId, dt)
		if self._nightOpen and not self:IsCaptured() then self.Stare:Observe(gazeId, dt) end
	end

	-- ── 현관 인체 나무 응시(103차) ──────────────────────────
	-- 1초 이어 바라볼 때마다 연출이 부른다 — 감각 축 하나에 delta를 더한다. 올렸으면 true.
	function NightRun:AddLobbyTreeStare(axis, delta)
		if delta <= 0 or axis == A.Trust or not self.LobbyStareEnabled or not self._nightOpen or not self:IsJudgingNow() or self:IsCaptured() then return false end
		local space = if self._currentSpace ~= Space.None then self._currentSpace else Space.Corridor -- 현관은 공간 상자 밖일 수 있다
		self.Axes:Apply(axis, delta, E.TreeStare.Source, space)
		self:_closeIfCaptured()
		return true
	end

	-- ── 5일차 피날레 판정 ───────────────────────────────────
	-- 정산하지 않고 피날레를 연다(밤은 열린 채). 5일차가 아니거나 밤이 닫혔거나 이미 열렸으면 false.
	function NightRun:BeginFinale()
		if not self._nightOpen or self:IsCaptured() or self.Day < FinaleWatch.Day or self.Finale.Active then return false end
		self.Finale:Begin()
		if self.Tension then self.Tension:AbortAll("피날레") end
		print("[NightRun] 피날레 시작 — K4: 경비실을 나가지 않기")
		return true
	end

	function NightRun:RestartFinale()
		if not self.Finale.Active then return end
		self.Finale:Restart()
		print("[NightRun] 피날레 처음부터(시도 " .. self.Finale.Attempt .. ")")
	end

	-- 결말 — K4를 지킴으로 적고 근무를 정산한다.
	function NightRun:EndFinale()
		if not self.Finale.Active then return false end
		local seen = self.Finale.Seen
		self.Finale:End()
		self.LastFinaleEnding = if seen then Ending.ShiftChange else Ending.ShiftOver
		if self.Final then
			self.Final:NoteExternal(ProgramCatalog.FinaleRule, false, if seen then "결말: 창을 봄(인수인계)" else "결말: 창을 보지 않음(전화로 퇴근)")
		end
		return self:RequestEndNight()
	end

	-- 태블릿 G3의 빈칸을 채운다(DisplayDeck이 읽는다). 오늘 표시 카드에 G3이 없으면 false.
	function NightRun:FillFinaleBlank()
		if self.Program == nil or self.Day < FinaleWatch.Day then return false end
		self.FinaleBlankFilled = true
		return true
	end
end
