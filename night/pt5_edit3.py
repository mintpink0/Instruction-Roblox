import io,re
p="G:/Instruction-Roblox/Instruction-Roblox/src/client/Controllers/OddWater.luau"
s=io.open(p,encoding="utf-8").read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
a=s.index("local function slick("); b=s.index("local function drip(")
s=s[:a]+'''-- 얇은 삼각형 하나(쐐기 둘). 겹치는 데가 없어 반투명이어도 이음매가 진해지지 않는다.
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
		local k = 0.5 * (1 - rough * math.clamp(0.5 + math.noise(x * 1.4 + seed, z * 1.4, seed) + 0.5 * math.noise(x * 3.5, z * 3.5 + seed, seed), 0, 1))
		points[i] = cf * Vector3.new(x * k * spec.Size.X, 0, z * k * spec.Size.Z)
	end
	for i = 1, EDGES do triangle(parent, list, cf.Position, points[i], points[i % EDGES + 1], color) end
	for _, w in list do w.Transparency = transparency end
	return list
end

'''+s[b:]
r('''local SLICK_HEIGHT = 0.04
local LOBES = 9
''','''local THICKNESS = 0.02
local LIFT = Vector3.yAxis * 0.025 -- 바닥 얼룩 메시보다 위에 깐다
local EDGES = 28
local ROUGH = 0.45
local GLOSS = 0.08
local WATER_CLEAR, RED_CLEAR = 0.3, 0.12 -- 바닥 무늬가 비치는 정도(유니티 화면과 나란히 재지 않고 사진으로 정함)
''')
r("유니티의 물 무늬·머리카락 그림은 올리지 않아 눌린 타원과 가는 곡선으로 대신한다.","유니티의 물 무늬·머리카락 그림은 올리지 않아 얇은 면과 가는 곡선으로 대신한다.")
a=s.index("	local basin = slick("); b=s.index("	local fall = d.Drip.At.Y")
s=s[:a]+'''	local basin = pool(folder, d.Basin, d.Face, d.Water, WATER_CLEAR, 0.1)
	local floor = pool(folder, { At = d.Puddle.At + LIFT, Size = d.Puddle.Size }, d.Face, d.Water, WATER_CLEAR, ROUGH)
	local stain = pool(folder, { At = d.Stain.At - LIFT, Size = d.Stain.Size }, d.Face, d.Red, 1, ROUGH)
'''+s[b:]
a=s.index("		basin.Color ="); b=s.index("		water.Rate, water.Enabled")
s=s[:a]+'''		paint(basin, d, progress(t, d.Basin.Fade))
		paint(floor, d, progress(t, d.PuddleFade))
		local shown = progress(t, d.Stain.Fade)
		for _, p in stain do p.Transparency = 1 - shown * (1 - RED_CLEAR) end
'''+s[b:]
r("local function fountain(",'''local function paint(parts, d, k)
	local color = d.Water:Lerp(d.Red, k)
	for _, p in parts do
		p.Color = color
		p.Transparency = WATER_CLEAR + (RED_CLEAR - WATER_CLEAR) * k
	end
end

local function fountain(''')
r("	slick(folder, CFrame.lookAlong(d.Surface.At, d.Face), d.Surface.Size.X, d.Surface.Size.Z, d.Surface.Color)\n","	pool(folder, d.Surface, d.Face, d.Surface.Color, 0, 0)\n")
io.open(p,"w",encoding="utf-8",newline="").write(s)
