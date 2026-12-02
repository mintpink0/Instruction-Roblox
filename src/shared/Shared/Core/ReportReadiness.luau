-- 점검 항목 하나의 보고 준비 상태(유니티 ReportReadiness, 순수 계산). 센서가 0.1초마다 먹인다.
-- 2m 안에서 1초 응시하면 켜지고(0.2초 이내 끊김은 연속) 2m 안에 있는 동안 유지된다. 벗어나면 처음부터.
-- 0.8m 안에서 0.3초 들여다보면 「가까이」를 한 번 알린다.
local SensingRules = require(script.Parent.SensingRules)
local F = require(script.Parent.F32).r

local S = SensingRules
local READY_AT = F(S.ReportGazeSeconds - F(1e-4))
local NEAR_AT = F(S.NearGazeSeconds - F(1e-4))

local ReportReadiness = {}
ReportReadiness.__index = ReportReadiness

function ReportReadiness.new()
	return setmetatable({Ready = false, _gaze = 0, _gap = 0, _nearGaze = 0}, ReportReadiness)
end

function ReportReadiness:GazeProgress()
	return math.clamp(F(self._gaze / S.ReportGazeSeconds), 0, 1)
end

function ReportReadiness:Reset()
	self.Ready = false
	self._gaze, self._gap, self._nearGaze = 0, 0, 0
end

-- 반환: 준비 상태가 바뀌었는지, 「가까이」가 이번 샘플에서 처음 성립했는지.
function ReportReadiness:Feed(distance, gazing, dt)
	local before = self.Ready
	if distance > S.ReportRange then
		self:Reset()
		return before ~= self.Ready, false
	end

	if gazing then
		self._gaze = F(self._gaze + F(dt + self._gap))
		self._gap = 0
	elseif self._gaze > 0 then
		self._gap = F(self._gap + dt)
		if self._gap > S.GazeGapSeconds then
			self._gaze = 0
			self._gap = 0
		end
	end

	if not self.Ready and self._gaze >= READY_AT then
		self.Ready = true
	end

	local nearTriggered = false
	if distance <= S.NearRange and gazing then
		local was = self._nearGaze
		self._nearGaze = F(self._nearGaze + dt)
		nearTriggered = was < NEAR_AT and self._nearGaze >= NEAR_AT
	elseif distance > S.NearRange then
		self._nearGaze = 0
	end

	return before ~= self.Ready, nearTriggered
end

return ReportReadiness
