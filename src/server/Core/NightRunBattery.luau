-- NightRun에 붙이는 부분: 손전등 배터리·놓인 자리·1일차 책상 물품(유니티 NightRun.Battery.cs).
-- NightRun.luau가 require(...)(NightRun)로 부른다. 칸 모으기·겉모습·줍기 요청은 BatteryStashService·DeskStarterService, 닳기·갈기는 BatteryService가 맡는다.
-- Battery·BatteryPlan·DeskKit은 스냅샷에 실린다. 재시작은 되돌린 뒤 충전량을 NightStartCharge까지 올린다(NightRun:RestartAfterCapture).
local BatteryPlan = require(script.Parent.BatteryPlan)
local DeskKit = require(script.Parent.DeskKit)
local FlashlightBattery = require(script.Parent.FlashlightBattery)
local NetCompat = require(game:GetService("ReplicatedStorage").Shared.Core.NetCompat)

return function(NightRun)
	function NightRun:_initBattery(seed)
		self.BatteryEnabled = false -- 게임 구동기(NightService)가 켠다. 꺼져 있으면 _resetBattery의 셋은 nil
		self._batterySeed = seed or os.time() % 100000
		self:_resetBattery()
	end

	-- 새 회차: 충전량·예비·어제 자리를 잊는다.
	function NightRun:_resetBattery()
		self.Battery = nil
		self.BatteryPlan = nil
		self.DeskKit = nil
		self.NightStartCharge = 1 -- 이 밤을 시작할 때의 충전량. 재시작은 이보다 낮아지지 않는다
		self._batteryYesterday = {}
	end

	-- 밤 편성 뒤(재시작 제외): 책상에 손전등이 있는 날은 0%, 그 밖에는 전날 충전량·예비를 이어받는다(전날이 없으면 100%·0).
	-- 빈 자리 계획의 칸은 서비스가 FillBatteryPlan으로 채운다.
	function NightRun:_beginBattery()
		if not self.BatteryEnabled then
			self.Battery, self.BatteryPlan, self.DeskKit = nil, nil, nil
			return
		end
		local previous = self.Battery
		self.Battery = FlashlightBattery.new()
		self.DeskKit = DeskKit.new(self.Day)
		if self.DeskKit.FlashlightOnDesk then self.Battery:StartEmpty() else self.Battery:CarryFrom(previous) end
		self.NightStartCharge = self.Battery.Charge
		self.BatteryPlan = BatteryPlan.new(self.Day, self._batteryYesterday, NetCompat.NetRandom.new(self._batterySeed * 31 + self.Day))
	end

	-- 개발자 모드: 1일차 책상 물품을 다시 놓는다(물품이 없는 날이면 false). 충전량은 그대로.
	function NightRun:DebugPlaceDesk()
		if self.BatteryPlan == nil or not self:IsNightActive() or not DeskKit.ForDay(self.Day) then return false end
		self.DeskKit = DeskKit.new(self.Day)
		return true
	end

	-- 손전등을 가졌는지. 책상에 놓인 동안만 false.
	function NightRun:HasFlashlight()
		return self.DeskKit == nil or not self.DeskKit.FlashlightOnDesk
	end

	function NightRun:PickUpFlashlight()
		return self.DeskKit ~= nil and not self:IsCaptured() and self.DeskKit:TakeFlashlight()
	end

	-- 책상 배터리를 하나 주머니에 넣는다. 없거나 주머니가 찼으면 false.
	function NightRun:TakeDeskBattery()
		if self.DeskKit == nil or self.Battery == nil or self:IsCaptured() or self.Battery:PocketFull() then return false end
		return self.DeskKit:TakeBattery() and self.Battery:TryPocket()
	end

	-- 맵의 칸으로 오늘 자리를 정한다(밤마다 한 번). 채웠으면 true.
	function NightRun:FillBatteryPlan(caches)
		local plan = self.BatteryPlan
		if plan == nil or plan.Filled then return false end
		plan:Fill(caches)
		self._batteryYesterday = table.clone(plan.Placed)
		return true
	end

	-- 그 칸의 배터리를 주머니에 넣는다. 없거나 주머니가 찼으면 false.
	function NightRun:TakeBattery(id)
		if self.BatteryPlan == nil or self.Battery == nil or self:IsCaptured() or self.Battery:PocketFull() then return false end
		return self.BatteryPlan:Take(id) and self.Battery:TryPocket()
	end
end
