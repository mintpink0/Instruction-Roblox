--[[
	LightBlockers — 벽 면 바로 뒤에 넣는 얇은 불투명 판을 만든다(편집 모드 전용, PlaceSteps의 「lightblockers」 단계가 부른다).
	까닭: 맵 벽 메시는 앞면만 있어 손전등(Shadows=true) 빛을 막지 못한다. DoubleSided를 켜도 그대로였다. 측정: night/notes/L1.md

	벽 메시의 삼각형을 읽어 큰 세로 면만 고르고, 문·창 구멍을 뺀 네모로 나눈 뒤 면 뒤로 판을 놓는다.
	판은 벽 뒷면 쪽이라 방에서는 보이지 않고, 충돌·레이·터치에도 걸리지 않는다.
]]
local AssetService = game:GetService("AssetService")

local M = {}

local FOLDER = "LightBlockers"
local THICK = 0.1 -- 판 두께
local GAP = 0.75 -- 벽 면과 판 사이. 붙여 두면(0.06) 그림자가 벽 앞면까지 번져 방이 어두워진다(측정: night/notes/L2.md)
local MIN_GAP = 0.06 -- 얇은 벽에서도 이만큼은 띄운다(겹쳐 깜빡이지 않게)
local MIN_AREA = 40 -- 이보다 작은 면(문틀·창틀 옆면)은 벽 면으로 보지 않는다(stud²)
local INSET = 0.05 -- 문·창 구멍과 바깥 모서리에서 줄이는 길이
local EXTEND = 0.25 -- 오목한 모서리에서 두 판이 겹치도록 틈보다 더 늘리는 길이

-- 손전등이 닿는 안쪽 벽 면만. 건물 바깥 면·칸막이·덧댄 판(Walled*)은 뺀다.
local function isWall(name)
	name = name:gsub("^%u%d+_", "")
	return name:find("^WallInterior") ~= nil or name:find("^WallInside") ~= nil or name:find("^WallOutside.-_WallIns") ~= nil
end

local function key(n)
	return math.round(n * 100)
end

