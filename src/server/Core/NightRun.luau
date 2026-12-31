local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 플레이어 한 명의 밤(유니티 NightRun). 유니티는 정적 클래스지만 여기서는 플레이어마다 한 개다 — NightRun.new(player).
-- 이 단계(P3-1)는 점검 계층이 서는 데 필요한 뼈대만 옮겼다:
--   밤 시작/끝(BeginNight·RequestEndNight) · 점검 보고/정정/가까이 · 체크포인트 서명 · 붙잡힌 밤 재시작.
-- P3-2: 밤 프로그램(편성) 연결 — 밤 시작에 점검 편성 뒤 ProgramDirector가 그날 덱·조우를 확정한다(재시작 때는 다시 뽑지 않는다).
-- P3-3a: 수칙 판정 책(FinalRuleBook) 연결 — Send(신호 → 판정)·Tick(판정 시간)·밤 종료 정산·스냅샷 부품. 판정기는 1일차 풀·경비실·공통 수칙 일부만(나머지는 P3-3b).
-- P3-A1: 점검 순차 지시기(InspectionDispatcher) 연결과 밤 시작 붙듦(경비실을 나설 때까지 밤 시계를 멈추고 지시를 내지 않는다).
--   1일차는 태블릿을 내릴 때까지 붙든다(HoldStartUntilReleased, 구동은 TabletIntroHold). 지시 제한시간은 유니티에서 꺼져 있어(DT 390004) 옮기지 않았다.
-- P3-4: 근무 지시(DutyDispatcher)·점검 지시와 번갈아·조기 퇴근 조건·가짜 수칙 표시 덱·근무일지(DaySummary) — NightRunDuties.luau.
-- P5-2: 긴장 디렉터(조우 시점·수칙 단서·가짜 놀람) 연결 — NightRunDirection.luau. 연출(대역·소리·소등)은 아직 없다.
-- B3: 조우에 맞춘 점검 보정/묶기·차례에 풀기·조우 앞 근무 지시·유도 문자·03:30 붙듦 — NightRunLeads.luau.
-- 경비실 버티기 · 현관 나무 응시 · 5일차 피날레 판정 — NightRunCamp.luau(피날레 연출은 아직 없어 구동기가 열지 않는다).
-- 역설·변조 — NightRunParadox.luau, 회피 불가 역설(재입실 금지 공간 = self.Unavoidable.Banned) — NightRunUnavoidable.luau.
-- 손전등 배터리·놓인 자리·책상 물품 —NightRunBattery.luau.
-- 시계는 NightRun이 갖지 않는다. 구동기가 분을 돌려주는 함수(clockMinutes)를 BeginNight에 넘긴다(모르면 -1).
-- Core라서 Roblox 서비스·월드를 참조하지 않는다. 공간(CurrentSpace)은 센서 쪽이 NoteSpace로 알려 준다.
local Vocabulary = require(Shared.Vocabulary)
local Deltas = require(Shared.Deltas)
local DayFloor = require(Shared.DayFloor)
local NightClock = require(Shared.NightClock)
local RestartPolicy = require(Shared.RestartPolicy)
local InspectionCatalog = require(Shared.InspectionCatalog)
local InspectionLedger = require(Shared.InspectionLedger)
local F32 = require(Shared.F32)
local ProgramCatalog = require(Shared.ProgramCatalog)
local JudgeSignal = require(Shared.JudgeSignal)
local NetCompat = require(Shared.NetCompat)
local EventBus = require(script.Parent.EventBus)
local FearAxisSystem = require(script.Parent.FearAxisSystem)
local BandResolver = require(script.Parent.BandResolver)
local WarningLedger = require(script.Parent.WarningLedger)
local NightSnapshot = require(script.Parent.NightSnapshot)
local InspectionPlan = require(script.Parent.InspectionPlan)
local InspectionBoard = require(script.Parent.InspectionBoard)
local ProgramDirector = require(script.Parent.ProgramDirector)
local FinalRuleBook = require(script.Parent.FinalRuleBook)
local InspectionDispatcher = require(script.Parent.InspectionDispatcher)
local CoreData = require(Shared.CoreData)

local A, Space, Rej = Vocabulary.FearAxis, Vocabulary.SpaceId, Vocabulary.ReportRejection
local Outcome, RestartKind, NightOutcome = Vocabulary.ReportOutcome, Vocabulary.RestartKind, Vocabulary.NightOutcome
local K = Vocabulary.SignalKind

local NightRun = {}
NightRun.__index = NightRun

