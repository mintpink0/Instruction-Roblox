--[[
	MannequinRush — 모형 급습(내 화면에만). 정본: MannequinRush.cs(70·91·103차).
	대면부터 꼼짝 않고 지켜본다(Watch) — 손전등 원뿔(LitRange m)에 가림 없이 들면 곧바로, 화면에서 UnseenSeconds초 벗어나면 그 사이,
	WatchMaxSeconds초가 지나면 그냥 → 고개를 홱 돌리고(Snap) 달려온다(StartSpeed → RunSpeed, AccelSeconds).
	손전등이 켜져 있으면 몸을 뚫고 지나가고(onArrived(true) — 점프스케어 + 뒤로 넘어짐), 꺼져 있으면 옆으로 비켜 스친다(onArrived(false)).
	달리는 길이 벽에 막히면(방으로 들어감) 거기서 사라진다.
	임시: 대역이 상자라 뼈 애니메이션(다리·팔·고개)은 없다 — 몸 들썩임만.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UnityFrame = require(Shared.UnityFrame)
local SensingRules = require(Shared.Core.SensingRules)
local FlashlightController = require(script.Parent.FlashlightController)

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

local function place(self, dir)
	local bob = 0
	if self.phase == "Run" or self.phase == "Through" or self.phase == "Pass" then
		local run = math.clamp(self.runT / R.AccelSeconds, 0, 1)
		bob = math.abs(math.sin(self.gait)) * (0.04 + (0.1 - 0.04) * run) -- 몸 들썩임
	end
	self.model:PivotTo(CFrame.lookAlong(self.feet + UP * (self.centerY + S(bob)), dir))
end

local function nextPhase(self, phase)
	self.phase, self.t = phase, 0
end

local function vanish(self)
	self.phase = "Done"
	for _, d in self.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1
		elseif d:IsA("BillboardGui") then
			d.Enabled = false
		end
	end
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
		end
	end
end

function MannequinRush.Clear()
	table.clear(runs)
end

return MannequinRush
