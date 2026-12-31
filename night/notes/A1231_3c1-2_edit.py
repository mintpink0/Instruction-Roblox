# 일회용: A1231_3c1-2 편집(덤프 도구·Core·서비스·클라)
import io
U = "G:/NCAI_BrokenCompass/horror house/Builds/RobloxTest/tools/"
R = "G:/Instruction-Roblox/Instruction-Roblox/src/"
out = []
def sub(path, pairs):
    raw = io.open(path, encoding="utf-8", newline="").read()
    crlf = "\r\n" in raw
    s = raw.replace("\r\n", "\n")
    for a, b in pairs:
        assert s.count(a) == 1, (path, s.count(a), a[:70])
        s = s.replace(a, b)
    out.append((path, s.replace("\n", "\r\n") if crlf else s))

sub(U + "nightduty_rbx_anomaly.cs", [
(r"""        sb.Append("\t\t} },\n");
    }
}
sb.Append("\t},\n");

// [빛]""", r"""        sb.Append("\t\t} },\n");
    }
    // S-6 기욺(TiltOnWall) · H-6 돌아 나옴(BenchOut): 그날 고정인 두 쪽 × 구간 4. S-4 돎(SpinGlobe) · C-3 없음(HideProp·EmptyMark).
    System.Func<string, float[]> Deg = name => (float[])T.GetField(name, flags).GetValue(null);
    System.Func<UnityEngine.Transform, UnityEngine.Vector3, UnityEngine.Vector3, float, string> Around = (p, pivot, axis, deg) => {
        var q = UnityEngine.Quaternion.AngleAxis(deg, axis);
        return To(p, pivot + q * (p.position - pivot), q * p.rotation);
    };
    {
        var p = RuntimeInspectTargets.Prop("135017", 0); var b = BoundsOf(p, null); Check("135017", p);
        var normal = b.size.x < b.size.z ? UnityEngine.Vector3.right : UnityEngine.Vector3.forward;
        sb.Append("\t\t[\"135017\"] = { Mesh = \"Map_Map\", Pivot = " + P(p.position) + ", HideTwin = true, SideKey = \".sign\", Sides = { -- 겹친 두 번째 지도는 숨긴다\n");
        foreach (var sign in new[] { 1f, -1f }) {
            sb.Append("\t\t\t{");
            for (int i = 1; i <= 4; i++) sb.Append(" " + Around(p, b.center, normal, sign * Deg("TiltDegreesByBand")[i]) + ",");
            sb.Append(" },\n");
        }
        sb.Append("\t\t} },\n");
    }
    {
        var p = RuntimeInspectTargets.Prop("135006", 0); var b = BoundsOf(p, null); Check("135006", p);
        var wall = (UnityEngine.Vector3)Call("WallDirection", new object[] { b.center, p });
        note += " wall=" + wall;
        var along = b.size.x > b.size.z ? UnityEngine.Vector3.right : UnityEngine.Vector3.forward;
        float half = UnityEngine.Mathf.Max(b.extents.x, b.extents.z);
        sb.Append("\t\t[\"135006\"] = { Mesh = \"Bench_Bench\", Pivot = " + P(p.position) + ", SideKey = \".end\", Sides = {\n");
        foreach (var end in new[] { 1f, -1f }) {
            var pivot = b.center + along * end * (half - 0.15f); var far = b.center - along * end * half;
            sb.Append("\t\t\t{");
            for (int i = 1; i <= 4; i++) {
                float deg = Deg("BenchDegreesByBand")[i];
                var swung = pivot + UnityEngine.Quaternion.AngleAxis(deg, UnityEngine.Vector3.up) * (far - pivot);
                if (UnityEngine.Vector3.Dot(swung - far, -wall) < 0f) deg = -deg;
                sb.Append(" " + Around(p, pivot, UnityEngine.Vector3.up, deg) + ",");
            }
            sb.Append(" },\n");
        }
        sb.Append("\t\t} },\n");
    }
    {
        var p = RuntimeInspectTargets.Prop("135015", 0); var b = BoundsOf(p, null); Check("135015", p);
        sb.Append("\t\t[\"135015\"] = { Mesh = \"Globe_Globe\", Pivot = " + P(b.center) + ", Spin = {");
        for (int i = 1; i <= 4; i++) sb.Append(" " + F(-Deg("SpinDegreesByBand")[i]) + ",");   // 거울이라 도는 쪽의 부호가 바뀐다
        sb.Append(" } }, -- 초당 각도(도)\n");
    }
    {
        var j = Judge("C-3"); var p = j.parent; var b = BoundsOf(p, j); Check("135009", p);
        float y = (float)Call("FloorY", new object[] { b.center, b.min.y });
        var fwd = Flat(p.forward).sqrMagnitude > 0.0001f ? Flat(p.forward) : UnityEngine.Vector3.forward;
        var ext = UnityEngine.Quaternion.Inverse(UnityEngine.Quaternion.LookRotation(fwd, UnityEngine.Vector3.up)) * b.size;
        note += " floor=" + F(y) + " bottom=" + F(b.min.y);
        sb.Append("\t\t[\"135009\"] = { Mesh = \"LibraryLadder\", Mark = { At = " + P(new UnityEngine.Vector3(b.center.x, y, b.center.z)) + ", Face = Vector3.new(" + F(-fwd.x) + ", 0, " + F(fwd.z) + "), Width = " + F(UnityEngine.Mathf.Max(0.35f, UnityEngine.Mathf.Abs(ext.x)) * 1.05f / 0.28f)
            + ", Length = " + F(UnityEngine.Mathf.Max(0.35f, UnityEngine.Mathf.Abs(ext.z)) * 1.05f / 0.28f) + ", Color = Color3.new(0.03, 0.026, 0.022), Alpha = 0.9 } }, -- 사라지고 바닥에 자국만 남는다\n");
    }
}
sb.Append("\t},\n");

// [빛]"""),
(r"""        note += " moonFloor=" + F(floorY);
    }
""", r"""        note += " moonFloor=" + F(floorY);
    }
    {
        var c = new UnityEngine.Color(1f, 0.16f, 0.1f); var sum = UnityEngine.Vector3.zero; int n = 0; string at = ""; string first = "";
        for (int i = 0; i < RuntimeInspectTargets.PropCount("135016"); i++) foreach (var r in RuntimeInspectTargets.Prop("135016", i).GetComponentsInChildren<UnityEngine.Renderer>()) {
            if (r.name.StartsWith("Inspect ")) continue;
            sum += r.bounds.center; n++; at += "\t\t\t\t" + P(r.bounds.center) + ",\n"; if (n == 1) first = P(r.bounds.center);
        }
        sb.Append("\t\t[\"135016\"] = {\n\t\t\tMesh = \"Aged_Erlenmeyer_Flask\", PropAt = " + first + ",\n\t\t\t" + Light(sum / n, c, 1.8f, 0.7f) + ",\n\t\t\tEmission = " + Bands(g => 1.1f * g) + ", -- 유리 발광(빛 색에 곱함)\n\t\t\tGlass = {\n" + at + "\t\t\t},\n\t\t},\n");
        note += " flasks=" + n;
    }
"""),
])
sub(U + "README_tools.md", [
("A1231_3c1-1에서 C-4·T-5·L-5·K-3·C-5·K-2)", "A1231_3c1-1에서 C-4·T-5·L-5·K-3·C-5·K-2, A1231_3c1-2에서 S-6·H-6·C-3·S-4)"),
("[빛](H-1·C-2·S-2·T-3·L-2, 12-31 PT4)", "[빛](H-1·C-2·S-2·T-3·L-2, 12-31 PT4, S-5는 A1231_3c1-2)"),
])