-- seed: 이상 배정기의 난수 시드(테스트·재현용). 편성기는 seed + 1000. 비우면 시계로 잡는다.
function NightRun.new(player, seed)
	local bus = EventBus.new()
	local axes = FearAxisSystem.new(bus)
	local bands = BandResolver.new(axes, bus)
	axes.ValueChanged:Connect(function(axis) bands:OnValueChanged(axis) end)

	local self = setmetatable({
		Player = player,
		Bus = bus,
		Axes = axes,
		Bands = bands,
		Ledger = WarningLedger.new(),
		Board = InspectionBoard.new(),
		Assigner = InspectionPlan.AnomalyAssigner.new(if seed then NetCompat.NetRandom.new(seed) else nil),
		Director = ProgramDirector.new(if seed then NetCompat.NetRandom.new(seed + 1000) else nil),
		Program = nil,               -- 이번 밤의 편성(NightProgram). 재시작해도 그대로
		Final = nil,                 -- 이번 밤의 수칙 판정 책(FinalRuleBook). 재시작해도 새로 만들지 않고 스냅샷으로 되돌린다
		AnchorProvider = nil,        -- function(id) → Vector3?(유니티 m). 씬 기준점(서비스가 붙인다)
		ViolationMinutes = {},       -- 결과창 위반 시각(게임 분)
		Day = 0,
		RestartsTonight = 0,
		LastSummary = nil,
		Outcomes = {},               -- 항목 ID → 받아들여진 마지막 보고의 판정(결과창 장부용)
		WarnByAxis = {0, 0, 0},      -- 103차(축 균형): 미완료 경고를 그 원인 축별로
		JudgingWindowEnabled = true,
		Sandbox = false,             -- 71차: 개발자 모드 흐름 정지 중에는 늘 판정
		InspectionDripEnabled = false, -- 점검 순차 지시. 게임 구동기(NightService)가 켠다. 꺼져 있으면 전 항목이 지시된 상태
		Orders = nil,                -- 오늘의 점검 지시기(InspectionDispatcher). 순차 지시가 꺼져 있으면 nil
		ShiftStarted = false,        -- 경비실을 나섰거나 붙듦 상한이 지났다
		CaptureScene = false,        -- 붙잡힘 연출·재시작 카드가 도는 중(CaptureFlow가 쓴다). 재시작 뒤에도 카드가 걷힐 때까지 참
		KnockedDown = false,         -- 노란 얼굴에게 붙잡혀 넘어졌다 일어나는 중(LibraryDuck이 쓴다). 죽지 않고 시계와 배터리만 선다
		FinaleCheckout = false,      -- 피날레 「안 봤다」 결말에서 전화 퇴근을 기다리는 중(FinaleFlow가 쓴다)
		FinaleScene = false,        -- 5일차 피날레가 도는 중(FinaleFlow가 쓴다). 강제 복귀 컷부터라 Finale.Active보다 먼저 참이 된다
		StartHoldPinned = false,    -- 시작 붙듦을 ReleaseStartHold까지 잡아 두는 중(1일차 태블릿 안내)
		_startHoldSeconds = 0,
		_nightOpen = false,
		_tabletOpen = false,
		_currentSpace = Space.None,
		_clockMinutes = nil,
		_nightStart = nil,
		_directorUsed = false,
		_checkpoint = nil,
	}, NightRun)
	self:_initDuties(seed)
	self:_initDirection(seed)
	self:_initLeads(seed)
	self:_initCamp()
	self:_initParadox(seed)
	self:_initBattery(seed)
	return self
end

-- ── 읽기 ────────────────────────────────────────────────
function NightRun:IsCaptured() return self.Axes.IsLocked end
function NightRun:IsNightActive() return self._nightOpen end
function NightRun:CurrentSpace() return if self._nightOpen then self._currentSpace else Space.None end

-- 지금 밤 시계(근무 시작부터의 분). 모르면 -1.
function NightRun:NightMinute()
	local f = self._clockMinutes
	if f == nil then return -1 end
	local ok, m = pcall(f)
	if not ok then
		warn("[NightRun] 시계 함수 오류: " .. tostring(m))
		return -1
	end
	return m
end

-- 지금 수칙을 판정하는 시각인지. 피날레 중에는 판정하지 않는다(K4는 FinaleWatch가 따로 본다).
function NightRun:IsJudgingNow()
	if self.Finale.Active then return false end
	if not self.JudgingWindowEnabled or self.Sandbox then return true end
	local minute = self:NightMinute()
	return minute < 0 or NightClock.IsJudging(minute)
end

-- 센서가 SpaceEntered 신호를 받을 때 부른다(유니티: 공간 신호로 _currentSpace 갱신).
function NightRun:NoteSpace(space)
	self._currentSpace = space
end

