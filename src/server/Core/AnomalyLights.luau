-- 점검 이상 [빛]의 모습. 정본: 유니티 InspectionAnomalies(Glow · Mirror · Blind · AddFlicker · GlowFlasks). 자료는 AnomalyData.Lights(유니티 덤프). 판정과 무관하다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UnityFrame = require(ReplicatedStorage.Shared.UnityFrame)
local AnomalyData = require(script.Parent.AnomalyData)

local AnomalyLights = {}

-- 유니티 점광원은 거리 제곱으로 약해지고 Roblox 등은 가까이에서 세지지 않는다. 빛이 닿는 거리(Range)의 0.6배 지점에서의 유니티 밝기를 Brightness로 쓴다.
-- 0.6은 C-2 사진으로 정했다(2026-12-31, 1 m): 0.3 m 지점으로 두면 약해야 할 빛이 교실 전체를 밝힌다.
local GLOW_REFERENCE_RANGE = 0.6
-- 달빛은 창밖에서 바닥까지 4.1 m지만, 그 거리로 두면 바닥에 빛이 거의 안 보인다. 2.4 m(약 3배)는 L-2 사진으로 정했다(2026-12-31).
local MOON_REFERENCE_METERS = 2.4

local function brightness(intensity, meters) return intensity / (meters * meters) end

function AnomalyLights.Has(itemId) return AnomalyData.Lights[itemId] ~= nil end

-- { glow = 클라(OddLights)에 보낼 빛 하나, rolled = 말아 올린 블라인드(L-2만) }. seed = 깜빡임이 서로 어긋나게 하는 값.
function AnomalyLights.Look(itemId, band, seed)
	local d = AnomalyData.Lights[itemId]
	if not d then return nil end
	band = math.clamp(band, 1, 4)
	if d.Moon then
		local m = d.Moon
		return {
			glow = { at = m.From, to = m.To, angle = m.Angle, color = m.Color, range = m.Range, brightness = brightness(m.Intensity[band], MOON_REFERENCE_METERS) },
			rolled = d.Rolled,
		}
	end
	local l = d.Light
	return {
		glow = {
			at = l.At, color = l.Color, range = l.Range, brightness = brightness(l.Intensity[band], UnityFrame.ToMeters(l.Range) * GLOW_REFERENCE_RANGE),
			hz = AnomalyData.FlickerHz[band], seed = seed, dots = d.Dots, tube = d.Tube,
			-- 유리 발광(S-5): 더해지는 밝기를 덧씌우는 막의 진하기로 바꾼다(세질수록 1에 가까워짐)
			glass = d.Emission and { alpha = 1 - math.exp(-d.Emission[band]) },
		},
	}
end

return AnomalyLights
