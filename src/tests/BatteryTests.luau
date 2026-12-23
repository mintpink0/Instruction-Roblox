-- 손전등 배터리 Core 테스트(BT1). 유니티 Tests/EditMode/BatteryTests.cs 이식 + 골든(CoreGolden.inspection.battery).
-- NightRun을 거치는 유니티 테스트 3개(재시작 되돌리기·다음 밤 이월·배터리 꺼짐)는 밤 연결(BT4) 때 옮긴다. 여기서는 스냅샷 부품만 NightSnapshot 방식으로 확인한다.
-- 사용: require(ServerStorage.DevTools.BatteryTests).run()
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared, Server = RS.Shared, SSS.Core

local NetCompat = require(Shared.Core.NetCompat)
local SensingRules = require(Shared.Core.SensingRules)
local Rules = require(Shared.Config.BatteryRules)
local NightSnapshot = require(Server.NightSnapshot)
local FlashlightBattery = require(Server.FlashlightBattery)
local DeskKit = require(Server.DeskKit)
local BatteryPlan = require(Server.BatteryPlan)
local NightRun = require(Server.NightRun)
local MapData = require(Shared.MapData)
local BatterySpots = require(Shared.BatterySpots)
local Vocabulary = require(Shared.Core.Vocabulary)
local G = require(script.Parent.CoreGolden)

local pass, fail, lines = 0, 0, {}
local function check(name, ok, detail)
	if ok then
		pass += 1
	else
		fail += 1
		if #lines < 30 then table.insert(lines, "[실패] " .. name .. (if detail then " — " .. tostring(detail) else "")) end
	end
end
local function eq(name, got, want) check(name, got == want, `{got} (기대 {want})`) end

local function H(s)
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = ((h % 256) * 16777216 + h * 403) % 4294967296
	end
	return string.format("%06x", h % 16777216)
end
local function rng(seed) return NetCompat.NetRandom.new(seed) end
local function bit(v) return if v then 1 else 0 end

local function Caches(plain, lockers, starters)
	local list = {}
	for i = 0, plain - 1 do table.insert(list, BatteryPlan.Cache(`Interior/Corridors/Bookcase ({i})`, 1 + i * 0.1)) end
	for i = 0, lockers - 1 do table.insert(list, BatteryPlan.Cache(`Interior/Corridors/LockerA ({i})`, 1.5, true)) end
	for i = 0, (starters or 0) - 1 do table.insert(list, BatteryPlan.Cache(`Interior/Classroom01/Drawer ({i})`, 1, false, true)) end
	return list
end

local function suiteCharge()
	local b = FlashlightBattery.new()
	eq("완충 초", Rules.FullSeconds, 160)
	check("덜 닳음", not b:Drain(Rules.FullSeconds - 1) and b.Charge > 0)
	check("이번에 다 닳음", b:Drain(1.5) and b:IsEmpty())
	check("다시 알리지 않음", not b:Drain(5))

	b = FlashlightBattery.new()
	check("예비 없으면 못 갊", not b:Swap())
	check("주머니 둘까지", b:TryPocket() and b:TryPocket() and not b:TryPocket())
	b:Drain(Rules.FullSeconds * 0.7)
	check("갈기", b:Swap())
	eq("갈면 100%", b.Charge, 1)
	eq("예비 하나 남음", b.Spare, 1)
end

local function suiteRules()
	eq("30% 위 세기", Rules.IntensityScale(0.5), 1)
	check("30% 아래 약해짐", Rules.IntensityScale(0.15) < 1)
	eq("0% 세기", Rules.IntensityScale(0), Rules.DimIntensity)
	eq("0% 거리", Rules.RangeScale(0), Rules.DimRange)
	eq("11% 비춤", Rules.BeamRange(0.11), SensingRules.BeamRange)
	eq("9% 비춤", Rules.BeamRange(0.09), 5)
	eq("50% 깜빡임 없음", Rules.FlickerGap(0.5), nil)
	eq("20% 깜빡임", (Rules.FlickerGap(0.2)), 10)
	eq("5% 깜빡임", (Rules.FlickerGap(0.05)), 3)
	eq("0% 깜빡임 없음", Rules.FlickerGap(0), nil)

	eq("상태바 100%", Rules.StatusText("●●○", 1, 2), "●●○  ■■■ +2")
	eq("상태바 50%", Rules.StatusText("●●○", 0.5, 0), "●●○  ■■□")
	eq("상태바 5%", Rules.StatusText("●●○", 0.05, 0), "●●○  ■□□")
	eq("상태바 0%", Rules.StatusText("●●○", 0, 1), "●●○  □□□ +1")

	for day, want in { 4, 4, 4, 3, 3 } do eq(`놓는 수/{day}일차`, Rules.PlacedOn(day), want) end

	-- 유니티 씬 실측 회전(도). Quaternion.Euler(x, y, z)의 위 방향 y = cos(x)·cos(z).
	local function up(x, z) return math.cos(math.rad(x)) * math.cos(math.rad(z)) end
	for _, e in { { 0, 93 }, { 1, 96 }, { 19, 0 } } do check(`칸 아님/{e[1]},{e[2]}`, not Rules.Upright(up(e[1], e[2]))) end
	for _, e in { { 0, 12 }, { 0, 0 }, { 360, 1 } } do check(`칸/{e[1]},{e[2]}`, Rules.Upright(up(e[1], e[2]))) end