-- ── 밤 시작 ─────────────────────────────────────────────
-- BeginNightCore. isRestart면 편성·점검판은 다시 뽑지 않는다.
function NightRun:_beginCore(day, clockMinutes, isRestart)
	if self._nightOpen then
		warn("[NightRun] 이전 밤이 끝나지 않은 채 새 밤을 시작합니다. 이전 밤의 남은 판정은 버립니다.")
	end
	self.Day = math.max(1, day)
	self._clockMinutes = clockMinutes
	self.Axes.SoftCap = nil

	-- 일차 하한을 덱(편성)보다 먼저 건다 — 이상의 축은 연출 구간(하한 적용 뒤)을 본다.
	self.Bands:SetDayFloor(DayFloor.Of(self.Day))
	self.Bands:BeginNight()

	local planned = nil
	if not isRestart then
		self.RestartsTonight = 0
		self._checkpoint = nil
		self.Outcomes = {}
		self.WarnByAxis = {0, 0, 0}
		planned = self.Assigner:Build(self.Day, self.Bands.Shown)
		local drip = self.InspectionDripEnabled and planned.Count > 0
		self.Board:Begin(planned, drip)
		-- 새 회차(1일차)면 편성기의 회차 기억(본 조우·덱)과 지시 기억을 비운다.
		if self.Day == 1 and self._directorUsed then
			self.Director:Reset()
			self:_newRunDuties()
			self:_resetParadox() -- 역설 편성기(본 수칙·회차 첫 역설)도 회차 단위
			self.LastFinaleEnding = 0 -- 결말 기록은 회차 단위(FinaleWatch.Ending.None)
		end
		-- 10단계: 회피 불가 역설의 쌍(덱 편성 전에 고른다, 유니티 OnNightPlanned)
		self.Program = self.Director:Build({Day = self.Day, Shown = self.Bands.Shown, Inspections = planned, ForcedRules = self:_planUnavoidable(planned)})
		self:_confirmUnavoidable()
		self._directorUsed = true
		self:_beginFinalRules()
		-- 51차: 편성된 조우·수칙이 요구하는 점검을 맞춘다(시체 낙하 = 사다리 C-3, T4 = 변기 T-1 차례까지 묶음 …).
		local patched = NightRun.PatchPlanForProgram(planned, self.Program)
		if patched ~= planned then
			planned = patched
			drip = self:_dripFor(planned)
			self.Board:Begin(planned, drip)
			print("[NightRun] 점검 편성 보정 — " .. planned.Count .. "개")
		end
		self:_holdForProgram(planned, self.Program)
		-- 고정 편성은 조우를 시간창 없이 차례로 열어(1일차는 조우 없음) 지시기에 넘길 슬롯 조우가 없다.
		self.Orders = if drip then InspectionDispatcher.new(self.Board, self.Day, {}) else nil
		self:_beginDuties()
		self:_beginBattery()
	end
	self.ShiftStarted = false -- 밤 시작·재시작마다 붙듦을 새로 건다(00:00이 아닌 체크포인트 재시작은 StartHeld가 거른다)
	self._startHoldSeconds = 0
	self.StartHoldPinned = false
	self._standingFired = {} -- 104차: 밤새 서 있던 것(모형 급습)도 다시(ResetStanding)
	self:_resetWindowGaze() -- 85차: 재시작하면 창밖 노란 얼굴도 다시
	self:_resetGuides() -- 104차: 조우 유도 문자도 다시
	self:_resetCamp() -- 104차: 경비실 체류 시간도 처음으로
	self.Finale:Reset()
	self.FinaleBlankFilled = false

	self._currentSpace = Space.None
	self._nightOpen = true

	if not isRestart then
		self._nightStart = NightSnapshot.Take(self.Day, 0, false, self.Axes, self.Bands, self.Ledger, self:_snapshotParts())
	end

	-- 씬이 새로 열렸으므로 연출에 현재 구간을 from == to로 한 번 알린다.
	self.Bands:BroadcastAll()
	if planned then
		self.Bus.InspectionPlanned:Fire(planned)
		self.Bus.ProgramBuilt:Fire(self.Program)
	end
end

function NightRun:BeginNight(day, clockMinutes)
	self:_beginCore(day, clockMinutes, false)
end

function NightRun:_snapshotParts()
	local parts = {self.Board}
	if self.Final then table.insert(parts, self.Final) end -- 유니티 SnapshotParts: Board, _finalBook, _orders, …
	if self.Orders then table.insert(parts, self.Orders) end
	if self.Duties then table.insert(parts, self.Duties) end
	if self.Battery then table.insert(parts, self.Battery) end
	if self.BatteryPlan then table.insert(parts, self.BatteryPlan) end
	if self.DeskKit then table.insert(parts, self.DeskKit) end
	table.insert(parts, self._tallies)
	return parts
end

