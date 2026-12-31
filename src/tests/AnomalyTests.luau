-- 점검 이상 [옮김]의 자리(AnomalyPlaces) · [빛]의 모습(AnomalyLights)과 센서의 플레이어별 숨김 테스트. 정본: 유니티 InspectionAnomalies.
-- 실행: require(game.ServerStorage.DevTools.AnomalyTests).run()  → {pass, fail, lines}
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local AnomalyData = require(SSS.Core.AnomalyData)
local AnomalyPlaces = require(SSS.Core.AnomalyPlaces)
local AnomalyLights = require(SSS.Core.AnomalyLights)
local AnomalyWaters = require(SSS.Core.AnomalyWaters)
local KickAim = require(SSS.Core.KickAim)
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

-- 옮긴 뒤의 메시 상자(축 정렬) 아래·가운데
local function movedBox(part, move)
	local cf, h = move * part.CFrame, part.Size / 2
	local function reach(axis) return math.abs(cf.RightVector:Dot(axis)) * h.X + math.abs(cf.UpVector:Dot(axis)) * h.Y + math.abs(cf.LookVector:Dot(axis)) * h.Z end
	return cf.Position, cf.Position.Y - reach(Vector3.yAxis), reach(Vector3.yAxis) * 2
end

local function propAt(id, at)
	local best, bestD = nil, 1.5
	for _, p in workspace.RobloxTest_Map:GetDescendants() do
		if p:IsA("MeshPart") and string.find(p.Name, AnomalyData.Items[id].Mesh, 1, true) and (p.Position - at).Magnitude < bestD then
			best, bestD = p, (p.Position - at).Magnitude
		end
	end
	return best
end

local function suiteFallen()
	local judges = workspace.RobloxTest_Map.JudgeTargets
	local function judgeAt(id) return judges["JT_" .. InspectionCatalog.Find(id).TargetId].Position end
	for _, id in { "135010", "135021" } do -- C-4 시계 · T-5 수건: 벽 아래 바닥에 눕는다
		local part = propAt(id, judgeAt(id))
		local at, bottom = movedBox(part, fixed(0):Pick(id, 2, 1).Move)
		check("떨어져 있다 " .. id, at.Y < part.Position.Y - 4, at)
		check("바닥에 닿아 있다(1층 바닥 5.36) " .. id, bottom > 5.3 and bottom < 5.8, bottom)
		check("구간과 무관하게 한 자리 " .. id, fixed(0):Pick(id, 2, 1).Move == fixed(0):Pick(id, 5, 4).Move)
	end
	local can = propAt("135024", judgeAt("135024")) -- L-5: 누워 있던 것이 선다
	local at, bottom, height = movedBox(can, fixed(0):Pick("135024", 2, 1).Move)
	check("L-5 바닥에 선다", bottom > 5.1 and bottom < 5.5, bottom)
	check("L-5 높이가 원통 길이", math.abs(height - can.Size.Y) < 0.05, height)
	check("L-5 제자리", ((at - can.Position) * Vector3.new(1, 0, 1)).Magnitude < 0.1, at)
	local plant, falls = propAt("135027", judgeAt("135027")), AnomalyData.Items["135027"].Falls -- K-3: 트인 쪽으로 눕는다
	for i = 1, #falls do
		local _, low, tall = movedBox(plant, fixed(i - 1):Pick("135027", 2, 1).Move)
		check("K-3 바닥에 눕는다 " .. i, low > 5.3 and low < 5.5 and tall < 4,`{low} {tall}`)
	end
	check("K-3 쪽마다 다르다", fixed(0):Pick("135027", 2, 1).Move ~= fixed(9):Pick("135027", 2, 1).Move)
end

