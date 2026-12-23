local Shared = game:GetService("ReplicatedStorage").Shared
-- 손전등 배터리 상태(유니티 FlashlightBattery): 충전량(0~1)과 주머니의 예비. 재시작 스냅샷에 실린다.
-- 규칙 값은 Shared.Config.BatteryRules. 밤마다 NightRunBattery가 만들고, BatteryService가 닳게 하고 Player 속성으로 내려준다.
local BatteryRules = require(Shared.Config.BatteryRules)
local F32 = require(Shared.Core.F32)

local FlashlightBattery = {}
FlashlightBattery.__index = FlashlightBattery
FlashlightBattery.Key = "flashlight.battery"

function FlashlightBattery.new()
	return setmetatable({ SnapshotKey = FlashlightBattery.Key, Charge = 1, Spare = 0 }, FlashlightBattery)
end

function FlashlightBattery:IsEmpty() return self.Charge <= 0 end
function FlashlightBattery:PocketFull() return self.Spare >= BatteryRules.PocketMax end

-- 켜 둔 시간만큼 닳게 한다. 이번에 막 다 닳았으면 true(손전등을 끌 때다).
function FlashlightBattery:Drain(seconds)
	if seconds <= 0 or self.Charge <= 0 then return false end
	self.Charge = F32.r(self.Charge - F32.r(F32.r(seconds) / BatteryRules.FullSeconds))
	if self.Charge > 0 then return false end
	self.Charge = 0
	return true
end

-- 예비 하나를 주머니에 넣는다. 가득 찼으면 false.
function FlashlightBattery:TryPocket()
	if self:PocketFull() then return false end
	self.Spare += 1
	return true
end

-- 예비로 갈아 끼운다(남은 양은 버린다). 예비가 없으면 false.
function FlashlightBattery:Swap()
	if self.Spare <= 0 then return false end
	self.Spare -= 1
	self.Charge = 1
	return true
end

-- 1일차 책상 손전등의 시작 충전량(DT 390256).
function FlashlightBattery:StartEmpty() self.Charge = F32.r(BatteryRules.StartCharge) end

-- 전날 충전량·예비를 그대로 이어받는다.
function FlashlightBattery:CarryFrom(previous)
	if previous == nil then return end
	self.Charge = previous.Charge
	self.Spare = previous.Spare
end

-- 충전량을 적어도 이만큼으로(이미 더 많으면 그대로) — 밤 재시작용.
function FlashlightBattery:RaiseTo(charge)
	charge = F32.r(charge)
	if charge > self.Charge then self.Charge = math.clamp(charge, 0, 1) end
end

function FlashlightBattery:Refill() self.Charge = 1 end

function FlashlightBattery:DebugSet(charge, spare)
	self.Charge = math.clamp(F32.r(charge), 0, 1)
	self.Spare = math.clamp(spare, 0, BatteryRules.PocketMax)
end

function FlashlightBattery:CaptureState() return { Charge = self.Charge, Spare = self.Spare } end

function FlashlightBattery:RestoreState(state)
	if state == nil then return end
	self.Charge = state.Charge
	self.Spare = state.Spare
end

return FlashlightBattery