-- ── 수칙 판정 책(유니티 NightRun.Final.cs) ────────────────
-- 그날 편성이 정해진 직후(재시작 제외) 새 판정 책을 만든다.
function NightRun:_beginFinalRules()
	self.ViolationMinutes = {}
	local book = FinalRuleBook.new(self.Program.Deck, self.Axes, self.Day)
	book.Anchor = function(id)
		local f = self.AnchorProvider
		return if f then f(id) else nil
	end
	book.World.DwellPaused = function(space) return self:_guardRoomDwellPaused(space) end
	book.Settled:Connect(function(result) self:_onFinalSettled(result) end)
	book.ReverseReportArmed:Connect(function(itemId) self:_onReverseReportArmed(itemId) end)
	book.EncounterRequested:Connect(function(encounterId) self.Bus.EncounterRequested:Fire(encounterId) end)
	self.Final = book
	self:_beginDirection()
	self:_planParadox() -- 10단계 역설·변조(유니티 BeginFinalRules: BeginDirection → PlanParadox → BuildDisplayDeck)
end

function NightRun:_onFinalSettled(result)
	if result.Outcome == FinalRuleBook.Outcome.Violated then
		table.insert(self.ViolationMinutes, self:NightMinute()) -- 결과창 위반 시각
	end
	self.Bus.FinalRuleSettled:Fire(result)
	self:_paradoxSettled(result)
	-- 지시는 수칙 위반을 면책하지 않는다.
	if self.Duties and result.Outcome == FinalRuleBook.Outcome.Violated then self.Duties:NoteViolation() end
end

-- T4: 목격한 칸의 변기는 그때 처음 점검에 오른다 — 순차 지시면 3초 뒤 단독 지시, 아니면 바로 푼다.
function NightRun:_onReverseReportArmed(itemId)
	self.Board:SetReverseReport(itemId, true)
	local item = InspectionCatalog.FindByTarget(itemId)
	local id = if item then item.Id else itemId
	if not self.Board:IsHeld(id) then return end
	if self.Orders == nil or not self.Orders:QueueWitness(id) then self.Board:Release(id) end
end

-- 점검판이 이미 델타를 준 결과를 새 수칙 기록에 남긴다(T4 역보고).
function NightRun:_onFinalInspectionReported(report)
	local book = self.Final
	if book == nil then return end
	if report.Outcome == Outcome.ReverseKept then
		book:NoteExternal(ProgramCatalog.ReverseReportRule, false, report.ItemId .. " 역보고 준수")
	elseif report.Outcome == Outcome.ReverseViolated then
		book:NoteExternal(ProgramCatalog.ReverseReportRule, true, report.ItemId .. " 역보고 위반")
		table.insert(self.ViolationMinutes, self:NightMinute())
	end
end


-- ── 밤 시작 붙듦 ────────────────────────────────────────
-- 00:00에 경비실을 아직 나서지 않았다 — 구동기가 밤 시계를 붙든다(수칙을 읽을 시간).
function NightRun:StartHeld()
	return self._nightOpen and not self:IsCaptured() and not self.ShiftStarted and not self.Sandbox and self:NightMinute() < 1
end

-- 이 밤의 시작 붙듦을 경비실을 나서거나 상한이 지나도 풀지 않고 ReleaseStartHold까지 잡아 둔다. 이미 근무가 시작됐으면 아무것도 하지 않는다.
function NightRun:HoldStartUntilReleased()
	if not self.ShiftStarted then self.StartHoldPinned = true end
end

-- 잡아 둔 붙듦을 풀고 근무를 시작한다. 잡아 두지 않았으면 아무것도 하지 않는다.
function NightRun:ReleaseStartHold()
	if not self.StartHoldPinned then return end
	self.StartHoldPinned = false
	self.ShiftStarted = true
end

-- 경비실을 나서면(경비실 공간을 나가거나 다른 공간에 들어서면) 근무가 시작된다.
function NightRun:_observeShiftStart(signal)
	if self.ShiftStarted or self.StartHoldPinned then return end
	local left = (signal.Kind == K.SpaceExited and Vocabulary.Canonical(signal.Space) == Space.SecurityRoom)
		or (signal.Kind == K.SpaceEntered and signal.Space ~= Space.None and Vocabulary.Canonical(signal.Space) ~= Space.SecurityRoom)
	if left then self.ShiftStarted = true end
end

function NightRun:_startHoldTick(realSeconds)
	if self.ShiftStarted then return end
	self._startHoldSeconds = F32.r(self._startHoldSeconds + F32.r(realSeconds))
	if not self.StartHoldPinned and self._startHoldSeconds >= CoreData.Dispatch.StartHoldMaxSeconds then self.ShiftStarted = true end
end

