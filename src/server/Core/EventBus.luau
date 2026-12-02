local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 플레이어(NightRun) 한 명이 가진 이벤트 허브. 유니티의 정적 EventBus를 인스턴스로 바꿨다 — 다인 서버에서 플레이어끼리 섞이지 않게.
-- P1에서는 Core 테스트에 쓰는 네 가지만 둔다. 나머지는 쓰는 단계(P2~)에서 덧붙인다.
local Signal = require(Shared.Signal)

local EventBus = {}
EventBus.__index = EventBus

function EventBus.new()
	return setmetatable({
		BandChanged = Signal.new(),   -- (space, axis, from, to)
		BandProgress = Signal.new(),  -- (space, axis, progress01)
		AxisCritical = Signal.new(),  -- (axis) 옛 사망 통로
		Captured = Signal.new(),      -- (axis) 붙잡힘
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
