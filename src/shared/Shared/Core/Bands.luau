-- 공포 축 값(0~100) ↔ 구간 원시 표(유니티 Bands). 래칫·일차 하한은 BandResolver가 맡는다.
local CoreData = require(script.Parent.CoreData)
local F32 = require(script.Parent.F32)
local Vocabulary = require(script.Parent.Vocabulary)

local B = CoreData.Bands
local Min, Max, Count = B.min, B.max, B.count
local lower, trust = table.clone(B.lower), table.clone(B.trustLower)
table.insert(lower, Max) -- 센티널
table.insert(trust, Max)
local TRUST = Vocabulary.FearAxis.Trust

local Bands = {Min = Min, Max = Max, Count = Count}

local function clampIndex(i)
	return math.clamp(i, 0, Count - 1)
end

local function ofTable(value, tbl)
	if value <= Min then return 0 end
	if value >= Max then return Count - 1 end
	for i = Count - 1, 1, -1 do
		if value >= tbl[i + 1] then return i end
	end
	return 0
end

function Bands.Of(value) return ofTable(value, lower) end
function Bands.OfTrust(value) return ofTable(value, trust) end
function Bands.OfAxis(axis, value)
	if axis == TRUST then return ofTable(value, trust) end
	return ofTable(value, lower)
end
function Bands.Higher(a, b) return if a >= b then a else b end
function Bands.LowerBound(band) return lower[clampIndex(band) + 1] end
function Bands.UpperBound(band) return lower[clampIndex(band) + 2] - 1 end
function Bands.TrustLowerBound(band) return trust[clampIndex(band) + 1] end

-- 구간 안 진행도 0..1(유니티 float).
function Bands.Progress(value, band)
	local lo = Bands.LowerBound(band)
	local up = Bands.UpperBound(band)
	local width = up - lo
	if width <= 0 then return if value >= up then 1 else 0 end
	if value <= lo then return 0 end
	if value >= up then return 1 end
	return F32.r((value - lo) / width)
end

return table.freeze(Bands)
