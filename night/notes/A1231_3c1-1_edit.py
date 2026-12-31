import io
p='src/server/Services/InspectionAnomalyService.luau'
s=io.open(p,encoding='utf-8',newline='').read()
crlf='\r\n' in s
s=s.replace('\r\n','\n')
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r('''지금 있는 연출: [옮김] S-1 · C-1 · L-1, [빛]''','''지금 있는 연출: [옮김] S-1 · C-1 · L-1 · C-4 · T-5 · L-5 · K-3 · C-5 · K-2, [빛]''')
r('''	- 점검 기준점은 소품을 따라간다: 그 플레이어 전용 판정 상자를 옮긴 자리에 세우고, 원래 상자와 소품은 그 플레이어의 센서에서 뺀다.
''','''	- 점검 기준점은 소품을 따라간다: 그 플레이어 전용 판정 상자를 옮긴 자리에 세우고, 원래 상자와 소품은 그 플레이어의 센서에서 뺀다.
	  K-2만 예외: 의자 둘 중 하나만 돌고, 둘을 함께 감싼 기준점은 그대로다.
''')
r('''안에 있는 같은 이름의 메시가 그 소품
''','''안에 있는 같은 이름의 메시가 그 소품
local SAME_PROP_STUDS = 0.3 -- 유니티 소품 하나가 메시 여러 개로 나뉜 것(C-4 시계): 가운데가 이 안이면 함께 옮긴다
''')
r('''local props = {} -- 항목 ID -> { part, judge }''','''local props = {} -- 항목 ID -> { part, judge, parts = 함께 옮길 메시(part 포함), chairs = K-2의 의자마다 parts }''')
a=s.index('local function findProps()'); b=s.index('local function push(')
s=s[:a]+'''local function nearestMesh(map, mesh, at)
	local best, bestD = nil, PROP_SEARCH_STUDS
	for _, p in map:GetDescendants() do -- 공간 조회는 CanQuery가 꺼진 메시(화장실 거울)를 못 찾는다
		if p:IsA("MeshPart") and string.find(p.Name, mesh, 1, true) then
			local dist = (p.Position - at).Magnitude
			if dist < bestD then best, bestD = p, dist end
		end
	end
	return best
end

local function samePropMeshes(map, mesh, part)
	local parts = { part }
	for _, p in map:GetDescendants() do
		if p ~= part and p:IsA("MeshPart") and string.find(p.Name, mesh, 1, true) and (p.Position - part.Position).Magnitude < SAME_PROP_STUDS then
			table.insert(parts, p)
		end
	end
	return parts
end

local function findProps()
	local map = workspace:WaitForChild("RobloxTest_Map")
	local wanted = table.clone(AnomalyData.Items)
	for id, d in AnomalyData.Lights do wanted[id] = d end
	for id, d in AnomalyData.Waters do wanted[id] = d end
	wanted[KICK.Id] = KICK
	for id, d in wanted do
		local judge = map.JudgeTargets:FindFirstChild("JT_" .. InspectionCatalog.Find(id).TargetId)
		local chairs = {}
		for i, chair in d.Chairs or {} do
			local p = judge and nearestMesh(map, d.Mesh, chair.PropAt)
			if p then chairs[i] = samePropMeshes(map, d.Mesh, p) end
		end
		local best
		if d.Chairs then
			best = #chairs == #d.Chairs and chairs[1][1]
		else
			best = judge and nearestMesh(map, d.Mesh, d.PropAt or judge.Position)
		end
		if best then
			props[id] = { part = best, judge = judge, parts = AnomalyData.Items[id] and samePropMeshes(map, d.Mesh, best), chairs = d.Chairs and chairs }
		else
			warn("[InspectionAnomalyService] 맵에 " .. id .. " 소품이 없어 이상을 세우지 못합니다.")
		end
	end
end

'''+s[b:]
r('''	for id, look in e.looks do
		if look.to then
''','''	for id, look in e.looks do
		for _, part in look.moved or {} do
			table.insert(list, { folder = part.Parent.Name, name = part.Name, at = part.Position, to = look.move * part.CFrame, rope = if part == look.moved[1] then look.rope else nil })
		end
		if look.to then
''')
r('to = look.to, size = look.size, rope = look.rope, follow','to = look.to, size = look.size, follow')
r('''	SensorService.SetHidden(player, props[id].part, false)
''','''	for _, part in look.moved or { props[id].part } do SensorService.SetHidden(player, part, false) end
''')
a=s.index('	remove(player, e, id)\n	local judge = prop.judge\n'); b=s.index('local function clear(')
s=s[:a]+'''	remove(player, e, id)
	local look = { band = band, move = place.Move, moved = if place.Chair then prop.chairs[place.Chair] else prop.parts, rope = place.Rope }
	e.looks[id] = look
	if place.Chair then return true end -- 기준점이 제자리(소품은 기준점 상자 안에서 돈다)
	local judge = prop.judge
	local cf = place.Move * judge.CFrame
	look.box = SensorService.AddRuntimeTarget(player, judge:GetAttribute("JudgeId"), "Box", cf.Position, judge.Size)
	look.box.CFrame = cf
	for _, part in look.moved do SensorService.SetHidden(player, part, true) end
	SensorService.SetHidden(player, judge, true)
	return true
end

'''+s[b:]
if crlf: s=s.replace('\n','\r\n')
io.open(p,'w',encoding='utf-8',newline='').write(s)
