-- NightRun에 붙이는 부분: 그 밤 배터리 자리(유니티 NightRun.Battery.cs의 BatteryPlan 쪽).
-- NightRun.luau가 require(...)(NightRun)로 부른다. 칸 모으기·겉모습·줍기 요청은 서비스 쪽이 맡는다(BatteryStashService).
-- 아직 없음(BT3·BT4): 책상 물품(DeskKit), 충전량·예비 이월(FlashlightBattery — 지금은 BatteryService가 든다), 스냅샷에 싣기(재시작해도 주운 칸은 빈 채로 남는다).
local BatteryPlan = require(script.Parent.BatteryPlan)
local NetCompat = require(game:GetService("ReplicatedStorage").Shared.Core.NetCompat)

return function(NightRun)
	function NightRun:_initBattery(seed)
		self.BatteryEnabled = false -- 게임 구동기(NightService)가 켠다. 꺼져 있으면 BatteryPlan은 nil
		self.BatteryPlan = nil
		self._batterySeed = seed or os.time() % 100000
		self._batteryYesterday = {}
	end

	-- 밤 편성 뒤(재시작 제외) 빈 자리 계획을 만든다. 칸은 서비스가 FillBatteryPlan으로 채운다.
	function NightRun:_beginBattery()
		self.BatteryPlan = if self.BatteryEnabled
			then BatteryPlan.new(self.Day, self._batteryYesterday, NetCompat.NetRandom.new(self._batterySeed * 31 + self.Day))
			else nil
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