-- ── 점검 순차 지시 ──────────────────────────────────────
function NightRun:_announceOrder(order)
	self:_noteInstruction(false)
	self:_pacerImpulse(Vocabulary.PacerImpulse.Order)
	self.Bus.InspectionOrdered:Fire(order)
end

function NightRun:_ordersTick(realSeconds)
	self:_tickInstructionClock(realSeconds)
	if self.Orders == nil or self:IsCaptured() or self.Sandbox then return end
	local minute = self:NightMinute()
	self:_releaseToiletOrder(minute)
	self:_releaseLeadOrders(minute) -- 85차: 블라인드(L-2) → 창밖 노란 얼굴 · 104차: 조우 차례의 그 공간 점검
	local order = self.Orders:Tick(self:_fillDutyInput({
		Minute = self:NightMinute(), Dt = realSeconds, Banned = self.Unavoidable.Banned, DirectorBusy = self:DirectorBusy(), Pacer = self:_pacerView(),
	}))
	if order then self:_announceOrder(order) end
end

-- 개발자 모드: 다음 점검 지시를 지금 낸다(조건 무시). 낼 것이 없으면 false.
function NightRun:DebugIssueOrder()
	if not self._nightOpen or self.Orders == nil then return false end
	local order = self.Orders:ForceNext(self:NightMinute(), self.Unavoidable.Banned)
	if order == nil then return false end
	self:_announceOrder(order)
	return true
end

-- ── 판정 신호 ───────────────────────────────────────────
-- 현재 공간을 갱신한다(판정 정지 중에도). 나간 공간이 지금 공간일 때만 비운다(유니티 TrackSpace).
function NightRun:_trackSpace(signal)
	if signal.Kind == K.SpaceEntered then
		self._currentSpace = signal.Space
	elseif signal.Kind == K.SpaceExited and self._currentSpace == signal.Space then
		self._currentSpace = Space.None
	end
end

-- 판정 신호 하나(유니티 NightRun.Send). 밤이 진행 중이 아니면 무시한다.
-- 판정 정지 구간에는 상태만 갱신한다 — 책이 judging으로 거른다. 한 신호가 낸 델타는 한 프레임으로 묶는다.
-- TabChanged는 판정에 넘기지 않고 상태로만 받는다(79차 G4).
function NightRun:Send(signal)
	if not self._nightOpen then return end
	if signal.Kind == K.TabChanged then
		self._tabletOpen = signal.Flag
		if self.Final then self.Final.World.TabletOpen = signal.Flag end
		return
	end

	local judging = self:IsJudgingNow()
	self.Axes.SoftCap = if judging then nil else Deltas.SoftCap
	self.Axes:BeginFrame()
	local ok, err = pcall(function()
		self:_trackSpace(signal)
		self:_observeShiftStart(signal)
		if self.Orders then self.Orders:Observe(signal) end
		self:_dutiesObserve(signal)
		self:_campObserve(signal) -- 104차: 다른 공간에 가면 경비실 체류 0으로
		self.Finale:Process(signal)
		if not self:IsCaptured() and self.Final then
			self.Final:Dispatch(signal, judging)
			self:_paradoxObserve(signal, judging)
			self:_unavoidableObserve(signal, judging)
		end
		if not self:IsCaptured() then self:_windowGazeObserve(signal) end -- 85차: 창밖 노란 얼굴 2초 응시 → 달아남
		if self.Tension then self.Tension:Observe(signal) end
	end)
	self.Axes:EndFrame()
	self.Axes.SoftCap = nil
	self:_closeIfCaptured()
	if not ok then error(err, 0) end
	self:_flushDirection()
end

-- 판정 시간 경과(유니티 NightRun.Tick). 붙듦 상한과 점검 지시는 판정 정지 구간에도 흐르고, 수칙 판정 시간은 흐르지 않는다. 0 이하는 무시한다.
function NightRun:Tick(judgeSeconds)
	if not self._nightOpen or judgeSeconds <= 0 then return end
	self:_startHoldTick(judgeSeconds)
	self:_campTick(judgeSeconds) -- 104차: 경비실 버티기
	self:_paradoxTick(judgeSeconds) -- 104차: 역설 문자가 끝나면 태블릿에서 사라진다
	-- 긴장 디렉터는 판정 정지 구간에도 흐른다.
	self:_directionTick(judgeSeconds)
	if not self._nightOpen then return end
	-- 경비실에서 수칙을 읽는 동안(붙듦)과 피날레 중에는 지시를 내지 않는다.
	if not self.Finale.Active and not (self.JudgingWindowEnabled and self:StartHeld()) then
		self:_ordersTick(judgeSeconds)
		self:_dutiesTick(judgeSeconds)
		self:_guideTick() -- 104차: 고정 편성 밤 — 차례가 온 조우 유도
		self:_shiftReadyTick()
	end
	if not self:IsJudgingNow() then return end

	self.Axes.SoftCap = nil
	self.Axes:BeginFrame()
	local ok, err = pcall(function()
		local tick = JudgeSignal.Tick(F32.r(judgeSeconds))
		if self.Final then self.Final:Dispatch(tick, true) end
		self:_paradoxObserve(tick, true)
		self:_unavoidableObserve(tick, true)
	end)
	self.Axes:EndFrame()
	self:_closeIfCaptured()
	if not ok then error(err, 0) end
