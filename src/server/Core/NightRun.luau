local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 플레이어 한 명의 밤(유니티 NightRun). 유니티는 정적 클래스지만 여기서는 플레이어마다 한 개다 — NightRun.new(player).
-- 이 단계(P3-1)는 점검 계층이 서는 데 필요한 뼈대만 옮겼다:
--   밤 시작/끝(BeginNight·RequestEndNight) · 점검 보고/정정/가까이 · 체크포인트 서명 · 붙잡힌 밤 재시작.
-- P3-2: 밤 프로그램(편성) 연결 — 밤 시작에 점검 편성 뒤 ProgramDirector가 그날 덱·조우를 확정한다(재시작 때는 다시 뽑지 않는다).
-- 아직 없는 것(뒤 단계): 조우 실행·수칙 판정기(FinalDispatch)·순차 지시기·근무 지시·피날레·회피 불가 역설·DaySummary 전체.
--   회피 불가 역설의 재입실 금지 공간은 BannedSpace 자리만 두었다(기본 None).
-- 시계는 NightRun이 갖지 않는다. 구동기가 분을 돌려주는 함수(clockMinutes)를 BeginNight에 넘긴다(모르면 -1).
-- Core라서 Roblox 서비스·월드를 참조하지 않는다. 공간(CurrentSpace)은 센서 쪽이 NoteSpace로 알려 준다.
local Vocabulary = require(Shared.Vocabulary)
local Deltas = require(Shared.Deltas)
local DayFloor = require(Shared.DayFloor)
local NightClock = require(Shared.NightClock)
local RestartPolicy = require(Shared.RestartPolicy)
local InspectionCatalog = require(Shared.InspectionCatalog)
local InspectionLedger = require(Shared.InspectionLedger)
local NetCompat = require(Shared.NetCompat)
local EventBus = require(script.Parent.EventBus)
local FearAxisSystem = require(script.Parent.FearAxisSystem)
local BandResolver = require(script.Parent.BandResolver)
local WarningLedger = require(script.Parent.WarningLedger)
local NightSnapshot = require(script.Parent.NightSnapshot)
local InspectionPlan = require(script.Parent.InspectionPlan)
local InspectionBoard = require(script.Parent.InspectionBoard)
local ProgramDirector = require(script.Parent.ProgramDirector)

local A, Space, Rej = Vocabulary.FearAxis, Vocabulary.SpaceId, Vocabulary.ReportRejection
local Outcome, RestartKind, NightOutcome = Vocabulary.ReportOutcome, Vocabulary.RestartKind, Vocabulary.NightOutcome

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
		ForcedRules = {},            -- 회피 불가 역설이 정한 강제 수칙(뒤 단계)
		Day = 0,
		RestartsTonight = 0,
		LastSummary = nil,
		Outcomes = {},               -- 항목 ID → 받아들여진 마지막 보고의 판정(결과창 장부용)
		WarnByAxis = {0, 0, 0},      -- 103차(축 균형): 미완료 경고를 그 원인 축별로
		BannedSpace = Space.None,    -- 회피 불가 역설의 재입실 금지 공간(자리만)
		JudgingWindowEnabled = true,
		Sandbox = false,             -- 71차: 개발자 모드 흐름 정지 중에는 늘 판정
		_nightOpen = false,
		_currentSpace = Space.None,
		_clockMinutes = nil,
		_nightStart = nil,
		_directorUsed = false,
		_checkpoint = nil,
	}, NightRun)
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

-- 지금 수칙을 판정하는 시각인지(피날레 중 예외는 피날레 단계에서).
function NightRun:IsJudgingNow()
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
		self.Board:Begin(planned, false)
		-- 새 회차(1일차)면 편성기의 회차 기억(본 조우·덱)을 비운다.
		if self.Day == 1 and self._directorUsed then self.Director:Reset() end
		self.Program = self.Director:Build({Day = self.Day, Shown = self.Bands.Shown, Inspections = planned, ForcedRules = self.ForcedRules})
		self._directorUsed = true
	end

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
	return {self.Board}
end

-- ── 점검 보고 ───────────────────────────────────────────
-- 닫혀 있을 사유(밤 아님·붙잡힘·재입실 금지 공간)가 있으면 그 거절을, 없으면 nil.
function NightRun:_gate(id, item, saysAnomaly)
	if not self._nightOpen then return InspectionBoard.Reject(id, saysAnomaly, Rej.NoNight) end
	if self:IsCaptured() then return InspectionBoard.Reject(id, saysAnomaly, Rej.Captured) end
	if item and self.BannedSpace ~= Space.None and Vocabulary.Canonical(item.Space) == self.BannedSpace then
		return InspectionBoard.Reject(id, saysAnomaly, Rej.SpaceClosed)
	end
	return nil
