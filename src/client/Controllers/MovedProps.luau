--[[
	MovedProps — 내 화면에서만 옮겨 놓는 맵 소품(점검 이상 [옮김]). 정본: InspectionAnomalies.MoveProp.
	서버(InspectionAnomalyService)가 NightHud "props"로 보내는 전체 목록대로, 맵의 원본은 숨기고 같은 소품을 옮긴 자리에 세운다.
	스트리밍으로 원본이 나갔다 들어오면 원래 모습으로 되돌아오므로 주기적으로 다시 숨긴다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CHECK_SECONDS = 0.5
local SAME_STUDS = 0.05

local MovedProps = {}

local items = {} -- { spec, original, saved, proxy, rope }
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

local function apply(item)
	local original = findOriginal(item.spec)
	if not original then return end
	if not item.proxy then
		local proxy = original:Clone()
		proxy.Anchored = true
		proxy.CFrame = item.spec.to
		if item.spec.size then -- 모습만 바뀐 소품(말아 올린 블라인드): 충돌은 원본에 남는다
			proxy.Size = item.spec.size
			proxy.CanCollide, proxy.CanQuery, proxy.CanTouch = false, false, false
		end
		proxy.Parent = folder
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
		if kind == "props" then show(payload) end
	end)
	while true do
		task.wait(CHECK_SECONDS)
		for _, item in items do apply(item) end
	end
end

return MovedProps