-- 삼각형들이 덮는 넓이를 겹치지 않는 네모 {u0,v0,u1,v1}로 나눈다. 꼭짓점 좌표를 격자선으로 쓰므로 구멍 가장자리가 정확하다.
local function rectsOf(tris)
	local function lines(axis)
		local seen, out = {}, {}
		for _, t in tris do
			for _, p in t do
				if not seen[key(p[axis])] then
					seen[key(p[axis])] = true
					table.insert(out, p[axis])
				end
			end
		end
		table.sort(out)
		return out
	end
	local us, vs = lines("X"), lines("Y")
	local function inside(u, v)
		for _, t in tris do
			local a, b, c = t[1], t[2], t[3]
			local d1 = (b.X - a.X) * (v - a.Y) - (b.Y - a.Y) * (u - a.X)
			local d2 = (c.X - b.X) * (v - b.Y) - (c.Y - b.Y) * (u - b.X)
			local d3 = (a.X - c.X) * (v - c.Y) - (a.Y - c.Y) * (u - c.X)
			if (d1 >= 0 and d2 >= 0 and d3 >= 0) or (d1 <= 0 and d2 <= 0 and d3 <= 0) then
				return true
			end
		end
		return false
	end
	local out, open = {}, {}
	for i = 1, #us - 1 do
		local nowOpen = {}
		local j = 1
		while j < #vs do
			if inside((us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2) then
				local k = j
				while k + 1 < #vs and inside((us[i] + us[i + 1]) / 2, (vs[k + 1] + vs[k + 2]) / 2) do
					k += 1
				end
				local id = j .. ":" .. k
				local r = open[id]
				if r then
					r[3] = us[i + 1]
				else
					r = { us[i], vs[j], us[i + 1], vs[k + 1] }
					table.insert(out, r)
				end
				nowOpen[id] = r
				j = k + 1
			else
				j += 1
			end
		end
		open = nowOpen
	end
	return out
end

-- 메시 하나의 큰 세로 면: { axis, sign, offset, rects } (파트 기준 좌표, 크기 반영)
local function facesOf(part)
	local em = AssetService:CreateEditableMeshAsync(Content.fromUri(part.MeshId))
	local scale = part.Size / part.MeshSize
	local groups = {}
	for _, f in em:GetFaces() do
		local v = em:GetFaceVertices(f)
		local a, b, c = em:GetPosition(v[1]) * scale, em:GetPosition(v[2]) * scale, em:GetPosition(v[3]) * scale
		local cross = (b - a):Cross(c - a)
		if cross.Magnitude > 1e-5 then
			local n = cross.Unit
			local axis = if math.abs(n.X) > 0.99 then "X" elseif math.abs(n.Z) > 0.99 then "Z" else nil
			if axis then
				local sign = math.sign(n[axis])
				local id = axis .. sign .. ":" .. key(a[axis])
				local g = groups[id] or { axis = axis, sign = sign, offset = a[axis], area = 0, tris = {} }
				groups[id] = g
				g.area += cross.Magnitude / 2
				local u = if axis == "X" then "Z" else "X"
				table.insert(g.tris, { Vector2.new(a[u], a.Y), Vector2.new(b[u], b.Y), Vector2.new(c[u], c.Y) })
			end
		end
	end
	em:Destroy()
	local out = {}
	for _, g in groups do
		if g.area >= MIN_AREA then
			table.insert(out, { axis = g.axis, sign = g.sign, offset = g.offset, rects = rectsOf(g.tris) })
		end
	end
	return out
end

-- 맵 전체의 벽 면을 월드 네모 { axis, sign, at, u0, v0, u1, v1 }로 모은다. 벽은 모두 90도 단위로 놓여 있다.
local function collect()
	local out, cache = {}, {}
	for _, p in workspace.RobloxTest_Map:GetDescendants() do
		if p:IsA("MeshPart") and isWall(p.Name) then
			local id = p.MeshId .. tostring(p.Size)
			if not cache[id] then
				cache[id] = facesOf(p)
				task.wait()
			end
			for _, f in cache[id] do
				local n = p.CFrame:VectorToWorldSpace(if f.axis == "X" then Vector3.new(f.sign, 0, 0) else Vector3.new(0, 0, f.sign))
				local axis = if math.abs(n.X) > 0.5 then "X" else "Z"
				local u = if axis == "X" then "Z" else "X"
				for _, r in f.rects do
					local function world(a, b)
						return p.CFrame:PointToWorldSpace(if f.axis == "X" then Vector3.new(f.offset, b, a) else Vector3.new(a, b, f.offset))
					end
					local w0, w1 = world(r[1], r[2]), world(r[3], r[4])
					table.insert(out, {
						axis = axis, sign = math.sign(n[axis]), at = w0[axis],
						u0 = math.min(w0[u], w1[u]), u1 = math.max(w0[u], w1[u]),
						v0 = math.min(w0.Y, w1.Y), v1 = math.max(w0.Y, w1.Y),
					})
				end
			end
		end
	end
	return out
end

-- 같은 평면에서 높이가 같고 옆으로 이어진 네모를 하나로 잇는다.
local function merge(rects)
	local rows = {}
	for _, r in rects do
		local id = r.axis .. r.sign .. ":" .. math.round(r.at * 20) .. ":" .. math.round(r.v0 * 20) .. ":" .. math.round(r.v1 * 20)
		rows[id] = rows[id] or {}
		table.insert(rows[id], r)
	end
	local out = {}
	for _, row in rows do
		table.sort(row, function(a, b) return a.u0 < b.u0 end)
		local cur
		for _, r in row do
			if cur and r.u0 <= cur.u1 + 0.05 then
				cur.u1 = math.max(cur.u1, r.u1)
			else
				cur = r
				table.insert(out, cur)
			end
		end
	end
	return out
end

-- 끝 e에서 dir 쪽으로 늘려도 되는지: 그 자리에 수직 벽이 있고 늘어나는 쪽이 그 벽의 뒷면일 때만(앞이면 방에서 보인다)
local function behindCorner(rects, r, e, dir)
	for _, o in rects do
		if o.axis ~= r.axis and o.sign == -dir and math.abs(o.at - e) < 0.3
			and r.at > o.u0 - 0.3 and r.at < o.u1 + 0.3 and o.v0 < r.v1 and o.v1 > r.v0 then
			return true
		end
	end
	return false
end

-- 같은 평면에서 끝 e에 맞닿은 네모들
local function touching(rects, r, e)
	local out = {}
	for _, o in rects do
		if o ~= r and o.axis == r.axis and o.sign == r.sign and math.abs(o.at - r.at) < 0.05
			and (math.abs(o.u0 - e) < 0.05 or math.abs(o.u1 - e) < 0.05) and o.v0 < r.v1 - 0.05 and o.v1 > r.v0 + 0.05 then
			table.insert(out, o)
		end
	end
	return out
end

-- 면에서 판까지의 틈: 뒤에 등진 벽이 있으면 두 면의 가운데를 넘지 않는다(넘으면 반대편 방에서 보인다)
local function gapOf(rects, r)
	local gap = GAP
	for _, o in rects do
		if o.axis == r.axis and o.sign == -r.sign and o.u0 < r.u1 and o.u1 > r.u0 and o.v0 < r.v1 and o.v1 > r.v0 then
			local depth = (r.at - o.at) * r.sign
			if depth > 0 then gap = math.min(gap, depth / 2 - THICK / 2) end
		end
	end
	return math.max(gap, MIN_GAP)
end

-- 끝을 바깥쪽으로 얼마나 옮길지: 모서리 벽 뒤면 늘리고, 옆 네모가 다 덮으면 겹치고, 구멍·바깥 모서리로 드러나면 줄인다(옆면과 같은 평면이면 깜빡인다)
local function shift(rects, r, e, dir, gap)
	if behindCorner(rects, r, e, dir) then
		local len = gap + EXTEND
		for _, o in rects do -- 모서리 벽이 얇으면 그 너머 방으로 나가지 않게 멈춘다
			local depth = (o.at - e) * dir
			if o.axis ~= r.axis and o.sign == dir and depth > 0 and o.u0 < r.at + gap and o.u1 > r.at - gap
				and o.v0 < r.v1 and o.v1 > r.v0 then
				len = math.min(len, depth - MIN_GAP)
			end
		end
		return len
	end
	for _, o in touching(rects, r, e) do
		if o.v0 <= r.v0 + 0.05 and o.v1 >= r.v1 - 0.05 then return THICK end
	end
	return -INSET
end

-- 놓을 판의 { Position, Size, 벽 면, 틈 } 목록과 벽 면 목록
function M.plan()
	local rects = merge(collect())
	local out = {}
	for _, r in rects do
		local gap = gapOf(rects, r)
		local u0, u1 = r.u0 - shift(rects, r, r.u0, -1, gap), r.u1 + shift(rects, r, r.u1, 1, gap)
		local v0, v1 = r.v0, r.v1
		for _, o in touching(rects, r, r.u0) do -- 옆 네모가 더 아래(위)까지 있으면 이 네모 아래(위)는 문·창 구멍이다
			if o.v0 < r.v0 - 0.05 then v0 = r.v0 + INSET end
			if o.v1 > r.v1 + 0.05 then v1 = r.v1 - INSET end
		end
		if u1 - u0 < 0.05 or v1 - v0 < 0.05 then continue end
		local at = r.at - r.sign * (gap + THICK / 2)
		local u, v = (u0 + u1) / 2, (v0 + v1) / 2
		if r.axis == "X" then
			table.insert(out, { Vector3.new(at, v, u), Vector3.new(THICK, v1 - v0, u1 - u0), r, gap })
		else
			table.insert(out, { Vector3.new(u, v, at), Vector3.new(u1 - u0, v1 - v0, THICK), r, gap })
		end
	end
	return out, rects
end

-- 폴더가 이미 있으면 그대로 둔다(지우지 않는다). 빠진 것의 목록을 돌려준다.
function M.run(make)
	if workspace:FindFirstChild(FOLDER) then
		return {}
	end
	if make then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER
		for _, b in M.plan() do
			local p = Instance.new("Part")
			p.Name = "Blocker"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = true
			p.Color = Color3.new(0, 0, 0)
			p.Material = Enum.Material.SmoothPlastic
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Position = b[1]
			p.Size = b[2]
			p.Parent = folder
		end
		folder.Parent = workspace
	end
	return { "workspace." .. FOLDER .. " 없음" }
end

return M
