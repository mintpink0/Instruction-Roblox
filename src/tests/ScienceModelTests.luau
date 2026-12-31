-- 과학실 인체 모형의 자리 진행(ModelProgress)과 자리 자료(MapData.ScienceModel) 테스트. 정본: 유니티 ModelProgressTests.cs, SixtyFourthPassTests.cs.
-- 실행: require(game.ServerStorage.DevTools.ScienceModelTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local MapData = require(RS.Shared.MapData)
local M = require(SSS.Core.ModelProgress)

local pass, fail, lines = 0, 0, {}
local function check(name, ok)
	if ok then
		pass += 1
	else
		fail += 1
		table.insert(lines, "[실패] " .. name)
	end
end

local function spots(name, day, layout, rush, start, max)
	local s, m = M.Spots(day, layout, rush)
	check(`{name}: {s}~{m}`, s == start and m == max)
end

local function suiteSpots()
	spots("1일차는 움직이지 않는다", 1, 0, false, 0, 0)
	spots("2일차", 2, 0, false, 1, 2)
	spots("3일차", 3, 0, false, 2, 2)
	spots("1일차 배치 1", 1, 1, false, 1, 1)
	spots("2일차 배치 2", 2, 2, false, 2, 2)
	spots("배치 2는 복도로 안 나온다", 4, 2, false, 2, 2)
	spots("배치 3", 4, 3, false, 2, M.HallSpot)
	spots("배치 4", 1, 4, false, 2, M.HallSpot)
	spots("모형 급습 밤", 3, 0, true, 2, M.HallSpot)
end

local function suiteNext()
	check("1일차는 그대로", M.NextSpot(0, 0, 0, 5) == 0)
	check("최대 전이면 한 칸 앞", M.NextSpot(1, 1, 2, 7) == 2)
	check("최대면 다른 자리", M.NextSpot(2, 1, 2, 0) == 1 and M.NextSpot(2, 1, 2, 999) == 1)
	for roll = 0, 29 do
		check("3 → 2", M.NextSpot(3, 2, 3, roll) == 2)
		local n = M.NextSpot(3, 1, 3, roll)
		check("범위 안의 다른 자리", n == 1 or n == 2)
	end
end

local function suiteData()
	local d, box = MapData.ScienceModel, nil
	for _, z in MapData.Zones do
		if z.Space == "ScienceRoom" then box = z.Box end
	end
	for _, key in { "Corner", "Tape", "Aisle" } do
		local off = d[key] - box.Center
		check(key .. " 과학실 안", math.abs(off.X) < box.Size.X / 2 and math.abs(off.Z) < box.Size.Z / 2)
	end
	for day = 2, 5 do
		check("날이 갈수록 빨리·크게 다가선다 " .. day, d.Creep[day].Delay <= d.Creep[day - 1].Delay and d.Creep[day].Step >= d.Creep[day - 1].Step)
	end
end

local ScienceModelTests = {}

function ScienceModelTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { Spots = suiteSpots, Next = suiteNext, Data = suiteData } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류: " .. tostring(err), false) end
	end
	table.insert(lines, 1, `ScienceModelTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return ScienceModelTests
