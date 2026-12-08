--[[
	DirectionController — 연출의 보이고 들리는 쪽(내 화면에만). 정본: DirectionStage.cs · SightProbe.cs · LightGroup.cs.
	서버(DirectionService)가 보낸 것을 연출 ID별로 만들고, "clear"에서 되돌린다. 여기서 만든 것은 workspace.DirectionLocal에만 둔다.
	대역을 알아보면(화면 안쪽 · 가림 없음 · 이어서) 서버에 "seen"을 보낸다.
	임시: 대역 = 상자(StandInShapes) · 소리 표가 비어 있으면 출력 창에 키를 찍는다 · 등이 없는 방의 소등은 안에 있는 동안 화면을 어둡게.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreData = require(Shared.Core.CoreData)
local UnityFrame = require(Shared.UnityFrame)
local StandInShapes = require(Shared.StandInShapes)
local DirectionSounds = require(Shared.DirectionSounds)
local FlashlightController = require(script.Parent.FlashlightController)
local CorpseScene = require(script.Parent.CorpseScene)
local FootstepScene = require(script.Parent.FootstepScene)

local Sight = CoreData.Encounter.Sight
local Stage = CoreData.Encounter.Stage
local S = UnityFrame.ToStuds
local DARKEN_BRIGHTNESS = -0.25 -- 임시: 등이 없는 방의 소등 표시
local CUE_BASE = Color3.new(0.08, 0.22, 0.11) -- C4 등 재질 바탕색(RedLightSpot.CueBase, 어두운 초록)

local player = Players.LocalPlayer
local remote

local DirectionController = {}

local folder
local staged = {} -- id -> { models = {}, undo = {} }
local probes = {} -- id -> { look = Vector3?, seen = 초 }
local gazeWaits = {} -- { id, held, fire }
local darkRooms = {} -- id -> { center, size }
local swaying = {} -- PointLight -> 기준 밝기(C4 초록 등이 숨 쉬듯 흔들림)
local clock = 0
local darken

local function stage(id)
	local st = staged[id]
	if not st then
		st = { models = {}, undo = {} }
		staged[id] = st
	end
	return st
end

local function clear(id)
	probes[id] = nil
	darkRooms[id] = nil
	local st = staged[id]
	if not st then
		return
	end
	staged[id] = nil
	for _, m in st.models do
		if CorpseScene.Owns(m) then
			CorpseScene.Release(m) -- 보이는 동안은 남는다
		else
			m:Destroy()
		end
	end
	for i = #st.undo, 1, -1 do
		st.undo[i]()
	end
end

local function clearAll()
	for id in table.clone(staged) do
		clear(id)
	end
	table.clear(probes)
	table.clear(gazeWaits)
	table.clear(darkRooms)
	CorpseScene.Clear()
end

-- ── 대역 ─────────────────────────────────────────────
local function hiddenPart(parent, position)
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(position)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

local function buildStandIn(standIn, cframe)
	local shape = StandInShapes.Of(standIn)
	local model = Instance.new("Model")
	model.Name = standIn
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = shape.Size / UnityFrame.MetersPerStud
	body.CFrame = cframe * CFrame.new(0, S(shape.CenterY), 0)
	body.Color = shape.Color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide, body.CanQuery, body.CanTouch = false, false, false
	body.Parent = model
	model.PrimaryPart = body

	local tag = Instance.new("BillboardGui") -- 임시: 어떤 대역인지 알아보게
	tag.Size = UDim2.fromOffset(140, 18)
	tag.StudsOffsetWorldSpace = Vector3.new(0, body.Size.Y / 2 + 0.5, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(150, 150, 150)
	label.TextSize = 12
	label.Text = "[임시] " .. standIn
	label.Parent = tag
	tag.Parent = body

	model.Parent = folder
	return model
end

local function spawnStandIn(data)
	table.insert(stage(data.id).models, buildStandIn(data.standIn, data.cframe))
end

local function bodyOf(id)
	local st = staged[id]
	local model = st and st.models[1]
	return model and model.PrimaryPart
end

-- ── 보기 판정 ─────────────────────────────────────────
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

-- 카메라에서 그 점까지 가리는 것이 없는지. 대상 앞 GlassDepth m 안의 창·유리는 가림이 아니다.
local function unobstructed(from, to, glass)
	local ignore = { folder, player.Character }
	local vec = to - from
	for _ = 1, 8 do
		rayParams.FilterDescendantsInstances = ignore
		local r = workspace:Raycast(from, vec, rayParams)
		if not r then
			return true
		end
		local name = string.lower(r.Instance.Name .. " " .. r.Instance.Parent.Name)
		if not (glass and vec.Magnitude - r.Distance < S(Sight.GlassDepth) and (string.find(name, "window") or string.find(name, "glass"))) then
			return false
		end
		table.insert(ignore, r.Instance)
	end
	return false
end

local function pointVisible(camera, point)
	local v = camera:WorldToViewportPoint(point)
	if v.Z <= S(0.1) or v.Z > S(Sight.MaxDistance) then
		return false
	end
	local x, y, margin = v.X / camera.ViewportSize.X, v.Y / camera.ViewportSize.Y, Sight.ScreenMargin
	if x < margin or x > 1 - margin or y < margin or y > 1 - margin then
		return false
	end
	return unobstructed(camera.CFrame.Position, point, true)
end

local function recognized(camera, id, probe)
	if probe.look then
		local to = probe.look - camera.CFrame.Position
		return to.Magnitude <= S(Sight.MaxDistance) and UnityFrame.AngleDegrees(camera.CFrame.LookVector, to) <= Stage.DoorLookAngle
	end
	local body = bodyOf(id)
	if not body then
		return false
	end
	return pointVisible(camera, body.Position + Vector3.new(0, body.Size.Y / 2 * 0.65, 0)) or pointVisible(camera, body.Position)
end

-- 대상을 화면 가운데 GazeAngle° 안에서 가림 없이 보는가(몸 상자에서 시선에 가장 가까운 점을 가운데로 조금 당긴 곳).
local function gazed(camera, body)
	local eye, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local along = math.max(S(0.1), (body.Position - eye):Dot(forward))
	local lp = body.CFrame:PointToObjectSpace(eye + forward * along)
	local h = body.Size / 2
	local closest = body.CFrame:PointToWorldSpace(Vector3.new(math.clamp(lp.X, -h.X, h.X), math.clamp(lp.Y, -h.Y, h.Y), math.clamp(lp.Z, -h.Z, h.Z)))
	local aim = closest:Lerp(body.Position, 0.25)
	return UnityFrame.AngleDegrees(forward, aim - eye) <= Stage.GazeAngle and unobstructed(eye, aim, false)
end

-- ── 조명 ─────────────────────────────────────────────
-- 그 공간 상자(천장 등까지 높이는 넉넉히)의 등. 손전등(CurrentCamera 아래)은 빼고.
local function lightsIn(center, size)
	local half = size / 2 + Vector3.new(S(0.25), S(2), S(0.25))
	local mid = center + Vector3.new(0, S(1), 0)
	local found = {}
	local camera = workspace.CurrentCamera
	for _, d in workspace:GetDescendants() do
		if d:IsA("Light") and not d:IsDescendantOf(camera) and not d:IsDescendantOf(folder) then
			local parent = d.Parent
			local at = parent:IsA("Attachment") and parent.WorldPosition or parent:IsA("BasePart") and parent.Position
			if at then
				local off = at - mid
				if math.abs(off.X) <= half.X and math.abs(off.Y) <= half.Y and math.abs(off.Z) <= half.Z then
					table.insert(found, d)
				end
			end
		end
	end
	return found
end

local function addLamp(id, position, range, color, brightness)
	local holder = hiddenPart(folder, position)
	local light = Instance.new("PointLight")
	light.Range = math.min(60, range)
	light.Color = color
	light.Brightness = brightness
	light.Parent = holder
	table.insert(stage(id).models, holder)
	return light
end

-- C4 등 자체(같은 폴더·같은 이름의 LOD 형제 포함)의 재질을 어두운 초록으로(RedLightSpot.TintLamp).
-- 임시: Roblox 등에는 발광 맵이 없다 — 유니티의 「발광 맵 없는 등」처럼 바탕색만 바꾸고 바로 아래 초록 점광이 비춘다.
local function tintLamp(id, lamp)
	local key = string.gsub(lamp.Name, "_LOD%d+$", "")
	local st = stage(id)
	for _, part in lamp.Parent:GetChildren() do
		if part:IsA("BasePart") and string.gsub(part.Name, "_LOD%d+$", "") == key and (part.Position - lamp.Position).Magnitude < S(1) then
			local target = part:FindFirstChildOfClass("SurfaceAppearance") or part
			local was = target.Color
			target.Color = CUE_BASE
			table.insert(st.undo, function()
				target.Color = was
			end)
		end
	end
end

local function blackout(data)
	local st = stage(data.id)
	for _, light in lightsIn(data.center, data.size) do
		local was = light.Enabled
		light.Enabled = false
		table.insert(st.undo, function()
			light.Enabled = was
		end)
	end
	darkRooms[data.id] = { center = data.center, size = data.size }
end

local function updateDarken(camera)
	local inside = false
	for _, room in darkRooms do
		local d, h = camera.CFrame.Position - room.center, room.size / 2
		if math.abs(d.X) <= h.X and math.abs(d.Y) <= h.Y and math.abs(d.Z) <= h.Z then
			inside = true
			break
		end
	end
	darken.Enabled = inside
end

-- ── 소리 ─────────────────────────────────────────────
local function playNow(data)
	local entry = DirectionSounds.Find(data.name)
	if not entry then
		print(("[소리] %s @%d,%d,%d%s (에셋 없음)"):format(data.name, data.position.X, data.position.Y, data.position.Z, data.far and " 멀리" or ""))
		return
	end
	local holder = hiddenPart(folder, data.position)
	local s = Instance.new("Sound")
	s.SoundId = entry.Id
	s.Volume = entry.Volume or 1
	s.Parent = holder
	s:Play()
	Debris:AddItem(holder, 20)
end

local function playSound(data)
	if data.gazeId and bodyOf(data.gazeId) then
		table.insert(gazeWaits, { id = data.gazeId, held = 0, data = data })
	else
		playNow(data)
	end
end

local function flicker()
	if not FlashlightController.IsOn() then
		return
	end
	task.spawn(function()
		for i = 0, 2 do
			FlashlightController.SetCut(true)
			task.wait(0.07 + i * 0.03)
			FlashlightController.SetCut(false)
			task.wait(0.12)
		end
	end)
end

local function onFrame(dt)
	local camera = workspace.CurrentCamera
	for id, probe in probes do
		if recognized(camera, id, probe) then
			probe.seen += dt
			if probe.seen >= Sight.RecognizeSeconds then
				probe.seen = 0 -- 서버가 공간 조건으로 거를 수 있어 거둘 때까지 다시 잰다
				remote:FireServer("seen", id)
			end
		else
			probe.seen = math.max(0, probe.seen - dt * 2)
		end
	end
	for i = #gazeWaits, 1, -1 do
		local w = gazeWaits[i]
		local body = bodyOf(w.id)
		if not body then
			table.remove(gazeWaits, i) -- 그사이 연출이 끝났다
		else
			w.held = gazed(camera, body) and w.held + dt or 0
			if w.held >= Stage.GazeHold then
				table.remove(gazeWaits, i)
				playNow(w.data)
			end
		end
	end
	clock += dt
	for light, base in swaying do
		light.Brightness = base * (0.82 + 0.18 * math.sin(clock * 1.7) + 0.06 * (math.noise(clock * 5, 0.3) + 0.5))
	end
	updateDarken(camera)
	CorpseScene.Update(camera, dt)
	FootstepScene.Update(camera, dt)
end

local handlers = {
	spawn = spawnStandIn,
	corpseForeshadow = function(data)
		local floor, top = CorpseScene.Spot()
		if floor then
			playNow({ name = data.name, position = Vector3.new(floor.X, top, floor.Z) })
		end
	end,
	corpse = function(data)
		-- 전조 때 고른 자리를 다시 쓰지 않는다 — 떨어지는 지금의 시선으로 고른다.
		local model, floor = CorpseScene.Drop(data.id)
		if model then
			table.insert(stage(data.id).models, model)
			playSound({ name = data.name, position = floor, gazeId = data.id })
		end
	end,
	probe = function(data)
		probes[data.id] = { look = data.look, seen = 0 }
	end,
	stopProbe = function(data)
		probes[data.id] = nil
	end,
	blackout = blackout,
	lamp = function(data)
		-- 색이 없으면 T5 불 켜진 칸(노란 등), 있으면 C4 초록 등
		local c = data.color
		local light = addLamp(data.id, data.position, data.range, c and Color3.new(c[1], c[2], c[3]) or Color3.new(1, 0.85, 0.6), data.brightness or 2)
		if data.tintPart and data.tintPart.Parent then
			tintLamp(data.id, data.tintPart)
		end
		if data.sway then
			swaying[light] = light.Brightness
			table.insert(stage(data.id).undo, function()
				swaying[light] = nil
			end)
		end
	end,
	footstepRun = function(data)
		local cancel = FootstepScene.Run(data)
		if cancel then
			table.insert(stage(data.id).undo, cancel)
		else
			playNow({ name = data.name, position = data.from }) -- 소리 원본이 없으면 한 점 소리로
		end
	end,
	followSteps = function(data)
		local cancel = FootstepScene.Follow(function(cmd)
			remote:FireServer(cmd, data.id)
		end)
		table.insert(stage(data.id).undo, cancel)
	end,
	sound = playSound,
	flicker = flicker,
	clear = function(data)
		clear(data.id)
	end,
	clearAll = clearAll,
}

function DirectionController.Start()
	folder = Instance.new("Folder")
	folder.Name = "DirectionLocal"
	folder.Parent = workspace
	CorpseScene.Init(folder, buildStandIn, playNow)
	FootstepScene.Init(folder)
	darken = Instance.new("ColorCorrectionEffect")
	darken.Name = "DirectionDarken"
	darken.Brightness = DARKEN_BRIGHTNESS
	darken.Enabled = false
	darken.Parent = Lighting
	remote = Shared:WaitForChild("Remotes"):WaitForChild("Direction")
	remote.OnClientEvent:Connect(function(cmd, data)
		local handler = handlers[cmd]
		if handler then
			handler(data)
		end
	end)
	RunService.RenderStepped:Connect(onFrame)
end

return DirectionController