local function suiteTurnedChairs()
	local d = AnomalyData.Items["135011"]
	for band, degrees in { 135, 180, 180, 180 } do
		local move = fixed(0):Pick("135011", 2, band).Move
		near("C-5 제자리에서 돈다 " .. band, move * d.Pivot, d.Pivot)
		near("C-5 각도 " .. band, Vector3.new(math.deg(math.acos(math.clamp(move.LookVector:Dot(-Vector3.zAxis), -1, 1)))), Vector3.new(degrees))
	end
	for i, chair in AnomalyData.Items["135026"].Chairs do
		local pick = fixed(i - 1):Pick("135026", 2, 1)
		check("K-2 그날 하나 " .. i, pick.Chair == i, pick.Chair)
		near("K-2 제자리에서 돈다 " .. i, pick.Move * chair.Pivot, chair.Pivot)
		check("K-2 의자가 자리에 있다 " .. i, propAt("135026", chair.PropAt) ~= nil)
	end
end

local function suiteSides()
	local judges = workspace.RobloxTest_Map.JudgeTargets
	local function judgeAt(id) return judges["JT_" .. InspectionCatalog.Find(id).TargetId].Position end
	local map, bench = propAt("135017", judgeAt("135017")), propAt("135006", judgeAt("135006"))
	for side = 0, 1 do
		for band, degrees in { 35, 90, 150, 180 } do -- S-6: 벽에 붙은 채 가운데 둘레로 기운다
			local move = fixed(side):Pick("135017", 2, band).Move
			near(`S-6 제자리 {side} {band}`, move * map.Position, map.Position)
			near(`S-6 벽 법선은 그대로 {side} {band}`, move.LookVector, -Vector3.zAxis)
			check(`S-6 각도 {side} {band}`, math.abs(math.deg(math.acos(math.clamp(move.UpVector.Y, -1, 1))) - degrees) < 0.1, move.UpVector)
		end
		for band, degrees in { 25, 40, 55, 70 } do -- H-6: 한쪽 끝을 축으로 돈다
			local move = fixed(side):Pick("135006", 2, band).Move
			near(`H-6 똑바로 {side} {band}`, move.UpVector, Vector3.yAxis)
			check(`H-6 각도 {side} {band}`, math.abs(math.deg(math.acos(math.clamp(move.LookVector:Dot(-Vector3.zAxis), -1, 1))) - degrees) < 0.1, move.LookVector)
			check(`H-6 바닥 높이는 그대로 {side} {band}`, math.abs((move * bench.Position).Y - bench.Position.Y) < 0.01)
		end
	end
	local a, b = fixed(0):Pick("135006", 2, 4).Move * bench.Position, fixed(1):Pick("135006", 2, 4).Move * bench.Position
	check("H-6 어느 끝이든 같은 쪽(복도)으로 나온다", (a.X - bench.Position.X) * (b.X - bench.Position.X) > 1, `{a} {b}`)
	check("H-6 두 끝은 서로 다른 자리", (a - b).Magnitude > 1)
	check("S-6 겹친 두 번째 지도를 숨긴다", AnomalyData.Items["135017"].HideTwin == true)
end

local function suiteStay()
	local last = 0
	for band = 1, 4 do -- S-4: 제자리에서 돌고 구간이 오르면 빨라진다
		local pick = fixed(0):Pick("135015", 2, band)
		check("S-4 제자리 " .. band, pick.Move == CFrame.identity)
		check("S-4 구간이 오르면 빨라진다 " .. band, math.abs(pick.Spin.Speed) > last, pick.Spin.Speed)
		last = math.abs(pick.Spin.Speed)
	end
	check("S-4 지구본이 축 위에 있다", propAt("135015", AnomalyData.Items["135015"].Pivot) ~= nil)
	local gone = fixed(0):Pick("135009", 2, 1) -- C-3: 옮기지 않고 사라진다
	local ladder = propAt("135009", workspace.RobloxTest_Map.JudgeTargets["JT_inspect.C-3"].Position)
	check("C-3 옮길 자리가 없다", gone.Move == nil and gone.Mark ~= nil)
	check("C-3 자국은 사다리 아래 바닥", ((gone.Mark.At - ladder.Position) * Vector3.new(1, 0, 1)).Magnitude < 0.1 and math.abs(gone.Mark.At.Y - (ladder.Position.Y - ladder.Size.Y / 2)) < 0.2, gone.Mark.At)
	local flasks = AnomalyData.Lights["135016"]
	for i, at in flasks.Glass do -- S-5: 빛날 유리가 모두 맵에 있다
		local found = false
		for _, p in workspace.RobloxTest_Map:GetDescendants() do
			if p:IsA("MeshPart") and string.find(p.Name, flasks.Mesh, 1, true) and (p.Position - at).Magnitude < 0.05 then found = true end
		end
		check("S-5 유리가 맵에 있다 " .. i, found, at)
	end
	check("S-5만 유리가 빛난다", AnomalyLights.Look("135016", 1, 7).glow.glass ~= nil and AnomalyLights.Look("135001", 1, 7).glow.glass == nil)
	check("S-5 구간이 오르면 더 붉다", AnomalyLights.Look("135016", 4, 7).glow.glass.alpha > AnomalyLights.Look("135016", 1, 7).glow.glass.alpha)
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
	local ids = { "135001", "135008", "135013", "135016", "135020", "135023" }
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

