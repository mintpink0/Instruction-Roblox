-- 몸 계기의 판단 부분(유니티 BodyMeter의 TierOf · Boundaries · OnRestarted). 생존 수치 → 축마다 층(0~4)과 경계 신호.
-- 수치는 클라이언트에 보내지 않는다 — BodyService가 여기서 나온 층과 신호만 보낸다.
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local BodyRules = require(Shared.BodyRules)
local A = require(Shared.Vocabulary).FearAxis

local BodyWatch = {}
BodyWatch.__index = BodyWatch

BodyWatch.Senses = { A.Auditory, A.Illuminance, A.Layout }

function BodyWatch.new()
	return setmetatable({ _plan = nil, _known = false, _last = { 0, 0, 0 }, _crossed = { 0, 0, 0 }, _weakAxis = nil, _weakUntil = -1 }, BodyWatch)
end

-- 붙잡힌 밤을 다시 시작했다: 붙잡힌 축은 잠시 한 층 약하게. 넘었던 경계는 그 밤 동안 다시 내지 않는다.
function BodyWatch:OnRestarted(axis, now)
	self._weakAxis, self._weakUntil = axis, now + BodyRules.RestartWeakSeconds
	self._known = false
end

-- valueOf(axis) = 생존 수치, live = 밤 진행 중이고 붙잡히지 않음, plan = 그 밤의 점검 계획(바뀌면 새 밤).
-- 돌려줌: 층 셋(Senses 순서), 이번에 경계 신호를 낼 축 목록.
function BodyWatch:Sample(valueOf, live, plan, now)
	if plan ~= self._plan then
		self._plan, self._known = plan, false
		self._crossed = { 0, 0, 0 }
	end
	local tiers, signals = { 0, 0, 0 }, {}
	if not live then return tiers, signals end
	for i, axis in BodyWatch.Senses do
		local value = valueOf(axis)
		local tier = BodyRules.Tier(value)
		if axis == self._weakAxis and now < self._weakUntil then tier = BodyRules.Weakened(tier) end
		tiers[i] = tier
		if self._known then
			local bits = BodyRules.CrossedBoundaries(self._last[i], value, self._crossed[i])
			if bits ~= 0 then
				self._crossed[i] = bit32.bor(self._crossed[i], bits)
				table.insert(signals, axis)
			end
		else
			-- 이미 넘어 있는 경계는 낸 것으로 친다(밤 시작에 한꺼번에 울리지 않게).
			for b, boundary in BodyRules.Boundaries do
				if value >= boundary then self._crossed[i] = bit32.bor(self._crossed[i], bit32.lshift(1, b - 1)) end
			end
		end
		self._last[i] = value
	end
	self._known = true
	return tiers, signals
end

return BodyWatch