end

-- ── 점검 보고 ───────────────────────────────────────────
-- 닫혀 있을 사유(밤 아님·붙잡힘·재입실 금지 공간)가 있으면 그 거절을, 없으면 nil.
function NightRun:_gate(id, item, saysAnomaly)
	if not self._nightOpen then return InspectionBoard.Reject(id, saysAnomaly, Rej.NoNight) end
	if self:IsCaptured() then return InspectionBoard.Reject(id, saysAnomaly, Rej.Captured) end
	local banned = self.Unavoidable.Banned -- 회피 불가 역설 — 금일 재입실 불가
	if item and banned ~= Space.None and Vocabulary.Canonical(item.Space) == banned then
		return InspectionBoard.Reject(id, saysAnomaly, Rej.SpaceClosed)
	end
	return nil
end

-- 붙잡힘 뒤 밤을 닫는다(유니티 CloseIfCaptured: 요약을 만들고 닫는다. 결과창 연결은 DaySummary 단계).
function NightRun:_closeIfCaptured()
	if not self._nightOpen or not self:IsCaptured() then return end
	self.LastSummary = self:BuildSummary()
	self:_closeNight()
end

-- 판정을 부른다. 판정 시간창 밖이면 상한 95를 건다(붙잡히지 않는다).
function NightRun:_judged(fn, ...)
	self.Axes.SoftCap = if self:IsJudgingNow() then nil else Deltas.SoftCap
	local ok, result = pcall(fn, ...)
	self.Axes.SoftCap = nil
	if not ok then error(result, 0) end
	return result
end

function NightRun:ReportInspection(itemId, saysAnomaly)
	local item = InspectionCatalog.FindByTarget(itemId)
	local id = if item then item.Id else itemId
	local gate = self:_gate(id, item, saysAnomaly)
	if gate then return gate end

	local report = self:_judged(function()
		return self.Board:Report(id, saysAnomaly, self:NightMinute(), self.Axes, self._currentSpace)
	end)
	if report.Accepted then
		self.Outcomes[id] = report.Outcome
		if self.Orders then self.Orders:NoteReport() end
		self:_onFinalInspectionReported(report)
		self.Bus.InspectionReported:Fire(report)
		if self.Tension then self.Tension:NoteReported(id) end
		self:_campNoteDone() -- 104차: 점검을 하나 끝내면 경비실 체류 0으로
	end
	self:_closeIfCaptured()
	return report
end

function NightRun:ReviseInspection(itemId, saysAnomaly)
	local item = InspectionCatalog.FindByTarget(itemId)
	local id = if item then item.Id else itemId
	local gate = self:_gate(id, item, saysAnomaly)
	if gate then return gate end

	local report = self:_judged(function()
		return self.Board:Revise(id, saysAnomaly, self:NightMinute(), self.Axes, self._currentSpace)
	end)
	if report.Accepted then
		self.Outcomes[id] = report.Outcome
		self:_onFinalInspectionReported(report)
		self.Bus.InspectionReported:Fire(report)
	end
	self:_closeIfCaptured()
	return report
end

-- 점검 수칙 「가까이」. 밤 중·판정 시간창 안·지시받은 항목에서만, 항목마다 한 번.
function NightRun:InspectionStartle(itemId)
	if not self._nightOpen or self:IsCaptured() or not self:IsJudgingNow() then return false end
	local item = InspectionCatalog.FindByTarget(itemId)
	if item == nil or not self.Board:IsIssued(item.Id) then return false end -- 50차: 지시받지 않은 물품은 아직 점검 대상이 아니다
	if not self.Board:Startle(item.Id, self.Axes, self._currentSpace) then return false end
	self:_pacerImpulse(Vocabulary.PacerImpulse.Startle)
	self.Bus.InspectionStartled:Fire(item.Id, item.Axis)
	self:_closeIfCaptured()
	return true
end

