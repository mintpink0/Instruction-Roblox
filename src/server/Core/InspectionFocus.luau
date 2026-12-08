local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 점검 보고 센서의 순수 부분(유니티 InspectionSensor.OnSampled). 플레이어 한 명이 한 개 갖는다.
-- 거리·응시는 바깥(InspectionSensor 서비스)이 재어서 넘긴다 — 여기는 Roblox 월드를 모른다.
--   · 항목마다 보고 준비(ReportReadiness: 2m 안 1초 응시) · 「가까이」(0.8m 안 0.3초 응시 → NightRun.InspectionStartle).
--   · 보고 포커스 = 보고 가능한 항목 중 가장 가까운 것. 없으면 정정할 수 있는 보고한 항목 중 가장 가까운 것(보고 전 항목이 먼저).
-- 전용 키 길게 누르기(0.5초)와 화면 문구는 클라이언트 몫이다. 서버는 포커스만 권위를 갖고, 보고 요청이 오면 포커스와 맞는지 본다(TryReport).
-- 길게 누르기 시작(NoteHold)은 NightRun에 알린다(사다리 보고 도중 시체 낙하). 그동안(run:ReportInterrupted) 보고는 서비스가 막는다.
local Signal = require(Shared.Signal)
local Vocabulary = require(Shared.Vocabulary)
local ReportReadiness = require(Shared.ReportReadiness)
local InspectionBoard = require(script.Parent.InspectionBoard)

local State, Rejection = Vocabulary.InspectionState, Vocabulary.ReportRejection

local InspectionFocus = {}
InspectionFocus.__index = InspectionFocus

function InspectionFocus.new()
	return setmetatable({
		Focus = "",
		FocusChanged = Signal.new(), -- (itemId) 없으면 ""
		ReadyTicked = Signal.new(),  -- (itemId) 보고 가능으로 켜졌다(틱 소리)
		_readiness = {},
		_day = -1,
		_plan = nil,
	}, InspectionFocus)
end

function InspectionFocus:ReadinessOf(itemId)
	return self._readiness[itemId]
end

function InspectionFocus:_setFocus(id)
	id = id or ""
	if id == self.Focus then return end
	self.Focus = id
	self.FocusChanged:Fire(id)
end

-- 계획이 바뀌었다(InspectionPlanned). 준비 상태와 포커스를 비운다.
function InspectionFocus:Reset()
	table.clear(self._readiness)
	self:_setFocus("")
	self._plan = nil
end

-- 0.1초 샘플 하나. distanceOf(targetId) = 플레이어 발밑에서 그 대상 기준점까지 수평 거리(유니티 m). 씬에 대상이 없으면 nil.
-- gazedId = 이번 샘플의 응시 대상 ID(없으면 ""). step = 샘플 간격(유니티 float 0.1).
function InspectionFocus:Sample(run, distanceOf, gazedId, step)
	if not run:IsNightActive() or run:IsCaptured() then
		self:_setFocus("")
		return
	end

	local board = run.Board
	if self._day ~= run.Day or self._plan ~= board.Plan then
		self._day = run.Day
		table.clear(self._readiness)
		self._plan = board.Plan
	end

	local minute = run:NightMinute()
	local best, bestDistance = "", math.huge
	local bestReported, bestReportedDistance = "", math.huge -- 60차: 보고한 항목도 다시 겨누면 정정할 수 있다 — 보고 전 항목이 먼저

	for _, row in board.Plan.Assignments do
		local id = row.Id
		local reported = board:StateOf(id) ~= State.Pending
		if reported and board:IsReverse(id) then continue end -- T4 역보고가 걸린 변기는 판정이 이미 났다

		local targetId = row.Item.TargetId
		local distance = distanceOf(targetId)
		if distance == nil then continue end

		local r = self._readiness[id]
		if r == nil then
			r = ReportReadiness.new()
			self._readiness[id] = r
		end

		local changed, near = r:Feed(distance, gazedId == targetId, step)
		if near then run:InspectionStartle(id) end

		local open = if reported then board:CanRevise(id, minute) else board:IsOpen(id, minute)
		if changed and r.Ready and open and not reported then
			self.ReadyTicked:Fire(id)
		end

		if reported then
			if r.Ready and open and distance < bestReportedDistance then
				bestReported, bestReportedDistance = id, distance
			end
			continue
		end
		if r.Ready and open and distance < bestDistance then
			best, bestDistance = id, distance
		end
	end

	self:_setFocus(if #best > 0 then best else bestReported)
end

-- 보고 키를 누르기 시작했다.
function InspectionFocus:NoteHold(run)
	run:NoteReportHold(self.Focus)
end

-- 포커스 항목을 보고한다(클라이언트가 0.5초 길게 누르기를 잰 뒤 요청). 포커스가 없으면 받지 않는다 — 보고는 현장에서만.
-- 반환: 보고 결과(받지 않으면 Rejected 모양).
function InspectionFocus:TryReport(run, anomaly)
	local id = self.Focus
	if #id == 0 then
		return InspectionBoard.Reject("", anomaly, Rejection.NotOpenYet)
	end

	local board = run.Board
	local state = board:StateOf(id)
	local revising = state ~= State.Pending
	if revising and (state == State.ReportedAnomaly) == anomaly then
		return InspectionBoard.Reject(id, anomaly, Rejection.CannotRevise)
	end

	local report = if revising then run:ReviseInspection(id, anomaly) else run:ReportInspection(id, anomaly)
	if report.Accepted then
		self._readiness[id] = nil
		self:_setFocus("")
	end
	return report
end

return InspectionFocus
