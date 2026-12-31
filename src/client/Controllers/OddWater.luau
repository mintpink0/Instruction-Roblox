--[[
	OddWater — 내 화면에만 있는 물(점검 이상 [켬]). 정본: InspectionAnomalies.FountainEvent(HorrorEvent_BloodyFountain) · ToiletBowls.Blood(ToiletBloodGush).
	서버(InspectionAnomalyService)가 NightHud "waters"로 보내는 전체 목록대로 세운다. Key가 같은 물은 그대로 둔다(한 번뿐인 연출이 다시 나지 않게).
	- 식수대: 물이 고이고 떨어지다가, 앞에 다가서면 검붉게 변하고 천장에서도 떨어진다. 끝난 뒤 안 보면 처음 물로 한 번 되돌아간다.
	- 변기: 핏물과 머리카락. 가까이 가면 핏물이 한 번 솟는다.
	유니티의 물 무늬·머리카락 그림은 올리지 않아 얇은 면과 가는 곡선으로 대신한다.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PlayerRules = require(ReplicatedStorage.Shared.Config.PlayerRules)

local DROP_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local THICKNESS = 0.002 -- 더 두꺼우면 옆면이 비쳐 이음매가 줄무늬로 보인다
local LIFT = Vector3.yAxis * 0.025 -- 바닥 얼룩 메시보다 위에 깐다
local EDGES = 40
local ROUGH = 0.45
local GLOSS = 0.08
local WATER_CLEAR, RED_CLEAR = 0.3, 0.12 -- 바닥 무늬가 비치는 정도(유니티 화면과 나란히 재지 않고 사진으로 정함)
local STRANDS = 26

local OddWater = {}

local items = {} -- Key -> { folder, step(dt, body) }
local root

local function holder(parent, cf)
	local p = Instance.new("Part")
	p.Name = "Holder"
	p.Size = Vector3.one * 0.05
	p.CFrame = cf
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

-- 얇은 삼각형 하나(쐐기 둘). 겹치는 데가 없어 반투명이어도 이음매가 진해지지 않는다.
local function triangle(parent, list, a, b, c, color)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Dot(ab) > ac:Dot(ac) and ab:Dot(ab) > bc:Dot(bc) then
		c, a = a, c
	elseif ac:Dot(ac) > bc:Dot(bc) and ac:Dot(ac) > ab:Dot(ab) then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	for i, edge in { ab, ac } do
		local w = Instance.new("WedgePart")
		w.Name = "Slick"
		w.Size = Vector3.new(THICKNESS, height, math.abs(edge:Dot(back)))
		w.CFrame = if i == 1 then CFrame.fromMatrix((a + b) / 2, right, up, back) else CFrame.fromMatrix((a + c) / 2, -right, up, -back)
		w.Color = color
		w.Material = Enum.Material.SmoothPlastic
		w.Reflectance = GLOSS
		w.Anchored = true
		w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = false, false, false, false
		w.Parent = parent
		table.insert(list, w)
	end
end

-- 납작한 물 면. rough = 가장자리가 고르지 않은 정도(0이면 타원). 유니티 물 무늬처럼 상자를 넘지 않는다.
local function pool(parent, spec, face, color, transparency, rough)
	local cf = CFrame.lookAlong(spec.At, face)
	local seed = spec.Size.Z * 7.3
	local list, points = {}, {}
	for i = 1, EDGES do
		local a = i / EDGES * 2 * math.pi
		local x, z = math.cos(a), math.sin(a)
		local k = 0.5 * (1 - rough * math.clamp(0.5 + math.noise(x * 1.4 + seed, z * 1.4, seed) + 0.3 * math.noise(x * 2.2, z * 2.2 + seed, seed), 0, 1))
		points[i] = cf * Vector3.new(x * k * spec.Size.X, 0, z * k * spec.Size.Z)
	end
	for i = 1, EDGES do triangle(parent, list, cf.Position, points[i], points[i % EDGES + 1], color) end
	for _, w in list do w.Transparency = transparency end
	return list
end

local function drip(parent, at, fall, size, gravity, color)
	local e = Instance.new("ParticleEmitter")
	e.Texture = DROP_TEXTURE
	e.Color = ColorSequence.new(color)
	e.Transparency = NumberSequence.new(0)
	e.Size = NumberSequence.new(size)
	e.Speed = NumberRange.new(0)
	e.Acceleration = Vector3.yAxis * -gravity
	e.Lifetime = NumberRange.new(math.sqrt(2 * fall / gravity))
	e.LightInfluence = 1
	e.Enabled = false
	e.Parent = holder(parent, CFrame.new(at))
	return e
end

local function progress(t, window) return math.clamp((t - window[1]) / (window[2] - window[1]), 0, 1) end

-- 화면 안에 있고 가운데까지 가리지 않았는지(HorrorUnseenReset.IsWatched). slack = 자기 겉면·점검 상자에 막히는 만큼.
local function watched(at, size, distance)
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local dist = (at - eye).Magnitude
	if dist > distance then return false end
	local onScreen = false
	for i = 0, 7 do
		local corner = at + size / 2 * Vector3.new(i % 2 * 2 - 1, i // 2 % 2 * 2 - 1, i // 4 * 2 - 1)
		if select(2, camera:WorldToViewportPoint(corner)) then onScreen = true break end
	end
	if not onScreen then return false end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character, camera }
	local hit = workspace:Raycast(eye, at - eye, params)
	return hit == nil or hit.Distance >= dist - size.Magnitude / 2 - 0.4
end

local function paint(parts, d, k)
	local color = d.Water:Lerp(d.Red, k)
	for _, p in parts do
		p.Color = color
		p.Transparency = WATER_CLEAR + (RED_CLEAR - WATER_CLEAR) * k
	end
end

local function fountain(folder, d)
	local basin = pool(folder, d.Basin, d.Face, d.Water, WATER_CLEAR, 0.1)
	local floor = pool(folder, { At = d.Puddle.At + LIFT, Size = d.Puddle.Size }, d.Face, d.Water, WATER_CLEAR, ROUGH)
	local stain = pool(folder, { At = d.Stain.At - LIFT, Size = d.Stain.Size }, d.Face, d.Red, 1, ROUGH)
	local fall = d.Drip.At.Y - d.Drip.Floor
	local water = drip(folder, d.Drip.At, fall, d.Drip.Size, d.Drip.Gravity, d.Water:Lerp(Color3.new(1, 1, 1), 0.35)) -- 어두운 데서도 방울이 보이게 물 무늬의 밝은 쪽 색
	local red = drip(folder, d.Drip.At, fall, d.Drip.Size, d.Drip.Gravity, d.Red)
	local ceiling = {}
	for i, c in d.CeilingDrips do
		ceiling[i] = drip(folder, c.At, c.At.Y - d.Drip.Floor, d.Drip.Size, d.Drip.Gravity, d.Red)
		ceiling[i].Rate = c.Rate
	end

	local function pose(t)
		paint(basin, d, progress(t, d.Basin.Fade))
		paint(floor, d, progress(t, d.PuddleFade))
		local shown = progress(t, d.Stain.Fade)
		for _, p in stain do p.Transparency = 1 - shown * (1 - RED_CLEAR) end
		water.Rate, water.Enabled = d.Drip.Rate, t < d.Drip.WaterUntil
		red.Rate = d.Drip.Rate + (d.Drip.RedRate - d.Drip.Rate) * progress(t, { d.Drip.RedFrom, d.PuddleFade[2] })
		red.Enabled = t >= d.Drip.RedFrom
		for i, c in d.CeilingDrips do ceiling[i].Enabled = t >= c.From end
	end
	pose(0)

	local t, unseen, done = nil, 0, false
	local modelAt = d.Basin.At
	return function(dt, body)
		if done then return end
		if not t then
			local off, reach = body - d.Zone.At, d.Zone.Size / 2 + Vector3.one * PlayerRules.BodyRadius -- 몸이 구역에 닿으면
			if math.abs(off.X) <= reach.X and math.abs(off.Z) <= reach.Z and math.abs(off.Y) <= reach.Y then t = 0 end
			return
		end
		if t < d.Seconds then
			t = math.min(d.Seconds, t + dt)
			pose(t)
			return
		end
		local seen = watched(modelAt, Vector3.new(1.5, 1.5, 1.1), d.WatchDistance) or watched(d.Stain.At, Vector3.new(d.Stain.Size.X, 0.1, d.Stain.Size.Z), d.WatchDistance)
		unseen = if seen then 0 else unseen + dt
		if unseen >= d.UnseenSeconds then
			done = true
			pose(0)
		end
	end
end

local function hair(folder, h)
	local base = holder(folder, CFrame.new(h.At))
	local random = Random.new(math.floor(h.Size.X * 1000))
	local function point()
		local a, r = random:NextNumber(0, 2 * math.pi), math.sqrt(random:NextNumber()) * 0.5
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.new(math.cos(a) * r * h.Size.X, random:NextNumber(0.02, 0.05), math.sin(a) * r * h.Size.Z) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
		at.Parent = base
		return at
	end
	for _ = 1, STRANDS do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = point(), point()
		b.CurveSize0, b.CurveSize1 = random:NextNumber(-0.35, 0.35), random:NextNumber(-0.35, 0.35)
		b.Width0, b.Width1 = 0.03, 0.012
		b.Segments = 12
		b.Color = ColorSequence.new(h.Color)
		b.Transparency = NumberSequence.new(0)
		b.LightInfluence = 1
		b.FaceCamera = true
		b.Parent = base
	end
end

local function toilet(folder, d)
	pool(folder, d.Surface, d.Face, d.Surface.Color, 0, 0)
	for _, h in d.Hair do hair(folder, h) end
	local emitters = {}
	for i, g in d.Gush do
		local e = Instance.new("ParticleEmitter")
		e.Name = "Gush"
		e.Texture = DROP_TEXTURE
		e.Color = ColorSequence.new(g.Color)
		e.Transparency = NumberSequence.new(0)
		e.Size = NumberSequence.new((g.Size[1] + g.Size[2]) / 2)
		e.Speed = NumberRange.new(g.Speed[1], g.Speed[2])
		e.Lifetime = NumberRange.new(g.Life[1], g.Life[2])
		e.Acceleration = Vector3.yAxis * -g.Gravity
		e.SpreadAngle = Vector2.new(g.Angle, g.Angle)
		e.EmissionDirection = Enum.NormalId.Front
		e.LightInfluence = 1
		e.Enabled = false
		e.Parent = holder(folder, CFrame.lookAlong(d.GushAt, g.Dir))
		emitters[i] = e
	end
	local played = false
	return function(_, body)
		if played or ((body - d.GushAt) * Vector3.new(1, 0, 1)).Magnitude >= d.GushRadius then return end
		played = true
		folder:SetAttribute("Gushed", true)
		for i, e in emitters do e:Emit(d.Gush[i].Count) end
	end
end

local function show(list)
	local keep = {}
	for _, spec in list do
		keep[spec.Key] = true
		if items[spec.Key] then continue end
		local folder = Instance.new("Folder")
		folder.Name = "Water"
		folder.Parent = root
		items[spec.Key] = { folder = folder, step = (if spec.Gush then toilet else fountain)(folder, spec) }
	end
	for key, item in items do
		if not keep[key] then
			item.folder:Destroy()
			items[key] = nil
		end
	end
end

function OddWater.Start()
	root = Instance.new("Folder")
	root.Name = "OddWater"
	root.Parent = workspace
	ReplicatedStorage.Shared.Remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		if kind == "waters" then show(payload) end
	end)
	RunService.Heartbeat:Connect(function(dt)
		local character = Players.LocalPlayer.Character
		local part = character and character:FindFirstChild("HumanoidRootPart")
		if not part then return end
		for _, item in items do item.step(dt, part.Position) end
	end)
end

return OddWater