-- ── 밤 끝 ───────────────────────────────────────────────
-- 항목 ID → 결과창에 적을 판정(유니티 ResultInspectionNotes.OnDayEnded). 점검판이 정본이다: 재시작으로 되돌려진 보고는 빠지고,
-- 적어 둔 판정이 판과 어긋나면(되돌려진 정정) 판의 보고로 다시 정한다.
local SAID_ANOMALY = {[Outcome.CorrectAnomaly] = true, [Outcome.FalseReport] = true, [Outcome.ReverseViolated] = true}
function NightRun:_finalOutcomes()
	local final, State = {}, Vocabulary.InspectionState
	for _, a in self.Board.Plan.Assignments do
		local state = self.Board:StateOf(a.Id)
		if state == State.Pending then continue end
		local said, noted = state == State.ReportedAnomaly, self.Outcomes[a.Id]
		if noted ~= nil and (SAID_ANOMALY[noted] == true) == said then
			final[a.Id] = noted
		elseif said then
			final[a.Id] = if a.IsAnomaly then Outcome.CorrectAnomaly else Outcome.FalseReport
		else
			final[a.Id] = if a.IsAnomaly then Outcome.Missed else Outcome.CorrectNormal
		end
	end
	return final
end

-- 지금까지의 하룻밤 결과(유니티 DaySummary). 축 값은 결과창에 숫자로 보이지 않는다.
function NightRun:BuildSummary()
	local axes = self.Axes
	return {
		Day = self.Day,
		Reported = self.Board:ReportedCount(),
		Total = self.Board:Total(),
		Auditory = axes:GetValue(A.Auditory),
		Illuminance = axes:GetValue(A.Illuminance),
		Layout = axes:GetValue(A.Layout),
		Trust = axes:GetValue(A.Trust),
		Outcome = if axes.IsLocked then NightOutcome.Captured else NightOutcome.Completed,
		Cause = axes.Cause,
		Marks = InspectionLedger.Build(self.Board.Plan, self:_finalOutcomes()),
		Warnings = self.Ledger.Count,
		PendingPunishments = self.Ledger.PendingPunishments,
		ViolationMinutes = table.clone(self.ViolationMinutes),
		Results = if self.Final then table.clone(self.Final:Results()) else {},
		DutyLog = self:_buildDutyLog(),
	}
end

-- 근무 종료(04:00). 미완료 점검마다 경고 1(이상이 있던 항목은 그 축 +8). 정산 델타는 95에서 멈춘다 — 정산으로는 붙잡히지 않는다.
-- 밤이 진행 중이 아니거나 이미 포획됐으면 false.
function NightRun:RequestEndNight()
	if not self._nightOpen or self:IsCaptured() then return false end

	self.Axes.SoftCap = Deltas.SoftCap
	local ok, err = pcall(function()
		if self.Final then self.Final:EndNight() end -- 수칙 정산이 점검 정산 앞(유니티 FinalEndNight)
		local settle = self.Board:Settle(self.Axes, true)
		if settle.Unfinished > 0 then
			for i = 1, #self.WarnByAxis do
				self.WarnByAxis[i] += settle.UnfinishedByAxis[i] or 0
			end
			self.Ledger:Add(settle.Unfinished)
		end
	end)
	self.Axes.SoftCap = nil
	if not ok then error(err, 0) end

	if self:IsCaptured() then -- 이미 100이던 축이 있었다(정산 델타로는 붙잡히지 않는다). DayEnded는 보내지 않는다.
		self.LastSummary = self:BuildSummary()
		self:_closeNight()
		return false
	end

	self.LastSummary = self:BuildSummary()
	self:_closeNight()
	self.Bus.DayEnded:Fire(self.LastSummary)
	return true
end

-- ── 체크포인트·재시작 ────────────────────────────────────
function NightRun:CanSignCheckpointNow()
	if not self._nightOpen or self:IsCaptured() or self._checkpoint ~= nil then return false end -- 밤당 한 번
	local minute = self:NightMinute()
	return minute >= 0 and NightClock.CanSignCheckpoint(minute)
end

-- 02:16 전후 이완 구간에서 서명하면 재시작이 돌아갈 지점을 찍는다. 찍었으면 true.
function NightRun:SignCheckpoint()
	if not self:CanSignCheckpointNow() then return false end
	if self.Duties then self:_announceDuty(self.Duties:NoteSigned()) end -- 체크포인트가 「서명함」을 담도록 먼저
	self._checkpoint = NightSnapshot.Take(self.Day, NightClock.Call2, true, self.Axes, self.Bands, self.Ledger, self:_snapshotParts())
	return true
end

