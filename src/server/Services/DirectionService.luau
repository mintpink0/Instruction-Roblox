--[[
	DirectionService — 연출 실행기(서버). 정본: DirectionStage.cs.
	run.Bus.DirectionEmitted를 받아, 판정에 닿는 것(대역의 판정 대상 · 연출 신호 구역 · H2 문 열기)은 여기서 만들고
	보이고 들리는 것은 대상 플레이어에게만 Remotes.Direction으로 보낸다(DirectionController).
	Remotes.Direction: 서버→클라 spawn·probe·stopProbe·blackout·roomTint·lamp·sound·corpseForeshadow·corpse·footstepRun·followSteps·flicker·glimpse·borrow·walk·rush·neck·boyWait·bang·boyExit·clear·clearAll
	  / 클라→서버 "seen"(대역을 알아봄) · "boyHidden"(소년 자리가 화면에서 가려짐) · "followTurn"(따라오는 발소리 중 뒤돌아봄) · "followEnd"(따라오는 발소리가 사라짐 → 조우 창 닫기) · "boyGone"(놀람 뒤 소년이 사라짐).
	시체 낙하(사다리 보고 도중)는 판정 대상이 없는 순수 연출이라 자리·낙하를 클라이언트가 정한다(CorpseScene).
	임시: 대역 = 상자 모양(StandInShapes) · 소리 = 빈 표(DirectionSounds).
	소등 중 손전등 끔·R 차단(BatteryService.BlackoutStart/End) · 화장실 소녀를 볼 때까지 화장실 출입문 잠금.
	고정 자리 RevealDoor(노란 얼굴 도서관 정문)는 세워 둔 동안 열고 끝나면 닫고 다시 잠근다(entry.undo).
	걷기(고정 자리 WalkTo — 판정 대상도 같이 옮긴다) · 모형 급습·위반 놀람·화면 효과·점프스케어는 클라이언트(DirectionController).
	복도 끝 모형(HallFigure, sampleHall) — 오래 보면 목이 꺾인다(FixedMobStare → "neck"). 사망 컷신 중 숨기는 것은 아직 없음(컷신 없음).
	과학실 인체 모형은 Services/ScienceModel(spawn·move).
	도서관 노란 얼굴의 접근은 Services/LibraryDuck(duckMove·duckPause·duckFlee·duckRun·duckCatch) — 대면 때 만들고(entry.duck), 창이 끝나면 달아난다(clear).
	소년(120002): 자리가 가려질 때 앉히고 곧장 머리 박기 · 교실을 나가면 덮침 · C2 위반이면 머리 박기(클라이언트 BoyHeadBang).
	창밖 노란 얼굴(WindowFace, sampleWindow) — 고개 돌림은 클라 DoorDuck. 사망 컷신 중 숨김·화면 밖이면 바로 지우기는 아직 없음(상자 대역).
	사람 나무 = 현관 인체 나무(HumanTreeGrowth, sampleTree → 클라 HumanTree): 안 보는 사이 복도로("treeOut" → "treePlaced") · 조우가 끝나면 현관으로("treeHome").
	  응시(103차): 클라이언트가 바라본 1초마다 "treeStare" → 여기서 간격·나무가 선 것을 확인하고 감각 축 하나를 올린다(onTreeStare). 끌림·알아봄 소리는 클라이언트 HumanTree, 얼굴 고개 돌림은 TreeHeads.
	  Remotes.Direction 추가: 서버→클라 tree·treeOut·treeIdle·treeHome·camp·jolt(몸 계기 body·bodySignal은 BodyService) / 클라→서버 "treePlaced"(id, {floor, look, height}) · "treeStare".
	경비실 버티기(GuardRoomCamp, sampleCamp): 자리를 코어에 알리고 단계("camp")를 보낸다 · 끝까지 남으면 조도 축으로 붙잡는다. CCTV 얼굴 화면·처형 장면은 아직 없음.
사다리 방 기본 빛(ensureLadderLight): Start에서 서버가 하나만 세운다(모두에게 같다).
아직 없음(날짜별 연출 단계): CCTV 사람, 시체 바퀴벌레.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Core = Shared.Core
local Vocabulary = require(Core.Vocabulary)
local CoreData = require(Core.CoreData)
local Bands = require(Core.Bands)
local EncounterScripts = require(Core.EncounterScripts)
local ProgramCatalog = require(Core.ProgramCatalog)
local FinalCues = require(Core.FinalCues)
local JudgeSignal = require(Core.JudgeSignal)
local MapData = require(Shared.MapData)
local LureData = require(Shared.LureData)
local UnityFrame = require(Shared.UnityFrame)
local StandInShapes = require(Shared.StandInShapes)
local StagePoints = require(ServerScriptService.Core.StagePoints)
local TensionDirector = require(ServerScriptService.Core.TensionDirector)
local FinalRuleBook = require(ServerScriptService.Core.FinalRuleBook)
local GuardRoomLoiter = require(ServerScriptService.Core.GuardRoomLoiter)
local SensorService = require(script.Parent.SensorService)
local DoorService = require(script.Parent.DoorService)
local BatteryService = require(script.Parent.BatteryService)
local NightService = require(script.Parent.NightService)
local InspectionSensor = require(script.Parent.InspectionSensor)
local ScienceModel = require(script.Parent.ScienceModel)
local LibraryDuck = require(script.Parent.LibraryDuck)
local FinaleStage = require(script.Parent.FinaleStage)
local ParadoxLureService = require(script.Parent.ParadoxLureService)

local E = CoreData.Encounter
local Space = Vocabulary.SpaceId
local Kind, Phase = Vocabulary.DirectionEventKind, Vocabulary.DirectionPhase
local Placement = Vocabulary.CuePlacement
local Src = Vocabulary.ActionSource
local S = UnityFrame.ToStuds
local UP = Vector3.yAxis

local ROOT_METERS = 0.85 -- 유니티 플레이어 루트(캡슐 가운데)의 바닥 높이. 자리 계산이 이 점을 기준으로 한다.
local AUTO_OPEN_DOOR = "corridor.door.auto"
local RED_RULE, RED_ID = "110008", "c4.spot"
local ROOM_TINT_SCALE = 0.6 -- C4 단서로 교실 등을 물들일 때 세기 배수(DirectionStage.OnRuleCue)
local RED_SPACES = { Space.Corridor, Space.Classroom_1_1, Space.Classroom_1_3, Space.ScienceRoom, Space.Library, Space.Toilet }
local FOOTSTEP_ROOMS = { Space.Classroom_1_1, Space.Classroom_1_3, Space.ScienceRoom, Space.Toilet, Space.Library, Space.SecurityRoom } -- FootstepLampRun: 이 방 안 등은 깜빡이지 않는다
local CUE_NEAR, CUE_FAR = 3.5, 8 -- 수칙 단서 소리를 내는 거리(m)
local BLACKOUT_FLASHLIGHT_OFF_SECONDS = 2.5 -- 소등 순간 손전등이 켜지지 않는 시간(DirectionStage.BlackoutFlashlightOffSeconds)
local TOILET_LOCK_DEPTH = 1.4 -- 화장실 출입문에서 이만큼(m, 수평) 들어오면 잠근다(DirectionStage.ToiletLockDepth)
local GIRL_SCARE_RADIUS = 1.6 -- 걷는 소녀에게 이만큼(m, 수평) 다가가면 위반 놀람(DirectionStage.GirlScareRadius)
local GIRL_FLEE_HURRY = 4 -- 놀람 뒤 소녀가 칸 안으로 이만큼 빠르게(ViolationScare.GirlFlee)
local BOY_EXIT_GRACE_SECONDS = 1.0 -- 머리 박기를 붙인 직후 이만큼(초)은 교실을 나가도 덮치지 않는다(BoyExitScare.GraceSeconds)
local CAMP_FAR_METERS = 1.2 -- 경비실 상자에서 이만큼(m) 떨어져야 「문에서 떨어진 밖」(GuardRoomCamp.FarOutsideMeters)
local TREE_STARE_GAP = 0.9 -- 나무 응시 1초 알림을 받는 최소 간격(초) — 클라이언트가 더 자주 보내도 거른다
local TREE_STARE_JOLT = 0.35 -- 축이 오를 때 화면이 툭(°, HumanTreeGrowth.GazeTick)
local LADDER_LIGHT_NAME = "사다리 방 기본 빛" -- DirectionStage.LadderLightName
local LADDER_LIGHT_INTENSITY = 0.25 -- DirectionStage.LadderLightIntensity
local LADDER_LIGHT_SCALE = 0.08 -- 유니티 세기 → Roblox Brightness(0.02). 화면 평균: 등 끈 교실 2.0 · 이 방 3.0, 0.006이면 빛이 안 보임(1.6) — 2026-12-23 V1 사진 측정
local LADDER_LIGHT_RANGE = 7 -- m
local BOY_STARE_RULE = "110006" -- C2: 앉은 소년을 바라보면 어김 → 머리 박기(DirectionStage.OnRuleSettled)

local DirectionService = {}

local remote -- Remotes.Direction (Start에서)
local states = {} -- player -> { run, staged = {id -> entry}, presented = {id -> entry} }
local random = Random.new()

local anchorById = {}
for _, a in MapData.StageAnchors do
	anchorById[a.Id] = a
end

local function send(player, cmd, data)
	remote:FireClient(player, cmd, data)
end

local function sound(player, name, position, extra)
	local data = extra or {}
	data.name, data.position = name, position
	send(player, "sound", data)
end

-- ── 자리 ─────────────────────────────────────────────
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- 플레이어 발 · 유니티 루트에 해당하는 점 · 몸이 보는 수평 방향(stud).
local function pose(player)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return nil
	end
	local p = root.Position
	local feet = Vector3.new(p.X, p.Y - root.Size.Y / 2 - hum.HipHeight, p.Z)
	local look = flat(root.CFrame.LookVector)
	return { feet = feet, root = feet + UP * S(ROOT_METERS), look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis }
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local function cast(origin, vec)
	local ignore = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	return workspace:Raycast(origin, vec, rayParams)
end

local function floorBelow(point, p)
	local r = cast(point + UP * S(1.5), -UP * S(6))
	return r and r.Position or Vector3.new(point.X, p.feet.Y, point.Z)
end

local function ceilingAbove(point, p)
	local floor = floorBelow(point, p)
	local r = cast(floor + UP * S(0.5), UP * S(5))
	return r and r.Position or floor + UP * S(3)
end

-- 유니티 yaw(왼손)를 거울상인 Roblox에서 돌리면 부호가 뒤집힌다.
local function turned(dir, degrees)
	return CFrame.Angles(0, math.rad(-degrees), 0):VectorToWorldSpace(dir)
end

-- 디렉터의 점이 벽 너머면 시야가 트인 쪽·거리로 당긴다(DirectionStage.InSight).
local function inSight(point, p)
	local to = point - p.root
	local dy = to.Y
	to = flat(to)
	local want = to.Magnitude
	if want < S(0.5) then
		return point
	end
	local dir = to / want
	local best, bestGot = point, -math.huge
	for _, turn in { 0, 25, -25, 50, -50, 80, -80, 120, -120, 180 } do
		local d = turned(dir, turn)
		local free = want + S(0.7)
		for _, h in { 1.1, 1.7 } do
			local r = cast(p.root + UP * S(h), d * (want + S(0.7)))
			if r then
				free = math.min(free, r.Distance)
			end
		end
		local got = math.min(want, free - S(0.7))
		if got >= want - S(0.01) then
			return p.root + d * want + UP * dy
		end
		if got > bestGot then
			best, bestGot = p.root + d * math.max(S(1.2), got) + UP * dy, got
		end
	end
	return best
end

-- 그 점 쪽의 첫 수직면이 벽이면 그 벽에 붙인 자리·앞방향(DirectionStage.OnWall).
local function onWall(point, p)
	local to = flat(point - p.root)
	local dir = to.Magnitude > S(0.1) and to.Unit or p.look
	for _, turn in { 0, 30, -30, 60, -60, 90, -90 } do
		local r = cast(p.root + UP * S(1.2), turned(dir, turn) * S(12))
		if not r or math.abs(r.Normal.Y) > 0.3 or r.Distance < S(2) then
			continue
		end
		local inst = r.Instance
		if not (string.find(string.lower(inst.Name), "wall") or string.find(string.lower(inst.Parent.Name), "wall")) then
			continue -- 벽이 아닌 가구가 먼저 막는다
		end
		local n = flat(r.Normal).Unit
		local at = r.Position + n * S(0.05)
		return Vector3.new(at.X, p.feet.Y, at.Z), n
	end
	return nil
end

-- 디렉터가 준 점(유니티 m). 모르면(0) 플레이어 앞 ahead m.
local function pointOr(pointU, p, ahead)
	if pointU ~= Vector3.zero then
		return UnityFrame.PointToRoblox(pointU)
	end
	return p.root + p.look * S(ahead)
end

local function awayFromPlayer(p, meters)
	local dir = turned(-p.look, random:NextNumber(-70, 70))
	return p.root + dir * S(meters) + UP * S(1.2)
end

-- SpaceZones.TryGetSpaceBox: 정확히 같은 공간 먼저, 없으면 정규화해서 같은 것.
local function spaceBox(space)
	for _, z in MapData.Zones do
		if not z.OutOfScope and Space[z.Space] == space then
			return z.Box
		end
	end
	local want = Vocabulary.Canonical(space)
	for _, z in MapData.Zones do
		if not z.OutOfScope and Vocabulary.Canonical(Space[z.Space]) == want then
			return z.Box
		end
	end
	return nil
end

local function inBox(box, point)
	local d, h = point - box.Center, box.Size / 2
	return math.abs(d.X) <= h.X and math.abs(d.Y) <= h.Y and math.abs(d.Z) <= h.Z
end

local function signalZone(id)
	for _, z in MapData.SignalZones do
		if z.Id == id then
			return z.Box
		end
	end
	return nil
end

local function classroomHere(p)
	for _, space in { Space.Classroom_1_1, Space.Classroom_1_3 } do
		local box = spaceBox(space)
		if box and inBox(box, p.feet + UP * S(0.5)) then
			return space
		end
	end
	return nil
end

-- 「안쪽 깊이」: 발이 공간 상자 가장자리에서 수평으로 margin m 넘게 들어와 있는지. 상자를 모르면 참.
local function deepIn(player, space, margin)
	local box, p = spaceBox(space), pose(player)
	if not box or not p then
		return true
	end
	local d, h = p.feet - box.Center, box.Size / 2
	return UnityFrame.ToMeters(math.min(h.X - math.abs(d.X), h.Z - math.abs(d.Z))) >= margin
end

-- ── 무대 ─────────────────────────────────────────────
local function newEntry()
	return { targets = {}, zones = {}, undo = {}, at = nil, gate = nil }
end

local function release(player, entry)
	if not entry then
		return
	end
	for i = #entry.undo, 1, -1 do
		local ok, err = pcall(entry.undo[i])
		if not ok then
			warn("[DirectionService] " .. tostring(err))
		end
	end
	table.clear(entry.undo)
	for _, part in entry.targets do
		SensorService.RemoveRuntimeTarget(part)
	end
	for _, id in entry.zones do
		SensorService.ClearRuntimeZone(player, id)
	end
end

-- finish = 결과로 끝남(중단 아님) — 걷는 대역은 클라이언트에서 끝점까지 마저 걷고 사라진다.
local function clear(player, st, id, finish)
	local staged = st.staged[id]
	if finish and staged and staged.duck then
		staged.duck:Flee() -- 도서관 노란 얼굴은 지우지 않고 문 밖으로 달아난다(DirectionStage 2109)
	end
	release(player, st.presented[id])
	release(player, st.staged[id])
	st.presented[id], st.staged[id] = nil, nil
	send(player, "clear", { id = id, finish = finish })
end

local function clearAll(player, st)
	for _, map in { st.presented, st.staged } do
		for _, entry in map do
			release(player, entry)
		end
		table.clear(map)
	end
	if st.hall then
		release(player, st.hall.entry) -- 복도 끝 모형도 클라이언트 clearAll이 거둔다 — 다음 샘플에 다시 선다(sampleHall)
		st.hall = nil
	end
	st.science:Cleared() -- 과학실 모형도 다음 샘플에 다시 선다
	st.treeOut, st.treeWait, st.treeStands = nil, nil, nil -- 현관 나무는 클라이언트 clearAll이 다시 세운다(다음 샘플에 "tree")
	if st.window then
		release(player, st.window.entry) -- 창밖 노란 얼굴도 거둔다 — 재시작이면 조우가 다시 세운다(WindowFace.OnRestarted)
		st.window = nil
	end
	st.windowFled = false
	st.campShown, st.campCapturing = GuardRoomLoiter.Stage.None, false -- 클라이언트 clearAll이 경비실 등·잡음을 되돌린다
	send(player, "clearAll")
end

local function openZone(player, entry, id, center, size)
	SensorService.SetRuntimeZone(player, id, center, size)
	table.insert(entry.zones, id)
end

local function closedCenter(model)
	local sum, n = Vector3.zero, 0
	for _, part in model:GetDescendants() do
		local cf = part:IsA("BasePart") and part:GetAttribute("ClosedCFrame")
		if cf then
			sum += cf.Position
			n += 1
		end
	end
	return n > 0 and sum / n or nil
end

-- 고정 자리의 RevealDoor(MapData: 유니티 이름·위치) → 여닫는 문 모델. UnityPath 끝 이름이 같은 것 중 수평으로 가장 가까운 것.
local function findRevealDoor(ref)
	local tail = "/" .. ref.Name
	local best, bestD
	for _, model in CollectionService:GetTagged("Openable") do
		local path = model:GetAttribute("UnityPath") or ""
		if path ~= ref.Name and string.sub(path, -#tail) ~= tail then
			continue
		end
		local at = closedCenter(model)
		local d = at and flat(at - ref.Position).Magnitude
		if d and (not bestD or d < bestD) then
			best, bestD = model, d
		end
	end
	return best
end

-- 대면 동안 그 문을 열어 둔다(문간의 노란 얼굴, DirectionStage.RevealDoor). 잠긴 문이면 그동안만 풀고, 끝나면 닫고 다시 잠근다.
-- 문 발신기(JudgeId)가 있는 문은 쓰지 않는다 — 연출 개방이 H2 방아쇠로 잡힌다.
local function revealDoor(player, entry, ref)
	local door = findRevealDoor(ref)
	if not door then
		return
	end
	if door:GetAttribute("Kind") == "Sealed" then
		warn("[Direction] 쓰지 않는 문(판자로 막힌 문 등)은 연출로 열지 않습니다: " .. door.Name)
		return
	end
	if door:GetAttribute("JudgeId") ~= nil then
		warn("[Direction] 문 발신기가 달린 문은 연출로 열지 않습니다(H2 방아쇠가 됨): " .. door.Name)
		return
	end
	entry.door = door
	local wasLocked = door:GetAttribute("Locked") == true
	local wasOpen = DoorService.IsOpen(door)
	if wasLocked then
		DoorService.SetLocked(door, false)
	end
	if not wasOpen then
		DoorService.Open(door, player, Src.Direction)
		sound(player, "door.open", ref.Position + UP * S(1.2)) -- 103차: 몹이 등장하고 문이 열릴 때 소리
	end
	table.insert(entry.undo, function()
		if not door.Parent then
			return
		end
		if not wasOpen then
			DoorService.Close(door, player, Src.Direction)
		end
		if wasLocked then
			DoorService.SetLocked(door, true)
		end
	end)
end

-- 대역을 세운다: 자리 계산 → 판정 대상(그 플레이어 것) → 클라이언트에 모양. 발(천장 대역은 천장) 점을 돌려준다.
local function spawnStandIn(player, entry, id, standIn, stageAnchor, ceiling, point, anchorId)
	local p = pose(player)
	local a = anchorById[stageAnchor]
	local at, look, proxy
	if a then
		at = a.Position
		look = a.WalkTo and a.WalkTo.Position - at or a.Look -- 고정 자리의 방향(소년은 책상 쪽), 걷는 자리는 걸을 쪽
		proxy = a.GazeProxy and a.GazeProxy.Position
		if a.RevealDoor then
			revealDoor(player, entry, a.RevealDoor)
		end
	elseif stageAnchor == EncounterScripts.RushHallAnchor then
		at = floorBelow(UnityFrame.PointToRoblox(StagePoints.TryGet(stageAnchor)), p)
		look = UnityFrame.DirToRoblox(-Vector3.xAxis) -- 복도(유니티 서쪽)를 본다
	else
		local spot = inSight(point, p)
		if standIn == "prop.phantomdoor" then
			at, look = onWall(spot, p)
		end
		if not at then
			at = ceiling and ceilingAbove(spot, p) or floorBelow(spot, p)
			look = p.root - at
		end
	end
	look = flat(look)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis

	if anchorId ~= "" then
		local shape = StandInShapes.Of(standIn)
		local kind = shape.Gaze and "Box" or "Point"
		local height = shape.Gaze and shape.CenterY or shape.AimY
		local size = shape.Gaze and shape.Size / UnityFrame.MetersPerStud or Vector3.one * 0.2
		table.insert(entry.targets, SensorService.AddRuntimeTarget(player, anchorId, kind, proxy or at + UP * S(height), size))
	end
	send(player, "spawn", { id = id, standIn = standIn, cframe = CFrame.lookAlong(at, look), hold = a ~= nil and a.WalkTo ~= nil })
	return at
end

-- ── 조우 ─────────────────────────────────────────────
local gateSpace = {
	[ProgramCatalog.ModelRush] = Space.Corridor,
	[ProgramCatalog.HallEndFigure] = Space.Corridor,
	[ProgramCatalog.SuitMan] = Space.Library,
	[ProgramCatalog.YellowFace] = Space.Library,
}

local function placeMain(player, entry, script, e, p)
	local id = e.SourceId
	local point = pointOr(e.Point, p, script.Distance > 0 and script.Distance or 3)
	local n = #entry.targets
	local at = spawnStandIn(player, entry, id, script.StandIn, script.StageAnchor,
		script.Placement == Placement.CeilingAhead, point, script.AnchorId)
	entry.main = entry.targets[n + 1] -- 대역의 판정 대상(걷기 때 같이 옮긴다)
	return at
end

-- ── 복도 끝 모형(HallFigure.cs) ─────────────────────────
-- 그 밤 편성에 복도 끝에 선 자(4일차 서 있음)나 모형 급습(급습 대역이 서기 전까지)이 있으면 밤 내내
-- RushHallSpot에 인체 모형이 복도(서쪽)를 보고 서 있다. 움직이지 않는다. 5일차는 손전등이 닿는 순간 모형 급습을 곧바로 건다.
-- 클라이언트 대역 id는 HALL_ID(조우 ID와 따로)라 조우의 clear가 지우지 않는다. clearAll(새 밤·재시작·DayEnded)이 거두면 다음 샘플에 다시 세운다.
local HALL_ID = "hall.figure"
local HALL_STAND_IN = "mob.dummy.stand" -- HallFigure.StandInId
local HALL_LIT_HEIGHTS = { 1.2, 1.65 } -- 손전등이 닿는지 재는 가슴·머리 높이(m, HallFigure.Lit)
local HALL_NECK_STARE_SECONDS = 2.5 -- 이만큼 이어서 바라보면 목이 꺾인다(HallFigure.NeckStareSeconds)
-- 목 꺾임의 응시를 재는 몸 상자(StandInFactory.Dress의 응시 상자 = 모형 렌더러 bounds, HallNeckGolden.Bounds). 발·앞(-Z) 기준.
-- 판정 대상으로 두지 않는다 — S5는 비춤 기준점(Point)만 쓴다.
local HALL_GAZE = { Center = Vector3.new(S(-0.018), S(0.83237), S(-0.03638)), Size = Vector3.new(S(0.79436), S(1.90353), S(0.4968)) }

local function removeHall(player, st)
	local hall = st.hall
	if hall then
		st.hall = nil
		release(player, hall.entry)
		send(player, "clear", { id = HALL_ID })
	end
end

local function sampleHall(player, st, step, gazeId)
	local run = st.run
	local program = if run:IsNightActive() then run.Program else nil
	if program ~= st.hallProgram then
		st.hallProgram, st.hallRushed = program, false
		removeHall(player, st)
	end
	local P = ProgramCatalog
	local standingRush = program ~= nil and program:IsStanding(P.ModelRush)
	local rushNight = program ~= nil and (program:HasEncounter(P.ModelRush) or standingRush)
	if rushNight and (st.presented[P.ModelRush] or st.staged[P.ModelRush]) then
		st.hallRushed = true -- 급습 대역이 이 모형을 이어받는다(같은 자리에 둘이 겹치지 않게)
	end
	local want = program ~= nil
		and (program:HasEncounter(P.HallEndFigure) or program:IsStanding(P.HallEndFigure) or (rushNight and not st.hallRushed))
	if want and not st.hall then
		local entry = newEntry()
		local at = spawnStandIn(player, entry, HALL_ID, HALL_STAND_IN, EncounterScripts.RushHallAnchor, false, nil, FinalCues.HallFigureTarget)
		local frame = CFrame.lookAlong(at, UnityFrame.DirToRoblox(-Vector3.xAxis)) -- spawnStandIn의 RushHallAnchor 방향
		st.hall = { entry = entry, at = at, body = frame * CFrame.new(HALL_GAZE.Center) }
	elseif not want and st.hall then
		removeHall(player, st)
	end
	local hall = st.hall
	run:StareObserve(if hall and SensorService.GazesAt(player, hall.body, HALL_GAZE.Size) then FinalCues.HallFigureTarget else gazeId, step)
	if hall and not hall.neckTurned and run.Stare.TargetId == FinalCues.HallFigureTarget and run.Stare.Seconds >= HALL_NECK_STARE_SECONDS then
		hall.neckTurned = true
		send(player, "neck", { id = HALL_ID })
		print("[HallFigure] 오래 바라봐 목이 꺾였다")
	end
	if st.hall and standingRush and not st.hallRushed and Vocabulary.Canonical(run:CurrentSpace()) == Space.Corridor then
		local points = {}
		for _, h in HALL_LIT_HEIGHTS do
			table.insert(points, st.hall.at + UP * S(h))
		end
		if SensorService.BeamReaches(player, points) then
			run:TriggerStanding(P.ModelRush) -- 104차: 빛을 받는 순간 곧바로
		end
	end
end

-- ── 창밖 노란 얼굴(WindowFace.cs, 84·85·103차) ─────────
-- 창밖 노란 얼굴 밤(편성에 SuitMan)에 조우가 대역을 세울 때(Show) 블라인드 L-2 창 둘 중 플레이어에게 가까운 유리 칸 밖에 선다.
-- 그 밤 내내 서 있고(조우의 clear가 지우지 않음 — 클라이언트 대역 id WINDOW_ID), 2초 이어서 보면(NightRun:WindowFaceFled) 창 앞을 가로질러 달아난다.
-- 블라인드 창은 유니티 이름(JalousieE (6)·(7)) 대신 MapData 점검 상자 inspect.L-2 둘레의 JalousieE 메시로 찾는다. 못 찾으면 옛 북쪽 창 자리(stage.window.man).
local WINDOW_ID = "window.face"
local WINDOW_STAND_IN = "mob.windowman" -- WindowFace.StandInId
local WINDOW_BLIND_NEAR = "inspect.L-2"
local W = { -- WindowFace 상수(m)
	OutsideDistance = 1.25, GlassInset = 0.78, SashOffset = 0.175, Scale = 1.3, FaceAhead = 0.25,
	FeetBelowBlind = 3.47, HeadAboveBlindBottom = 0.04, MaxSlide = 0.25,
}
W.FaceDepth = W.OutsideDistance - W.GlassInset - W.FaceAhead
local EXIT_SPEED, EXIT_MAX_SECONDS, EXIT_SIDE_MIN_CLEAR = 4.6, 2, 1.8 -- StandInExit.Speed·MaxSeconds·SideMinClear

-- 블라인드 창 둘(L-2 점검 상자 둘레 6m의 JalousieE). 없으면 빈 표.
local function blindWindows(player)
	local near = SensorService.PointOf(WINDOW_BLIND_NEAR, player)
	if not near then
		return {}
	end
	local found = {}
	for _, part in workspace:GetPartBoundsInRadius(near, S(6)) do
		if string.find(part.Name, "JalousieE", 1, true) then
			table.insert(found, part)
		end
	end
	table.sort(found, function(a, b)
		return (a.Position - near).Magnitude < (b.Position - near).Magnitude
	end)
	return found
end

local function bottomOf(part)
	local cf, h = part.CFrame, part.Size / 2
	return part.Position.Y - (math.abs(cf.RightVector.Y) * h.X + math.abs(cf.UpVector.Y) * h.Y + math.abs(cf.LookVector.Y) * h.Z)
end

-- 눈에서 그 점(창 면)까지 가리는 것이 없는지 — 창 면 바로 앞 0.25m는 보지 않는다(WindowFace.LineClear).
local function lineClear(eye, at)
	local d = at - eye
	if d.Magnitude < S(0.1) then
		return true
	end
	local r = cast(eye, d)
	return r == nil or r.Distance >= d.Magnitude - S(0.25)
end

-- WindowFace.BlindWindowPose: nearest면 가려지지 않은 가까운 유리 칸 밖, 아니면 두 창 가운데 밖(소리 자리). 발 자리·안쪽 방향·블라인드 아랫단.
local function blindWindowPose(player, nearest)
	local windows = blindWindows(player)
	if #windows == 0 then
		return nil
	end
	local p = pose(player)
	local inside = SensorService.CameraOf(player) or (p and p.root) or Vector3.zero
	local fwd = flat(windows[1].CFrame.LookVector)
	if fwd.Magnitude < 1e-2 then
		return nil
	end
	fwd = fwd.Unit
	local sum = Vector3.zero
	for _, w in windows do
		sum += w.Position
	end
	local center = sum / #windows
	local outward = if fwd:Dot(flat(center - inside)) >= 0 then fwd else -fwd
	local tangent = UP:Cross(outward)
	local bottom = bottomOf(windows[1])
	if not nearest then
		local at = center + outward * S(W.OutsideDistance)
		return Vector3.new(at.X, center.Y - S(W.FeetBelowBlind), at.Z), -outward, bottom
	end
	local bestPane, bestScore = nil, math.huge
	for _, w in windows do
		for _, s in { -1, 1 } do
			local pane = w.Position + tangent * S(s * W.SashOffset) -- 문설주 양옆 유리 칸 둘
			local probe = pane + outward * S(W.GlassInset)
			probe = Vector3.new(probe.X, bottom - S(0.22), probe.Z)
			local score = (probe - inside).Magnitude
			if not lineClear(inside, probe) then
				score += S(100)
			end
			if score < bestScore then
				bestPane, bestScore = pane, score
			end
		end
	end
	local at = bestPane + outward * S(W.OutsideDistance)
	local look = flat(bestPane + outward * S(W.GlassInset) - inside)
	if look.Magnitude > S(0.1) then
		look = look.Unit
		local side = math.clamp(look:Dot(tangent) / math.max(0.35, look:Dot(outward)) * W.FaceDepth, -W.MaxSlide, W.MaxSlide)
		at += tangent * S(side)
	end
	return Vector3.new(at.X, bestPane.Y - S(W.FeetBelowBlind), at.Z), -outward, bottom
end

local function removeWindow(player, st)
	local wf = st.window
	if wf then
		st.window = nil
		release(player, wf.entry)
		send(player, "clear", { id = WINDOW_ID })
	end
end

-- WindowFace.Place: 블라인드 칸 밖(머리 꼭대기를 블라인드 아랫단에 맞춤) · 응시 상자는 그 칸 앞 방 쪽(FitToBlindPane). 블라인드가 없으면 stage.window.man.
local function placeWindow(player, st)
	local entry = newEntry()
	local feet, inward, bottom = blindWindowPose(player, true)
	if not feet then
		if not anchorById["stage.window.man"] then
			warn("[WindowFace] 블라인드 창도 창밖 자리(stage.window.man)도 찾지 못했습니다.")
			return
		end
		local at = spawnStandIn(player, entry, WINDOW_ID, WINDOW_STAND_IN, "stage.window.man", false, nil, FinalCues.WindowFaceTarget)
		local p = pose(player)
		local inward = p and flat(p.root - at) or Vector3.zero
		st.window = { entry = entry, at = at, inward = inward.Magnitude > 0.01 and inward.Unit or Vector3.zAxis }
		return
	end
	local shape = StandInShapes.Of(WINDOW_STAND_IN)
	local top = (shape.CenterY + shape.Size.Y / 2) * W.Scale
	feet = Vector3.new(feet.X, bottom + S(W.HeadAboveBlindBottom - top), feet.Z)
	local face = feet + UP * S(top - 0.25 * W.Scale)
	local aim = face
	local eye = SensorService.CameraOf(player)
	if eye then
		local toEye = eye - face
		local depth = toEye:Dot(inward)
		local want = S(W.OutsideDistance + 0.12)
		if depth > want then
			aim = face + toEye * (want / depth)
		end
	end
	table.insert(entry.targets, SensorService.AddRuntimeTarget(player, FinalCues.WindowFaceTarget, "Box", aim, Vector3.new(S(0.5), S(0.45), S(0.5))))
	send(player, "spawn", { id = WINDOW_ID, standIn = WINDOW_STAND_IN, cframe = CFrame.lookAlong(feet, inward), scale = W.Scale, faceLight = true })
	st.window = { entry = entry, at = feet, inward = inward }
	print(("[WindowFace] 창밖에 노란 얼굴을 세움 @%d,%d,%d"):format(feet.X, feet.Y, feet.Z))
end

-- 허리 높이로 그쪽이 트인 거리(m, 최대 6 — StandInExit.Clear를 광선 하나로 근사).
local function exitClear(at, dir)
	local r = cast(at + UP * S(0.9), dir * S(6))
	return r and UnityFrame.ToMeters(r.Distance) or 6
end

-- WindowFace.Flee → StandInExit.Leave(RunFar 끔): 좌·우 중 1.8m 넘게 트인 먼 쪽(창 앞을 가로질러), 없으면 뒤로. 다 걸으면 사라진다.
local function fleeWindow(player, st)
	local wf = st.window
	st.window, st.windowFled = nil, true
	release(player, wf.entry) -- 걷는 동안 응시 상자는 끈다
	local right = UP:Cross(wf.inward)
	local r, l = exitClear(wf.at, right), exitClear(wf.at, -right)
	local dir, clearM
	if math.max(r, l) >= EXIT_SIDE_MIN_CLEAR then
		dir, clearM = if r >= l then right else -right, math.max(r, l)
	else
		dir = -wf.inward
		clearM = exitClear(wf.at, dir)
	end
	local seconds = math.clamp((clearM - 0.4) / EXIT_SPEED, 0.35, EXIT_MAX_SECONDS)
	send(player, "walk", { id = WINDOW_ID, from = wf.at, to = wf.at + dir * S(EXIT_SPEED * seconds), speed = EXIT_SPEED })
	send(player, "clear", { id = WINDOW_ID, finish = true }) -- 끝점까지 걷고 스스로 사라진다
	print("[WindowFace] 2초 응시 — 창밖 노란 얼굴이 달아남")
end

-- 센서 샘플마다(WindowFace.Update): 새 편성이면 거두고(창밖 밤이면 소리 자리를 블라인드 창 밖으로) · 창밖 밤이 아니면 거둠 · 2초 응시면 달아남.
local function sampleWindow(player, st)
	local run = st.run
	local program = if run:IsNightActive() then run.Program else nil
	if program ~= st.windowProgram then
		st.windowProgram, st.windowFled = program, false
		removeWindow(player, st)
		if program ~= nil and program:HasEncounter(ProgramCatalog.SuitMan) then
			local at = blindWindowPose(player, false)
			if at then
				StagePoints.Set("stage.window.man", UnityFrame.PointToUnity(at)) -- MoveSoundPoint(런타임 자리만)
			end
		end
		return
	end
	if not st.window then
		return
	end
	if not (program ~= nil and program:HasEncounter(ProgramCatalog.SuitMan)) then
		removeWindow(player, st)
	elseif run:WindowFaceFled() then
		fleeWindow(player, st)
	end
end

-- ── 사람 나무 = 현관 인체 나무(HumanTreeGrowth.cs · DirectionStage 275·607·567·2093) ─────
-- 현관에 서는지·키(배치 축)는 여기서, 심기·자라기·복도 자리 고르기(TreeSpots)·돌아가기는 클라이언트(HumanTree, 대역 id TREE_ID).
local TREE = E.Tree
local SENSES = { Vocabulary.FearAxis.Auditory, Vocabulary.FearAxis.Illuminance, Vocabulary.FearAxis.Layout }
local TREE_ID = "lobby.tree"
local TREE_SHAPE = StandInShapes.Of("mob.tree")

-- HumanTreeGrowth.LayoutNow: 생존 배치 값과 「보이는 구간」 하한 중 큰 쪽.
local function treeLayout(run)
	return math.max(run.Axes:GetValue(Vocabulary.FearAxis.Layout), Bands.LowerBound(run.Bands.Shown:GetBand(Vocabulary.FearAxis.Layout)))
end

-- HumanTreeGrowth.LengthFor
local function treeLength(layout)
	local k = math.clamp((layout - TREE.AppearLayout) / (100 - TREE.AppearLayout), 0, 1)
	return TREE.MinLength + (TREE.MaxLength - TREE.MinLength) * k
end

-- HumanTreeGrowth.StandsInLobby: 고정 편성이라 ShouldStand = AppearDay일차부터 · 또는 이번 판에 이미 사람 나무와 마주쳤다.
local function treeStands(st)
	local day = st.run.Day
	return day >= TREE.AppearDay or (st.treeSettled > 0 and day >= st.treeSettled)
end

-- 센서 샘플마다: 밤 동안 현관에 서는지·키가 바뀌면 알린다.
local function sampleTree(player, st)
	if not st.run:IsNightActive() then
		if st.treeStands ~= nil then
			st.treeStands = nil
			send(player, "treeIdle", {}) -- 붙잡힘: 재시작까지 울렁임·끌림을 멈추고, 교탁 옆에 선 사람을 지운다
		end
		return
	end
	local stands = treeStands(st)
	local length = math.round(treeLength(treeLayout(st.run)) * 100) / 100
	local heads = st.run.Bands.Shown:GetBand(Vocabulary.FearAxis.Layout) >= TREE.HeadsBand -- 얼굴들이 돌아보는 밤(HumanTreeGrowth.Tick)
	if stands ~= st.treeStands or length ~= st.treeLen or heads ~= st.treeHeads then
		st.treeStands, st.treeLen, st.treeHeads = stands, length, heads
		send(player, "tree", { stands = stands, length = length, heads = heads })
	end
end

-- 클라이언트: 나무를 1초 이어 바라봤다(HumanTreeGrowth.GazeTick) — 감각 축 하나에 Min~Max.
local function onTreeStare(player, st)
	local now = os.clock()
	if now - (st.treeStareAt or 0) < TREE_STARE_GAP or not (st.treeStands or st.treeOut) then
		return
	end
	st.treeStareAt = now
	local stare = E.TreeStare
	if st.run:AddLobbyTreeStare(SENSES[random:NextInteger(1, #SENSES)], random:NextInteger(stare.Min, stare.Max)) then
		send(player, "jolt", { degrees = TREE_STARE_JOLT }) -- 오를 때마다 툭
	end
end

-- GuardRoomCamp.Update: 자리를 알리고, 단계가 바뀌면 보내고, 끝까지 남으면 붙잡는다.
-- 붙잡힘 연출·재시작 카드 중(run.CaptureScene)에는 경비실에 있지 않은 것으로 본다(그동안 시간이 쌓이지 않게).
local function sampleCamp(player, st, feet)
	local run, box = st.run, spaceBox(Space.SecurityRoom)
	if not box then
		return
	end
	local busy = run.CaptureScene
	local point = feet + UP * S(0.5)
	local d, h = point - box.Center, box.Size / 2
	local gap = Vector3.new(math.max(0, math.abs(d.X) - h.X), math.max(0, math.abs(d.Y) - h.Y), math.max(0, math.abs(d.Z) - h.Z))
	run:SetCampPresence(gap.Magnitude == 0 and not busy, not busy and UnityFrame.ToMeters(gap.Magnitude) >= CAMP_FAR_METERS)
	if run:ConsumeCampCapture() then
		if busy or run:IsCaptured() then
			run:DeferCampCapture()
		else
			print("[연출] 경비실에 너무 오래 — 붙잡힘")
			st.campCapturing = true -- 붙잡힌 동안 정전을 그대로 둔다(재시작의 clearAll이 되돌린다)
			run:CaptureByEncounter(Vocabulary.FearAxis.Illuminance, E.Camp.CaptureSource)
		end
	end
	if st.campCapturing then
		return
	end
	local want = (busy or run:IsCaptured()) and GuardRoomLoiter.Stage.None or run:CampStage()
	if want ~= (st.campShown or GuardRoomLoiter.Stage.None) then
		st.campShown = want
		send(player, "camp", { stage = want, center = box.Center, size = box.Size })
	end
end

-- 70차: 복도 끝에 선 자 = 그 밤 내내 서 있는 모형 그대로(새로 세우지도, 지우지도 않는다 — DirectionStage 452·573·2127).
-- 85차: 창밖 노란 얼굴 = 창밖에 세운 모형(그 밤 달아났으면 제 대역을 세운다 — DirectionStage 459·573·2101).
local function placeOrBorrow(player, st, entry, script, e, p)
	if e.SourceId == ProgramCatalog.PeopleTree and st.treeOut then
		-- 104차: 사람 나무 = 복도로 나온 현관 나무(클라이언트 HumanTree가 고른 자리). H1 기준점은 뿌리에(HumanTreeGrowth.ComeOut).
		send(player, "borrow", { id = e.SourceId, from = TREE_ID })
		if script.AnchorId ~= "" then
			local k = st.treeOut.height / TREE_SHAPE.Size.Y
			local kind = TREE_SHAPE.Gaze and "Box" or "Point"
			local height = (TREE_SHAPE.Gaze and TREE_SHAPE.CenterY or TREE_SHAPE.AimY) * k
			local size = TREE_SHAPE.Gaze and TREE_SHAPE.Size * k / UnityFrame.MetersPerStud or Vector3.one * 0.2
			table.insert(entry.targets, SensorService.AddRuntimeTarget(player, script.AnchorId, kind, st.treeOut.at + UP * S(height), size))
			entry.main = entry.targets[#entry.targets]
		end
		return st.treeOut.at
	end
	if e.SourceId == ProgramCatalog.HallEndFigure and st.hall then
		send(player, "borrow", { id = e.SourceId, from = HALL_ID })
		return st.hall.at
	end
	if e.SourceId == ProgramCatalog.SuitMan and not (st.windowFled or st.run:WindowFaceFled()) then
		if not st.window then
			placeWindow(player, st)
		end
		if st.window then
			send(player, "borrow", { id = e.SourceId, from = WINDOW_ID })
			return st.window.at
		end
	end
	return placeMain(player, entry, script, e, p)
end

-- 고정 자리가 걷기(WalkTo)를 가지면 대면 때 걷기 시작(DirectionStage.StartWalk). 세워 둘 때는 걸을 쪽을 보고 서 있다(spawnStandIn).
-- 클라이언트가 대역을 옮기고, 서버는 판정 대상을 같은 속도로 옮긴다.
local function startWalk(player, entry, id, script)
	local a = anchorById[script.StageAnchor]
	if not (a and a.WalkTo and entry.at) then
		return
	end
	local to = a.WalkTo.Position
	local data = { id = id, from = entry.at, to = to, speed = a.WalkSpeed }
	if id == ProgramCatalog.ToiletGirl then
		data.scare = { radius = GIRL_SCARE_RADIUS, face = "mob.girl.stand", hurry = GIRL_FLEE_HURRY } -- ScareOnApproach(걷는 동안만)
	end
	send(player, "walk", data)
	local target = entry.main
	local meters = UnityFrame.ToMeters(flat(to - entry.at).Magnitude)
	if target and meters > 0.01 then
		local tween = TweenService:Create(target, TweenInfo.new(meters / math.max(0.05, a.WalkSpeed), Enum.EasingStyle.Linear),
			{ Position = target.Position + (to - entry.at) })
		tween:Play()
		table.insert(entry.undo, function()
			tween:Cancel()
		end)
	end
end

-- ── 화장실 문 잠금(DirectionStage.HoldToiletDoor) ──────
-- 소녀가 서 있는 동안 플레이어가 화장실 안으로 들어오면 출입문을 닫고 잠근다. 소녀를 알아보면(대면) 푼다.
-- 화장실 출입문: 화장실 상자(수평 1m·위아래 2m 넓힌) 안의 여닫는 문 중 칸 문(Cabin)이 아닌 것.
local function toiletEntrance()
	local box = spaceBox(Space.Toilet)
	if not box then
		return nil
	end
	local wide = { Center = box.Center, Size = box.Size + Vector3.new(S(2), S(4), S(2)) }
	for _, model in CollectionService:GetTagged("Openable") do
		if model:GetAttribute("Kind") ~= "Openable" or string.find(model.Name, "Cabin") then
			continue
		end
		local at = closedCenter(model)
		if at and inBox(wide, at) then
			return model, at
		end
	end
	return nil
end

local function releaseToiletDoor(st)
	local t = st.toilet
	st.toilet = nil
	if t and t.held then
		DoorService.SetLocked(t.door, t.wasLocked)
		print("[연출] 화장실 문 풀림")
	end
end

local function holdToiletDoor(st, entry)
	releaseToiletDoor(st)
	local door, at = toiletEntrance()
	if not door then
		return
	end
	local t = { door = door, at = at, held = false }
	st.toilet = t
	table.insert(entry.undo, function()
		if st.toilet == t then
			releaseToiletDoor(st)
		end
	end)
end

-- 센서 샘플(0.1초)마다: 화장실 안쪽으로 들어왔으면 닫고 잠근다.
local function sampleToilet(player, st, feet)
	local t = st.toilet
	if not t or t.held or Vocabulary.Canonical(SensorService.SpaceAt(feet)) ~= Space.Toilet then
		return
	end
	if UnityFrame.ToMeters(flat(feet - t.at).Magnitude) < TOILET_LOCK_DEPTH then
		return
	end
	DoorService.Close(t.door, player, Src.Direction)
	t.wasLocked = t.door:GetAttribute("Locked") == true
	DoorService.SetLocked(t.door, true)
	t.held = true
	print("[연출] 화장실 문 잠금 — " .. t.door.Name .. "(소녀를 볼 때까지)")
end

-- ── 소년(120002) ─────────────────────────────────────
local function inClassroom(feet)
	return Vocabulary.Canonical(SensorService.SpaceAt(feet)) == Space.Classroom
end

-- 클라이언트: 소년 자리가 화면에서 가려졌다. 교실 안이면 앉히고 곧장 대면(DirectionStage.PresentBoyWhenHidden).
local function onBoyHidden(player, st, id)
	local entry = st.presented[id]
	local e = entry and entry.boyWait
	local p = pose(player)
	if not e or not p or not st.run:IsNightActive() or st.run:IsCaptured() or not inClassroom(p.feet) then
		return
	end
	entry.boyWait = nil
	entry.at = placeMain(player, entry, EncounterScripts.Find(id), e, p)
	print("[연출] 소년 자리가 시야 밖 — 앉히고 곧장 머리 박기")
	st.run:EncounterSeen(id) -- 보기를 기다리지 않는다 — 대면(머리 박기 시작)
end

-- 센서 샘플(0.1초)마다: 머리 박는 소년이 있는 동안 교실에 한 번 있었다가 나서면 한 번 덮친다(BoyExitScare). 붙인 뒤 1초는 보지 않는다.
local function sampleBoyExit(player, st, feet)
	local entry = st.staged[ProgramCatalog.BoyBang]
	local x = entry and entry.boyExit
	if not x or x.fired or not st.run:IsNightActive() or st.run:IsCaptured() then
		return
	end
	x.since += 0.1
	if inClassroom(feet) then
		x.wasInside = true
		return
	end
	if not x.wasInside or x.since < BOY_EXIT_GRACE_SECONDS then
		return
	end
	x.fired = true
	send(player, "boyExit", { id = ProgramCatalog.BoyBang })
end

-- 클라이언트: 놀람 뒤 소년이 사라졌다(ViolationScare.BoyFlee) — 소년의 판정 대상과 교실 나가기 덮침을 거둔다. 조우 창은 닫지 않는다.
-- 머리 박기를 시작한 조우에서 한 번만 받는다(boyExit는 "bang"과 같이 생긴다).
local function onBoyGone(st)
	local entry = st.staged[ProgramCatalog.BoyBang]
	if not entry or not entry.boyExit then
		return
	end
	entry.boyExit = nil
	local i = table.find(entry.targets, entry.main)
	if i then
		SensorService.RemoveRuntimeTarget(table.remove(entry.targets, i))
	end
end

-- 대역만 세우고 플레이어가 알아보기를 기다린다.
local function present(player, st, e, p)
	local id = e.SourceId
	local script = EncounterScripts.Find(id)
	if not script or script.StandIn == "" then
		return
	end
	clear(player, st, id)
	local entry = newEntry()
	st.presented[id] = entry
	if id == ProgramCatalog.PeopleTree then
		-- 104차: 새 나무를 세우지 않는다 — 현관 나무가 안 보는 사이 복도로 나온다(클라이언트가 고르면 "treePlaced" → onTreePlaced).
		st.treeWait = { e = e, confront = false }
		send(player, "treeOut", { id = id })
		return
	end
	if id == ProgramCatalog.BoyBang then
		-- 103차: 교실 안에서 자리(맨 뒷줄 의자)가 화면에 없을 때를 기다렸다 앉히고, 보기를 기다리지 않고 곧장 대면(머리 박기 시작).
		-- 가려졌는지는 클라이언트가 재고("boyHidden"), 교실 안인지는 여기서 거른다(onBoyHidden).
		entry.boyWait = e
		local a = anchorById[script.StageAnchor]
		send(player, "boyWait", { id = id, seat = a and a.Position or pointOr(e.Point, p, 3) })
		return
	end
	entry.at = placeOrBorrow(player, st, entry, script, e, p)
	entry.gate = gateSpace[id]
	local probe = { id = id }
	if id == ProgramCatalog.YellowFace then
		-- 문짝에 반쯤 가려도 문간 쪽을 보면 알아본 것으로 친다.
		probe.look = entry.at + UP * S(1.5)
		LibraryDuck.Prepare(entry.door, entry.at, p.feet) -- 대면 때 걸을 길을 미리 준비한다
	end
	send(player, "probe", probe)
	if id == ProgramCatalog.ToiletGirl then
		holdToiletDoor(st, entry) -- 목격 전까지 화장실 문 잠금
	end
end

local function confront(player, st, e, p)
	local id = e.SourceId
	local script = EncounterScripts.Find(id)
	if not script then
		return
	end
	if id == ProgramCatalog.PeopleTree and not st.treeOut then
		-- 104차: 「있음」 조우라 세워 두기 없이 곧장 대면이 온다 — 현관 나무가 안 보는 사이 복도로 나온 뒤에 대면을 잇는다(그동안 H1 기준점이 없어 판정도 없다).
		st.treeWait = { e = e, confront = true }
		send(player, "treeOut", { id = id, confront = true })
		return
	end
	local entry = st.presented[id]
	if id == ProgramCatalog.ToiletGirl then
		releaseToiletDoor(st) -- 소녀를 봤다 — 화장실 문을 푼다
	end
	if entry then
		st.presented[id] = nil -- 세워 둔 대역을 이어 쓴다
		release(player, st.staged[id])
		send(player, "stopProbe", { id = id })
	else
		clear(player, st, id)
		entry = newEntry()
	end
	st.staged[id] = entry

	if script.StandIn == EncounterScripts.CorpseStandIn then
		send(player, "corpse", { id = id, name = id .. ".confront" })
		return
	end

	local soundAt = pointOr(e.Point, p, script.Distance > 0 and script.Distance or 3)
	local seesTarget = false

	if script.LightsOff ~= Space.None then
		local box = spaceBox(Vocabulary.Canonical(script.LightsOff))
		if box then
			send(player, "blackout", { id = id, center = box.Center, size = box.Size })
		end
		-- 불이 나가는 순간 손전등도 꺼지고 잠깐 켜지지 않는다 · 소등 동안 R을 받지 않는다.
		BatteryService.BlackoutStart(player, BLACKOUT_FLASHLIGHT_OFF_SECONDS)
		table.insert(entry.undo, function()
			BatteryService.BlackoutEnd(player)
		end)
	end
	if script.Zone == FinalCues.ScienceDarkZone then
		local box = spaceBox(script.Space)
		if box then
			openZone(player, entry, script.Zone, box.Center, box.Size)
		end
	end

	if id == ProgramCatalog.CctvPerson then
		print("[연출] CCTV 사람 — CCTV 단계에서")
	elseif script.StandIn ~= "" then
		entry.at = entry.at or placeOrBorrow(player, st, entry, script, e, p)
		seesTarget = true
		startWalk(player, entry, id, script)
		if id == ProgramCatalog.YellowFace then
			LibraryDuck.Prepare(entry.door, entry.at, p.feet)
			entry.duck = LibraryDuck.new(player, st.run, id, entry.at, flat(anchorById[script.StageAnchor].Look).Unit, entry.main, function(cmd, data)
				send(player, cmd, data)
			end)
		end
		if id == ProgramCatalog.ModelRush then
			soundAt = entry.at
			send(player, "rush", { id = id, at = entry.at }) -- 지켜보다 달려온다(MannequinRush, 클라이언트)
		end
		if script.ExtraStandIn ~= "" then
			spawnStandIn(player, entry, id, script.ExtraStandIn, script.ExtraStageAnchor,
				script.ExtraStandIn ~= EncounterScripts.CorpseStandIn, pointOr(Vector3.zero, p, 3), script.ExtraAnchorId)
		end
		if id == ProgramCatalog.BoyBang then
			-- 104차: 교실을 나가려 하면 덮친다(sampleBoyExit) · 103차: 응시하지 않았어도 곧장 머리를 박고, 사라질 때까지 계속.
			entry.boyExit = { since = 0, wasInside = inClassroom(p.feet), fired = false }
			send(player, "bang", { id = id, untilGone = true })
		end
		if script.Zone == FinalCues.PhantomDoorZone then
			local toward = flat(p.root - entry.at)
			local dir = toward.Magnitude > 0.01 and toward.Unit or Vector3.zAxis
			openZone(player, entry, script.Zone, entry.at + dir * S(0.8) + UP * S(1), Vector3.new(S(1.4), S(3), S(1.2)))
		end
	end

	if id == ProgramCatalog.FollowSteps then
		send(player, "followSteps", { id = id }) -- 플레이어 걸음에 맞춰 뒤에서 따라온다(대면 소리 한 점 없음)
		return
	elseif id == ProgramCatalog.Footsteps then
		-- 소리가 플레이어 뒤에서 앞으로 달리며 지나가는 길의 복도 등이 깜빡인다(방 안 등은 빼므로 방 상자를 같이 보낸다).
		local rooms = {}
		for _, space in FOOTSTEP_ROOMS do
			local box = spaceBox(space)
			if box then
				table.insert(rooms, { center = box.Center + UP * S(1), size = box.Size + Vector3.new(S(0.5), S(4), S(0.5)) })
			end
		end
		send(player, "footstepRun", { id = id, name = id .. ".confront", from = soundAt, feet = p.feet, rooms = rooms })
		return
	end

	-- 대상이 있는 조우의 대면 소리는 그 대상을 똑바로 본 뒤에 난다(클라이언트가 기다린다).
	-- strike: 그 순간 화면 효과·점프스케어도 같이(DirectionStage.ApplyScreenFx · EncounterImpact.Confront).
	sound(player, id .. ".confront", soundAt, { gazeId = seesTarget and id or nil, strike = id })
end

local noReleaseSound = {
	[ProgramCatalog.ModelRush] = true,
	[ProgramCatalog.HallEndFigure] = true,
	[ProgramCatalog.BoySeated] = true,
	[ProgramCatalog.BoyBang] = true,
}

local function onEncounter(player, st, e, p)
	local id = e.SourceId
	if e.Phase == Phase.Foreshadow or e.Phase == Phase.FalseForeshadow then
		local script = EncounterScripts.Find(id)
		if script and script.StandIn == EncounterScripts.CorpseStandIn then
			send(player, "corpseForeshadow", { name = id .. ".foreshadow" }) -- 떨어질 자리 위 천장에서 삐걱
		else
			sound(player, id .. ".foreshadow", pointOr(e.Point, p, 6))
		end
	elseif e.Phase == Phase.Present then
		present(player, st, e, p)
	elseif e.Phase == Phase.Confront then
		confront(player, st, e, p)
	elseif e.Phase == Phase.WindowClose and not noReleaseSound[id] then
		sound(player, id .. ".release", pointOr(e.Point, p, 3))
	end
end

-- ── 수칙 단서 ─────────────────────────────────────────
-- H2의 방아쇠: 플레이어 앞의 닫힌 문 하나를 연출 출처로 연다(보고 있으면 SensorService가 DoorAutoOpenObserved를 보낸다).
local function openDoorAhead(player, p)
	local best, bestScore, bestAt
	for _, model in CollectionService:GetTagged("Openable") do
		local id = model:GetAttribute("JudgeId")
		if not id or model:GetAttribute("Kind") ~= "Openable" or model:GetAttribute("Locked") or DoorService.IsOpen(model) then
			continue
		end
		local at = SensorService.PointOf(id)
		if not at then
			continue
		end
		local to = flat(at - p.root)
		local d = UnityFrame.ToMeters(to.Magnitude)
		local designated = id == AUTO_OPEN_DOOR
		if d < 3 or d > (designated and 25 or 18) then
			continue
		end
		local ahead = p.look:Dot(to.Unit)
		local score = d - ahead * 8 - ((designated and ahead > 0.2) and 10 or 0)
		if not bestScore or score < bestScore then
			best, bestScore, bestAt = model, score, at
		end
	end
	if not best then
		print("[연출] H2: 근처에 열 수 있는 닫힌 문이 없습니다.")
		return nil
	end
	DoorService.Open(best, player, Src.Direction)
	return bestAt
end

-- 상자 안(가장자리 0.6m 안쪽) 귀 높이에서 플레이어와 CUE_NEAR~CUE_FAR m인 점. 없으면 범위에 가장 가까운 점.
local function pointAwayIn(box, ear, p)
	local inset = S(0.6)
	local hx = math.max(0, box.Size.X / 2 - inset)
	local hz = math.max(0, box.Size.Z / 2 - inset)
	local best, bestGap = box.Center, math.huge
	for _ = 1, 16 do
		local at = Vector3.new(box.Center.X + random:NextNumber(-hx, hx), ear, box.Center.Z + random:NextNumber(-hz, hz))
		local d = UnityFrame.ToMeters(flat(at - p.feet).Magnitude)
		local gap = math.abs(d - math.clamp(d, CUE_NEAR, CUE_FAR))
		if gap == 0 then
			return at
		end
		if gap < bestGap then
			best, bestGap = at, gap
		end
	end
	if UnityFrame.ToMeters(flat(best - p.feet).Magnitude) > 1.5 then
		return best
	end
	return Vector3.new(box.Center.X, ear, box.Center.Z)
end

-- 소리는 플레이어 머리 위가 아니라 소리 나는 물건 쪽에서 낸다.
local function cueSoundPoint(e, p, doorAt)
	local ear = p.feet.Y + S(1.4)
	if doorAt then
		return doorAt + UP * S(1.2)
	end
	local trigger = EncounterScripts.FindRuleTrigger(e.SourceId)
	local zone = trigger and trigger.Target ~= "" and signalZone(trigger.Target)
	if zone then
		return Vector3.new(zone.Center.X, ear, zone.Center.Z)
	end
	local space = e.SourceId == "110005" and Space.Classroom_1_3 or e.Space
	if space == Space.Classroom then
		space = classroomHere(p) or Space.Classroom_1_3
	end
	local box = space ~= Space.None and space ~= Space.Corridor and spaceBox(space)
	if box then
		return pointAwayIn(box, ear, p)
	end
	return pointOr(Vector3.zero, p, CUE_NEAR)
end

local function onRuleCue(player, st, e, p)
	local id = e.SourceId
	local doorAt
	st.staged[id] = st.staged[id] or newEntry()
	if id == "110002" then
		doorAt = openDoorAhead(player, p)
		if not doorAt then
			return
		end
	elseif id == RED_RULE then
		-- 플레이어가 선 교실의 꺼진 등이 초록으로 켜진다(어느 교실도 아니면 1-1). 방아쇠 표에 110008이 없어 지금은 유니티도 여기 오지 않는다(C4는 RedLightSpot이 낸다).
		send(player, "roomTint", { id = id, room = classroomHere(p) == Space.Classroom_1_3 and "Classroom_1_3" or "Classroom_1_1", color = E.Stage.CueColor, scale = ROOM_TINT_SCALE })
	elseif id == "110007" then
		sound(player, "C3.cue", p.root + UP * S(2.4))
		return
	elseif id == "110016" then
		-- 가까운 변기가 내려간다(ToiletFlushCue): 소리는 그 변기에서, 역설 문자가 온 밤이면 「점검」 미끼. 소용돌이 모습은 아직 없음.
		local trigger = EncounterScripts.FindRuleTrigger(id)
		local seconds = if trigger and trigger.Duration > 0 then trigger.Duration else LureData.FlushFallbackSeconds
		sound(player, id .. ".cue", ParadoxLureService.Flush(player, p.feet, seconds) or pointOr(e.Point, p, 3))
		return
	elseif id == "110020" then
		local box = signalZone("toilet.stall.inner.inside")
		if box then
			send(player, "lamp", { id = id, position = Vector3.new(box.Center.X, p.root.Y + S(1.6), box.Center.Z), range = S(2.5) })
		end
	end
	sound(player, id .. ".cue", cueSoundPoint(e, p, doorAt))
end

-- ── 가짜 놀람 ─────────────────────────────────────────
local function onFake(player, st, e, p)
	if InspectionSensor.FocusOf(player) ~= "" then
		return -- 보고 준비 중에는 놀람을 이상 소리로 착각한다
	end
	local id = e.SourceId
	if id == TensionDirector.FakeGlimpse then
		send(player, "glimpse", { day = st.run.Day }) -- 자리·모습·사라짐은 클라(DistantGlimpse)
	elseif id == "fake.locker.rattle" then
		sound(player, id, awayFromPlayer(p, 22), { far = true })
	elseif id == "fake.flashlight.flicker" then
		if BatteryService.Get(player) < E.FakeFlickerMinCharge then
			return
		end
		send(player, "flicker")
		sound(player, id, p.root + UP * S(1.2))
	else
		sound(player, id, awayFromPlayer(p, 9))
	end
end

-- ── C4 초록 등(RedLightSpot) ──────────────────────────
-- C4가 덱에 있는 밤, 근무 공간의 형광등 하나를 골라 켠다(재시작해도 같은 자리). 그 아래에 들어서면 판정 단서, 나서면 끝 단서.
local lamps -- 후보 형광등 점(stud): 등 바로 밑
local lampParts -- lamps와 같은 순서의 등 파트(재질 물들임)

local function lampSpots()
	if lamps then
		return lamps
	end
	lamps, lampParts = {}, {}
	local R = E.RedLight
	local guard = UnityFrame.PointToRoblox(Vector3.new(R.GuardRoomCenter[1], R.GuardRoomCenter[2], R.GuardRoomCenter[3]))
	local half = Vector3.new(S(R.GuardRoomSize[1]), S(R.GuardRoomSize[2]), S(R.GuardRoomSize[3])) / 2
	local boxes = {}
	for _, space in RED_SPACES do
		table.insert(boxes, spaceBox(space))
	end
	for _, d in workspace:GetDescendants() do
		local n = d.Name
		if not d:IsA("BasePart") or not string.find(n, "LampFluo") or string.find(n, "Broken") or string.find(n, "_LOD1") or string.find(n, "_LOD2") then
			continue
		end
		local c = d.Position
		local o = c - guard
		local out = Vector3.new(math.max(0, math.abs(o.X) - half.X), math.max(0, math.abs(o.Y) - half.Y), math.max(0, math.abs(o.Z) - half.Z))
		if out.Magnitude < S(R.LightRange + 0.5) then
			continue -- 빛이 경비실에 닿는 등은 쓰지 않는다
		end
		for _, box in boxes do
			if inBox(box, c) then
				table.insert(lamps, Vector3.new(c.X, c.Y - d.Size.Y / 2 - S(0.05), c.Z))
				table.insert(lampParts, d)
				break
			end
		end
	end
	return lamps
end

local function showRedLamp(player, st)
	if st.red then
		-- 등 자체를 초록으로 물들이고, 빛은 느리게 숨 쉬듯 흔들린다(RedLightSpot.TintLamp·Update).
		send(player, "lamp", { id = RED_ID, position = st.red.at - UP * S(0.25), range = S(E.RedLight.LightRange), color = E.Stage.CueColor, brightness = 1, tintPart = st.red.lamp, sway = true })
	end
end

local function leaveRed(st)
	if st.red and st.red.inside then
		st.red.inside = false
		st.run:Send(JudgeSignal.CueEnd(FinalCues.RedLight))
	end
end

-- 맞는 면 중 가장 낮은 높이. 첫 면을 쓰면 책장 윗면이 바닥이 되어 구역이 머리 위에 뜬다(RedLightSpot.Pick).
local function lowestHitY(origin, vec)
	local r, y = cast(origin, vec), nil
	while r do
		y = r.Position.Y
		rayParams:AddToFilter(r.Instance) -- cast()가 부를 때마다 제외 목록을 새로 쓴다
		r = workspace:Raycast(origin, vec, rayParams)
	end
	return y
end

local function pickRed(player, st, program)
	st.red = nil
	if not program:Has(RED_RULE) then
		return
	end
	local spots = lampSpots()
	if #spots == 0 then
		warn("[DirectionService] 초록 등으로 쓸 형광등이 없습니다.")
		return
	end
	local pick = random:NextInteger(1, #spots)
	local at = spots[pick]
	local floorY = lowestHitY(at - UP * S(0.3), -UP * S(8)) or at.Y - S(3)
	local z = E.RedLight.ZoneSize
	local size = Vector3.new(S(z[1]), S(z[2]), S(z[3]))
	st.red = { at = at, lamp = lampParts[pick], box ={ Center = Vector3.new(at.X, floorY + size.Y / 2, at.Z), Size = size }, inside = false, sounded = false }
	showRedLamp(player, st)
	print(("[연출] 오늘 초록 등 @%d,%d,%d (후보 %d)"):format(at.X, at.Y, at.Z, #spots))
end

-- 센서 샘플(0.1초)마다. 판정 구간에만 「안」으로 친다.
local function sampleRed(player, st, feet)
	local red = st.red
	if not red then
		return
	end
	local inside = st.run:IsJudgingNow() and inBox(red.box, feet + UP * S(ROOT_METERS + 0.3))
	if inside == red.inside then
		return
	end
	if inside then
		red.inside = true
		st.run:Send(JudgeSignal.Cue(FinalCues.RedLight, UnityFrame.PointToUnity(red.at)))
		if not red.sounded then
			red.sounded = true
			sound(player, "C4.cue", red.at)
		end
	else
		leaveRed(st)
	end
end

-- 클라이언트: 현관 나무가 안 보는 사이 복도 자리로 나왔다(DirectionStage.TreeWhenHidden → PresentTree / Confront).
local function onTreePlaced(player, st, id, data)
	local w = st.treeWait
	if id ~= ProgramCatalog.PeopleTree or not w or type(data) ~= "table" or typeof(data.floor) ~= "Vector3"
		or not st.run:IsNightActive() or st.run:IsCaptured() then
		return
	end
	local p = pose(player)
	if not p then
		return
	end
	st.treeWait = nil

	st.treeOut = { at = data.floor, height = tonumber(data.height) or TREE.MinLength }
	if w.confront then
		print("[연출] 사람 나무 — 현관 나무가 안 보는 사이 복도로, 대면")
		confront(player, st, w.e, p)
		return
	end
	local entry = st.presented[id]
	if entry then
		entry.at = placeOrBorrow(player, st, entry, EncounterScripts.Find(id), w.e, p)
		send(player, "probe", { id = id })
		print("[연출] 사람 나무 — 현관 나무가 복도로(보기를 기다림)")
	end
end

local function onDirection(player, st, e)
	if e.Kind == Kind.RuleCueEnd or (e.Kind == Kind.Encounter and (e.Phase == Phase.Result or e.Phase == Phase.Aborted)) then
		local id = e.SourceId
		if id == ProgramCatalog.PeopleTree and e.Kind == Kind.Encounter and (st.treeOut or st.treeWait) then
			-- 104차: 사람 나무 = 현관 나무 — 지우지 않고 안 보일 때 현관으로(HumanTreeGrowth.GoHome). 대면까지 갔으면 이번 판 내내 현관에 선다.
			if st.treeOut and st.staged[id] and (st.treeSettled <= 0 or st.run.Day < st.treeSettled) then
				st.treeSettled = st.run.Day
			end
			st.treeOut, st.treeWait = nil, nil
			send(player, "treeHome", {})
		end
		clear(player, st, id, e.Kind == Kind.Encounter and e.Phase == Phase.Result)
		return
	end
	local p = pose(player)
	if not p then
		return
	end
	if e.Kind == Kind.Encounter then
		onEncounter(player, st, e, p)
	elseif e.Kind == Kind.RuleCue then
		onRuleCue(player, st, e, p)
	elseif e.Kind == Kind.FakeScare then
		onFake(player, st, e, p)
	end
end

local function attach(player, run)
	local st = { run = run, staged = {}, presented = {}, treeSettled = 0 }
	st.science = ScienceModel.new(player, run, function(cmd, data) send(player, cmd, data) end, HALL_GAZE)
	states[player] = st
	NightService.FinaleOf(player).Stage = FinaleStage.new(player, function(cmd, data) send(player, cmd, data) end, function() clearAll(player, st) end, spaceBox(Space.SecurityRoom), closedCenter)
	run.EncounterSightGating = true
	run.CorpseOnReport = true
	run.DeepInSpaceProbe = function(space, margin)
		return deepIn(player, space, margin)
	end
	run.Bus.DirectionEmitted:Connect(function(e)
		local ok, err = xpcall(onDirection, debug.traceback, player, st, e)
		if not ok then
			warn("[DirectionService] " .. tostring(err)) -- 연출 오류가 밤 진행을 멈추지 않게
		end
	end)
	run.Bus.FinalRuleSettled:Connect(function(r)
		-- 52차: 앉은 소년을 바라봐 C2를 어기면 책상에 머리를 세 번 박고 엎드린다.
		if r.RuleId == BOY_STARE_RULE and r.Outcome == FinalRuleBook.Outcome.Violated and st.staged[ProgramCatalog.BoyBang] then
			send(player, "bang", { id = ProgramCatalog.BoyBang, untilGone = false })
			print("[연출] 소년 머리 박기(C2 위반)")
		end
	end)
	run.Bus.InspectionPlanned:Connect(function() -- 새 밤
		if st.treeSettled >= run.Day then
			st.treeSettled = 0 -- 새 판(1일차): 사람 나무를 겪은 일은 없던 일(HumanTreeGrowth.Rebuild)
		end
		st.red = nil
		st.science:NewNight()
		clearAll(player, st)
	end)
	run.Bus.ProgramBuilt:Connect(function(program)
		pickRed(player, st, program)
	end)
	run.Bus.NightRestarted:Connect(function()
		st.hallRushed = false -- 재시작하면 급습도 다시 기다린다 — 모형도 다시 복도 끝에(HallFigure.OnRestarted)
		if st.treeSettled >= run.Day then
			st.treeSettled = 0 -- 그 밤에 처음 겪은 사람 나무는 없던 일(HumanTreeGrowth.Rebuild)
		end
		st.science:Restarted()
		clearAll(player, st)
		if st.red then
			st.red.inside = false -- 판정 책이 되돌렸다: 다시 들어서면 단서를 새로 보낸다
			showRedLamp(player, st)
		end
	end)
	run.Bus.DayEnded:Connect(function()
		leaveRed(st)
		st.red = nil
		clearAll(player, st)
	end)
end

-- 개발자 모드·시험: 지금 무대에 올라간 ID들.
function DirectionService.Describe(player)
	local st = states[player]
	if not st then
		return "연출 없음"
	end
	local rows = {}
	for label, map in { ["세움"] = st.presented, ["무대"] = st.staged } do
		for id, entry in map do
			table.insert(rows, ("%s %s(대상 %d · 구역 %d)"):format(label, id, #entry.targets, #entry.zones))
		end
	end
	table.insert(rows, "과학실 모형 " .. st.science:Describe())
	return table.concat(rows, " / ")
end

-- 사다리 방(창고) 천장에서 아래로 비추는 약한 빛 하나(EnsureLadderLight). 이미 있으면 그대로.
local function ensureLadderLight()
	if workspace:FindFirstChild(LADDER_LIGHT_NAME) then
		return
	end
	local c, size = E.Corpse.LadderRoomCenter, E.Corpse.LadderRoomSize
	local holder = Instance.new("Part")
	holder.Name = LADDER_LIGHT_NAME
	holder.Anchored = true
	holder.CanCollide, holder.CanQuery, holder.CanTouch = false, false, false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.2
	holder.Position = UnityFrame.PointToRoblox(Vector3.new(c[1], c[2] + size[2] / 2 + 1, c[3]))
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 120
	light.Range = S(LADDER_LIGHT_RANGE)
	light.Brightness = LADDER_LIGHT_INTENSITY * LADDER_LIGHT_SCALE
	light.Color = Color3.new(0.899, 0.870, 0.941) -- 교실 천장 등과 같은 빛깔
	light.Shadows = false
	light.Parent = holder
	holder.Parent = workspace
end

function DirectionService.Start()
	remote = Shared.Remotes:WaitForChild("Direction")
	ensureLadderLight()
	local spot = E.Stage.RushHallSpot
	StagePoints.Set(EncounterScripts.RushHallAnchor, Vector3.new(spot[1], spot[2], spot[3]))
	NightService.RunCreated:Connect(attach)
	SensorService.Sampled:Connect(function(player, step, gazeId, feet)
		local st = states[player]
		if st then
			sampleRed(player, st, feet)
			sampleToilet(player, st, feet)
			sampleBoyExit(player, st, feet)
			local yellow = st.staged[ProgramCatalog.YellowFace]
			if yellow and yellow.duck then
				yellow.duck:Sample(step, feet)
			end
			sampleHall(player, st, step, gazeId)
			st.science:Sample(step, feet, st.presented[ProgramCatalog.ModelRush] ~= nil, st.staged[ProgramCatalog.ModelRush] ~= nil)
			sampleWindow(player, st)
			sampleTree(player, st)
			sampleCamp(player, st, feet)
		end
	end)

	remote.OnServerEvent:Connect(function(player, cmd, id, data)
		local st = states[player]
		if st and cmd == "treeStare" then
			onTreeStare(player, st)
			return
		end
		if st and cmd == "treePlaced" then
			onTreePlaced(player, st, id, data)
			return
		end
		if st and (cmd == "followTurn" or cmd == "followEnd") then
			-- 따라오는 발소리(FollowSteps): 뒤돌아봄 = H5 단서 한 번 · 사라짐 = 조우 창을 닫아 판정을 낸다.
			if id ~= ProgramCatalog.FollowSteps or not st.staged[id] then
				return
			end
			if cmd == "followTurn" then
				local p = pose(player)
				st.run:Send(JudgeSignal.Cue(FinalCues.FollowTurn, UnityFrame.PointToUnity(p and p.root or Vector3.zero)))
				st.run:Send(JudgeSignal.CueEnd(FinalCues.FollowTurn))
			else
				st.run:EndEncounterWindow(id)
			end
			return
		end
		if st and cmd == "boyHidden" and id == ProgramCatalog.BoyBang then
			onBoyHidden(player, st, id)
			return
		end
		if st and cmd == "boyGone" and id == ProgramCatalog.BoyBang then
			onBoyGone(st)
			return
		end
		local entry = st and cmd == "seen" and type(id) == "string" and st.presented[id]
		if not entry then
			return
		end
		local p = pose(player)
		if entry.gate and (not p or Vocabulary.Canonical(SensorService.SpaceAt(p.feet)) ~= entry.gate) then
			return
		end
		st.run:EncounterSeen(id)
	end)

	Players.PlayerRemoving:Connect(function(player)
		local st = states[player]
		if st then
			for _, map in { st.presented, st.staged } do
				for _, entry in map do
					release(player, entry)
				end
			end
			st.science:Cleared()
			states[player] = nil
		end
	end)
end

return DirectionService