sub(R + "server/Core/AnomalyPlaces.luau", [
("Chair = 옮길 소품 번호(K-2만) }. 옮김 연출이 없는 항목은 nil.\n",
 "Chair = 옮길 소품 번호(K-2만), Spin = 제자리에서 도는 { Pivot, Speed }(S-4만) }.\n-- C-3은 { Mark = 소품이 사라진 바닥의 자국 }뿐이다. 옮김 연출이 없는 항목은 nil.\n"),
("	elseif d.Spots then\n", """	elseif d.Sides then -- 두 쪽 중 그날 하나, 각도는 구간대로(TiltOnWall · BenchOut)
		local turn = d.Sides[self:_index(day, itemId .. d.SideKey, #d.Sides) + 1][band]
		return { Move = moveOf(d.Pivot, turn.To, turn) }
	elseif d.Spin then
		return { Move = CFrame.identity, Spin = { Pivot = d.Pivot, Speed = d.Spin[band] } }
	elseif d.Mark then
		return { Mark = d.Mark }
	elseif d.Spots then
"""),
])
sub(R + "server/Core/AnomalyLights.luau", [
("Blind · AddFlicker)", "Blind · AddFlicker · GlowFlasks)"),
("dots = d.Dots, tube = d.Tube,\n",
 "dots = d.Dots, tube = d.Tube,\n			-- 유리 발광(S-5): 더해지는 밝기를 덧씌우는 막의 진하기로 바꾼다(세질수록 1에 가까워짐)\n			glass = d.Emission and { alpha = 1 - math.exp(-d.Emission[band]) },\n"),
])
sub(R + "server/Services/InspectionAnomalyService.luau", [
("	  K-2만 예외: 의자 둘 중 하나만 돌고, 둘을 함께 감싼 기준점은 그대로다.\n",
 "	  예외: K-2(의자 둘 중 하나만 돌고, 둘을 함께 감싼 기준점은 그대로) · S-4(제자리에서 돎) · C-3(사다리만 사라지고 기준점이 남아 [없음]으로 보고한다).\n"),
("L-2는 블라인드도 말아 올린다.", "L-2는 블라인드도 말아 올리고, S-5는 유리도 붉게 빛난다."),
("K-3 · C-5 · K-2, [빛] H-1 · C-2 · S-2 · T-3 · L-2,", "K-3 · C-5 · K-2 · S-6 · H-6 · C-3 · S-4, [빛] H-1 · C-2 · S-2 · T-3 · L-2 · S-5,"),
("parts = 함께 옮길 메시(part 포함), chairs", "parts = 함께 옮길 메시(part 포함. S-5는 빛나는 유리들), chairs"),
("			props[id] = { part = best, judge = judge, parts = AnomalyData.Items[id] and samePropMeshes(map, d.Mesh, best), chairs = d.Chairs and chairs }\n",
 "			local parts = if AnomalyData.Items[id] then samePropMeshes(map, d.Mesh, best) else {}\n			for _, at in d.Glass or {} do table.insert(parts, (nearestMesh(map, d.Mesh, at))) end\n			props[id] = { part = best, judge = judge, parts = parts, chairs = d.Chairs and chairs }\n"),
("rope = if part == look.moved[1] then look.rope else nil })\n		end\n",
 "rope = if part == look.moved[1] then look.rope else nil, spin = look.spin })\n		end\n		for i, part in look.hide or {} do -- to가 없으면 클라가 숨기기만 한다\n			table.insert(list, { folder = part.Parent.Name, name = part.Name, at = part.Position, mark = if i == 1 then look.mark else nil })\n		end\n"),
("	if look.kicked then look.kicked.Destroy() end\n",
 "	if look.kicked then look.kicked.Destroy() end\n	for _, part in look.hide or {} do SensorService.SetHidden(player, part, false) end\n"),
("	local made = { band = band, glow = look.glow }\n",
 "	local made = { band = band, glow = look.glow }\n	if look.glow.glass then\n		look.glow.glass.parts = {}\n		for _, p in props[id].parts do table.insert(look.glow.glass.parts, { folder = p.Parent.Name, name = p.Name, at = p.Position }) end\n	end\n"),
("else prop.parts, rope = place.Rope }\n	e.looks[id] = look\n	if place.Chair then return true end -- 기준점이 제자리(소품은 기준점 상자 안에서 돈다)\n",
 "else prop.parts, rope = place.Rope, spin = place.Spin }\n	if place.Mark then\n		look.moved, look.hide, look.mark = nil, prop.parts, place.Mark\n	elseif AnomalyData.Items[id].HideTwin then\n		look.moved, look.hide = { prop.parts[1] }, { table.unpack(prop.parts, 2) }\n	end\n	e.looks[id] = look\n	for _, part in look.hide or {} do SensorService.SetHidden(player, part, true) end\n	if place.Chair or place.Spin or place.Mark then return true end -- 기준점이 제자리\n"),
])
sub(R + "client/Controllers/MovedProps.luau", [
("	follow가 있으면", "	to가 없으면 숨기기만 하고, mark가 있으면 그 자리 바닥에 자국을 그린다(C-3). spin이 있으면 제자리에서 계속 돈다(S-4).\n	follow가 있으면"),
("local MovedProps = {}\n", """-- 유니티 Footprint 그림(가장자리가 번지고 테두리가 짙은 네모)을 겹치지 않는 고리로 흉내 낸다: { 바깥 끝(반폭 비율), 불투명도 }
local MARK_RINGS = { { 0.62, 0.52 }, { 0.74, 0.56 }, { 0.86, 0.89 }, { 0.92, 0.22 }, { 1, 0.03 } }
local MARK_PIXELS_PER_STUD = 100
local MARK_LIFT = 0.025 -- 바닥 얼룩 메시보다 위

local MovedProps = {}
"""),
("local function show(list)\n", """local function makeMark(mark)
	local p = Instance.new("Part")
	p.Name = "Mark"
	p.Size = Vector3.new(mark.Width, 0.05, mark.Length)
	p.CFrame = CFrame.lookAlong(mark.At + Vector3.yAxis * (MARK_LIFT - 0.025), mark.Face)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = MARK_PIXELS_PER_STUD
	gui.LightInfluence = 1
	local inner = 0
	for _, ring in MARK_RINGS do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.BackgroundColor3 = mark.Color
		f.BorderSizePixel = 0
		local clear = 1 - ring[2] * mark.Alpha
		if inner == 0 then
			f.Size = UDim2.fromScale(ring[1], ring[1])
			f.BackgroundTransparency = clear
		else
			f.Size = UDim2.fromScale(inner, inner)
			f.BackgroundTransparency = 1
			local stroke = Instance.new("UIStroke")
			stroke.Color = mark.Color
			stroke.Transparency = clear
			stroke.Thickness = (ring[1] - inner) * math.min(mark.Width, mark.Length) / 2 * MARK_PIXELS_PER_STUD
			stroke.LineJoinMode = Enum.LineJoinMode.Miter
			stroke.Parent = f
		end
		f.Parent = gui
		inner = ring[1]
	end
	gui.Parent = p
	p.Parent = folder
end

-- 시각으로 각도를 정해, 목록을 다시 받아 새로 세워도 튀지 않는다.
local function spin(item)
	local s = item.spec.spin
	local turn = CFrame.Angles(0, math.rad(workspace:GetServerTimeNow() * s.Speed % 360), 0)
	item.proxy.CFrame = CFrame.new(s.Pivot) * turn * CFrame.new(-s.Pivot) * item.spec.to
end

local function show(list)
"""),
("		if spec.rope then makeRope(spec.rope) end\n", "		if spec.rope then makeRope(spec.rope) end\n		if spec.mark then makeMark(spec.mark) end\n"),
("			if item.spec.follow and item.proxy then follow(item) end\n", "			if item.spec.follow and item.proxy then follow(item) end\n			if item.spec.spin and item.proxy then spin(item) end\n"),
("local function findOriginal(spec)\n", "-- 맵의 원본 메시. spec = { folder, name, at }. 스트리밍으로 아직 없으면 nil.\nfunction MovedProps.FindOriginal(spec)\n"),
("	local original = findOriginal(item.spec)\n", "	local original = MovedProps.FindOriginal(item.spec)\n"),
])
sub(R + "client/Controllers/OddLights.luau", [
("Mirror · Blind · Tick.\n", "Mirror · Blind · GlowFlasks · Tick.\n"),
("	(소등·깜빡임 연출은", "	glass가 있으면 맵의 유리 위에 빛나는 막을 덧씌운다(S-5). 원본은 바꾸지 않는다.\n	(소등·깜빡임 연출은"),
("local PIXELS_PER_STUD = 200\n", "local MovedProps = require(script.Parent.MovedProps)\n\nlocal PIXELS_PER_STUD = 200\nlocal GLASS_SCALE = 1.02 -- 원본 유리와 겹쳐 떨리지 않게\nlocal GLASS_CHECK_SECONDS = 0.5\n"),
("local items = {} -- { spec, light, images = { { frame, alpha } } }\n", "local items = {} -- { spec, light, images = { { frame, alpha } }, glass = { [번호] = 막 } }\n"),
("local function apply(item, k)\n", """-- 원본이 스트리밍으로 아직 없으면 다음 확인 때 씌운다.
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
"""),
("1 - image.alpha * k end\nend\n", "1 - image.alpha * k end\n	for _, p in item.glass do p.Transparency = 1 - item.spec.glass.alpha * k end\nend\n"),
("	local item = { spec = spec, images = {} }\n", "	local item = { spec = spec, images = {}, glass = {} }\n"),
("	apply(item, 1)\n", "	if spec.glass then coverGlass(item) end\n	apply(item, 1)\n"),
("item.spec.seed)) end\n		end\n	end)\n", "item.spec.seed)) end\n		end\n	end)\n	while true do\n		task.wait(GLASS_CHECK_SECONDS)\n		for _, item in items do\n			if item.spec.glass then coverGlass(item) end\n		end\n	end\n"),
])
sub(R + "tests/AnomalyTests.luau", [
("local function suiteDays()\n", """local function suiteSides()
	local judges = workspace.RobloxTest_Map.JudgeTargets
	local function judgeAt(id) return judges["JT_" .. InspectionCatalog.Find(id).TargetId].Position end
	local map, bench = propAt("135017", judgeAt("135017")), propAt("135006", judgeAt("135006"))
	for side = 0, 1 do
		for band, degrees in { 35, 90, 150, 180 } do -- S-6: 벽에 붙은 채 가운데 둘레로 기운다
			local move = fixed(side):Pick("135017", 2, band).Move
			near(`S-6 제자리 {side} {band}`, move * map.Position, map.Position)
			near(`S-6 벽 법선은 그대로 {side} {band}`, move.LookVector, -Vector3.zAxis)
			check(`S-6 각도 {side} {band}`, math.abs(math.deg(math.acos(math.clamp(move.UpVector.Y, -1, 1))) - degrees) < 0.1, move.UpVector)
		end
		for band, degrees in { 25, 40, 55, 70 } do -- H-6: 한쪽 끝을 축으로 돈다
			local move = fixed(side):Pick("135006", 2, band).Move
			near(`H-6 똑바로 {side} {band}`, move.UpVector, Vector3.yAxis)
			check(`H-6 각도 {side} {band}`, math.abs(math.deg(math.acos(math.clamp(move.LookVector:Dot(-Vector3.zAxis), -1, 1))) - degrees) < 0.1, move.LookVector)
			check(`H-6 바닥 높이는 그대로 {side} {band}`, math.abs((move * bench.Position).Y - bench.Position.Y) < 0.01)
		end
	end
	local a, b = fixed(0):Pick("135006", 2, 4).Move * bench.Position, fixed(1):Pick("135006", 2, 4).Move * bench.Position
	check("H-6 어느 끝이든 같은 쪽(복도)으로 나온다", (a.X - bench.Position.X) * (b.X - bench.Position.X) > 1, `{a} {b}`)
	check("H-6 두 끝은 서로 다른 자리", (a - b).Magnitude > 1)
	check("S-6 겹친 두 번째 지도를 숨긴다", AnomalyData.Items["135017"].HideTwin == true)
end

local function suiteStay()
	local last = 0
	for band = 1, 4 do -- S-4: 제자리에서 돌고 구간이 오르면 빨라진다
		local pick = fixed(0):Pick("135015", 2, band)
		check("S-4 제자리 " .. band, pick.Move == CFrame.identity)
		check("S-4 구간이 오르면 빨라진다 " .. band, math.abs(pick.Spin.Speed) > last, pick.Spin.Speed)
		last = math.abs(pick.Spin.Speed)
	end
	check("S-4 지구본이 축 위에 있다", propAt("135015", AnomalyData.Items["135015"].Pivot) ~= nil)
	local gone = fixed(0):Pick("135009", 2, 1) -- C-3: 옮기지 않고 사라진다
	local ladder = propAt("135009", workspace.RobloxTest_Map.JudgeTargets["JT_inspect.C-3"].Position)
	check("C-3 옮길 자리가 없다", gone.Move == nil and gone.Mark ~= nil)
	check("C-3 자국은 사다리 아래 바닥", ((gone.Mark.At - ladder.Position) * Vector3.new(1, 0, 1)).Magnitude < 0.1 and math.abs(gone.Mark.At.Y - (ladder.Position.Y - ladder.Size.Y / 2)) < 0.2, gone.Mark.At)
	local flasks = AnomalyData.Lights["135016"]
	for i, at in flasks.Glass do -- S-5: 빛날 유리가 모두 맵에 있다
		local found = false
		for _, p in workspace.RobloxTest_Map:GetDescendants() do
			if p:IsA("MeshPart") and string.find(p.Name, flasks.Mesh, 1, true) and (p.Position - at).Magnitude < 0.05 then found = true end
		end
		check("S-5 유리가 맵에 있다 " .. i, found, at)
	end
	check("S-5만 유리가 빛난다", AnomalyLights.Look("135016", 1, 7).glow.glass ~= nil and AnomalyLights.Look("135001", 1, 7).glow.glass == nil)
	check("S-5 구간이 오르면 더 붉다", AnomalyLights.Look("135016", 4, 7).glow.glass.alpha > AnomalyLights.Look("135016", 1, 7).glow.glass.alpha)
end

local function suiteDays()
"""),
('"135001", "135008", "135013", "135020", "135023" }', '"135001", "135008", "135013", "135016", "135020", "135023" }'),
("turnedChairs = suiteTurnedChairs, days", "turnedChairs = suiteTurnedChairs, sides = suiteSides, stay = suiteStay, days"),
])
for path, s in out:
    io.open(path, "w", encoding="utf-8", newline="").write(s)
print("ok", len(out))
