-- 점검 이상 [옮김]의 자리(AnomalyPlaces) · [빛]의 모습(AnomalyLights)과 센서의 플레이어별 숨김 테스트. 정본: 유니티 InspectionAnomalies.
-- 실행: require(game.ServerStorage.DevTools.AnomalyTests).run()  → {pass, fail, lines}
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local AnomalyData = require(SSS.Core.AnomalyData)
local AnomalyPlaces = require(SSS.Core.AnomalyPlaces)
local AnomalyLights = require(SSS.Core.AnomalyLights)
local OddLights = require(game:GetService("StarterPlayer").StarterPlayerScripts.Controllers.OddLights)
local InspectionCatalog = require(RS.Shared.Core.InspectionCatalog)

local TORSO, PLANT, CHAIR = "135012", "135007", "135022"
local Plant = AnomalyPlaces.Plant

local pass, fail, lines = 0, 0, {}
local function check(name, ok, detail)
	if ok then
		pass += 1
	else
		fail += 1
		if #lines < 30 then table.insert(lines, "[실패] " .. name .. (if detail then " — " .. tostring(detail) else "")) end
	end
end
local function near(name, a, b) check(name, (a - b).Magnitude < 0.01, `{a} (기대 {b})`) end

local function fixed(v) return AnomalyPlaces.new(function(n) return math.min(v, n - 1) end) end

local function suiteTurn()
	local d, places = AnomalyData.Items[TORSO], fixed(0)
	local last = 0
	for band = 1, 4 do
		local move = places:Pick(TORSO, 2, band).Move
		near("S-1 제자리에서 돈다 " .. band, move * d.Pivot, d.Pivot)
		near("S-1 똑바로 서 있다 " .. band, move.UpVector, Vector3.yAxis)
		local angle = math.deg(math.acos(math.clamp(move.LookVector:Dot(-Vector3.zAxis), -1, 1)))
		check("S-1 구간이 오르면 더 돈다 " .. band, angle > last + 1, angle)
		last = angle
	end
	check("S-1 4구간은 등을 돌린다", math.abs(last - 180) < 0.1, last)
end

local function suitePlant()
	local d = AnomalyData.Items[PLANT]
	check("C-1 1일차는 천장", fixed(0):PlantPlace(1) == Plant.Ceiling and fixed(2):PlantPlace(1) == Plant.Ceiling)
	local ceiling = fixed(1):Pick(PLANT, 2, 1)
	near("C-1 천장: 거꾸로", ceiling.Move.UpVector, -Vector3.yAxis)
	near("C-1 천장: 자리", ceiling.Move * d.Pivot, d.Ceiling.To)
	check("C-1 천장: 끈이 있다", ceiling.Rope ~= nil)
	local wall = fixed(2):Pick(PLANT, 2, 1)
	near("C-1 벽: 옆으로(교실 안쪽을 향함)", wall.Move.UpVector, -Vector3.xAxis)
	check("C-1 벽: 끈이 없다", wall.Rope == nil)
	for band = 1, 4 do
		local desk = fixed(0):Pick(PLANT, 2, band)
		near("C-1 책상: 똑바로 " .. band, desk.Move.UpVector, Vector3.yAxis)
		near("C-1 책상: 자리 " .. band, desk.Move * d.Pivot, d.Desks[1])
	end
end

local function suiteChair()
	local d = AnomalyData.Items[CHAIR]
	for band = 1, 4 do
		near("L-1 빠진 자리 " .. band, fixed(0):Pick(CHAIR, 2, band).Move * d.Pivot, d.Pulled[band].To)
	end
	near("L-1 빈자리의 끝", fixed(999):Pick(CHAIR, 2, 1).Move * d.Pivot, d.Spots[#d.Spots].To)
end

local function suiteDays()
	local n = 0
	local places = AnomalyPlaces.new(function(count)
		n += 1
		return n % count
	end)
	for _, id in { PLANT, CHAIR } do
		local first = places:Pick(id, 3, 2).Move
		check("같은 날은 같은 자리 " .. id, places:Pick(id, 3, 2).Move == first)
		check("다른 날은 다시 고른다 " .. id, places:Pick(id, 4, 2).Move ~= first)
	end
	check("옮김이 없는 항목은 nil", places:Pick("135003", 2, 1) == nil)
	for id in AnomalyData.Items do
		check("자료의 항목은 [옮김] 틀 " .. id, InspectionCatalog.Find(id) ~= nil)
	end
end

local function suiteLights()
	local ids = { "135001", "135008", "135013", "135020", "135023" }
	local n = 0
	for id in AnomalyData.Lights do
		n += 1
		check("빛 항목은 옮김 항목과 겹치지 않는다 " .. id, AnomalyData.Items[id] == nil)
	end
	check("빛 항목 수", n == #ids, n)
	check("후광 링은 꺼져 있다(켜지면 링을 옮겨야 한다)", AnomalyData.HaloRing == false)
	for _, id in ids do
		local last = 0
		for band = 1, 4 do
			local glow = AnomalyLights.Look(id, band, 7).glow
			check(`빛 구간이 오르면 세진다 {id} {band}`, glow.brightness > last, glow.brightness)
			last = glow.brightness
			check(`깜빡임은 달빛만 없다 {id} {band}`, (glow.hz == nil) == (id == "135023"))
		end
		check("말린 블라인드는 L-2만 " .. id, (AnomalyLights.Look(id, 1, 7).rolled ~= nil) == (id == "135023"))
	end
	local mirror = AnomalyLights.Look("135020", 1, 7).glow
	check("S-2는 빛점 둘", #AnomalyLights.Look("135013", 1, 7).glow.dots == 2)
	check("T-3은 등 막대, 빛점 없음", mirror.tube ~= nil and mirror.dots == nil)
	check("빛이 없는 항목은 nil", AnomalyLights.Look(TORSO, 1, 7) == nil)

	-- 깜빡임: 유니티 PerlinNoise에서 잰 비율(꺼짐 0.158 · 반 0.101)과 같다
	local random, off, half, count = Random.new(1), 0, 0, 50000
	for _ = 1, count do
		local k = OddLights.Flicker(random:NextNumber(0, 500), 1, random:NextNumber(0, 100))
		if k == 0.04 then off += 1 elseif k == 0.45 then half += 1 end
	end
	check("깜빡임 꺼지는 비율", math.abs(off / count - 0.158) < 0.01, off / count)
	check("깜빡임 반만 켜지는 비율", math.abs(half / count - 0.101) < 0.01, half / count)
end

local AnomalyTests = {}

function AnomalyTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { turn = suiteTurn, plant = suitePlant, chair = suiteChair, days = suiteDays, lights = suiteLights } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류", false, err) end
	end
	table.insert(lines, 1, `AnomalyTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return AnomalyTests
