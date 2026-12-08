--[[
	FootstepScene — 발소리 연출(내 화면·귀에만). 정본: FootstepLampRun.cs(120004 달려오는 발소리) · FollowSteps.cs(120016 따라오는 발소리).
	- Run: 발소리가 플레이어 뒤 15m에서 앞 6m까지 달리고, 지나가는 길의 복도 천장 등(LampFluo)이 순서대로 두 번 깜빡인다.
	  등 묶음 = 같은 폴더·같은 이름(_LOD# 뺀)의 파트. 등 안에 라이트가 없어(2026-12-09 잼: 라이트 23개는 Lights 폴더) 등 바로 곁의 라이트를 같이 끈다.
	  임시: Roblox 등에는 발광 맵이 없어 「발광 끔」 대신 등 색을 어둡게 한다.
	- Follow: 걷기 시작하고 0.6초 뒤부터 걸음마다 3발자국 뒤에서 발소리. 걷던 방향 뒤쪽 35° 안을 보면 서버에 "followTurn",
	  한도째·10초 무시·멈춰서 물러남이 끝나면 "followEnd"(서버가 조우 창을 닫는다).
	  임시: 플레이어 발소리 바닥 구분(PlayerFootsteps.Surface)이 아직 없어 「HALL」로 둔다.
	소리 원본이 없으면 Run은 nil(부르는 쪽이 한 점 소리로 물러난다) · Follow 발자국은 조용히 건너뛴다.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UnityFrame = require(Shared.UnityFrame)
local DirectionSounds = require(Shared.DirectionSounds)
local ProgramCatalog = require(Shared.Core.ProgramCatalog)

local S = UnityFrame.ToStuds
local UP = Vector3.yAxis
local player = Players.LocalPlayer

-- FootstepLampRun
local LAMP_REACH = 4.5 -- 길에서 이만큼(m, 수평) 안의 등
local PASS_BEYOND = 6 -- 소리가 플레이어를 지나쳐 더 달리는 거리(m)
local RUN_UP = 15 -- 소리 출발점이 플레이어 뒤로 떨어진 거리(m)
local OFF_SECONDS, ON_GAP_SECONDS = 0.14, 0.07
local MIN_RUN_SECONDS, MAX_RUN_SECONDS = 2.6, 5.5
local LIGHT_NEAR = 1 -- 등 곁 라이트로 볼 거리(m, 수평)
local LAMP_DARK = Color3.new(0.15, 0.15, 0.15)

-- FollowSteps
local START_DELAY = 0.6
local TRAIL_STEPS = 3
local STRIDE = 0.95
local SOUND_PITCH = 0.85
local TURN_ANGLE, REARM_ANGLE = 35, 60
local IGNORE_SECONDS = 10
local STOP_SECONDS = 0.3
local MOVING_SPEED = 0.35
local TURN_GRACE = 3
local SURFACE = "HALL"

local FootstepScene = {}

local folder
local active = {} -- 매 프레임 돌릴 것: { update = fn(camera, dt) }

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function holderAt(position)
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(position)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = folder
	return p
end

local function remove(job)
	local i = table.find(active, job)
	if i then
		table.remove(active, i)
	end
end

-- ── 달려오는 발소리 ───────────────────────────────────
-- 복도 천장 등 묶음(같은 폴더·같은 이름의 LOD들). _OFF는 꺼 둔 등.
local function lampGroups()
	local groups = {}
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and string.find(d.Name, "LampFluo") and not string.find(d.Name, "_OFF") and not d:IsDescendantOf(folder) then
			local key = string.gsub(d.Name, "_LOD%d+$", "")
			local byName = groups[d.Parent] or {}
			groups[d.Parent] = byName
			byName[key] = byName[key] or {}
			table.insert(byName[key], d)
		end
	end
	local list = {}
	for _, byName in groups do
		for _, parts in byName do
			table.insert(list, parts)
		end
	end
	return list
end

local function lightsNear(p)
	local found = {}
	local camera = workspace.CurrentCamera
	for _, d in workspace:GetDescendants() do
		if d:IsA("Light") and not d:IsDescendantOf(camera) and not d:IsDescendantOf(folder) then
			local holder = d.Parent
			local at = holder:IsA("Attachment") and holder.WorldPosition or holder:IsA("BasePart") and holder.Position
			if at and Vector3.new(at.X - p.X, 0, at.Z - p.Z).Magnitude <= S(LIGHT_NEAR) and math.abs(at.Y - p.Y) <= S(1.5) then
				table.insert(found, d)
			end
		end
	end
	return found
end

local function inBox(box, p)
	local d, h = p - box.center, box.size / 2
	return math.abs(d.X) <= h.X and math.abs(d.Y) <= h.Y and math.abs(d.Z) <= h.Z
end

local function setPath(run, feet, dir)
	local base = feet + UP * S(0.1)
	run.from = base - dir * S(RUN_UP)
	run.to = base + dir * S(PASS_BEYOND)
end

local function collectLamps(run, groups, rooms, floorY)
	table.clear(run.lamps)
	local axis = run.to - run.from
	axis = Vector3.new(axis.X, 0, axis.Z)
	local axisLen = axis.Magnitude
	if axisLen < S(0.1) then
		return
	end
	axis /= axisLen
	for _, parts in groups do
		local p = parts[1].Position
		if p.Y < floorY + S(2.5) or p.Y > floorY + S(5.5) then
			continue -- 이 층의 천장 등만
		end
		local inRoom = false
		for _, box in rooms do
			if inBox(box, p) then
				inRoom = true
				break
			end
		end
		if inRoom then
			continue
		end
		local rel = p - run.from
		rel = Vector3.new(rel.X, 0, rel.Z)
		local along = rel:Dot(axis)
		if along < -S(1) or along > axisLen + S(1) then
			continue
		end
		if (rel - axis * along).Magnitude > S(LAMP_REACH) then
			continue
		end
		table.insert(run.lamps, { parts = parts, at = math.clamp(along / axisLen, 0, 1) * run.duration, phase = 0, off = false })
	end
	table.sort(run.lamps, function(a, b)
		return a.at < b.at
	end)
end

local function setOff(lamp)
	lamp.off = true
	lamp.lights = lamp.lights or lightsNear(lamp.parts[1].Position)
	lamp.saved = {}
	for _, l in lamp.lights do
		lamp.saved[l] = l.Enabled
		l.Enabled = false
	end
	for _, part in lamp.parts do
		local sa = part:FindFirstChildOfClass("SurfaceAppearance")
		local target = sa or part
		lamp.saved[target] = target.Color
		target.Color = LAMP_DARK
	end
end

local function setOn(lamp)
	lamp.off = false
	for target, was in lamp.saved do
		if target:IsA("Light") then
			target.Enabled = was
		else
			target.Color = was
		end
	end
	lamp.saved = nil
end

local function step(run, lamp, phase, off)
	if off and not lamp.off then
		setOff(lamp)
	elseif not off and lamp.off then
		setOn(lamp)
	end
	lamp.phase = phase
	lamp.phaseStart = run.t
end

-- 시작한다. data = { name, from, feet, rooms = { {center, size} } }(stud). 소리 원본이 없으면 nil.
function FootstepScene.Run(data)
	local entry = DirectionSounds.Find(data.name)
	if not entry then
		return nil
	end
	local dir = data.feet - data.from
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < S(0.5) then
		return nil
	end
	dir = dir.Unit

	local run = { lamps = {}, t = 0, ended = false }
	local holder = holderAt(data.feet)
	local sound = Instance.new("Sound")
	sound.SoundId = entry.Id
	sound.Volume = entry.Volume or 1
	sound.RollOffMode = Enum.RollOffMode.Inverse
	sound.RollOffMinDistance = S(4)
	sound.RollOffMaxDistance = S(40)
	sound.Parent = holder

	local function cancel()
		if run.ended then
			return
		end
		run.ended = true
		remove(run)
		for _, lamp in run.lamps do
			if lamp.off then
				setOn(lamp)
			end
		end
		holder:Destroy()
	end

	task.spawn(function()
		if not sound.IsLoaded then
			sound.Loaded:Wait()
		end
		if run.ended then
			return
		end
		run.duration = math.clamp(sound.TimeLength, MIN_RUN_SECONDS, MAX_RUN_SECONDS)
		-- 복도는 축 방향이다 — 네 축 중 천장 등이 가장 많이 놓인 쪽(동률이면 원래 방향에 가까운 쪽)으로 달린다.
		local groups = lampGroups()
		local best, bestScore = nil, -1
		for _, cand in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			setPath(run, data.feet, cand)
			collectLamps(run, groups, data.rooms, data.feet.Y)
			local score = #run.lamps + cand:Dot(dir) * 0.5
			if score > bestScore then
				best, bestScore = cand, score
			end
		end
		setPath(run, data.feet, best)
		collectLamps(run, groups, data.rooms, data.feet.Y)
		holder.CFrame = CFrame.new(run.from)
		sound:Play()
		print(("[연출] 달려오는 발소리 — 등 %d개 · %.1f초"):format(#run.lamps, run.duration))

		run.update = function()
			local dt = run.dt
			run.t += dt
			holder.CFrame = CFrame.new(run.from:Lerp(run.to, math.clamp(run.t / run.duration, 0, 1)))
			for _, lamp in run.lamps do
				if lamp.phase == 0 then
					if run.t >= lamp.at then
						step(run, lamp, 1, true)
					end
				elseif lamp.phase == 1 and run.t - lamp.phaseStart >= OFF_SECONDS then
					step(run, lamp, 2, false)
				elseif lamp.phase == 2 and run.t - lamp.phaseStart >= ON_GAP_SECONDS then
					step(run, lamp, 3, true)
				elseif lamp.phase == 3 and run.t - lamp.phaseStart >= OFF_SECONDS then
					step(run, lamp, 4, false)
				end
			end
			if run.t >= run.duration and not sound.IsPlaying then
				cancel()
			end
		end
		table.insert(active, run)
	end)
	return cancel
end

-- ── 따라오는 발소리 ───────────────────────────────────
local function floorY(camera)
	rayParams.FilterDescendantsInstances = { folder, player.Character }
	local r = workspace:Raycast(camera.CFrame.Position, -UP * S(6), rayParams)
	return r and r.Position.Y or camera.CFrame.Position.Y - S(1.6)
end

-- 시작한다. fire(cmd) = 서버에 알림("followTurn"·"followEnd"). 돌려주는 함수 = 조우가 거둬질 때 조용히 치우기.
function FootstepScene.Follow(fire)
	local f = {
		known = false, speed = 0, moveDir = Vector3.zAxis, hasDir = false, walkSince = nil, stillFor = 0,
		following = false, travel = 0, ignoreLeft = IGNORE_SECONDS, turns = 0, rearmed = true,
		lastTurnAt = -99, leaving = false, ended = false, backSteps = 0, backAt = 0, now = 0,
	}
	local turnLimit = ProgramCatalog.JudgeInt(110037, "Judge_Count")
	local holder = holderAt(Vector3.zero)

	local function cancel()
		f.ended = true
		remove(f)
		holder:Destroy()
	end

	local function finish()
		if f.ended then
			return
		end
		f.ended = true
		remove(f)
		fire("followEnd")
		Debris:AddItem(holder, 1.2) -- 마지막 발자국 소리가 끝나게
	end

	local function behind(camera, pos, steps)
		local back = f.moveDir.Magnitude > 0.0001 and -f.moveDir.Unit or -Vector3.zAxis
		local p = pos + back * S(STRIDE * steps)
		return Vector3.new(p.X, floorY(camera) + S(0.1), p.Z)
	end

	local function playStep(at, volumeScale)
		local entry = DirectionSounds.FindExact("step." .. SURFACE .. ".walk")
		if not entry then
			return
		end
		holder.CFrame = CFrame.new(at)
		local s = Instance.new("Sound")
		s.SoundId = entry.Id
		s.Volume = math.clamp((entry.Volume or 1) * 0.9 * volumeScale, 0, 1)
		s.PlaybackSpeed = SOUND_PITCH * (0.97 + math.random() * 0.06)
		s.RollOffMode = Enum.RollOffMode.Linear
		s.RollOffMinDistance = S(1.5)
		s.RollOffMaxDistance = S(18)
		s.Parent = holder
		s:Play()
		Debris:AddItem(s, 3)
	end

	f.update = function(camera)
		local dt = f.dt
		f.now += dt
		if dt <= 0 then
			return
		end
		local cp = camera.CFrame.Position
		local pos = Vector3.new(cp.X, 0, cp.Z)
		if not f.known then
			f.lastPos, f.known = pos, true
			return
		end
		local d = pos - f.lastPos
		f.lastPos = pos
		local dist = d.Magnitude
		if dist > S(2) then
			f.speed = 0 -- 순간이동
			return
		end
		f.speed += (dist / dt - f.speed) * (1 - math.exp(-dt * 12))
		local moving = f.speed > S(MOVING_SPEED)
		if moving and dist > S(0.0005) then
			f.moveDir = f.moveDir:Lerp(d / dist, 1 - math.exp(-dt * 6))
		end
		if moving then
			f.hasDir = true
		end

		if f.leaving then
			-- 멈춘 플레이어 뒤에서 두 발자국 물러나는 소리 — 점점 멀어진다.
			if f.now < f.backAt then
				return
			end
			if f.backSteps >= 2 then
				finish()
				return
			end
			f.backSteps += 1
			playStep(behind(camera, pos, TRAIL_STEPS + f.backSteps * 2), 0.8 - 0.2 * f.backSteps)
			f.backAt = f.now + 0.6
			return
		end

		local look = camera.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		if moving then
			f.stillFor = 0
			f.walkSince = f.walkSince or f.now
			if not f.following and f.now - f.walkSince >= START_DELAY then
				f.following, f.ignoreLeft, f.travel = true, IGNORE_SECONDS, 0
				if f.hasDir then
					playStep(behind(camera, pos, TRAIL_STEPS), 1) -- 첫 발자국
				end
			end
		else
			f.walkSince = nil
			f.stillFor += dt
			-- 뒤돌아보려고 멈춘 것은 「멈춤」이 아니다 — 뒤돌아본 직후 TURN_GRACE초는 그 자리에서 기다린다.
			if f.following and f.stillFor >= STOP_SECONDS and f.now - f.lastTurnAt >= TURN_GRACE then
				f.leaving, f.backSteps, f.backAt = true, 0, f.now
				return
			end
		end
		if not f.following then
			return
		end

		if f.hasDir and f.moveDir.Magnitude > 0.0001 and forward.Magnitude > 0.0001 then
			local angle = UnityFrame.AngleDegrees(forward, -f.moveDir)
			if angle > REARM_ANGLE then
				f.rearmed = true
			end
			if f.rearmed and angle <= TURN_ANGLE then
				f.rearmed = false
				f.turns += 1
				f.ignoreLeft = IGNORE_SECONDS -- 뒤돌아봤으니 10초 타이머 처음부터
				f.lastTurnAt = f.now
				fire("followTurn")
				if f.turns >= turnLimit then
					finish() -- 한도째 — 위반, 소리가 사라진다
					return
				end
			end
		end

		-- 플레이어 걸음에 맞춰 한 발자국씩.
		if moving then
			f.travel += dist
			if f.travel >= S(STRIDE) then
				f.travel -= S(STRIDE)
				playStep(behind(camera, pos, TRAIL_STEPS), 1)
			end
		end
		f.ignoreLeft -= dt
		if f.ignoreLeft <= 0 then
			finish() -- 10초 무시 — 소리가 사라진다
		end
	end
	table.insert(active, f)
	print("[연출] 따라오는 발소리 시작")
	return cancel
end

function FootstepScene.Init(parent)
	folder = parent
end

function FootstepScene.Update(camera, dt)
	for i = #active, 1, -1 do
		local job = active[i]
		if job then
			job.dt = dt
			job.update(camera)
		end
	end
end

return FootstepScene
