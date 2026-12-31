import io
R="G:/Instruction-Roblox/Instruction-Roblox/src/"
def sub(path, pairs):
    s=io.open(R+path,encoding="utf-8",newline="").read()
    crlf="\r\n" in s
    s=s.replace("\r\n","\n")
    for a,b in pairs:
        assert s.count(a)==1,(path,s.count(a),a[:60])
        s=s.replace(a,b)
    if crlf: s=s.replace("\n","\r\n")
    io.open(R+path,"w",encoding="utf-8",newline="").write(s)
sub("server/Services/InspectionAnomalyService.luau",[
("	지금 있는 연출: [옮김] S-1 · C-1 · L-1, [빛] H-1 · C-2 · S-2 · T-3 · L-2. 나머지",
"""	- [켬] 물(H-2 · T-1)은 NightHud "waters"로 보낸다. T-1은 정상이어도 역보고(T4) 지시가 나가면 핏물·머리카락이 쌓인다.
	- [켬] H-4 쓰레기통은 이상이어도 그대로 있다가, 복도에서 다가가 보면 걷어차인다(TrashCanKick). 그 전에는 클라에 아무것도 보내지 않는다.
	지금 있는 연출: [옮김] S-1 · C-1 · L-1, [빛] H-1 · C-2 · S-2 · T-3 · L-2, [켬] H-2 · T-1 · H-4. 나머지"""),
("local SensingRules = require(Shared.Core.SensingRules)\n","local SensingRules = require(Shared.Core.SensingRules)\nlocal Space = require(Shared.Core.Vocabulary).SpaceId\n"),
("local SensorService = require(","local AnomalyWaters = require(ServerScriptService.Core.AnomalyWaters)\nlocal SensorService = require("),
("local NightService = require(script.Parent.NightService)\n","local NightService = require(script.Parent.NightService)\nlocal TrashCanKick = require(script.Parent.TrashCanKick)\n"),
("local InspectionAnomalyService = {}\n","local KICK = AnomalyData.Kick\nlocal REVERSE_BAND = 2 -- 역보고 변기의 구간(유니티 InspectionAnomalies.Update의 Band2)\n\nlocal InspectionAnomalyService = {}\n"),
("local random = Random.new()\n","local random = Random.new()\nlocal waterKey = 0\n"),
("	for id, d in AnomalyData.Lights do wanted[id] = d end\n","	for id, d in AnomalyData.Lights do wanted[id] = d end\n	for id, d in AnomalyData.Waters do wanted[id] = d end\n	wanted[KICK.Id] = KICK\n"),
("	local list, glows = {}, {}\n","	local list, glows, waters = {}, {}, {}\n"),
("size = look.size, rope = look.rope })","size = look.size, rope = look.rope, follow = look.follow, offset = look.offset, ghost = look.ghost, sound = look.sound })\n			look.sound = nil -- 소리는 한 번만"),
("		if look.glow then table.insert(glows, look.glow) end\n","		if look.glow then table.insert(glows, look.glow) end\n		if look.water then table.insert(waters, look.water) end\n"),
("""	hudRemote:FireClient(player, "glows", glows)
""","""	hudRemote:FireClient(player, "glows", glows)
	hudRemote:FireClient(player, "waters", waters)
"""),
("	if not look.box then return end -- [빛]은","	if look.kicked then look.kicked.Destroy() end\n	if not look.box then return end -- [빛]·물은"),
("""local function build(player, e, id, band)
	local prop = props[id]
""","""local function buildWater(player, e, id, band)
	remove(player, e, id)
	waterKey += 1
	e.looks[id] = { band = band, water = AnomalyWaters.Look(id, band, waterKey) }
	return true
end

-- 걸어만 둔다. 걷어차는 것은 tickKick.
local function armKick(player, e, band)
	remove(player, e, KICK.Id)
	e.looks[KICK.Id] = { band = band, seen = 0 }
	return true
end

local function build(player, e, id, band)
	local prop = props[id]
	if prop and id == KICK.Id then return armKick(player, e, band) end
	if prop and AnomalyWaters.Has(id) then return buildWater(player, e, id, band) end
"""),
("not (AnomalyData.Items[row.Id] or AnomalyLights.Has(row.Id)) then","not props[row.Id] then"),
("-- 기다리는 이상: 점검이","""-- 역보고(T4): 목격 뒤 지시가 나가면 그 변기에 핏물·머리카락이 쌓여 있다(정답은 [정상]).
local function tickReverse(player, e)
	local id, board = InspectionCatalog.ReverseReportItem, e.run.Board
	if e.looks[id] or not (board:IsReverse(id) and board:IsIssued(id)) then return end
	if build(player, e, id, REVERSE_BAND) then push(player, e) end
end

local function kick(player, e, look)
	local prop = props[KICK.Id]
	local judge, home = prop.judge, prop.part.CFrame
	local box = SensorService.AddRuntimeTarget(player, judge:GetAttribute("JudgeId"), "Box", judge.Position, judge.Size)
	local judgeOffset = home:ToObjectSpace(judge.CFrame)
	box.CFrame = judge.CFrame
	SensorService.SetHidden(player, prop.part, true)
	SensorService.SetHidden(player, judge, true)
	look.box, look.to, look.ghost, look.sound = box, home, true, KICK.Sound
	look.kicked = TrashCanKick.Launch(player, prop.part, function(cf)
		box.CFrame = cf * judgeOffset
	end, function(cf)
		look.kicked, look.follow, look.offset = nil, nil, nil
		look.to = cf
		push(player, e)
	end)
	look.follow, look.offset = look.kicked.name, look.kicked.offset
	push(player, e)
end

-- 이상인 쓰레기통: 복도에서 정해진 거리 안에 이어서 보이면 걷어차인다(TrashCanKick.Update).
local function tickKick(player, e, dt, feetU)
	local look = e.looks[KICK.Id]
	if not look or look.box then return end
	local run, prop = e.run, props[KICK.Id]
	local seen = run:IsNightActive() and not run:IsCaptured() and run:CurrentSpace() == Space.Corridor
		and SensingRules.HorizontalDistance(feetU, UnityFrame.PointToUnity(KICK.Pivot)) <= KICK.TriggerDistance
		and SensorService.Sees(player, prop.part, prop.judge)
	look.seen = if seen then look.seen + dt else 0
	if look.seen >= KICK.SeeSeconds then kick(player, e, look) end
end

-- 기다리는 이상: 점검이"""),
("onPlan(player, e, e.run.Board.Plan) end\n","onPlan(player, e, e.run.Board.Plan) end\n			tickReverse(player, e)\n"),
("Connect(function(player, _, _, _, feetU)","Connect(function(player, dt, _, _, feetU)"),
("		if e and #e.pending > 0 then tickTamper(player, e, feetU) end\n","		if not e then return end\n		if #e.pending > 0 then tickTamper(player, e, feetU) end\n		tickKick(player, e, dt, feetU)\n"),
])
sub("client/Controllers/MovedProps.luau",[
("	스트리밍으로 원본이","	follow가 있으면 서버가 굴리는 몸통(DirectionRuntime)에 사본을 붙여 그린다(걷어차인 쓰레기통).\n	스트리밍으로 원본이"),
('local ReplicatedStorage = game:GetService("ReplicatedStorage")\n','local Debris = game:GetService("Debris")\nlocal ReplicatedStorage = game:GetService("ReplicatedStorage")\nlocal RunService = game:GetService("RunService")\n\nlocal DirectionSounds = require(ReplicatedStorage.Shared.DirectionSounds)\n'),
("local function apply(item)\n","""local function playSound(key, parent)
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
"""),
("		proxy.Parent = folder\n","		if item.spec.ghost then proxy.CanCollide = false end -- 플레이어 몸은 지나간다\n		proxy.Parent = folder\n		if item.spec.sound then playSound(item.spec.sound, proxy) end\n"),
("	while true do\n","""	RunService.RenderStepped:Connect(function()
		for _, item in items do
			if item.spec.follow and item.proxy then follow(item) end
		end
	end)
	while true do
"""),
])
sub("client/ClientMain.client.luau",[('"OddLights",','"OddLights", "OddWater", ')])
sub("tests/RbxCheck.luau",[('"MovedProps", "OddLights" }','"MovedProps", "OddLights", "OddWater" }')])
sub("tests/AnomalyTests.luau",[
("local OddLights =","local AnomalyWaters = require(SSS.Core.AnomalyWaters)\nlocal KickAim = require(SSS.Core.KickAim)\nlocal OddLights ="),
("local AnomalyTests = {}\n","""local function suiteWaters()
	local FOUNTAIN, TOILET = "135002", "135018"
	local length = 0
	for band = 1, 4 do
		local w = AnomalyWaters.Look(FOUNTAIN, band, band)
		check("H-2 구간이 오르면 물이 더 번진다 " .. band, w.Puddle.Size.Z > length, w.Puddle.Size.Z)
		length = w.Puddle.Size.Z
		check("H-2 웅덩이는 식수대 앞에서 시작한다 " .. band, math.abs((w.Puddle.At - w.Puddle.Size.Z / 2 * w.Face).Z - (w.Basin.At.Z - 0.15 / 0.28)) < 0.05)
		check("H-2 번호를 그대로 싣는다 " .. band, w.Key == band)
		check("클라에 소품 이름과 구간 표를 보내지 않는다 " .. band, w.Mesh == nil and w.Puddles == nil)
	end
	local t = AnomalyWaters.Look(TOILET, 1, 9)
	check("T-1 핏물과 머리카락", t.Surface ~= nil and #t.Hair == 2 and #t.Gush == 3)
	check("물이 없는 항목은 nil", AnomalyWaters.Look(TORSO, 1, 1) == nil)
	check("H-4는 물이 아니다", not AnomalyWaters.Has(AnomalyData.Kick.Id))
	for id in AnomalyData.Waters do check("물 항목은 다른 틀과 겹치지 않는다 " .. id, AnomalyData.Items[id] == nil and AnomalyData.Lights[id] == nil) end
end

local function suiteKick()
	local away, toPlayer = Vector3.zAxis, -Vector3.zAxis * 5
	near("사방이 트이면 플레이어 반대쪽", (KickAim.Direction(away, toPlayer, function() return 7 end)), away)
	local d, free = KickAim.Direction(away, toPlayer, function(dir) return if dir.X > 0.99 then 6 else 0.3 end)
	near("벽이면 트인 쪽", d, Vector3.xAxis)
	check("트인 거리", free == 6, free)
	d = KickAim.Direction(away, toPlayer, function(dir) return if dir.Z < -0.99 then 7 elseif dir.X > 0.99 then 4 else 0.3 end)
	near("플레이어 몸을 지나가지 않는다", d, Vector3.xAxis)
	check("빠르기 최소·최대", KickAim.Speed(0.3, 7.5) == 4 and KickAim.Speed(7, 7.5) == 7.5 and KickAim.Speed(4, 7.5) == 6)
end

local AnomalyTests = {}
"""),
("lights = suiteLights }","lights = suiteLights, waters = suiteWaters, kick = suiteKick }"),
])
