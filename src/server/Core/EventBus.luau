local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 플레이어(NightRun) 한 명이 가진 이벤트 허브. 유니티의 정적 EventBus를 인스턴스로 바꿨다 — 다인 서버에서 플레이어끼리 섞이지 않게.
-- 신호는 쓰는 단계에서 덧붙인다(P1: 구간·붙잡힘, P3-1: 점검·밤 끝·재시작).
local Signal = require(Shared.Signal)

local EventBus = {}
EventBus.__index = EventBus

function EventBus.new()
	return setmetatable({
		BandChanged = Signal.new(),   -- (space, axis, from, to)
		BandProgress = Signal.new(),  -- (space, axis, progress01)
		AxisCritical = Signal.new(),  -- (axis) 옛 사망 통로
		Captured = Signal.new(),      -- (axis) 붙잡힘
		InspectionPlanned = Signal.new(),   -- (plan) 밤 시작에 점검 편성이 확정됐다
		ProgramBuilt = Signal.new(),        -- (program) 밤 시작에 그날 수칙 덱·조우 편성이 확정됐다
		InspectionOrdered = Signal.new(),   -- (order) 점검 지시 한 통(순차 지시)
		InspectionReported = Signal.new(),  -- (report) 받아들여진 보고(정정 포함)
		InspectionStartled = Signal.new(),  -- (itemId, axis) 「가까이」 위반
		DutySent = Signal.new(),            -- (message {Id, DutyId, Space, Text, Minute}) 근무 지시·답장·퇴근 안내 문자
		DayEnded = Signal.new(),            -- (summary) 04:00 정산을 마친 하루
		NightRestarted = Signal.new(),      -- (result) 붙잡힌 밤을 다시 시작했다
		FinalRuleSettled = Signal.new(),    -- (result) 수칙 정산 한 건(위반·위협 성공·밤 종료 준수·기록)
		EncounterRequested = Signal.new(),  -- (encounterId) 판정이 다음 밤 조우를 요청했다(S3·L3 — 예약은 뒤 단계)
		DirectionEmitted = Signal.new(),    -- (e {Kind, Phase, SourceId, CueId, Space, Intensity, Point, Duration, Text}) 긴장 디렉터의 연출 알림
		MessageSent = Signal.new(),         -- (m {Id, CardId, Space, Text, Minute}) 역설 문자·답장(유니티 ParadoxMessage)
		ParadoxEnded = Signal.new(),        -- (ruleId) 받은 역설이 끝났다 — 태블릿이 그 문자를 지운다
		SafeReadConfirmed = Signal.new(),   -- (reveal {RuleId, Space, HasAnomaly, Label}) 안전한 읽기
	}, EventBus)
end

-- 붙잡힘을 알린다: Captured 구독자가 있으면 그쪽, 없으면 옛 AxisCritical.
function EventBus:RaiseCapturedOrCritical(axis)
	if self.Captured:Count() > 0 then
		self.Captured:Fire(axis)
		return
	end
	self.AxisCritical:Fire(axis)
end

function EventBus:ClearAll()
	for _, s in self do
		if type(s) == "table" and s.Clear then s:Clear() end
	end
end

return EventBus
