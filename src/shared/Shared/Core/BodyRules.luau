-- 몸 계기 규칙(유니티 BodyRules). 층 0~4. 화면 쪽은 이 규칙만 읽는다.
local CoreData = require(script.Parent.CoreData)
local F32 = require(script.Parent.F32)

local B = CoreData.Body
local F = F32.r
local BodyRules = {
	TierFloors = B.TierFloors,
	Boundaries = B.Boundaries,
	RestartWeakSeconds = F(B.RestartWeakSeconds),
	BlinkSeconds = F(B.BlinkSeconds),
	SlowBlinkSeconds = F(B.SlowBlinkSeconds),
}

local function row(tier)
	if tier >= 1 and tier <= 4 then return B.Tiers[tier + 1] end
	return nil
end

function BodyRules.Tier(value)
	local tier = 0
	for i, floor in B.TierFloors do
		if value >= floor then tier = i end
	end
	return tier
end

function BodyRules.Weakened(tier) return math.max(0, tier - 1) end

-- before → after로 오르며 처음 넘은 경계의 비트(1 = 70, 2 = 85).
function BodyRules.CrossedBoundaries(before, after, alreadyCrossed)
	local bits = 0
	for i, boundary in B.Boundaries do
		local bit = bit32.lshift(1, i - 1)
		if bit32.band(alreadyCrossed, bit) == 0 and before < boundary and after >= boundary then
			bits = bit32.bor(bits, bit)
		end
	end
	return bits
end

function BodyRules.HeartRate(tier) local r = row(tier); return if r then r.HeartRate else 0 end
function BodyRules.EarPressure(tier) return tier >= B.EarPressureFrom end
function BodyRules.Tinnitus(tier) return tier >= B.TinnitusFrom end
function BodyRules.PulseShake(tier) return tier >= B.PulseShakeFrom end
function BodyRules.BreathInterval(tier) local r = row(tier); return if r then r.BreathInterval else 0 end
function BodyRules.EchoCount(tier) local r = row(tier); return if r then r.EchoCount else 0 end
function BodyRules.EchoSpread(tier) local r = row(math.min(tier, 4)); return if r then r.EchoSpread else 1 end
function BodyRules.EchoLate(tier) return tier >= B.EchoLateFrom end

function BodyRules.BlinkGap(tier)
	local r = row(tier)
	if r then return r.BlinkMin, r.BlinkMax end
	return 0, 0
end

local F04, F06 = F(0.4), F(0.6)
function BodyRules.BlinkCover(t)
	if t <= 0 or t >= 1 then return 0 end
	if t < F04 then return F(t / F04) end
	if t < F06 then return 1 end
	return F(F(1 - t) / F04)
end

return table.freeze(BodyRules)