end

-- 붙잡힘 뒤 밤을 닫는다(유니티 CloseIfCaptured: 요약을 만들고 닫는다. 결과창 연결은 DaySummary 단계).
function NightRun:_closeIfCaptured()
	if not self._nightOpen or not self:IsCaptured() then return end
	self.LastSummary = self:BuildSummary()
	self._nightOpen = false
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
		self.Bus.InspectionReported:Fire(report)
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
	self.Bus.InspectionStartled:Fire(item.Id, item.Axis)
	self:_closeIfCaptured()
	return true
end

-- ── 밤 끝 ───────────────────────────────────────────────
-- 지금까지의 하룻밤 결과. DaySummary 전체(수칙 결과·근무일지·위반 분)는 뒤 단계 — 지금은 점검과 수치만 싣는다.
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
		Marks = InspectionLedger.Build(self.Board.Plan, self.Outcomes),
		Warnings = self.Ledger.Count,
		PendingPunishments = self.Ledger.PendingPunishments,
	}
end

-- 근무 종료(04:00). 미완료 점검마다 경고 1(이상이 있던 항목은 그 축 +8). 정산 델타는 95에서 멈춘다 — 정산으로는 붙잡히지 않는다.
-- 밤이 진행 중이 아니거나 이미 포획됐으면 false.
function NightRun:RequestEndNight()
	if not self._nightOpen or self:IsCaptured() then return false end

	self.Axes.SoftCap = Deltas.SoftCap
	local ok, err = pcall(function()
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
		self._nightOpen = false
		return false
	end

	self.LastSummary = self:BuildSummary()
	self._nightOpen = false
	self.Bus.DayEnded:Fire(self.LastSummary)
	return true
end

-- ── 체크포인트·재시작 ────────────────────────────────────
function NightRun:CanSignCheckpointNow()
	if not self._nightOpen or self:IsCaptured() then return false end
	local minute = self:NightMinute()
	return minute >= 0 and NightClock.CanSignCheckpoint(minute)
end

-- 02:16 전후 이완 구간에서 서명하면 재시작이 돌아갈 지점을 찍는다. 찍었으면 true.
function NightRun:SignCheckpoint()
	if not self:CanSignCheckpointNow() then return false end
	self._checkpoint = NightSnapshot.Take(self.Day, NightClock.Call2, true, self.Axes, self.Bands, self.Ledger, self:_snapshotParts())
	return true
end

-- 붙잡힌 밤을 다시 시작한다. 체크포인트가 있으면 그 스냅샷, 없으면 밤 시작 스냅샷으로 돌아간다.
-- 감각 축 = max(min(스냅샷, 40), 스냅샷 − 10×k). 신뢰·연출 도달값·경고·점검판은 스냅샷 그대로. 편성은 다시 뽑지 않는다.
-- 구동기는 결과의 StartMinute로 게임 시계를 돌려놓는다. 결근 처리(5번째 재시작 뒤)는 최소판 — 밤을 닫고 DayEnded만 보낸다.
function NightRun:RestartAfterCapture()
	local axes = self.Axes
	if not axes.IsLocked or self.Day <= 0 or self._nightStart == nil then
		return {Kind = RestartKind.None, Restarts = self.RestartsTonight, StartMinute = -1, Axis = 0}
	end

	local captured = axes.Cause.Axis
	if RestartPolicy.IsAbsence(self.RestartsTonight) then
		self.LastSummary = self:BuildSummary()
		self.LastSummary.Outcome = NightOutcome.Absent
		self._nightOpen = false
		self.Bus.DayEnded:Fire(self.LastSummary)
		return {Kind = RestartKind.Absent, Restarts = self.RestartsTonight, StartMinute = -1, Axis = captured}
	end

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

	self:_beginCore(self.Day, self._clockMinutes, true)

	local result = {
		Kind = if self._checkpoint then RestartKind.FromCheckpoint else RestartKind.FromNightStart,
		Restarts = k,
		StartMinute = from.StartMinute,
		Axis = captured,
	}
	self.Bus.NightRestarted:Fire(result)
	return result
end

return NightRun
