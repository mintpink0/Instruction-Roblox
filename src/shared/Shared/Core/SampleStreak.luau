-- 샘플 연속 시간(틈 허용). 응시·비춤·시청 샘플을 이어 붙인다(유니티 SampleStreak, FinalJudges.cs 144~178줄).
-- 누적은 float32다 — 0.1초 샘플로 3.0초 같은 문턱을 넘는 순간이 유니티와 어긋나지 않게 F32.r로 맞춘다.
local F32 = require(script.Parent.F32)
local F = F32.r

local SampleStreak = {}
SampleStreak.__index = SampleStreak

function SampleStreak.new()
	return setmetatable({_run = 0, _gap = 0}, SampleStreak)
end

-- 이어진 시간(초).
function SampleStreak:Seconds()
	return self._run
end

-- 샘플 하나. hit이면 이어 붙이고, 아니면 틈이 gapTolerance를 넘을 때 끊는다. 이어진 시간을 돌려준다.
function SampleStreak:Feed(hit, dt, gapTolerance)
	dt = F(dt)
	if hit then
		self._run = F(self._run + dt)
		self._gap = 0
	else
		self._gap = F(self._gap + dt)
		if self._gap > gapTolerance then self._run = 0 end
	end
	return self._run
end

function SampleStreak:Clear()
	self._run = 0
	self._gap = 0
end

return SampleStreak
