local Shared = game:GetService("ReplicatedStorage").Shared
-- 경비실 책상 위 시작 물품(유니티 DeskKit): 손전등과 예비 배터리. 어느 날 놓는지는 DT Day_Table.Desk_Flashlight.
-- 재시작 스냅샷에 실린다 — 줍기 전으로 돌아가면 책상에 다시 놓인다. 밤과 잇는 것은 NightRunBattery, 줍기는 DeskStarterService.
local BatteryRules = require(Shared.Config.BatteryRules)

local DeskKit = {}
DeskKit.__index = DeskKit
DeskKit.Key = "desk.kit"

function DeskKit.ForDay(day) return BatteryRules.DeskOn(day) end

function DeskKit.new(day)
	local here = DeskKit.ForDay(day)
	return setmetatable({
		SnapshotKey = DeskKit.Key,
		FlashlightOnDesk = here, -- true인 동안 플레이어는 손전등을 켤 수 없다
		BatteryCount = if here then BatteryRules.DeskBatteries else 0,
	}, DeskKit)
end

function DeskKit:BatteryOnDesk() return self.BatteryCount > 0 end

-- 손전등을 집는다. 이미 없으면 false.
function DeskKit:TakeFlashlight()
	if not self.FlashlightOnDesk then return false end
	self.FlashlightOnDesk = false
	return true
end

-- 배터리 하나를 집는다. 남은 것이 없으면 false.
function DeskKit:TakeBattery()
	if self.BatteryCount <= 0 then return false end
	self.BatteryCount -= 1
	return true
end

function DeskKit:CaptureState() return { Flashlight = self.FlashlightOnDesk, Batteries = self.BatteryCount } end

function DeskKit:RestoreState(state)
	if state == nil then return end
	self.FlashlightOnDesk = state.Flashlight
	self.BatteryCount = state.Batteries
end

return DeskKit
