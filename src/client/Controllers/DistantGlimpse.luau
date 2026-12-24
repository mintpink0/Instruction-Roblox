--[[
	DistantGlimpse — 멀리서 잠깐 보이는 몹(내 화면에만). 정본: DistantGlimpse.cs(57·59차) · StandInExit.RunTo.
	가짜 놀람 fake.glimpse(2일차부터)를 서버가 "glimpse"로 보내면 DirectionController가 Play를 부른다. 수칙·판정·소리 없음.
	  자리: 시선에서 7~25° 비낀 곳, 12~22m · 발 높이 같은 바닥 · 눈에서 몸·머리가 가리지 않음 · 몸이 들어갈 틈 · 화면 안. 40번 찾아 없으면 아무것도 안 함.
	  사라짐: 똑바로 봄(4° 안 0.3초) · 8m 안 · 2.5~4초(12초 상한). 화면 밖이면 그 자리에서, 화면 안이면 가려지는 가장 가까운 자리(1.5~7m)로
	  기괴하게 빠른 걸음(4.6m/s, 박자 튐)으로 달려가 가려지는 순간 사라진다. 자리가 없으면 플레이어 반대쪽으로 트인 만큼 달아난다.
	  모습: 2일차 소년·소녀, 3일차부터 노란 얼굴·검은 남자도. 플레이어를 바라본다. 뒤 1m에 약한 차가운 빛(실루엣).
	걸음: 걷기 클립을 이동 속도에 맞춰 튼다(ClipPlayer.Walk). 닿으면 그 자세로 굳는다. 모델이 없는 상자 대역은 미끄러지듯.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UnityFrame = require(ReplicatedStorage:WaitForChild("Shared").UnityFrame)
local ClipPlayer = require(script.Parent.ClipPlayer)

local S = UnityFrame.ToStuds
local UP = Vector3.yAxis

local DistantGlimpse = {}
DistantGlimpse.MinDistance = 12
DistantGlimpse.MaxDistance = 22
DistantGlimpse.StareDegrees = 4
DistantGlimpse.StareSeconds = 0.3
DistantGlimpse.BacklightIntensity = 1.1
DistantGlimpse.BlindMin = 1.5
DistantGlimpse.BlindMax = 7
DistantGlimpse.FleeMaxSeconds = 3
DistantGlimpse.TooClose = 8
DistantGlimpse.HardLife = 12
-- StandInExit
DistantGlimpse.RunSpeed = 4.6
DistantGlimpse.StutterMin = 0.55
DistantGlimpse.StutterMax = 1.6

local EARLY = { "mob.boy.stand", "mob.girl.stand" }
local LATER = { "mob.boy.stand", "mob.girl.stand", "mob.duck", "mob.blackman.glimpse" }

local player = Players.LocalPlayer
local random = Random.new()
local folder, build
local active -- { model, standIn, feet(발 자리), lift(발 → 모델 피벗 높이), light, lightOffset, aim, age, life, stare, seen, fleeing, fleeAge, run }

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.RespectCanCollide = true

-- 그 날의 몹 후보(DistantGlimpse.Early · Later).
function DistantGlimpse.Pool(day)
	return day >= 3 and LATER or EARLY
end

-- 떠날 때인가(DistantGlimpse.Update): 똑바로 봄 · 이미 봄 · 수명 · 8m 안 · 12초 상한. distance는 m.
function DistantGlimpse.ShouldLeave(stare, seen, age, life, distance)
	local D = DistantGlimpse
	return stare >= D.StareSeconds or seen or age >= life or distance < D.TooClose or age > D.HardLife
end

local function ignoreList()
	local ignore = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	return ignore
end

local function cast(origin, vec)
	rayParams.FilterDescendantsInstances = ignoreList()
	return workspace:Raycast(origin, vec, rayParams)
end

local function blocked(from, to)
	return cast(from, to - from) ~= nil
end

-- 몸이 들어갈 틈이 없는가(Physics.CheckCapsule 0.45~1.5m, 반지름 0.3m → 상자).
local function cramped(floor)
	overlap.FilterDescendantsInstances = ignoreList()
	local size = Vector3.new(S(0.6), S(1.05 + 0.6), S(0.6))
	return #workspace:GetPartBoundsInBox(CFrame.new(floor + UP * S(0.975)), size, overlap) > 0
end

-- 허리 높이로 그 방향이 트인 거리(stud, max까지).
local function clear(from, dir, max)
	rayParams.FilterDescendantsInstances = ignoreList()
	local r = workspace:Spherecast(from + UP * S(0.9), S(0.25), dir * max, rayParams)
	return r and r.Distance or max
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function viewport(camera, point)
	local v = camera:WorldToViewportPoint(point)
	return v.X / camera.ViewportSize.X, v.Y / camera.ViewportSize.Y, v.Z
end

local function feetY(eye)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return eye.Y - S(1.4)
	end
	return root.Position.Y - (root.Size.Y / 2 + hum.HipHeight)
end

local function findSpot(camera)
	local eye = camera.CFrame.Position
	local fwd = flat(camera.CFrame.LookVector)
	if fwd.Magnitude < 0.1 then
		return nil
	end
	fwd = fwd.Unit
	local feet = feetY(eye)
	local D = DistantGlimpse
	for _ = 1, 40 do
		local side = random:NextNumber() < 0.5 and -1 or 1
		local dir = CFrame.Angles(0, math.rad(side * random:NextNumber(7, 25)), 0):VectorToWorldSpace(fwd)
		local probe = eye + dir * S(random:NextNumber(D.MinDistance, D.MaxDistance))
		local r = cast(probe, -UP * S(3.5))
		if not r or r.Normal.Y < 0.7 or math.abs(r.Position.Y - feet) > S(0.4) then
			continue
		end
		local floor = r.Position
		local body = floor + UP * S(1.2)
		if blocked(eye, body) or blocked(eye, floor + UP * S(1.6)) or cramped(floor) then
			continue
		end
		local x, y, z = viewport(camera, body)
		if z <= 0 or x < 0.08 or x > 0.92 or y < 0.1 or y > 0.9 then
			continue
		end
		return floor
	end
	return nil
end

-- 플레이어 눈에서 몸·머리가 모두 가려지는 가장 가까운 바닥 점(FindBlindSpot). from은 발 자리.
function DistantGlimpse.FindBlindSpot(from, eye)
	local D = DistantGlimpse
	local baseDist = flat(from - eye).Magnitude
	local start = random:NextNumber(0, 360)
	local dist = D.BlindMin
	while dist <= D.BlindMax + 0.01 do
		local best, spot = math.huge, nil
		for k = 0, 23 do
			local dir = CFrame.Angles(0, math.rad(start + k * 15), 0):VectorToWorldSpace(-Vector3.zAxis)
			local r = cast(from + dir * S(dist) + UP * S(1.5), -UP * S(3))
			if not r or r.Normal.Y < 0.7 or math.abs(r.Position.Y - from.Y) > S(0.4) then
				continue
			end
			local p = r.Position
			if flat(p - eye).Magnitude < baseDist - S(1) or clear(from, dir, S(dist)) < S(dist) or cramped(p) then
				continue
			end
			if not blocked(eye, p + UP * S(1.2)) or not blocked(eye, p + UP * S(1.6)) then
				continue
			end
			if dist < best then
				best, spot = dist, p
			end
		end
		if spot then
			return spot
		end
		dist += 0.75
	end
	return nil
end

local function vanish()
	local g = active
	active = nil
	if g then
		g.model:Destroy()
		g.light.Parent:Destroy()
	end
end

-- 시선이 닿지 않게 숨었는가(HiddenFrom). feet은 발 자리.
function DistantGlimpse.HiddenFrom(eye, feet)
	return blocked(eye, feet + UP * S(1.2)) and blocked(eye, feet + UP * S(1.6))
end

-- 발 자리로 옮긴다. 모델 피벗은 몸 가운데라 lift만큼 올린다(유니티 transform.position은 발 자리).
local function place(g, feet, dir)
	g.feet = feet
	g.model:PivotTo(CFrame.lookAlong(feet + UP * g.lift, dir))
end

local function flee(camera)
	local g = active
	local eye = camera.CFrame.Position
	local from = g.feet
	local spot = DistantGlimpse.FindBlindSpot(from, eye)
	local found = spot ~= nil
	if not spot then
		local away = flat(from - eye)
		away = away.Magnitude > S(0.1) and away.Unit or g.model:GetPivot().LookVector
		spot = from + away * math.max(S(1), clear(from, away, S(DistantGlimpse.BlindMax)) - S(0.4))
	end
	local dir = flat(spot - from)
	dir = dir.Magnitude > 1e-3 and dir.Unit or g.model:GetPivot().LookVector
	place(g, from, dir)
	g.fleeing, g.fleeAge = true, 0
	g.run = { target = spot, dir = dir, t = 0, untilT = math.max(0.3, DistantGlimpse.FleeMaxSeconds), stutter = 1, nextStutter = 0 }
	print(("[Glimpse] 사각지대로 %s%d,%d,%d (%.1fm)"):format(found and "" or "(없음 — 반대쪽) ", spot.X, spot.Y, spot.Z, UnityFrame.ToMeters((spot - from).Magnitude)))
end

-- StandInExit.RunTo: 기괴한 걸음으로 목표까지 — 화면 밖·가려짐이면 사라진다.
local function runStep(camera, dt)
	local g, run = active, active.run
	local D = DistantGlimpse
	run.t += dt
	if run.t >= run.nextStutter then
		run.nextStutter = run.t + random:NextNumber(0.15, 0.3)
		run.stutter = random:NextNumber(D.StutterMin, D.StutterMax)
		if not run.arrived then
			ClipPlayer.Walk(g.model, g.standIn, D.RunSpeed * run.stutter) -- 걸음과 이동이 같은 배수로 튄다
		end
	end
	local pos = g.feet
	local step = run.dir * S(D.RunSpeed) * run.stutter * dt
	local left = flat(run.target - pos)
	if left.Magnitude <= step.Magnitude then
		step = left
		run.arrived = true
		ClipPlayer.SetSpeed(g.model, 0) -- 닿았다 — 그 자리에 굳는다
	end
	place(g, pos + step, run.dir)
	g.light.Parent.CFrame = CFrame.new(g.feet + g.lightOffset)
	local x, y, z = viewport(camera, g.feet + UP * S(1.2))
	local seen = z > 0 and x > -0.1 and x < 1.1 and y > -0.1 and y < 1.1
	if (run.t > 0.15 and (not seen or DistantGlimpse.HiddenFrom(camera.CFrame.Position, g.feet))) or run.t >= run.untilT then
		vanish()
	end
end

function DistantGlimpse.Init(directionFolder, buildStandIn)
	folder, build = directionFolder, buildStandIn
end

function DistantGlimpse.Showing()
	return active ~= nil
end

-- 멀리 몹 하나를 세운다. 이미 보이는 중이거나 자리가 없으면 false.
function DistantGlimpse.Play(day)
	local camera = workspace.CurrentCamera
	if active or not camera then
		return false
	end
	local at = findSpot(camera)
	if not at then
		print("[Glimpse] 자리 없음")
		return false
	end
	local pool = DistantGlimpse.Pool(day)
	local id = pool[random:NextInteger(1, #pool)]
	local eye = camera.CFrame.Position
	local model = build(id, CFrame.lookAt(at, Vector3.new(eye.X, at.Y, eye.Z)))
	model.Name = "멀리 보이는 몹 " .. id

	local away = flat(at - eye)
	away = away.Magnitude > S(0.1) and away.Unit or Vector3.zero
	local offset = away * S(1) + UP * S(1.5)
	local holder = Instance.new("Part")
	holder.Name = "뒤 빛"
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(at + offset)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = false, false, false, false
	local light = Instance.new("PointLight")
	light.Range = S(3.2)
	light.Brightness = DistantGlimpse.BacklightIntensity
	light.Color = Color3.new(0.6, 0.7, 0.85)
	light.Shadows = false
	light.Parent = holder
	holder.Parent = folder

	active = {
		model = model, standIn = id, feet = at, lift = model:GetPivot().Position.Y - at.Y, light = light, lightOffset = offset, aim = at + UP * S(1.2),
		age = 0, life = random:NextNumber(2.5, 4), stare = 0, seen = false, fleeing = false, fleeAge = 0,
	}
	print(("[Glimpse] %s @%d,%d,%d (%.1fm)"):format(id, at.X, at.Y, at.Z, UnityFrame.ToMeters((at - eye).Magnitude)))
	return true
end

function DistantGlimpse.Update(camera, dt)
	local g = active
	if not g then
		return
	end
	if not g.model.Parent then
		vanish()
		return
	end
	g.age += dt
	if g.fleeing then
		g.fleeAge += dt
		runStep(camera, dt)
		if active and g.fleeAge > DistantGlimpse.FleeMaxSeconds then
			vanish()
		end
		return
	end
	local to = g.aim - camera.CFrame.Position
	g.stare = UnityFrame.AngleDegrees(camera.CFrame.LookVector, to) < DistantGlimpse.StareDegrees and g.stare + dt or 0
	if g.stare >= DistantGlimpse.StareSeconds then
		g.seen = true
	end
	if not DistantGlimpse.ShouldLeave(g.stare, g.seen, g.age, g.life, UnityFrame.ToMeters(to.Magnitude)) then
		return
	end
	local x, y, z = viewport(camera, g.aim)
	if z > 0 and x > -0.05 and x < 1.05 and y > -0.05 and y < 1.05 then
		flee(camera)
	else
		vanish()
	end
end

function DistantGlimpse.Clear()
	vanish()
end

return DistantGlimpse
