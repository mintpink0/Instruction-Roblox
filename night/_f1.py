# F1 일회 수정 스크립트(기록용)
p = "src/client/Controllers/DistantGlimpse.luau"
s = open(p, encoding="utf-8", newline="").read()
crlf = "\r\n" in s
s = s.replace("\r\n", "\n")


def sub(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a)
    s = s.replace(a, b)


sub("local active -- { model, light, lightOffset,", "local active -- { model, feet(발 자리), lift(발 → 모델 피벗 높이), light, lightOffset,")
sub("-- 플레이어 눈에서 몸·머리가 모두 가려지는 가장 가까운 바닥 점(FindBlindSpot).\nlocal function findBlindSpot(",
    "-- 플레이어 눈에서 몸·머리가 모두 가려지는 가장 가까운 바닥 점(FindBlindSpot). from은 발 자리.\nfunction DistantGlimpse.FindBlindSpot(")
sub("""-- 시선이 닿지 않게 숨었는가(HiddenFrom).
local function hiddenFrom(eye, model)
	local p = model:GetPivot().Position
	return blocked(eye, p + UP * S(1.2)) and blocked(eye, p + UP * S(1.6))
end
""", """-- 시선이 닿지 않게 숨었는가(HiddenFrom). feet은 발 자리.
function DistantGlimpse.HiddenFrom(eye, feet)
	return blocked(eye, feet + UP * S(1.2)) and blocked(eye, feet + UP * S(1.6))
end

-- 발 자리로 옮긴다. 모델 피벗은 몸 가운데라 lift만큼 올린다(유니티 transform.position은 발 자리).
local function place(g, feet, dir)
	g.feet = feet
	g.model:PivotTo(CFrame.lookAlong(feet + UP * g.lift, dir))
end
""")
sub("local from = g.model:GetPivot().Position\n\tlocal spot = findBlindSpot(from, eye)\n\tif not spot then",
    "local from = g.feet\n\tlocal spot = DistantGlimpse.FindBlindSpot(from, eye)\n\tlocal found = spot ~= nil\n\tif not spot then")
sub("\tg.model:PivotTo(CFrame.lookAlong(from, dir))\n", "\tplace(g, from, dir)\n")
sub("stutter = 1, nextStutter = 0 }\nend",
    "stutter = 1, nextStutter = 0 }\n\tprint((\"[Glimpse] 사각지대로 %s%d,%d,%d (%.1fm)\"):format(found and \"\" or \"(없음 — 반대쪽) \", spot.X, spot.Y, spot.Z, UnityFrame.ToMeters((spot - from).Magnitude)))\nend")
sub("local pos = g.model:GetPivot().Position\n", "local pos = g.feet\n")
sub("\tg.model:PivotTo(CFrame.lookAlong(pos + step, run.dir))\n\tg.light.Parent.CFrame = CFrame.new(pos + step + g.lightOffset)\n\tlocal x, y, z = viewport(camera, pos + step + UP * S(1.2))",
    "\tplace(g, pos + step, run.dir)\n\tg.light.Parent.CFrame = CFrame.new(g.feet + g.lightOffset)\n\tlocal x, y, z = viewport(camera, g.feet + UP * S(1.2))")
sub("hiddenFrom(camera.CFrame.Position, g.model)", "DistantGlimpse.HiddenFrom(camera.CFrame.Position, g.feet)")
sub("\t\tmodel = model, light = light,", "\t\tmodel = model, feet = at, lift = model:GetPivot().Position.Y - at.Y, light = light,")
open(p, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)

p = "src/tests/DirectionFxTests.luau"
s = open(p, encoding="utf-8", newline="").read()
crlf = "\r\n" in s
s = s.replace("\r\n", "\n")
sub("""	eq("glimpse 8m 딱", G.ShouldLeave(0, false, 1, 3, 8), false)
""", """	eq("glimpse 8m 딱", G.ShouldLeave(0, false, 1, 3, 8), false)

	-- 8b. 원거리 힐끗이 숨을 자리(FindBlindSpot·HiddenFrom): 맵 밖 공중에 바닥과 벽을 세운다. 기준은 발 자리(몸 가운데가 아님)
	local M = 1 / 0.28
	local stage = Instance.new("Folder")
	stage.Name = "힐끗 시험"
	local function block(position, size)
		local part = Instance.new("Part")
		part.Anchored, part.Size, part.Position = true, size, position
		part.Parent = stage
	end
	local origin = Vector3.new(0, 600, 0) -- 바닥 윗면
	block(origin - Vector3.new(0, 0.5, 0), Vector3.new(200, 1, 200))
	local eye = origin + Vector3.new(0, 1.4 * M, 15 * M)
	stage.Parent = workspace
	check("glimpse 벽 없음 → 자리 없음", G.FindBlindSpot(origin, eye) == nil)
	eq("glimpse 벽 없음 → 보임", G.HiddenFrom(eye, origin), false)
	block(origin + Vector3.new(3 * M, 1.5 * M, 1 * M), Vector3.new(3 * M, 3 * M, 1)) -- 몹 옆 앞쪽 벽
	local spot = G.FindBlindSpot(origin, eye)
	check("glimpse 벽 뒤 자리 찾음", spot ~= nil)
	if spot then
		near("glimpse 자리는 바닥 높이", spot.Y, origin.Y)
		eq("glimpse 자리는 가려짐", G.HiddenFrom(eye, spot), true)
	end
	block(origin + Vector3.new(-6 * M, 0.7 * M, 1 * M), Vector3.new(3 * M, 1.4 * M, 1)) -- 몸은 가리고 머리는 보이는 낮은 벽
	eq("glimpse 낮은 벽 뒤는 보임", G.HiddenFrom(eye, origin + Vector3.new(-6 * M, 0, 0)), false)
	stage:Destroy()
""")
open(p, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)