-- 붙잡힌 밤을 다시 시작한다. 체크포인트가 있으면 그 스냅샷, 없으면 밤 시작 스냅샷으로 돌아간다.
-- 감각 축 = max(min(스냅샷, 40), 스냅샷 − 10×k). 신뢰·연출 도달값·경고·점검판은 스냅샷 그대로. 편성은 다시 뽑지 않는다.
-- 구동기는 결과의 StartMinute로 게임 시계를 돌려놓는다. 재시작 한도를 넘으면 결근(_endAsAbsent).
function NightRun:RestartAfterCapture()
	local axes = self.Axes
	if not axes.IsLocked or self.Day <= 0 or self._nightStart == nil then
		return {Kind = RestartKind.None, Restarts = self.RestartsTonight, StartMinute = -1, Axis = 0}
	end

	local captured = axes.Cause.Axis
	if RestartPolicy.IsAbsence(self.RestartsTonight) then return self:_endAsAbsent(captured) end

	self.RestartsTonight += 1
	local k = self.RestartsTonight
	local from = self._checkpoint or self._nightStart

	axes:Restore(
		RestartPolicy.RestoredValue(from:Value(A.Auditory), k),
		RestartPolicy.RestoredValue(from:Value(A.Illuminance), k),
		RestartPolicy.RestoredValue(from:Value(A.Layout), k),
		from:Value(A.Trust))
	self.Bands:RestoreReached(from:ReachedCopy())
	self.Ledger:RestoreFromSnapshot(from)
	from:RestoreParts(self:_snapshotParts())
	if self.Battery then self.Battery:RaiseTo(self.NightStartCharge) end -- 가득이 아니라 밤 시작 충전량까지(예비·칸은 스냅샷 그대로)
	self:_paradoxAfterRestore(from)
	self:_dutiesAfterRestore()

	self:_beginCore(self.Day, self._clockMinutes, true)
	if self.Tension then self.Tension:ResetToRest(k, from.StartMinute) end

	local result = {
		Kind = if self._checkpoint then RestartKind.FromCheckpoint else RestartKind.FromNightStart,
		Restarts = k,
		StartMinute = from.StartMinute,
		Axis = captured,
	}
	self.Bus.NightRestarted:Fire(result)
	return result
end

-- 결근(유니티 EndAsAbsent): 판정 없이 그 밤을 넘긴다. 감각 축은 상한까지 낮추고, 신뢰·연출 도달값·경고·밤 집계는 밤 시작 스냅샷으로,
-- 남은 점검은 경고 없는 미완료. 편성기(S3 예약)는 스냅샷 부품으로 옮기지 않아 되돌릴 것이 없다.
function NightRun:_endAsAbsent(captured)
	local axes, from = self.Axes, self._nightStart
	local cause = axes.Cause -- Restore가 지우기 전에 떠 둔다
	axes:Restore(
		RestartPolicy.AbsenceValue(axes:GetValue(A.Auditory)),
		RestartPolicy.AbsenceValue(axes:GetValue(A.Illuminance)),
		RestartPolicy.AbsenceValue(axes:GetValue(A.Layout)),
		from:Value(A.Trust))
	self.Bands:RestoreReached(from:ReachedCopy())
	self.Ledger:RestoreFromSnapshot(from)
	from:RestoreParts({self._tallies})
	self.Board:Settle(axes, false)

	self.LastSummary = self:BuildSummary()
	self.LastSummary.Outcome = NightOutcome.Absent
	self.LastSummary.Cause = cause
	self:_closeNight()

	local result = {Kind = RestartKind.Absent, Restarts = self.RestartsTonight, StartMinute = -1, Axis = captured}
	self.Bus.NightRestarted:Fire(result)
	self.Bus.DayEnded:Fire(self.LastSummary)
	return result
end

-- 새 회차(유니티 StartNewRun). 열린 밤은 정산 없이 버린다.
-- 편성기·지시 기억·역설·결말 기록은 1일차를 시작할 때 비운다(_beginCore). 여기서는 나머지를 비운다.
function NightRun:StartNewRun()
	if self._nightOpen then self:_closeNight() end
	self.Axes:Restore(0, 0, 0, 0)
	self.Bands:SetDayFloor(0)
	self.Bands:RestoreReached({0, 0, 0})
	self.Ledger.TotalTaken = 0
	self.Ledger:Restore(0, 0)
	self.WarnByAxis = {0, 0, 0}
	self.Assigner:Reset()
	self.Board:Begin(InspectionPlan.Plan.Empty(0))
	self:_resetBattery()
	self.Day = 0
	self.RestartsTonight = 0
	self._nightStart = nil
	self._checkpoint = nil
	self._clockMinutes = nil
	self.ViolationMinutes = {}
	self.LastSummary = nil
end

require(script.Parent.NightRunDuties)(NightRun)
require(script.Parent.NightRunDirection)(NightRun)
require(script.Parent.NightRunLeads)(NightRun)
require(script.Parent.NightRunCamp)(NightRun)
require(script.Parent.NightRunParadox)(NightRun)
require(script.Parent.NightRunUnavoidable)(NightRun)
require(script.Parent.NightRunBattery)(NightRun)

return NightRun
