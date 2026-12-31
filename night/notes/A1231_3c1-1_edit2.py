import io
p='src/tests/AnomalyTests.luau'
s=io.open(p,encoding='utf-8',newline='').read()
crlf='\r\n' in s
s=s.replace('\r\n','\n')
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r('''local function suiteDays()''','''-- 옮긴 뒤의 메시 상자(축 정렬) 아래·가운데
local function movedBox(part, move)
	local cf, h = move * part.CFrame, part.Size / 2
	local function reach(axis) return math.abs(cf.RightVector:Dot(axis)) * h.X + math.abs(cf.UpVector:Dot(axis)) * h.Y + math.abs(cf.LookVector:Dot(axis)) * h.Z end
	return cf.Position, cf.Position.Y - reach(Vector3.yAxis), reach(Vector3.yAxis) * 2
end

local function propAt(id, at)
	local best, bestD = nil, 1.5
	for _, p in workspace.RobloxTest_Map:GetDescendants() do
		if p:IsA("MeshPart") and string.find(p.Name, AnomalyData.Items[id].Mesh, 1, true) and (p.Position - at).Magnitude < bestD then
			best, bestD = p, (p.Position - at).Magnitude
		end
	end
	return best
end

local function suiteFallen()
	local judges = workspace.RobloxTest_Map.JudgeTargets
	local function judgeAt(id) return judges["JT_" .. InspectionCatalog.Find(id).TargetId].Position end
	for _, id in { "135010", "135021" } do -- C-4 시계 · T-5 수건: 벽 아래 바닥에 눕는다
		local part = propAt(id, judgeAt(id))
		local at, bottom = movedBox(part, fixed(0):Pick(id, 2, 1).Move)
		check("떨어져 있다 " .. id, at.Y < part.Position.Y - 4, at)
		check("바닥에 닿아 있다(1층 바닥 5.36) " .. id, bottom > 5.3 and bottom < 5.8, bottom)
		check("구간과 무관하게 한 자리 " .. id, fixed(0):Pick(id, 2, 1).Move == fixed(0):Pick(id, 5, 4).Move)
	end
	local can = propAt("135024", judgeAt("135024")) -- L-5: 누워 있던 것이 선다
	local at, bottom, height = movedBox(can, fixed(0):Pick("135024", 2, 1).Move)
	check("L-5 바닥에 선다", bottom > 5.1 and bottom < 5.5, bottom)
	check("L-5 높이가 원통 길이", math.abs(height - can.Size.Y) < 0.05, height)
	check("L-5 제자리", ((at - can.Position) * Vector3.new(1, 0, 1)).Magnitude < 0.1, at)
	local plant, falls = propAt("135027", judgeAt("135027")), AnomalyData.Items["135027"].Falls -- K-3: 트인 쪽으로 눕는다
	for i = 1, #falls do
		local _, low, tall = movedBox(plant, fixed(i - 1):Pick("135027", 2, 1).Move)
		check("K-3 바닥에 눕는다 " .. i, low > 5.3 and low < 5.5 and tall < 3.2, `{low} {tall}`)
	end
	check("K-3 쪽마다 다르다", fixed(0):Pick("135027", 2, 1).Move ~= fixed(9):Pick("135027", 2, 1).Move)
end

local function suiteTurnedChairs()
	local d = AnomalyData.Items["135011"]
	for band, degrees in { 135, 180, 180, 180 } do
		local move = fixed(0):Pick("135011", 2, band).Move
		near("C-5 제자리에서 돈다 " .. band, move * d.Pivot, d.Pivot)
		near("C-5 각도 " .. band, Vector3.new(math.deg(math.acos(math.clamp(move.LookVector:Dot(-Vector3.zAxis), -1, 1)))), Vector3.new(degrees))
	end
	for i, chair in AnomalyData.Items["135026"].Chairs do
		local pick = fixed(i - 1):Pick("135026", 2, 1)
		check("K-2 그날 하나 " .. i, pick.Chair == i, pick.Chair)
		near("K-2 제자리에서 돈다 " .. i, pick.Move * chair.Pivot, chair.Pivot)
		check("K-2 의자가 자리에 있다 " .. i, propAt("135026", chair.PropAt) ~= nil)
	end
end

local function suiteDays()''')
r('chair = suiteChair,','chair = suiteChair, fallen = suiteFallen, turnedChairs = suiteTurnedChairs,')
if crlf: s=s.replace('\n','\r\n')
io.open(p,'w',encoding='utf-8',newline='').write(s)
