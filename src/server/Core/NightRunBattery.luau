-- NightRun에 붙이는 부분: 그 밤 배터리 자리(유니티 NightRun.Battery.cs의 BatteryPlan 쪽).
-- NightRun.luau가 require(...)(NightRun)로 부른다. 칸 모으기·겉모습·줍기 요청은 서비스 쪽이 맡는다(BatteryStashService).
-- 1일차 책상 물품(DeskKit)은 아직 Dev 명령(DebugPlaceDesk)으로만 놓는다. 보통 밤은 DeskKit이 nil이라 처음부터 손전등을 가졌다.
-- 아직 없음(BT4): 1일차에 책상 물품 놓기, 충전량·예비 이월(FlashlightBattery — 지금은 BatteryService가 든다), 스냅샷에 싣기(재시작해도 주운 칸은 빈 채로 남는다).
local BatteryPlan = require(script.Parent.BatteryPlan)
local DeskKit = require(script.Parent.DeskKit)
local NetCompat = require(game:GetService("ReplicatedStorage").Shared.Core.NetCompat)

return function(NightRun)
	function NightRun:_initBattery(seed)
		self.BatteryEnabled = false -- 게임 구동기(NightService)가 켠다. 꺼져 있으면 BatteryPlan은 nil
		self.BatteryPlan = nil
		self.DeskKit = nil
		self._batterySeed = seed or os.time() % 100000
		self._batteryYesterday = {}
	end

	-- 밤 편성 뒤(재시작 제외) 빈 자리 계획을 만든다. 칸은 서비스가 FillBatteryPlan으로 채운다.
	function NightRun:_beginBattery()
		self.BatteryPlan = if self.BatteryEnabled
			then BatteryPlan.new(self.Day, self._batteryYesterday, NetCompat.NetRandom.new(self._batterySeed * 31 + self.Day))
			else nil
		self.DeskKit = nil
	end

	-- 개발자 모드: 1일차 책상 물품을 지금 놓는다(물품이 없는 날이면 false).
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

	-- 책상 배터리를 하나 집는다. 주머니에 넣는 것은 부른 쪽이 한다(pocketFull이면 집지 않는다).
	function NightRun:TakeDeskBattery(pocketFull)
		return self.DeskKit ~= nil and not self:IsCaptured() and not pocketFull and self.DeskKit:TakeBattery()
	end

	-- 맵의 칸으로 오늘 자리를 정한다(밤마다 한 번). 채웠으면 true.
	function NightRun:FillBatteryPlan(caches)
		local plan = self.BatteryPlan
		if plan == nil or plan.Filled then return false end
		plan:Fill(caches)
		self._batteryYesterday = table.clone(plan.Placed)
		return true
	end

	-- 그 칸의 배터리를 집는다. 주머니에 넣는 것은 부른 쪽이 한다(pocketFull이면 집지 않는다).
	function NightRun:TakeBattery(id, pocketFull)
		if self.BatteryPlan == nil or self:IsCaptured() or pocketFull then return false end
		return self.BatteryPlan:Take(id)
	end
end
