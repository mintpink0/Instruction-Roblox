-- 도서관 노란 얼굴의 접근 단계(DuckApproach) 테스트. 정본: 유니티 LibraryDuck.cs(104차).
-- 실행: require(game.ServerStorage.DevTools.LibraryDuckTests).run()  → {pass, fail, lines}
local SSS = game:GetService("ServerScriptService")
local D = require(SSS.Core.DuckApproach)

local pass, fail, lines = 0, 0, {}
local function check(name, ok)
	if ok then
		pass += 1
	else
		fail += 1
		table.insert(lines, "[실패] " .. name)
	end
end

local FAR = 5 -- 붙잡히지도 나가려 하지도 않는 거리(m)

-- 0.1초씩 n번. over = 바꿀 입력. 마지막 빠르기를 돌려준다.
local function step(d, n, over)
	local i = { lit = false, dist = FAR, door = FAR, inside = true, screen = true }
	for k, v in over or {} do
		i[k] = v
	end
	local speed
	for _ = 1, n do
		speed = d:Step(0.1, i.lit, i.dist, i.door, i.inside, i.screen)
	end
	return speed
end

local function suiteSpeed()
	check("보고 있으면", step(D.new(), 1) == D.ApproachSpeed)
	check("등지면 빠르게", step(D.new(), 1, { screen = false }) == D.BehindSpeed)
	local d = D.new()
	check("비추는 채 코앞이면 선다", step(d, 5, { lit = true, dist = 1 }) == 0 and d.State == "Approach")
end

local function suiteLit()
	local d = D.new()
	step(d, 29, { lit = true })
	check("2.9초는 아직", d.State == "Approach")
	step(d, 1, { lit = true })
	check("3초면 코앞까지", d.State == "Arrive")
	check("빠르게 온다", step(d, 1, { dist = 2 }) == D.BehindSpeed)
	step(d, 1, { dist = 0.8 })
	check("코앞에서 섬", d.State == "Pause")
	step(d, 6, { dist = 0.8 })
	check("0.6초는 아직 섬", d.State == "Pause")
	step(d, 1, { dist = 0.8 })
	check("0.7초 뒤 달아남", d.State == "Flee")

	d = D.new()
	step(d, 20, { lit = true })
	step(d, 3)
	step(d, 10, { lit = true })
	check("0.3초 끊김은 이어진다", d.State == "Arrive")
	d = D.new()
	step(d, 20, { lit = true })
	step(d, 4)
	step(d, 10, { lit = true })
	check("0.4초 끊기면 처음부터", d.State == "Approach")

	d = D.new()
	step(d, 30, { lit = true })
	step(d, 59, { dist = 3 })
	check("계속 달아나도 아직 온다", d.State == "Arrive")
	step(d, 1, { dist = 3 })
	check("6초면 그만 멈춘다", d.State == "Pause")
	step(d, 1, { inside = false, dist = 0.5 })
	check("3초를 채운 뒤에는 잡지 않는다", d.State == "Pause")
end

local function suiteCaught()
	local d = D.new()
	step(d, 1, { dist = 1.1 })
	check("안 비춘 채 1.1m", d.State == "Caught")
	d = D.new()
	step(d, 1, { dist = 1.11 })
	check("1.11m는 아직", d.State == "Approach")
	d = D.new()
	step(d, 1, { lit = true, dist = 1 })
	step(d, 3, { dist = 1 })
	check("빛이 0.3초 끊겨도 안 잡는다", d.State == "Approach")
	step(d, 1, { dist = 1 })
	check("0.4초 끊기면 잡는다", d.State == "Caught")

	d = D.new()
	step(d, 7, { door = 2 })
	check("대면 직후 0.7초는 문 앞이어도", d.State == "Approach")
	step(d, 1, { door = 2 })
	check("0.8초 뒤 문 앞이면 잡는다", d.State == "Caught")
	d = D.new()
	step(d, 10)
	step(d, 1, { inside = false })
	check("도서관을 나가면 잡는다", d.State == "Caught")
	d = D.new()
	step(d, 20, { lit = true })
	step(d, 1, { lit = true, inside = false })
	check("비추면서 나가도 잡는다", d.State == "Caught")
	check("잡은 뒤에는 그대로", step(d, 5, { lit = true }) == 0 and d.State == "Caught")
end

local LibraryDuckTests = {}

function LibraryDuckTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { Speed = suiteSpeed, Lit = suiteLit, Caught = suiteCaught } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류: " .. tostring(err), false) end
	end
	table.insert(lines, 1, `LibraryDuckTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return LibraryDuckTests
