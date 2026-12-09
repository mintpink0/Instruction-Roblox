--[[
	BatteryRules — 손전등 배터리 규칙(순수 함수, 서버·클라이언트 공용).
	정본(유니티): BatteryRules.cs, FlashlightPower.cs(SwapBlockCharge 등).
]]

local CoreData = require(script.Parent.Parent.Core.CoreData)
local F32 = require(script.Parent.Parent.Core.F32)
local SensingRules = require(script.Parent.Parent.Core.SensingRules)

local BatteryRules = {
	FullSeconds = 160, -- 켜 둔 동안만 닳는다
	PocketMax = 2,
	SwapSeconds = 1.2,
	SwapBlockCharge = 0.9, -- 이 이상이면 R 거부(연속 소모 방지)
	SwapKey = Enum.KeyCode.R,

	DimBelow = 0.30,
	LowBelow = CoreData.Battery.LowBelow, -- DT 390248
	DimIntensity = 0.45,
	DimRange = 0.60,
	LowBeamRange = CoreData.Battery.LowBeamRange, -- DT 390016 비춤 판정 거리(위험 구간), m — stud 변환은 UnityFrame에서만
	FakeFlickerMinCharge = 0.5, -- 이보다 낮으면 연출의 「손전등 끊김」을 내지 않음
	UnlockedLockers = 3,

	DryFlashSeconds = 0.2, -- 0%에서 켜기: 딱깍 + 희미한 빛
	DryFlashIntensity = 0.12 / 1.5, -- 유니티 세기 0.12 / 기본 1.5
	YellowColor = Color3.fromRGB(255, 196, 110),

	Text = {
		TooFull = "아직 충분하다",
		Blackout = "정전 중에는 배터리를 갈 수 없습니다",
		Empty = "손전등 배터리가 비었습니다 — 서랍·사물함·책장·탁자에서 배터리를 찾으십시오 (경비실 지도에 표시)",
		EmptyNoneLeft = "손전등 배터리가 비었습니다 — 오늘 밤 남은 배터리가 없습니다",
		PocketFull = "예비 배터리가 가득 찼습니다",
	},
}

local function clamp01(v)
	return math.clamp(v, 0, 1)
end

local function scale(charge, floor)
	if charge >= BatteryRules.DimBelow then
		return 1
	end
	local k = clamp01(charge / BatteryRules.DimBelow)
	return floor + (1 - floor) * k
end

function BatteryRules.IntensityScale(charge)
	return scale(charge, BatteryRules.DimIntensity)
end

function BatteryRules.RangeScale(charge)
	return scale(charge, BatteryRules.DimRange)
end

-- 0(흰빛)~1(누런 빛)
function BatteryRules.Yellowing(charge)
	if charge >= BatteryRules.DimBelow then
		return 0
	end
	return 1 - clamp01(charge / BatteryRules.DimBelow)
end

-- 깜빡임 간격(초). 없으면 nil
function BatteryRules.FlickerGap(charge)
	if charge <= 0 or charge >= BatteryRules.DimBelow then
		return nil
	elseif charge < BatteryRules.LowBelow then
		return 3, 6
	end
	return 10, 20
end

-- 비춤 판정 거리(m). 유니티 NightRun.BeamRange + BatteryRules.BeamRange:
-- 배터리 상태가 없으면(charge nil, 밤 전) 기본 사거리, 위험 구간(엄격한 <)이면 LowBeamRange.
function BatteryRules.BeamRange(charge)
	if charge ~= nil and F32.r(charge) < F32.r(BatteryRules.LowBelow) then
		return F32.r(BatteryRules.LowBeamRange)
	end
	return SensingRules.BeamRange
end

-- HUD 칸 수(0~3)
function BatteryRules.Cells(charge)
	if charge <= 0 then
		return 0
	end
	return math.clamp(math.ceil(charge * 3 - 1e-4), 1, 3)
end

-- R 교체 가능? (가능하면 nil, 아니면 이유 문구 또는 false)
function BatteryRules.SwapRefusal(charge, spare, swapping, blocked)
	if swapping or spare <= 0 then
		return false
	end
	if blocked then
		return BatteryRules.Text.Blackout
	end
	if charge >= BatteryRules.SwapBlockCharge then
		return BatteryRules.Text.TooFull
	end
	return nil
end

return BatteryRules
