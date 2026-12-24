--[[
	BatteryRules — 손전등 배터리 규칙(순수 함수, 서버·클라이언트 공용).
	정본(유니티): BatteryRules.cs, FlashlightPower.cs(SwapBlockCharge 등).
]]

local CoreData = require(script.Parent.Parent.Core.CoreData)
local F32 = require(script.Parent.Parent.Core.F32)
local SensingRules = require(script.Parent.Parent.Core.SensingRules)
local Vocabulary = require(script.Parent.Parent.Core.Vocabulary)

local B = CoreData.Battery -- 유니티 덤프(DT). 규칙 숫자는 여기서만 온다

local BatteryRules = {
	FullSeconds = B.FullSeconds, -- 켜 둔 동안만 닳는다
	PocketMax = B.PocketMax,
	SwapSeconds = B.SwapSeconds,
	SwapBlockCharge = 0.9, -- 이 이상이면 R 거부(연속 소모 방지)
	SwapKey = Enum.KeyCode.R,

	DimBelow = B.DimBelow,
	LowBelow = B.LowBelow, -- DT 390248
	DimIntensity = B.DimIntensity,
	DimRange = B.DimRange,
	LowBeamRange = B.LowBeamRange, -- DT 390016 비춤 판정 거리(위험 구간), m — stud 변환은 UnityFrame에서만
	FakeFlickerMinCharge = B.FakeFlickerMinCharge, -- 이보다 낮으면 연출의 「손전등 끊김」을 내지 않음
	UnlockedLockers = B.UnlockedLockers, -- 밤마다 푸는 잠긴 사물함
	RepeatShare = B.RepeatShare, -- 그 밤 이미 놓인 공간은 하나마다 몫에 곱한다
	MinUpright = B.MinUpright, -- 칸으로 쓰려면 몸통이 이만큼 서 있어야 한다(위 방향의 y 성분)
	Glint = B.Glint, -- 놓인 배터리의 반짝임·가까운 외곽선(DT Fx 421002, 거리는 m)
	StartCharge = B.StartCharge, -- 1일차 책상 손전등의 시작 충전량(DT 390256)
	DeskBatteries = B.DeskBatteries, -- 1일차 책상 위 예비 수
	Desk = B.Desk, -- 책상 물품의 외곽선 거리(m)·알림 시간·문구(DeskStarterKit)

	DryFlashSeconds = 0.2, -- 0%에서 켜기: 딱깍 + 희미한 빛
	DryFlashIntensity = 0.12 / 1.5, -- 유니티 세기 0.12 / 기본 1.5
	YellowColor = Color3.fromRGB(255, 196, 110),

	Text = {
		TooFull = "배터리가 아직 충분합니다 (%d%%)", -- DeskStarterKit.ShowStillCharged(지금 충전량)
		Blackout = "정전 중에는 배터리를 갈 수 없습니다",
		FlashlightReady = "[좌클릭] 손전등 켜기",
		Pickup = "[E] 배터리 줍기",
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
		return B.LowFlicker[1], B.LowFlicker[2]
	end
	return B.DimFlicker[1], B.DimFlicker[2]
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
	return math.clamp(math.ceil(charge * B.StatusCells - 1e-4), 1, B.StatusCells)
end

-- 놓인 배터리의 반짝임 크기(m)와 밝기(BatteryStash.GlintFor). lit: 손전등이 닿음, t: 그 배터리의 반짝 주기 안 시각(초), time: 흐르는 시각.
function BatteryRules.GlintFor(lit, t, time)
	local seconds = B.Glint.Seconds
	local twinkle = if t >= 0 and t < seconds then math.sin(t / seconds * math.pi) else 0
	if lit then
		local shimmer = 0.5 + 0.5 * math.sin(time * 11)
		return 0.014 + 0.022 * twinkle + 0.004 * shimmer, 2.4 + 2.6 * twinkle
	end
	return 0.02 * twinkle, 1.6 * twinkle
end

-- 태블릿 상태바 문자열(신호 표시 뒤에 손전등 칸 + 예비 수). 유니티처럼 칸은 늘 3개를 그린다.
function BatteryRules.StatusText(signal, charge, spare)
	local s = signal or ""
	if s ~= "" then
		s ..= "  "
	end
	local cells = BatteryRules.Cells(charge)
	for i = 1, 3 do
		s ..= if i <= cells then "■" else "□"
	end
	return if spare > 0 then s .. " +" .. spare else s
end

-- 배터리를 둘 수 있는 칸인지(upY: 몸통 위 방향의 y 성분)
function BatteryRules.Upright(upY)
	return F32.r(upY) >= F32.r(BatteryRules.MinUpright)
end

-- 일차별 값. 유니티 DesignData.Day처럼 표 밖의 날은 첫날·마지막 날로 본다.
local function ofDay(list, day)
	return list[math.clamp(day, 1, #list)]
end

-- 그날 칸에 놓는 배터리 수
function BatteryRules.PlacedOn(day)
	return ofDay(B.PlacedByDay, day)
end

-- 그날 책상에 손전등·예비를 놓는지
function BatteryRules.DeskOn(day)
	return ofDay(B.DeskByDay, day)
end

-- 공간 고르기 몫(space: SpaceId 번호). 1일차 도서관은 순찰 밖이라 0.
function BatteryRules.SpaceShare(space, day)
	if space == Vocabulary.SpaceId.Library and day <= 1 then
		return 0
	end
	return B.SpaceShare[Vocabulary.SpaceIdName[space]]
end

-- 한 밤 한 공간에 놓는 상한(공간 모름은 제한 없음)
function BatteryRules.MaxPerSpace(space)
	return B.MaxPerSpace[Vocabulary.SpaceIdName[space]] or math.huge
end

-- 다 닳은 손전등의 안내(DeskStarterKit.EmptyHintText). 다 닳지 않았으면 nil. player: 서버가 배터리 속성을 적어 두는 Player(서버·클라이언트가 같은 문구를 쓴다).
function BatteryRules.EmptyHint(player)
	if (player:GetAttribute("BatteryCharge") or 1) > 0 then
		return nil
	elseif player:GetAttribute("NoFlashlight") then
		return B.Desk.NoFlashlight
	elseif (player:GetAttribute("BatterySpare") or 0) > 0 then
		return B.Desk.EmptySwap
	elseif (player:GetAttribute("DeskBatteries") or 0) > 0 then
		return B.Desk.EmptyDesk
	end
	return if player:GetAttribute("BatteriesLeft") == 0 then B.Desk.EmptyNoneLeft else B.Desk.EmptySearch
end

-- R 교체 가능?(가능하면 nil, 아니면 이유 문구 또는 false). 순서는 FlashlightPower.Update → BeginSwap: 예비 없음은 맨 끝에 본다.
function BatteryRules.SwapRefusal(charge, spare, swapping, blocked)
	if swapping then
		return false
	end
	if blocked then
		return BatteryRules.Text.Blackout
	end
	if charge >= BatteryRules.SwapBlockCharge then
		return string.format(BatteryRules.Text.TooFull, math.round(charge * 100))
	end
	if spare <= 0 then
		return false
	end
	return nil
end

return BatteryRules