local function suiteWaters()
	local FOUNTAIN, TOILET = "135002", "135018"
	local length = 0
	for band = 1, 4 do
		local w = AnomalyWaters.Look(FOUNTAIN, band, band)
		check("H-2 구간이 오르면 물이 더 번진다 " .. band, w.Puddle.Size.Z > length, w.Puddle.Size.Z)
		length = w.Puddle.Size.Z
		check("H-2 웅덩이는 식수대 앞에서 시작한다 " .. band, math.abs((w.Puddle.At - w.Puddle.Size.Z / 2 * w.Face).Z - (w.Basin.At.Z - 0.15 / 0.28)) < 0.05)
		check("H-2 번호를 그대로 싣는다 " .. band, w.Key == band)
		check("클라에 소품 이름과 구간 표를 보내지 않는다 " .. band, w.Mesh == nil and w.Puddles == nil)
	end
	local t = AnomalyWaters.Look(TOILET, 1, 9)
	check("T-1 핏물과 머리카락", t.Surface ~= nil and #t.Hair == 2 and #t.Gush == 3)
	check("물이 없는 항목은 nil", AnomalyWaters.Look(TORSO, 1, 1) == nil)
	check("H-4는 물이 아니다", not AnomalyWaters.Has(AnomalyData.Kick.Id))
	for id in AnomalyData.Waters do check("물 항목은 다른 틀과 겹치지 않는다 " .. id, AnomalyData.Items[id] == nil and AnomalyData.Lights[id] == nil) end
end

local function suiteKick()
	local away, toPlayer = Vector3.zAxis, -Vector3.zAxis * 5
	near("사방이 트이면 플레이어 반대쪽", (KickAim.Direction(away, toPlayer, function() return 7 end)), away)
	local d, free = KickAim.Direction(away, toPlayer, function(dir) return if dir.X > 0.99 then 6 else 0.3 end)
	near("벽이면 트인 쪽", d, Vector3.xAxis)
	check("트인 거리", free == 6, free)
	d = KickAim.Direction(away, toPlayer, function(dir) return if dir.Z < -0.99 then 7 elseif dir.X > 0.99 then 4 else 0.3 end)
	near("플레이어 몸을 지나가지 않는다", d, Vector3.xAxis)
	check("빠르기 최소·최대", KickAim.Speed(0.3, 7.5) == 4 and KickAim.Speed(7, 7.5) == 7.5 and KickAim.Speed(4, 7.5) == 6)
end

local AnomalyTests = {}

function AnomalyTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { turn = suiteTurn, plant = suitePlant, chair = suiteChair, fallen = suiteFallen, turnedChairs = suiteTurnedChairs, sides = suiteSides, stay = suiteStay, days = suiteDays, lights = suiteLights, waters = suiteWaters, kick = suiteKick } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류", false, err) end
	end
	table.insert(lines, 1, `AnomalyTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return AnomalyTests
