local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 밤 시계의 경계를 지나는 순간을 알리는 추적기(유니티 NightClockTracker). 시각은 바깥에서 받는다 — 스스로 흐르지 않는다.
-- 한 번에 여러 경계를 건너뛰면 순서대로 모두 알린다. 시각을 되돌릴 땐 Reset(지난 경계를 다시 알리지 않는다).
local Signal = require(Shared.Signal)
local NightClock = require(Shared.NightClock)

local Tracker = {}
Tracker.__index = Tracker

function Tracker.new()
	return setmetatable({
		Minute = 0,
		_started = false,
		PhaseChanged = Signal.new(),  -- (이전, 새 구간)
		Call1 = Signal.new(),
		Call2 = Signal.new(),
		ResidualAlert = Signal.new(),
		ShiftEnded = Signal.new(),
		HourStruck = Signal.new(),    -- (시 1~3)
	}, Tracker)
end

function Tracker:Phase() return NightClock.PhaseAt(self.Minute) end

function Tracker:Reset(minute)
	self.Minute = math.max(0, minute)
	self._started = true
end

local function cross(self, from, to, boundary, named)
	if from >= boundary or to < boundary then return end
	self.PhaseChanged:Fire(NightClock.PhaseAt(boundary - 0.001), NightClock.PhaseAt(boundary))
	if named then named:Fire() end
end

-- 앞으로 간 경우에만 그 사이의 경계를 순서대로 알린다. 뒤로 가면 무시한다.
function Tracker:Advance(minute)
	if not self._started then self:Reset(0) end
	if minute <= self.Minute then return end
	local from = self.Minute
	self.Minute = minute

	cross(self, from, minute, NightClock.JudgingStart, nil)
	cross(self, from, minute, NightClock.Call1, self.Call1)
	cross(self, from, minute, NightClock.RelaxStart, nil)
	cross(self, from, minute, NightClock.Call2, self.Call2)
	cross(self, from, minute, NightClock.SlotCStart, nil)
	cross(self, from, minute, NightClock.JudgingEnd, self.ResidualAlert)
	cross(self, from, minute, NightClock.ShiftEnd, self.ShiftEnded)

	for _, mark in NightClock.HourMarks do
		if from < mark and minute >= mark then self.HourStruck:Fire(mark // 60) end
	end
end

return Tracker
