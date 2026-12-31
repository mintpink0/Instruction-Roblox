--[[
	OddLights — 내 화면에만 켜지는 약한 빛(점검 이상 [빛]). 정본: InspectionAnomalies.Glow · Card · Mirror · Blind · GlowFlasks · Tick.
	서버(InspectionAnomalyService)가 NightHud "glows"로 보내는 전체 목록대로 세운다. 깜빡임은 Brightness와 투명도만 바꾼다
	glass가 있으면 맵의 유리 위에 빛나는 막을 덧씌운다(S-5). 원본은 바꾸지 않는다.
	(소등·깜빡임 연출은 Enabled를 껐다 되돌리므로 서로 덮어쓰지 않는다).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MovedProps = require(script.Parent.MovedProps)

local PIXELS_PER_STUD = 200
local GLASS_SCALE = 1.02 -- 원본 유리와 겹쳐 떨리지 않게
local GLASS_CHECK_SECONDS = 0.5
-- 유니티 Dot 텍스처(가운데가 진하고 가장자리가 번진 점)를 겹친 원으로 흉내 낸다: { 지름 비율, 불투명도 }
local DOT_RINGS = { { 1, 0.1 }, { 0.78, 0.2 }, { 0.58, 0.35 }, { 0.36, 0.7 } }

local OddLights = {}

local items = {} -- { spec, light, images = { { frame, alpha } }, glass = { [번호] = 막 } }
local folder

-- 유니티 Tick의 깜빡임 배수. PerlinNoise(0~1)와 같은 분포가 되게 math.noise를 옮긴다.
function OddLights.Flicker(t, hz, seed)
	local n = (math.noise(t * hz, seed) + 0.69) / 1.483
	return if n > 0.64 then 0.04 elseif n > 0.58 then 0.45 else 1
end

local function holder(cf, size)
	local p = Instance.new("Part")
	p.Name = "OddLight"
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = folder
	return p
end

local function addDot(item, dot)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(dot.Size, dot.Size)
	gui.StudsOffset = Vector3.new(0, 0, dot.Push)
	gui.LightInfluence = 0
	for _, ring in DOT_RINGS do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(ring[1], ring[1])
		f.BackgroundColor3 = dot.Color
		f.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		f.Parent = gui
		table.insert(item.images, { frame = f, alpha = dot.Alpha * ring[2] })
	end
	gui.Parent = holder(CFrame.new(dot.At), Vector3.one * 0.05)
end

local function addTube(item, tube)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = tube.Color
	f.BorderSizePixel = 0
	local fade = Instance.new("UIGradient") -- 유니티 Bar 텍스처: 위아래로 번진다
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.94),
		NumberSequenceKeypoint.new(0.25, 0.43),
		NumberSequenceKeypoint.new(0.4, 0),
		NumberSequenceKeypoint.new(0.6, 0),
		NumberSequenceKeypoint.new(0.75, 0.43),
		NumberSequenceKeypoint.new(1, 0.94),
	})
	fade.Parent = f
	f.Parent = gui
	table.insert(item.images, { frame = f, alpha = tube.Alpha })
	gui.Parent = holder(CFrame.lookAlong(tube.At, tube.Face), Vector3.new(tube.Width, tube.Height, 0.05))
end

-- 원본이 스트리밍으로 아직 없으면 다음 확인 때 씌운다.
local function coverGlass(item)
	for i, spec in item.spec.glass.parts do
		local original = not item.glass[i] and MovedProps.FindOriginal(spec)
		if not original then continue end
		local p = original:Clone()
		p.Name = "GlassGlow"
		p.TextureID = ""
		p.Material = Enum.Material.Neon
		p.Color = item.spec.color
		p.Size *= GLASS_SCALE
		p.Transparency = 1 - item.spec.glass.alpha
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Parent = folder
		item.glass[i] = p
	end
end

local function apply(item, k)
	item.light.Brightness = item.spec.brightness * k
	for _, image in item.images do image.frame.BackgroundTransparency = 1 - image.alpha * k end
	for _, p in item.glass do p.Transparency = 1 - item.spec.glass.alpha * k end
end

local function add(spec)
	local item = { spec = spec, images = {}, glass = {} }
	local light = Instance.new(if spec.to then "SpotLight" else "PointLight")
	light.Color = spec.color
	light.Range = spec.range
	light.Shadows = false
	if spec.to then
		light.Angle = spec.angle
		light.Face = Enum.NormalId.Front
	end
	light.Parent = holder(if spec.to then CFrame.lookAt(spec.at, spec.to) else CFrame.new(spec.at), Vector3.one * 0.05)
	item.light = light
	for _, dot in spec.dots or {} do addDot(item, dot) end
	if spec.tube then addTube(item, spec.tube) end
	if spec.glass then coverGlass(item) end
	apply(item, 1)
	table.insert(items, item)
end

local function show(list)
	folder:ClearAllChildren()
	items = {}
	for _, spec in list do add(spec) end
end

function OddLights.Start()
	folder = Instance.new("Folder")
	folder.Name = "OddLights"
	folder.Parent = workspace
	ReplicatedStorage.Shared.Remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		if kind == "glows" then show(payload) end
	end)
	RunService.RenderStepped:Connect(function()
		for _, item in items do
			if item.spec.hz then apply(item, OddLights.Flicker(time(), item.spec.hz, item.spec.seed)) end
		end
	end)
	while true do
		task.wait(GLASS_CHECK_SECONDS)
		for _, item in items do
			if item.spec.glass then coverGlass(item) end
		end
	end
end

return OddLights