end

local function suitePlan()
	for seed = 0, 19 do
		local plan = BatteryPlan.new(1, nil, rng(seed))
		plan:Fill(Caches(12, 0, 1))
		eq(`1일차 수/씨앗 {seed}`, #plan.Placed, Rules.PlacedOn(1))
		check(`1일차 확정 칸/씨앗 {seed}`, table.find(plan.Placed, "Interior/Classroom01/Drawer (0)") ~= nil)
	end

	local caches = Caches(16, 0)
	local day2 = BatteryPlan.new(2, nil, rng(3))
	day2:Fill(caches)
	local day3 = BatteryPlan.new(3, day2.Placed, rng(4))
	day3:Fill(caches)
	eq("3일차 수", #day3.Placed, Rules.PlacedOn(3))
	for _, id in day3.Placed do check("전날 칸 피함", table.find(day2.Placed, id) == nil, id) end

	local plan = BatteryPlan.new(2, nil, rng(5))
	plan:Fill(Caches(0, 10))
	eq("푼 사물함 수", #plan.Unlocked, Rules.UnlockedLockers)
	eq("푼 사물함에만 놓임", #plan.Placed, Rules.UnlockedLockers)
	for _, id in plan.Placed do check("푼 사물함", table.find(plan.Unlocked, id) ~= nil, id) end

	plan = BatteryPlan.new(2, nil, rng(5))
	plan:Fill({})
	check("칸 없음", plan.Filled and #plan.Placed == 0 and plan:Remaining() == 0)
end

local function suiteDesk()
	local kit = DeskKit.new(1)
	check("1일차 손전등", kit.FlashlightOnDesk and kit:BatteryOnDesk())
	eq("1일차 배터리", kit.BatteryCount, 2)
	local snap = kit:CaptureState()
	check("손전등 한 번", kit:TakeFlashlight() and not kit:TakeFlashlight())
	check("배터리 둘", kit:TakeBattery() and kit:TakeBattery() and not kit:TakeBattery() and not kit:BatteryOnDesk())
	kit:RestoreState(snap)
	check("되돌리면 다시 놓임", kit.FlashlightOnDesk and kit.BatteryCount == 2)
	for day = 2, 5 do
		local k = DeskKit.new(day)
		check(`{day}일차 책상 빔`, not k.FlashlightOnDesk and not k:BatteryOnDesk())
	end
end

-- 세 부품이 NightSnapshot에 실리고 되돌아오는지(밤 연결 전이라 축·구간은 가짜).
local function suiteSnapshot()
	local battery, kit, plan = FlashlightBattery.new(), DeskKit.new(1), BatteryPlan.new(1, nil, rng(1))
	plan:Fill(Caches(8, 0, 1))
	battery:DebugSet(0.4, 1)
	local parts = { battery, kit, plan }
	local axes = { GetValue = function() return 0 end }
	local bands = { ReachedCopy = function() return { 0, 0, 0 } end }
	local snap = NightSnapshot.Take(1, 0, false, axes, bands, nil, parts)
	local first, charge = plan.Placed[1], battery.Charge
	check("스냅샷/줍기", plan:Take(first) and battery:TryPocket() and kit:TakeFlashlight())
	battery:Drain(500)
	snap:RestoreParts(parts)
	check("스냅샷/칸", plan:Holds(first) and plan:Remaining() == #plan.Placed)
	check("스냅샷/충전량·예비", battery.Charge == charge and battery.Spare == 1)
	check("스냅샷/책상", kit.FlashlightOnDesk)
	plan:Take(first)
	snap:RestoreParts(parts)
	check("스냅샷/두 번째 재시작", plan:Holds(first))
end

-- 유니티 nightduty_rbx_coregolden.cs 15절과 몰이 난수 호출 순서가 같아야 한다.
local function suiteGolden()
	local GB = G.inspection.battery
	for seed = 1, GB.n do
		local drv = rng(seed + 500)
		local caches = {}
		for i = 0, 3 + drv:Next(60) - 1 do
			local w = drv:Next(40) / 10
			local locker = drv:Next(4) == 0
			local starter = drv:Next(5) == 0
			table.insert(caches, BatteryPlan.Cache("a/c" .. i, w, locker, starter, drv:Next(9)))
		end
		local t, yesterday = {}, nil
		for d = 1, 5 do
			local plan = BatteryPlan.new(d, yesterday, rng(seed * 31 + d))
			plan:Fill(caches)
			plan:Fill(caches)
			yesterday = table.clone(plan.Placed)
			local snap = plan:CaptureState()
			local first = plan:Take(plan.Placed[1])
			local again = plan:Take(plan.Placed[1])
			local left = plan:Remaining()
			local text = plan:Report()
			plan:RestoreState(snap)
			table.insert(t, `{text}|{bit(first)}{bit(again)}|{left}>{plan:Remaining()}\n`)
		end
		local text = table.concat(t)
		check(`골든 자리/씨앗 {seed}`, H(text) == GB.h[seed], if seed <= #GB.head then string.gsub(text, "\n", " / ") .. " ≠ " .. GB.head[seed] else H(text))
	end

	for seed, want in GB.charge do
		local drv = rng(seed)
		local b = FlashlightBattery.new()
		local snap = b:CaptureState()
		local t = {}
		for _ = 1, 300 do
			local op = drv:Next(12)
			local arg = drv:Next(400)
			local r = "-"
			if op < 5 then r = bit(b:Drain(arg / 10))
			elseif op == 5 then r = bit(b:TryPocket())
			elseif op == 6 then r = bit(b:Swap())
			elseif op == 7 then b:RaiseTo(arg / 300)
			elseif op == 8 then b:DebugSet(arg / 300, arg % 5 - 1)
			elseif op == 9 then snap = b:CaptureState()
			elseif op == 10 then b:RestoreState(snap)
			elseif arg < 100 then b:StartEmpty()
			elseif arg < 200 then b:Refill()
			else
				local n = FlashlightBattery.new()
				n:CarryFrom(b)
				b = n
			end
			table.insert(t, `{op}{r}{math.floor(b.Charge * 1000000 + 0.5)},{b.Spare}{bit(b:IsEmpty())}{bit(b:PocketFull())};`)
		end
		local got = H(table.concat(t))
		check(`골든 충전/씨앗 {seed}`, got == want, got)
	end

	local function P4(x) return math.floor(x * 10000 + 0.5) end
	for i = 0, 100 do
		local c = i / 100
		local mn, mx = Rules.FlickerGap(c)
		eq(`골든 규칙/{i}%`, table.concat({ P4(Rules.IntensityScale(c)), P4(Rules.RangeScale(c)), P4(Rules.Yellowing(c)), P4(Rules.BeamRange(c)),
			P4(mn or 0), P4(mx or 0), Rules.Cells(c), Rules.StatusText("s", c, i % 3) }, ","), GB.rules[i + 1])
	end
end

-- BT2: 맵의 칸(MapData.BatteryCaches ↔ Openables)과 NightRun의 자리 계획·줍기, 반짝임 식.
local function suiteStash()
	local list, doors = {}, 0
	for _, c in MapData.BatteryCaches do
		if not c.Open then
			doors += 1
			check(`문 모델/{c.Id}`, BatterySpots.Model(c.Id) ~= nil)
		end
		check(`몸통/{c.Id}`, #BatterySpots.OwnBody(c.Id) >= (if c.Open then 1 else 2), #BatterySpots.OwnBody(c.Id))
		check(`공간/{c.Id}`, Vocabulary.SpaceId[c.Space] ~= nil)
		table.insert(list, BatteryPlan.Cache(c.Id, c.Weight, c.Locker, c.Starter, Vocabulary.SpaceId[c.Space]))
	end
	eq("칸 수", #list, 29)
	eq("문 있는 칸", doors, 17)

	local run = NightRun.new(nil, 7)
	run:BeginNight(1, function() return 0 end)
	check("꺼져 있으면 계획 없음", run.BatteryPlan == nil and not run:FillBatteryPlan(list) and not run:TakeBattery(list[1].Id, false))
	run.BatteryEnabled = true
	run:BeginNight(1, function() return 0 end)
	check("한 번만 채움", run:FillBatteryPlan(list) and not run:FillBatteryPlan(list))
	local first = run.BatteryPlan.Placed
	eq("1일차 놓인 수", #first, Rules.PlacedOn(1))
	check("주머니가 차면 못 집음", not run:TakeBattery(first[1], true) and run.BatteryPlan:Holds(first[1]))
	check("한 번만 집음", run:TakeBattery(first[1], false) and not run:TakeBattery(first[1], false))
	run:BeginNight(2, function() return 0 end)
	run:FillBatteryPlan(list)
	for _, id in run.BatteryPlan.Placed do check(`전날 칸을 피함/{id}`, table.find(first, id) == nil) end

	-- BT3: 책상 물품. 보통 밤에는 놓이지 않고, Dev로 놓은 1일차에만 손전등이 책상에 있다.
	check("2일차 책상 안 놓음", run:HasFlashlight() and not run:DebugPlaceDesk() and run.DeskKit == nil)
	check("책상 없음/줍기 거절", not run:PickUpFlashlight() and not run:TakeDeskBattery(false))
	run:BeginNight(1, function() return 0 end)
	check("보통 1일차는 손전등 있음", run:HasFlashlight() and run.DeskKit == nil)
	check("책상 놓음", run:DebugPlaceDesk() and not run:HasFlashlight())
	check("책상 손전등 한 번", run:PickUpFlashlight() and run:HasFlashlight() and not run:PickUpFlashlight())
	check("책상 배터리/주머니 참", not run:TakeDeskBattery(true) and run.DeskKit.BatteryCount == Rules.DeskBatteries)
	check("책상 배터리/둘", run:TakeDeskBattery(false) and run:TakeDeskBattery(false) and not run:TakeDeskBattery(false))
	run:BeginNight(2, function() return 0 end)
	check("다음 밤은 책상 빔", run.DeskKit == nil)

	local desk = MapData.DeskKit
	eq("책상 배터리 자리", #desk.Batteries, Rules.DeskBatteries)
	local template = game:GetService("ReplicatedStorage"):FindFirstChild("DeskFlashlight")
	check("책상 손전등 모양", template ~= nil and #template:GetChildren() == 2)

	-- 빈 손전등 안내(DeskStarterKit.EmptyHintText 순서)
	local who, D = Instance.new("Folder"), Rules.Desk
	local function hint(name, attrs, want)
		for k, v in attrs do who:SetAttribute(k, v) end
		eq("빈 안내/" .. name, Rules.EmptyHint(who), want)
	end
	hint("남음", { BatteryCharge = 0.01, NoFlashlight = true, BatterySpare = 1, DeskBatteries = 1, BatteriesLeft = 2 }, nil)
	hint("손전등 없음", { BatteryCharge = 0 }, D.NoFlashlight)
	hint("예비", { NoFlashlight = false }, D.EmptySwap)
	hint("책상", { BatterySpare = 0 }, D.EmptyDesk)
	hint("찾기", { DeskBatteries = 0 }, D.EmptySearch)
	hint("남은 것 없음", { BatteriesLeft = 0 }, D.EmptyNoneLeft)
	who:Destroy()

	local size, light = Rules.GlintFor(false, Rules.Glint.Seconds + 0.01, 0)
	check("반짝임 사이에는 꺼짐", size == 0 and light == 0)
	size, light = Rules.GlintFor(false, Rules.Glint.Seconds / 2, 0)
	check("반짝임 꼭대기", math.abs(size - 0.02) < 1e-6 and math.abs(light - 1.6) < 1e-6)
	check("비추면 늘 빛남", (Rules.GlintFor(true, 1, 0)) >= 0.014)
end

local BatteryTests = {}

function BatteryTests.run()
	pass, fail, lines = 0, 0, {}
	for _, s in { { "charge", suiteCharge }, { "rules", suiteRules }, { "plan", suitePlan }, { "desk", suiteDesk }, { "snapshot", suiteSnapshot }, { "golden", suiteGolden }, { "stash", suiteStash } } do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `BatteryTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return BatteryTests
