--[[
	CorpseScene — 시체 낙하와 교탁 옆 사람(내 화면에만). 정본: CorpseDrop.cs · CorpseRunner.cs · DirectionStage.CorpseSpot · UnseenDespawn.cs.
	판정과 무관한 순수 연출. DirectionController가 부르고, 대역·소리 만드는 함수는 Init에서 받는다.
	  낙하: 지금 화면 안·가림 없는 바닥 위에서 떨어짐 → 한 번 본 뒤 시선을 돌리면 사라지고 교탁 옆에 사람 → 다가가면 교실 문 밖으로 달아남.
	  조우 창이 닫히면(Release) 보이는 동안은 남겨 두고 시야에서 벗어나면 지운다(사람은 서지 않는다).
	임시: 대역 = 상자 하나를 물리로 떨어뜨린다(래그돌·바퀴벌레는 모델을 옮길 때).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreData = require(Shared.Core.CoreData)
local UnityFrame = require(Shared.UnityFrame)
local ClipPlayer = require(script.Parent.ClipPlayer)

local D = CoreData.Encounter.Corpse
local S = UnityFrame.ToStuds
local UP = Vector3.yAxis
local RUNNER = "mob.boy.stand" -- 교탁 옆 사람(CorpseRunner)
local GRAVITY = 9.81 -- 유니티 기본 중력(m/s²)

-- DirectionStage의 자리 후보(비공개 배열이라 덤프하지 않는다).
local ANGLES, DISTANCES = { 0, 12, -12, 22, -22, 32, -32 }, { 2.0, 1.7, 2.4, 1.4 }
local NEAR_DISTANCES = { 1.1, 0.9 }

local player = Players.LocalPlayer
local random = Random.new()

local CorpseScene = {}

local folder, build, playSound
local body -- { model, part, force, born, landed, frozen, seen, away }
local lingering = {} -- { model, since, away }
local desk -- { untilAt }
local runner -- { model, born, seen, away, path, index, t, nextStutter, stutter, arrived }

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local function point(t)
	return UnityFrame.PointToRoblox(Vector3.new(t[1], t[2], t[3]))
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function cast(origin, vec)
	local ignore = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	return workspace:Raycast(origin, vec, rayParams)
end

local function feetOf()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return nil
	end
	return root.Position - UP * (root.Size.Y / 2 + hum.HipHeight)
end

local function floorBelow(at, fallbackY)
	local r = cast(at + UP * S(1.5), -UP * S(6))
	return r and r.Position or Vector3.new(at.X, fallbackY, at.Z)
end

local function ceilingY(floor)
	local r = cast(floor + UP * S(0.5), UP * S(5))
	return r and r.Position.Y or floor.Y + S(3)
end

-- 화면 안(가장자리 marginX·marginY 안쪽)인지.
local function onScreen(camera, at, minDepth, marginX, marginY)
	local v = camera:WorldToViewportPoint(at)
	local x, y = v.X / camera.ViewportSize.X, v.Y / camera.ViewportSize.Y
	return v.Z > minDepth and x > marginX and x < 1 - marginX and y > marginY and y < 1 - marginY
end

-- 유니티 yaw(왼손)를 거울상인 Roblox에서 돌리면 부호가 뒤집힌다.
local function turned(dir, degrees)
	return CFrame.Angles(0, math.rad(-degrees), 0):VectorToWorldSpace(dir)
end

-- 떨어지는 몸 가운데(바닥 위 0.5·1.2m)가 화면 안쪽이고 가림이 없는지.
local function visibleSpot(camera, floor)
	local eye = camera.CFrame.Position
	for _, h in { 0.5, 1.2 } do
		local at = floor + UP * S(h)
		if not onScreen(camera, at, S(0.3), 0.12, 0.08) then
			return false
		end
		local d = at - eye
		if cast(eye, d.Unit * (d.Magnitude - S(0.05))) then
			return false
		end
	end
	return true
end

-- 시체가 떨어질 바닥 점과 그 위 천장 높이. 사다리 방 안이면 정해 둔 자리, 아니면 지금 화면 안의 가림 없는 곳.
function CorpseScene.Spot()
	local camera, feet = workspace.CurrentCamera, feetOf()
	if not feet then
		return nil
	end
	local chest = feet + UP * S(1.2)
	local function found(floor)
		return floor, ceilingY(floor)
	end

	local center, ladder = point(D.LadderRoomCenter), point(D.LadderRoomSpot)
	local off = flat(feet - center)
	if math.abs(off.X) <= S(D.LadderRoomSize[1]) / 2 and math.abs(off.Z) <= S(D.LadderRoomSize[3]) / 2 and flat(feet - ladder).Magnitude > S(0.8) then
		local floor = floorBelow(ladder + UP * S(0.3), feet.Y)
		if visibleSpot(camera, floor) then
			return found(floor)
		end
	end

	local look = flat(camera.CFrame.LookVector)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis
	for _, distance in DISTANCES do
		for _, angle in ANGLES do
			local dir = turned(look, angle)
			if cast(chest, dir * S(distance + 0.35)) then
				continue
			end
			local floor = floorBelow(feet + dir * S(distance) + UP * S(0.3), feet.Y)
			if visibleSpot(camera, floor) then
				return found(floor)
			end
		end
	end

	local side = random:NextNumber() < 0.5 and 1 or -1
	for _, distance in NEAR_DISTANCES do
		for _, angle in { 20 * side, -20 * side, 0, 35 * side, -35 * side } do
			local dir = turned(look, angle)
			if not cast(chest, dir * S(distance + 0.35)) then
				return found(floorBelow(feet + dir * S(distance) + UP * S(0.3), feet.Y))
			end
		end
	end
	return found(floorBelow(feet + look * S(0.9) + UP * S(0.3), feet.Y))
end

-- 몸 어디든 화면에 걸려 있고 가림이 없는지(UnseenDespawn).
local function seen(camera, part)
	local h = part.Size / 2
	local hit = onScreen(camera, part.Position, 0, 0, 0)
	for _, x in { -h.X, h.X } do
		for _, y in { -h.Y, h.Y } do
			for _, z in { -h.Z, h.Z } do
				hit = hit or onScreen(camera, part.CFrame:PointToWorldSpace(Vector3.new(x, y, z)), 0, 0, 0)
			end
		end
	end
	if not hit then
		return false
	end
	local cf = part.CFrame
	local halfHeight = math.abs(cf.RightVector.Y) * h.X + math.abs(cf.UpVector.Y) * h.Y + math.abs(cf.LookVector.Y) * h.Z
	local eye = camera.CFrame.Position
	for _, lift in { 0, 0.8, -0.8 } do
		if not cast(eye, part.Position + UP * (halfHeight * lift) - eye) then
			return true
		end
	end
	return false
end

-- 「한 번 본 뒤 minShow가 지나고 lookAway 동안 안 보임」이면 참.
local function lookedAway(state, camera, part, since, minShow, lookAway)
	local now = os.clock()
	local inView = seen(camera, part)
	state.seen = state.seen or inView
	if now - since < minShow then
		return false
	end
	if inView or not state.seen then
		state.away = nil
		return false
	end
	state.away = state.away or now
	return now - state.away >= lookAway
end

local function land()
	if body.landed then
		return
	end
	body.landed = os.clock()
	body.force.Force = Vector3.new(0, body.part.AssemblyMass * (workspace.Gravity - S(GRAVITY)), 0)
	playSound({ name = "corpse.fall", position = body.part.Position })
end

-- 시체를 떨어뜨린다. 돌려주는 것: 대역 모델, 바닥 점.
function CorpseScene.Drop(id)
	local floor, top = CorpseScene.Spot()
	if not floor then
		return nil
	end
	local toPlayer = flat(feetOf() - floor)
	toPlayer = toPlayer.Magnitude > S(0.1) and toPlayer.Unit or Vector3.zAxis
	local height = math.clamp(top - S(0.25), floor.Y + S(1.9), floor.Y + S(2.9))
	-- 발이 플레이어 쪽·아래로, 머리가 반대쪽으로 가게 눕혀 기울인다(유니티 CorpseDrop.Spawn의 계산과 같다. 그쪽 주석의 「머리가 플레이어 쪽」은 실제와 다름).
	local dir = toPlayer * math.sin(math.rad(70)) - UP * math.cos(math.rad(70))
	local model = build("mob.corpse", CFrame.new())
	local part = model.PrimaryPart
	part.CFrame = CFrame.lookAlong(Vector3.new(floor.X, height, floor.Z), dir) * CFrame.Angles(0, math.rad(90), 0)
	part.CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0, 1, 1)
	part.CanCollide, part.CanTouch = true, true
	for _, p in Players:GetPlayers() do -- 플레이어 몸과는 부딪히지 않는다(길을 막거나 밀지 않게)
		for _, d in p.Character and p.Character:GetDescendants() or {} do
			if d:IsA("BasePart") then
				local no = Instance.new("NoCollisionConstraint")
				no.Part0, no.Part1 = part, d
				no.Parent = part
			end
		end
	end
	local attachment = Instance.new("Attachment")
	attachment.Parent = part
	local force = Instance.new("VectorForce")
	force.Attachment0 = attachment
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Parent = part
	part.Anchored = false
	force.Force = Vector3.new(0, part.AssemblyMass * (workspace.Gravity - S(GRAVITY + D.ExtraGravity)), 0)
	part.AssemblyLinearVelocity = -UP * S(D.DropSpeed) + toPlayer * S(0.4)
	part.AssemblyAngularVelocity = UP:Cross(toPlayer) * random:NextNumber(1.5, 2.5) + random:NextUnitVector() * 0.8

	body = { model = model, part = part, force = force, born = os.clock() }
	part.Touched:Connect(function(other)
		if body and body.part == part and other.CanCollide and not other:IsDescendantOf(player.Character) then
			land()
		end
	end)
	print(("[연출] 시체 낙하 %s @%d,%d,%d"):format(id, floor.X, floor.Y, floor.Z))
	return model, floor
end

local function freeze()
	body.frozen = true
	body.part.Anchored = true
	body.part.CanCollide = false
end

local function updateBody(camera, dt)
	local now, part = os.clock(), body.part
	if not body.landed then
		if now - body.born > 0.8 then
			land()
		end
		return
	end
	if not body.frozen then
		-- 닿은 뒤에는 미끄러지지 않게 감쇠를 높여 그 자리에 무너지게 한다.
		part.AssemblyLinearVelocity *= math.max(0, 1 - 2.5 * dt)
		part.AssemblyAngularVelocity *= math.max(0, 1 - 3 * dt)
		local age = now - body.landed
		if age > 1.6 or (age > 0.8 and part.AssemblyLinearVelocity.Magnitude <= S(0.2)) then
			freeze()
		end
	end
	if lookedAway(body, camera, part, body.landed, D.MinShowSeconds, D.LookAwaySeconds) then
		print("[연출] 시체: 시선을 돌려 사라짐")
		body.model:Destroy()
		body = nil
		desk = { untilAt = now + 15 }
	end
end

-- 사람이 설 자리가 화면에 보이면 안 보일 때까지 기다린다(최대 15초).
local function updateDesk(camera)
	local at = point(D.DeskSpot)
	local spot = floorBelow(at + UP * S(0.5), at.Y)
	if os.clock() < desk.untilAt and onScreen(camera, spot + UP * S(1), 0, -0.05, -0.05) then
		return
	end
	desk = nil
	local toDoor = flat(point(D.DoorOutside) - spot)
	local model = build(RUNNER,CFrame.lookAlong(spot, toDoor.Unit))
	runner = { model = model, born = os.clock() }
	playSound({ name = "corpse.rasp", position = model.PrimaryPart.Position })
end

local function removeRunner()
	runner.model:Destroy()
	runner = nil
end

local function updateRunner(camera, dt)
	local part = runner.model.PrimaryPart
	local pivot = runner.model:GetPivot()
	local feet = part.Position - UP * (part.Size.Y / 2)
	if not runner.path then
		if os.clock() - runner.born > D.RunnerMaxLifeSeconds then
			removeRunner()
			return
		end
		local to = flat(camera.CFrame.Position - feet)
		if to.Magnitude <= S(D.RunTriggerDistance) then
			local inside, outside = point(D.DoorInside), point(D.DoorOutside)
			runner.path = {
				floorBelow(inside + UP * S(0.5), inside.Y),
				floorBelow(outside + UP * S(0.5), outside.Y),
			}
			runner.index, runner.t, runner.nextStutter, runner.stutter = 1, 0, 0, 1
			return
		end
		-- 서 있는 동안 몸을 천천히(120°/s) 플레이어 쪽으로 돌린다.
		if to.Magnitude > S(0.1) then
			local look = flat(pivot.LookVector).Unit
			local angle = look:Angle(to.Unit, UP)
			local step = math.rad(120) * dt
			local turn = CFrame.Angles(0, math.clamp(angle, -step, step), 0)
			runner.model:PivotTo(CFrame.new(pivot.Position) * turn * pivot.Rotation)
		end
		if lookedAway(runner, camera, part, runner.born, D.RunnerMinShowSeconds, D.RunnerLookAwaySeconds) then
			removeRunner()
		end
		return
	end

	-- 달린다: 기괴하게 빠르고 박자가 툭툭 튄다. 끝점에 닿으면 굳고, 가려지거나 시간이 다하면 사라진다.
	runner.t += dt
	if runner.t >= runner.nextStutter then
		runner.nextStutter = runner.t + random:NextNumber(0.15, 0.3)
		runner.stutter = random:NextNumber(D.StutterMin, D.StutterMax)
		if not runner.arrived then
			ClipPlayer.Walk(runner.model, RUNNER, D.RunSpeed * runner.stutter) -- 걸음과 이동이 같은 배수로 튄다
		end
	end
	local step = S(D.RunSpeed) * runner.stutter * dt
	local left = flat(runner.path[runner.index] - feet)
	if left.Magnitude > 0.001 then
		local dir = left.Unit
		local moved = dir * math.min(step, left.Magnitude)
		runner.model:PivotTo(CFrame.lookAlong(pivot.Position + moved, dir))
	end
	if left.Magnitude <= step then
		if runner.index < #runner.path then
			runner.index += 1
		else
			runner.arrived = true
			ClipPlayer.SetSpeed(runner.model, 0) -- 닿았다 — 그 자리에 굳는다
		end
	end
	local hidden = not onScreen(camera, part.Position, 0, -0.1, -0.1) or not seen(camera, part)
	if (runner.t > 0.15 and hidden) or runner.t >= D.RunMaxSeconds then
		removeRunner()
	end
end

-- 모델의 보이는 몸(투명 아님) 중 하나라도 화면에 걸려 있고 가림이 없는지.
local function modelSeen(camera, model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and seen(camera, d) then
			return true
		end
	end
	return false
end

local function updateLingering(camera)
	local now = os.clock()
	for i = #lingering, 1, -1 do
		local l = lingering[i]
		if l.model.Parent and now - l.since < D.UnseenMaxSeconds then
			if (l.holds and l.holds(l.model)) or modelSeen(camera, l.model) then
				l.away = nil
				continue
			end
			l.away = l.away or now
			if now - l.away < D.UnseenAwaySeconds then
				continue
			end
		end
		l.model:Destroy()
		table.remove(lingering, i)
	end
end

function CorpseScene.Update(camera, dt)
	if body then
		updateBody(camera, dt)
	end
	if desk then
		updateDesk(camera)
	end
	if runner then
		updateRunner(camera, dt)
	end
	updateLingering(camera)
end

function CorpseScene.Owns(model)
	return body ~= nil and body.model == model
end

-- 조우 창이 닫혔다: 보이는 동안은 남겨 둔다.
function CorpseScene.Release(model)
	if not body.frozen then
		freeze()
	end
	table.insert(lingering, { model = model, since = os.clock() })
	body = nil
end

-- 시체가 아닌 대역(소년)도 같은 규칙으로 시야에서 벗어나면 지운다. holds(model)가 참이면 「안 보임」으로 세지 않는다.
function CorpseScene.Linger(model, holds)
	table.insert(lingering, { model = model, since = os.clock(), holds = holds })
end

-- 붙잡힘: 서 있는 사람은 바로 지우고 새로 서지 않는다(CorpseRunner.Update의 IsNightActive). 달리는 중이면 끝까지 달린다(StandInExit).
function CorpseScene.NightClosed()
	desk = nil
	if runner and not runner.path then
		removeRunner()
	end
end

-- 재시작·하루 끝: 곧바로 지운다. 달리는 사람만 끝까지 달린다.
function CorpseScene.Clear()
	if body then
		body.model:Destroy()
	end
	for _, l in lingering do
		l.model:Destroy()
	end
	CorpseScene.NightClosed()
	table.clear(lingering)
	body = nil
end

function CorpseScene.Init(parent, buildStandIn, play)
	folder, build, playSound = parent, buildStandIn, play
end

return CorpseScene
