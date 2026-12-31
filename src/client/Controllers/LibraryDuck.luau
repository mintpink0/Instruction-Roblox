--[[
	LibraryDuck — 도서관 노란 얼굴의 걸음(내 화면에만). 정본: LibraryDuck.cs · StandInExit.cs. 자리와 단계는 서버(Services/LibraryDuck)가 정한다.
	Move: 서버가 0.1초마다 보내는 자리를 이어 걷는다 · Flee·Run: 문 밖까지 뛰고 복도 끝으로 달려가 사라진다 · Catch: 얼굴이 덮치고 넘어진다(ViolationScare).
	고개 돌림은 DoorDuck. 달아나거나 붙잡은 대역은 조우의 clear가 지우지 않으므로 여기서 거둔다(Clear).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UnityFrame = require(Shared.UnityFrame)
local DirectionSounds = require(Shared.DirectionSounds)
local ClipPlayer = require(script.Parent.ClipPlayer)
local DoorDuck = require(script.Parent.DoorDuck)
local ViolationScare = require(script.Parent.ViolationScare)

local S = UnityFrame.ToStuds
local UP = Vector3.yAxis

local LibraryDuck = {}

local STAND_IN = "mob.duck"
local CHASE_SOUND = "duck.chase"
local STEP_SECONDS = 0.1 -- 서버가 자리를 보내는 간격
local ANIM_FADE = 0.25 -- LibraryDuck.Anim
local ANIM_MIN, ANIM_MAX = 0.3, 4
local WALK_TURN, RUN_TURN = 240, 720 -- NavMeshAgent.angularSpeed(도/초)
local RUN_ACCELERATION = 14
local STUTTER_MIN, STUTTER_MAX = 0.55, 1.6 -- StandInExit

local ducks = {} -- model -> { id, mode, feet, lift, from, to, t, speed, points, index, ... }
local random = Random.new()

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function animate(model, speed)
	local walk, entry = ClipPlayer.Clip(STAND_IN, "Walk")
	if speed >= 0.05 then
		ClipPlayer.Play(model, walk, math.clamp(speed / entry.NaturalSpeed, ANIM_MIN, ANIM_MAX), ANIM_FADE)
	else
		ClipPlayer.Play(model, (ClipPlayer.Clip(STAND_IN, "Loop")), 1, ANIM_FADE)
	end
end

local function startChase(d, model)
	local entry = DirectionSounds.FindExact(CHASE_SOUND)
	if not entry then
		print(("[소리] %s 되풀이 (에셋 없음)"):format(CHASE_SOUND))
		return
	end
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.Looped = entry.Id, entry.Volume or 1, true
	s.RollOffMinDistance, s.RollOffMaxDistance = S(2), S(25)
	s.Parent = model.PrimaryPart
	s:Play()
	d.chase = s
end

local function stopChase(d, seconds)
	if d.chase then
		if seconds <= 0 then
			d.chase:Destroy()
			d.chase = nil
		else
			d.chaseFade = d.chase.Volume / seconds
		end
	end
end

local function place(model, d, dir, degrees)
	if dir.Magnitude > 1e-3 then
		local angle = math.atan2(d.look:Cross(dir.Unit).Y, d.look:Dot(dir.Unit))
		d.look = CFrame.Angles(0, math.clamp(angle, -math.rad(degrees), math.rad(degrees)), 0):VectorToWorldSpace(d.look)
	end
	model:PivotTo(CFrame.lookAlong(d.feet + UP * d.lift, d.look))
end

local function of(model, id, at)
	local d = ducks[model]
	if not d then
		local pivot = model:GetPivot()
		d = { id = id, mode = "walk", feet = at, lift = pivot.Position.Y - at.Y, look = flat(pivot.LookVector).Unit, t = 0, speed = 0 }
		d.from, d.to = at, at
		ducks[model] = d
		startChase(d, model)
	end
	return d
end

function LibraryDuck.Move(model, data)
	local d = of(model, data.id, data.at)
	d.from, d.to, d.t, d.speed = d.feet, data.at, 0, data.speed
	animate(model, data.speed)
end

function LibraryDuck.Pause(model) -- 코앞에 멈췄다
	if ducks[model] then
		stopChase(ducks[model], 0.4)
	end
end

-- 달아나기 시작 — 길이 올 때까지 서 있는다.
function LibraryDuck.Flee(model)
	local d = ducks[model]
	d.mode, d.speed = "wait", 0
	stopChase(d, 0.8)
	DoorDuck.Leave(model)
end

function LibraryDuck.Run(data)
	for model, d in ducks do
		if d.id == data.id and d.mode == "wait" then
			d.mode, d.points, d.index, d.run = "run", data.points, 1, data
		end
	end
end

function LibraryDuck.Catch(model)
	local d = ducks[model]
	d.mode = "caught"
	stopChase(d, 0)
end

local function seen(camera, feet)
	local v = camera:WorldToViewportPoint(feet + UP * S(1.2))
	local x, y = v.X / camera.ViewportSize.X, v.Y / camera.ViewportSize.Y
	return v.Z > 0 and x > -0.1 and x < 1.1 and y > -0.1 and y < 1.1
end

local function drop(model)
	ducks[model] = nil
	model:Destroy()
end

local function runToDoor(model, d, dt)
	d.speed = math.min(d.run.speed, d.speed + RUN_ACCELERATION * dt)
	local left = S(d.speed * dt)
	local dir = Vector3.zero
	while left > 0 and d.index <= #d.points do
		local to = flat(d.points[d.index] - d.feet)
		if to.Magnitude <= left then
			d.feet += to
			left -= to.Magnitude
			d.index += 1
		else
			dir = to.Unit
			d.feet += dir * left
			left = 0
		end
	end
	place(model, d, dir, RUN_TURN * dt)
	animate(model, d.speed)
	if d.index > #d.points then
		d.mode, d.t, d.nextStutter, d.look = "leave", 0, 0, d.run.leave
	end
end

-- StandInExit(RunFar): 박자가 튀는 걸음으로 트인 쪽 끝까지. 그 전에 화면 밖이면 사라진다.
local function leave(model, d, camera, dt)
	d.t += dt
	if d.t >= d.nextStutter then
		d.nextStutter = d.t + random:NextNumber(0.15, 0.3)
		d.stutter = random:NextNumber(STUTTER_MIN, STUTTER_MAX)
		ClipPlayer.Walk(model, STAND_IN, d.run.speed * d.stutter)
	end
	d.feet += d.look * S(d.run.speed * d.stutter * dt)
	place(model, d, Vector3.zero, 0)
	if (d.t > 0.5 and not seen(camera, d.feet)) or d.t >= d.run.seconds then
		drop(model)
	end
end

function LibraryDuck.Update(camera, dt)
	for model, d in ducks do
		if not model.Parent then
			ducks[model] = nil
			continue
		end
		if d.chase and d.chaseFade then
			d.chase.Volume = math.max(0, d.chase.Volume - d.chaseFade * dt)
			if d.chase.Volume <= 0.001 then
				stopChase(d, 0)
			end
		end
		if d.mode == "walk" then
			d.t += dt
			d.feet = d.from:Lerp(d.to, math.min(1, d.t / STEP_SECONDS))
			place(model, d, flat(d.to - d.from), WALK_TURN * dt)
		elseif d.mode == "run" then
			runToDoor(model, d, dt)
		elseif d.mode == "leave" then
			leave(model, d, camera, dt)
		elseif d.mode == "caught" and not ViolationScare.Busy then
			-- 얼굴이 덮치고, 쓰러져 화면이 검은 동안 사라진다. 다른 놀람 중이면 끝난 다음.
			if ViolationScare.Play(model, STAND_IN, d.id, function()
				drop(model)
			end, true) then
				d.mode = "scare"
			end
		end
	end
end

function LibraryDuck.Clear()
	for model in ducks do
		model:Destroy()
	end
	table.clear(ducks)
end

return LibraryDuck
