-- 고정 몹(복도 끝 인체 모형·사람 나무)을 이어서 바라본 시간만 센다(유니티 FixedMobStare). 모형의 목 꺾임이 읽는다.
-- 축을 올려 붙잡던 부분은 유니티에서 빠졌다(92·104차, Punishes가 늘 거짓) — 옮기지 않는다.
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local FinalCues = require(Shared.FinalCues)
local F = require(Shared.F32).r

local FixedMobStare = {}
FixedMobStare.__index = FixedMobStare
FixedMobStare.LookAwayTolerance = 0.3 -- 이보다 짧게 빗나간 시선은 끊김으로 보지 않는다(초)

function FixedMobStare.new()
	local self = setmetatable({}, FixedMobStare)
	self:Reset()
	return self
end

-- 처음부터(새 밤·재시작·시선을 뗐을 때).
function FixedMobStare:Reset()
	self.Seconds, self.TargetId, self._away = 0, "", 0
end

function FixedMobStare.IsFixedMob(id)
	return id == FinalCues.HallFigureTarget or id == FinalCues.H1Object
end

-- 응시 샘플 하나(gazeId = 화면 가운데 대상, dt = 샘플 시간).
function FixedMobStare:Observe(gazeId, dt)
	if dt <= 0 then return end
	if not FixedMobStare.IsFixedMob(gazeId) then
		if self.TargetId == "" then return end
		self._away = F(self._away + dt)
		if self._away + 1e-4 >= FixedMobStare.LookAwayTolerance then self:Reset() end
		return
	end
	if gazeId ~= self.TargetId then
		self.TargetId, self.Seconds = gazeId, 0
	end
	self._away = 0
	self.Seconds = F(self.Seconds + F(dt))
end

return FixedMobStare
