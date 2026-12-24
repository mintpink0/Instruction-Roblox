--[[
	MannequinRush — 모형 급습(내 화면에만). 정본: MannequinRush.cs(70·91·103차).
	대면부터 꼼짝 않고 지켜본다(Watch) — 손전등 원뿔(LitRange m)에 가림 없이 들면 곧바로, 화면에서 UnseenSeconds초 벗어나면 그 사이,
	WatchMaxSeconds초가 지나면 그냥 → 고개를 홱 돌리고(Snap) 달려온다(StartSpeed → RunSpeed, AccelSeconds).
	손전등이 켜져 있으면 몸을 뚫고 지나가고(onArrived(true) — 점프스케어 + 뒤로 넘어짐), 꺼져 있으면 옆으로 비켜 스친다(onArrived(false)).
	달리는 길이 벽에 막히면(방으로 들어감) 거기서 사라진다.
	뼈 자세(Pose)는 LateUpdate와 같다: 고개를 홱 돌리고, 달리는 동안 다리·팔을 걸음 위상(gait)으로 휘두른다. 상자 대역이면 몸 들썩임만.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UnityFrame = require(Shared.UnityFrame)
local SensingRules = require(Shared.Core.SensingRules)
local FlashlightController = require(script.Parent.FlashlightController)
local StandInModel = require(script.Parent.StandInModel)

local S, M = UnityFrame.ToStuds, UnityFrame.ToMeters
local UP = Vector3.yAxis

local MannequinRush = {}

-- 유니티 상수(MannequinRush.cs)
MannequinRush.LitRange = 25
MannequinRush.UnseenSeconds = 0.2
MannequinRush.WatchMaxSeconds = 12
MannequinRush.StillSeconds = 0.8
MannequinRush.SnapSeconds = 0.18
MannequinRush.RunSpeed = 13
MannequinRush.StartSpeed = 4
MannequinRush.AccelSeconds = 0.55
MannequinRush.ThroughDistance = 7
MannequinRush.HitDistance = 0.6
MannequinRush.SidestepDistance = 3.5
MannequinRush.PassSide = 0.75
MannequinRush.MaxRunSeconds = 7
MannequinRush.StrideCycle = 3.2
local R = MannequinRush

local player = Players.LocalPlayer
local runs = {} -- 진행 중인 급습
local random = Random.new()
local playAt -- Init에서 (소리 키, 위치)
local ignoreFolder

function MannequinRush.Init(folder, play)
	ignoreFolder, playAt = folder, play
end

-- 달리기 속도(m/s): 처음 StartSpeed에서 AccelSeconds 만에 RunSpeed(제곱 가속) × 덜컥거림.
function MannequinRush.SpeedAt(runT, jitter)
	local k = math.clamp(runT / R.AccelSeconds, 0, 1)
	return (R.StartSpeed + (R.RunSpeed - R.StartSpeed) * k * k) * jitter
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function params(self)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { ignoreFolder, player.Character, self.model }
	return p
end

-- 두 점 사이에 가리는 것이 없는지(자기·플레이어 제외).
local function clear(self, from, to)
	local d = to - from
	if d.Magnitude < S(0.01) then
		return true
	end
	return workspace:Raycast(from, d.Unit * math.max(0, d.Magnitude - S(0.1)), params(self)) == nil
end

local function chest(self)
	return self.feet + UP * S(1.3)
end

local function lit(self, camera)
	if not FlashlightController.IsOn() then
		return false
	end
	local origin = camera.CFrame.Position
	if not SensingRules.InBeam(UnityFrame.PointToUnity(origin), UnityFrame.DirToUnity(camera.CFrame.LookVector), UnityFrame.PointToUnity(chest(self)), R.LitRange) then
		return false
	end
	return clear(self, origin, chest(self))
end

local function seen(self, camera)
	local v, onScreen = camera:WorldToViewportPoint(chest(self))
	if not onScreen or v.Z <= 0 then
		return false
	end
	local eye = camera.CFrame.Position
	return clear(self, eye, chest(self)) or clear(self, eye, self.feet + UP * S(1.75))
end

local function inView(self, camera)
	local v = camera:WorldToViewportPoint(self.feet + UP * S(1.2))
	local x, y = v.X / camera.ViewportSize.X, v.Y / camera.ViewportSize.Y
	return v.Z > 0 and x > -0.05 and x < 1.05 and y > -0.05 and y < 1.05
end

local function blocked(self, dir, meters)
	local from = self.feet + UP * S(1)
	return workspace:Spherecast(from, S(0.25), dir * S(meters), params(self)) ~= nil
end

local function isRunning(phase)
	return phase == "Run" or phase == "Through" or phase == "Pass"
end

-- 몸 들썩임(m)
function MannequinRush.Bob(phase, runT, gait)
	if not isRunning(phase) then
		return 0
	end
	return math.abs(math.sin(gait)) * (0.04 + (0.1 - 0.04) * math.clamp(runT / R.AccelSeconds, 0, 1))
end

local function place(self, dir)
	self.model:PivotTo(CFrame.lookAlong(self.feet + UP * (self.centerY + S(R.Bob(self.phase, self.runT, self.gait))), dir))
end

local function lerp(a, b, k)
	return a + (b - a) * k
end

-- 뼈 자세(LateUpdate). 각도는 유니티 부호. 부모 뼈부터 돌린다. eye = 카메라 자리, t = 이 단계의 초.
function MannequinRush.Pose(model, phase, t, runT, gait, eye)
	local head = StandInModel.Bone(model, "head")
	if not head then
		return
	end
	StandInModel.ResetPose(model)
	local body = model.PrimaryPart.CFrame
	if isRunning(phase) then
		local right = body.RightVector
		local function turn(name, degrees)
			StandInModel.TurnBone(model, name, StandInModel.AxisTurn(right, degrees))
		end
		local k = math.clamp(runT / R.AccelSeconds, 0, 1) -- 첫 걸음은 작게 → 다 펼친 달리기
		local s, c = math.sin(gait), math.cos(gait)
		-- 곧게 선 채 살짝 앞으로 기울인다.
		turn("spine", 6 + 4 * k)
		turn("chest", 3)
		-- 다리: 앞으로 = 오른쪽 축 −. 무릎은 뒤로 접힘(+), 발목은 지면에 맞춰.
		local swing, knee = lerp(30, 58, k), lerp(45, 105, k)
		turn("thigh.L", -swing * s - 8 * k)
		turn("thigh.R", swing * s - 8 * k)
		turn("shin.L", knee * math.max(0, -c) + 12)
		turn("shin.R", knee * math.max(0, c) + 12)
		turn("foot.L", -18 * math.max(0, -c))
		turn("foot.R", -18 * math.max(0, c))
		-- 팔: 다리와 반대로 크게 휘두르고 팔꿈치를 접는다.
		local arm, fore = lerp(35, 65, k), -lerp(40, 80, k)
		turn("upper_arm.L", arm * s)
		turn("upper_arm.R", -arm * s)
		turn("forearm.L", fore)
		turn("forearm.R", fore)
	end
	if phase == "Still" or phase == "Watch" then
		return
	end
	-- 고개: 홱 플레이어 쪽으로(Snap), 달리는 동안도 노려본다. 지나간 뒤(Through·Pass)에는 비튼 것만 남는다.
	local w = if phase == "Snap" then math.clamp(t / R.SnapSeconds, 0, 1) else 1
	w = w * w * (3 - 2 * w)
	local forward = body.LookVector
	if phase == "Snap" or phase == "Run" then
		local look = (eye - head.TransformedWorldCFrame.Position).Unit
		local axis = forward:Cross(look)
		if axis.Magnitude > 1e-4 then
			StandInModel.TurnBone(model, "head", CFrame.fromAxisAngle(axis.Unit, forward:Angle(look) * w))
		end
	end
	StandInModel.TurnBone(model, "head", StandInModel.AxisTurn(forward, -14 * w)) -- 고개를 살짝 비튼다(관절 인형)
end

local function nextPhase(self, phase)
	self.phase, self.t = phase, 0
end

local function vanish(self)
	self.phase = "Done"
	StandInModel.Vanish(self.model)
end

local function fire(self, through)
	if through then
		playAt(self.id .. ".release", chest(self) - UP * S(0.1)) -- 쌩 — 스쳐 가는 소리
	end
	local cb = self.onArrived
	self.onArrived = nil
	if cb then
		local ok, err = pcall(cb, through)
		if not ok then
			warn("[MannequinRush] " .. tostring(err))
		end
	end
end

local function currentSpeed(self, dt)
	self.runT += dt
	self.jitterLeft -= dt
	if self.jitterLeft <= 0 then
		self.jitterLeft = 0.1 + random:NextNumber() * 0.12
		self.jitter = 0.85 + random:NextNumber() * 0.3
	end
	self.speed = R.SpeedAt(self.runT, self.jitter)
	return self.speed
end

-- 걸음 위상을 거리만큼 돌리고 발이 닿을 때마다 쿵.
local function advance(self, meters)
	local u = math.clamp((self.speed - R.StartSpeed) / (R.RunSpeed - R.StartSpeed), 0, 1)
	local stride = 1.6 + (R.StrideCycle - 1.6) * u
	self.gait += meters * (math.pi * 2 / math.max(0.5, stride))
	local stepIndex = math.floor(self.gait / math.pi)
	if stepIndex ~= self.lastStep then
		self.lastStep = stepIndex
		playAt("step.HALL.run", self.feet + UP * S(0.1))
	end
end

local function run(self, root, dt)
	local to = flat(root.Position - self.feet)
	local dist = M(to.Magnitude)
	local dir = dist > 1e-3 and to.Unit or self.dir
	if not FlashlightController.IsOn() and dist < R.SidestepDistance then
		-- 불을 끄고 기다리면 — 옆으로 비켜 어깨를 스치고 지나간다.
		local side = UP:Cross(dir).Unit
		if random:NextNumber() < 0.5 then
			side = -side
		end
		self.dir, self.passOffset, self.passed = dir, side * S(R.PassSide), 0
		nextPhase(self, "Pass")
		fire(self, false)
		return
	end
	if dist <= R.HitDistance then
		-- 멈추지 않고 몸을 뚫는다 — 부르는 쪽이 점프스케어 + 넘어짐.
		self.dir, self.passOffset, self.passed = dir, Vector3.zero, 0
		nextPhase(self, "Through")
		fire(self, true)
		return
	end
	self.dir = self.dir:Lerp(dir, math.clamp(dt * 14, 0, 1)).Unit
	local step = currentSpeed(self, dt) * dt
	if blocked(self, dir, math.min(step, dist) + 0.35) or self.runT > R.MaxRunSeconds then
		vanish(self) -- 벽에 막힘(플레이어가 방으로 들어감) — 거기서 사라진다
		return
	end
	self.feet += dir * S(math.min(step, dist + 0.2))
	advance(self, step)
	place(self, self.dir)
end

-- 뚫고(스치고) 지난 뒤 — 같은 방향으로 내달리다 화면 밖이거나 ThroughDistance에서 사라진다.
local function coast(self, root, camera, dt)
	local step = currentSpeed(self, dt) * dt
	local move = self.dir * S(step)
	if self.phase == "Pass" then
		move += self.passOffset * math.clamp(dt / 0.25, 0, 1) -- 옆으로 비키는 것은 처음 0.25초에
	end
	self.feet += move
	advance(self, step)
	place(self, self.dir)
	self.passed += step
	local behind = flat(self.feet - root.Position):Dot(flat(root.CFrame.LookVector)) < 0
	if self.passed >= R.ThroughDistance or (self.t > 0.25 and (behind or not inView(self, camera))) or self.t > 1.5 then
		vanish(self)
	end
end

local function update(self, camera, dt)
	self.t += dt
	local root = rootOf()
	if not root or not self.model.Parent then
		vanish(self)
		return
	end
	local phase = self.phase
	if phase == "Watch" then
		if lit(self, camera) then
			print("[MannequinRush] 손전등에 비춰짐 — 달려옴")
			nextPhase(self, "Snap")
			return
		end
		self.unseen = seen(self, camera) and 0 or self.unseen + dt
		if self.unseen >= R.UnseenSeconds or self.t >= R.WatchMaxSeconds then
			print("[MannequinRush] " .. (self.unseen >= R.UnseenSeconds and "시야에서 벗어남" or "오래 버팀") .. " — 달려옴")
			nextPhase(self, "Snap")
		end
	elseif phase == "Still" then
		if self.t >= R.StillSeconds then
			nextPhase(self, "Snap")
		end
	elseif phase == "Snap" then
		if self.t >= R.SnapSeconds then
			-- 몸통도 플레이어 쪽으로
			local d = flat(root.Position - self.feet)
			if d.Magnitude > 1e-2 then
				self.dir = d.Unit
				place(self, self.dir)
			end
			playAt("step.HALL.run", self.feet + UP * S(0.1))
			nextPhase(self, "Run")
		end
	elseif phase == "Run" then
		run(self, root, dt)
	elseif phase == "Through" or phase == "Pass" then
		coast(self, root, camera, dt)
	end
end

-- 시작한다. model = 대역(PrimaryPart = 몸), feet = 발 점. waitForTrigger면 비추거나 화면에서 벗어날 때까지 지켜본다.
function MannequinRush.Begin(id, model, feet, onArrived, waitForTrigger)
	local body = model.PrimaryPart
	local self = {
		id = id, model = model, feet = feet, centerY = body.Position.Y - feet.Y,
		dir = flat(body.CFrame.LookVector).Unit, onArrived = onArrived,
		phase = waitForTrigger and "Watch" or "Still", t = 0, runT = 0, gait = 0, lastStep = 0,
		unseen = 0, speed = 0, jitter = 1, jitterLeft = 0, passed = 0, passOffset = Vector3.zero,
	}
	runs[self] = true
	return self
end

function MannequinRush.Finished(self)
	return self.phase == "Done"
end

function MannequinRush.Update(camera, dt)
	for self in runs do
		if self.phase == "Done" then
			runs[self] = nil
		else
			update(self, camera, dt)
			if self.phase ~= "Done" then
				R.Pose(self.model, self.phase, self.t, self.runT, self.gait, camera.CFrame.Position)
			end
		end
	end
end

function MannequinRush.Clear()
	table.clear(runs)
end

return MannequinRush
