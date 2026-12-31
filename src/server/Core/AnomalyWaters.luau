-- 점검 이상 [켬]의 물(H-2 식수대 · T-1 변기)의 모습. 정본: 유니티 InspectionAnomalies.FountainEvent · ToiletBowls.Blood. 자료는 AnomalyData.Waters(유니티 덤프). 판정과 무관하다.
local AnomalyData = require(script.Parent.AnomalyData)

local AnomalyWaters = {}

function AnomalyWaters.Has(itemId) return AnomalyData.Waters[itemId] ~= nil end

-- 클라(OddWater)에 보낼 물 하나. key = 같은 물인지 가리는 뜻 없는 번호. 웅덩이는 구간이 오를수록 길어지고, 변기는 구간과 상관없이 같다.
function AnomalyWaters.Look(itemId, band, key)
	local d = AnomalyData.Waters[itemId]
	if not d then return nil end
	local spec = table.clone(d)
	spec.Mesh, spec.PropAt, spec.Puddles = nil, nil, nil
	spec.Key = key
	if d.Puddles then spec.Puddle = d.Puddles[math.clamp(band, 1, 4)] end
	return spec
end

return AnomalyWaters
