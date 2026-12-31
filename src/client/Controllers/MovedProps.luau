--[[
	MovedProps — 내 화면에서만 옮겨 놓는 맵 소품(점검 이상 [옮김]). 정본: InspectionAnomalies.MoveProp.
	서버(InspectionAnomalyService)가 NightHud "props"로 보내는 전체 목록대로, 맵의 원본은 숨기고 같은 소품을 옮긴 자리에 세운다.
	follow가 있으면 서버가 굴리는 몸통(DirectionRuntime)에 사본을 붙여 그린다(걷어차인 쓰레기통).
	스트리밍으로 원본이 나갔다 들어오면 원래 모습으로 되돌아오므로 주기적으로 다시 숨긴다.
]]

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DirectionSounds = require(ReplicatedStorage.Shared.DirectionSounds)

local CHECK_SECONDS = 0.5
local SAME_STUDS = 0.05

local MovedProps = {}

local items = {} -- { spec, original, saved, proxy, rope }
local gone = {} -- 숨기기만 하는 소품(과학실 바닥의 토르소, ScienceModel). 새 밤에도 그대로 숨겨 둔다
local folder

local function findOriginal(spec)
	local map = workspace:FindFirstChild("RobloxTest_Map")
	local chunk = map and map:FindFirstChild(spec.folder)
	if not chunk then return nil end
	for _, p in chunk:GetChildren() do -- 같은 이름이 둘 이상일 수 있어 자리까지 본다
		if p.Name == spec.name and (p.Position - spec.at).Magnitude < SAME_STUDS then return p end
	end
	return nil
end

local HIDDEN = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
local UNSEEN = { Transparency = 1, CastShadow = false }

local function playSound(key, parent)
	local entry = DirectionSounds.FindExact(key)
	if not entry then
		print(("[소리] %s 3D (에셋 없음)"):format(key))
		return
	end
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = entry.Id, entry.Volume or 1
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 20)
end

-- 몸통이 아직 안 왔으면 마지막 자리에 둔다.
local function follow(item)
	local runtime = workspace:FindFirstChild("DirectionRuntime")
	local body = runtime and runtime:FindFirstChild(item.spec.follow)
	local core = body and body:FindFirstChild("Core")
	if core then item.proxy.CFrame = core.CFrame * item.spec.offset end
end

local function apply(item)
	local original = findOriginal(item.spec)
	if not original then return end
	if item.spec.to and not item.proxy then
		local proxy = original:Clone()
		proxy.Anchored = true
		proxy.CFrame = item.spec.to
		if item.spec.size then -- 모습만 바뀐 소품(말아 올린 블라인드): 충돌은 원본에 남는다
			proxy.Size = item.spec.size
			proxy.CanCollide, proxy.CanQuery, proxy.CanTouch = false, false, false
		end
		if item.spec.ghost then proxy.CanCollide = false end -- 플레이어 몸은 지나간다
		proxy.Parent = folder
		if item.spec.sound then playSound(item.spec.sound, proxy) end
		item.proxy = proxy
	end
	local hide = if item.spec.size then UNSEEN else HIDDEN
	if item.original ~= original then
		item.original, item.saved = original, {}
		for k in hide do item.saved[k] = original[k] end
	end
	for k, v in hide do
		if original[k] ~= v then original[k] = v end
	end
end

local function makeRope(rope)
	local p = Instance.new("Part")
	p.Name = "Rope"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(rope.Length, rope.Diameter, rope.Diameter)
	p.CFrame = CFrame.new(rope.Center) * CFrame.Angles(0, 0, math.rad(90))
	p.Color = rope.Color
	p.Material = Enum.Material.Fabric
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Parent = folder
end

local function show(list)
	for _, item in items do
		if item.original then
			for k, v in item.saved do item.original[k] = v end
		end
	end
	folder:ClearAllChildren()
	items = {}
	for _, spec in list do
		local item = { spec = spec }
		table.insert(items, item)
		apply(item)
		if spec.rope then makeRope(spec.rope) end
	end
end

function MovedProps.Start()
	folder = Instance.new("Folder")
	folder.Name = "MovedProps"
	folder.Parent = workspace
	ReplicatedStorage.Shared.Remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		if kind == "props" then
			show(payload)
		elseif kind == "gone" then
			for _, spec in payload do
				local item = { spec = spec }
				table.insert(gone, item)
				apply(item)
			end
		end
	end)
	RunService.RenderStepped:Connect(function()
		for _, item in items do
			if item.spec.follow and item.proxy then follow(item) end
		end
	end)
	while true do
		task.wait(CHECK_SECONDS)
		for _, item in items do apply(item) end
		for _, item in gone do apply(item) end
	end
end

return MovedProps
