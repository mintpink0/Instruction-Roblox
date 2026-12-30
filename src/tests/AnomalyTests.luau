-- 점검 이상 [옮김]의 자리(AnomalyPlaces)와 센서의 플레이어별 숨김 테스트. 정본: 유니티 InspectionAnomalies.
-- 실행: require(game.ServerStorage.DevTools.AnomalyTests).run()  → {pass, fail, lines}
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local AnomalyData = require(SSS.Core.AnomalyData)
local AnomalyPlaces = require(SSS.Core.AnomalyPlaces)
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

local AnomalyTests = {}

function AnomalyTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { turn = suiteTurn, plant = suitePlant, chair = suiteChair, days = suiteDays } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류", false, err) end
	end
	table.insert(lines, 1, `AnomalyTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return AnomalyTests
