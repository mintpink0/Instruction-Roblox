--[[
	TrashCanKick — H-4 쓰레기통이 걷어차여 날아가는 물리(서버). 정본: TrashCanKick.Kick · OpenDirection.
	보이지 않는 몸통(캡슐)을 서버가 굴리고, 그 플레이어의 클라(MovedProps)가 쓰레기통 사본을 몸통에 붙여 그린다. 다른 플레이어에게는 원본이 그대로다.
	멈추면 몸통을 없애고 자리만 남긴다.
	외부 API: Launch(player, part, onMove, onRest) -> { name, offset, Destroy }
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local UnityFrame = require(ReplicatedStorage.Shared.UnityFrame)
local KickAim = require(ServerScriptService.Core.KickAim)
local DATA = require(ServerScriptService.Core.AnomalyData).Kick

local GRAVITY = UnityFrame.ToStuds(9.81)
local PROBE_HEIGHT = UnityFrame.ToStuds(0.35)
local PROBE_RADIUS = UnityFrame.ToStuds(0.22)
local CLOSE_SQR = 1.4 -- 수평 거리 제곱(m²)이 이보다 작으면 보는 쪽으로 찬다
local LINEAR_DAMPING, ANGULAR_DAMPING = 0.15, 0.4
local REST_SPEED, REST_SPIN, REST_SECONDS, MAX_SECONDS = 0.3, 0.3, 0.5, 15 -- stud/s, rad/s, 초
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- 원통은 X가 축이다

local TrashCanKick = {}
local serial = 0
local random = Random.new()

local function characters()
	local list = {}
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(list, p.Character) end
	end
	return list
end

local function aim(player, part)
	local root = player.Character.HumanoidRootPart
	local away = UnityFrame.ToMeters(1) * (DATA.Pivot - root.Position) * Vector3.new(1, 0, 1)
	local toPlayer = -away
	if away.Magnitude ^ 2 < CLOSE_SQR then away = root.CFrame.LookVector * Vector3.new(1, 0, 1) end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = { part, table.unpack(characters()) }
	local from = DATA.Pivot + Vector3.yAxis * PROBE_HEIGHT
	local reach = UnityFrame.ToStuds(KickAim.MaxFree)
	return KickAim.Direction(away.Unit, toPlayer, function(d)
		local hit = workspace:Spherecast(from, PROBE_RADIUS, d * reach, params)
		return if hit then UnityFrame.ToMeters(hit.Distance) else KickAim.MaxFree
	end)
end

local function makeBody(player, part)
	serial += 1
	local model = Instance.new("Model")
	model.Name = "KickedCan" .. serial
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	local r = DATA.Radius
	local straight = math.max(0.05, DATA.Height - 2 * r)
	local center = CFrame.new(part.Position) * UPRIGHT
	local core
	local function add(name, shape, size, x)
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size = name, shape, size
		p.CFrame = center * CFrame.new(x, 0, 0)
		p.Transparency = 1
		p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		p.CustomPhysicalProperties = PhysicalProperties.new(1, 0.6, 0) -- 유니티 기본 마찰, 튀지 않음
		p:SetAttribute("OwnerUserId", player.UserId)
		if core then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = core, p
			w.Parent = p
		end
		p.Parent = model
		return p
	end
	core = add("Core", Enum.PartType.Cylinder, Vector3.new(straight, r * 2, r * 2), 0)
	local parts = { core, add("Top", Enum.PartType.Ball, Vector3.one * r * 2, straight / 2), add("Bottom", Enum.PartType.Ball, Vector3.one * r * 2, -straight / 2) }
	model.PrimaryPart = core

	-- 플레이어 몸과 원본(다른 플레이어에게는 그대로 있다)은 지나간다
	local through = { part }
	for _, character in characters() do
		for _, d in character:GetDescendants() do
			if d:IsA("BasePart") and d.CanCollide then table.insert(through, d) end
		end
	end
	for _, p in parts do
		for _, other in through do
			local n = Instance.new("NoCollisionConstraint")
			n.Part0, n.Part1 = p, other
			n.Parent = p
		end
	end

	local at = Instance.new("Attachment")
	at.Parent = core
	local lift = Instance.new("VectorForce") -- 유니티 중력에 맞춘다
	lift.Attachment0 = at
	lift.ApplyAtCenterOfMass = true
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.Parent = core

	model.Parent = workspace.DirectionRuntime
	model:AddPersistentPlayer(player)
	lift.Force = Vector3.yAxis * core.AssemblyMass * (workspace.Gravity - GRAVITY)
	core:SetNetworkOwner(nil)
	return model, core
end

-- 걷어찬다. onMove(소품의 지금 CFrame)은 움직이는 동안 매 프레임, onRest(마지막 CFrame)은 멈췄을 때 한 번.
function TrashCanKick.Launch(player, part, onMove, onRest)
	local dir, free = aim(player, part)
	dir = CFrame.Angles(0, math.rad(random:NextNumber(-6, 6)), 0) * dir
	local model, core = makeBody(player, part)
	local offset = core.CFrame:ToObjectSpace(part.CFrame)
	core.AssemblyLinearVelocity = UnityFrame.ToStuds(1) * (dir * KickAim.Speed(free, DATA.KickSpeed) + Vector3.yAxis * DATA.LiftSpeed)
	core.AssemblyAngularVelocity = Vector3.yAxis:Cross(dir) * random:NextNumber(7, 11) + random:NextUnitVector() * random:NextNumber() ^ (1 / 3) * 3

	local handle = { name = model.Name, offset = offset }
	local still, total = 0, 0
	local connection
	function handle.Destroy()
		connection:Disconnect()
		model:Destroy()
	end
	connection = RunService.Heartbeat:Connect(function(dt)
		total += dt
		local v, w = core.AssemblyLinearVelocity, core.AssemblyAngularVelocity
		core.AssemblyLinearVelocity = v * (1 - LINEAR_DAMPING * dt)
		core.AssemblyAngularVelocity = w * (1 - ANGULAR_DAMPING * dt)
		local now = core.CFrame * offset
		onMove(now)
		still = if v.Magnitude < REST_SPEED and w.Magnitude < REST_SPIN then still + dt else 0
		if still >= REST_SECONDS or total >= MAX_SECONDS then
			handle.Destroy()
			onRest(now)
		end
	end)
	return handle
end

return TrashCanKick
