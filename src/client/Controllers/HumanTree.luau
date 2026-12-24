--[[
	HumanTree — 현관 인체 나무(HumanTreeGrowth.cs) + 사람 나무 조우 때 복도 자리 고르기(TreeSpots.cs · DirectionStage.TreeWhenHidden). 클라이언트(내 화면).
	나무는 하나다. 서버(DirectionService)가 "tree"{stands, length}로 현관에 서는지·키(배치 축)를 알리면, 안 보는 사이에 심고(밤 도중) 안 보는 사이 한 번에 자란다.
	"treeOut"이면 나무가 안 보일 때 복도 자리(화면 밖)를 골라 옮기고 서버에 "treePlaced"(뿌리·앞·키)를 보낸다 — H1 기준점은 서버가 붙인다.
	"treeHome"이면 나무도 현관 자리도 안 보일 때 현관으로 돌아간다(서지 않는 밤이면 거둔다).
	바라보는 동안 화면이 울렁이고 1초마다 서버에 "treeStare"를 보낸다(GazeTick — 감각 축은 서버가 올린다). 시선 판정은 내 화면 카메라로 한다.
	가까이 가면 나무 쪽으로 천천히 끌린다(PullTick — 내 몸만, 걸어서 벗어날 수 있다) · 현관에서 처음 알아보면 가지 삐걱(NoticeTick) · 멀리 있을 때 현관을 떠나면 먼 가지 소리(LeaveTick).
	대면이 왔을 때("treeOut".confront) 나무가 아직 복도에 있으면(돌아가던 참) 그 자리에서 이어 쓴다(DirectionStage.TreeNow). 현관이면 안 보일 때까지 기다린다.
	흔들림과 얼굴 고개 돌림은 TreeHeads. 배치 구간이 높은 밤(서버의 heads)이거나 복도에 나와 있으면 얼굴들이 나를 본다.
	아직 없음(인계 메모·§4): 줄기 충돌체.
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreData = require(Shared.Core.CoreData)
local FinalCues = require(Shared.Core.FinalCues)
local ProgramCatalog = require(Shared.Core.ProgramCatalog)
local MapData = require(Shared.MapData)
local ClientState = require(Shared.ClientState)
local UnityFrame = require(Shared.UnityFrame)
local StandInShapes = require(Shared.StandInShapes)
local ViolationScare = require(script.Parent.ViolationScare)
local ScreenFx = require(script.Parent.ScreenFx)
local StandInModel = require(script.Parent.StandInModel)
local TreeHeads = require(script.Parent.TreeHeads)

local T = CoreData.Encounter.Tree
local STARE = CoreData.Encounter.TreeStare
local GAZE_KEY = "tree.lobby.gaze" -- HumanTreeGrowth.FxKey
local S = UnityFrame.ToStuds
local M = UnityFrame.ToMeters
local UP = Vector3.yAxis
local STAND_IN = "mob.tree" -- HumanTreeGrowth.PrefabPath
local PULL_MIN = 0.12 -- 끌리기 시작하는 빠르기(m/s, HumanTreeGrowth.PullTick의 Lerp 시작값 — 유니티도 상수가 아니라 덤프에 없다)
local ROOT_METERS = 0.85 -- 유니티 플레이어 루트의 바닥 높이(DirectionService와 같다)
local POLL = 0.25 -- 자리를 다시 고르는 간격(초, DirectionStage.TreePollSeconds)
local ROOMS = { "Classroom_1_1", "Classroom_1_3", "ScienceRoom", "Toilet", "Library", "SecurityRoom" } -- TreeSpots.InCorridor

local HumanTree = {}
HumanTree.ID = "lobby.tree" -- 대역 id(조우 120011은 이 나무를 borrow로 빌려 쓴다)

local player = Players.LocalPlayer
local folder, build, report, reportStare, playAt
local gazing, gaze = false, 0
local noticed, idle = false, false -- 현관에서 알아봤는지 · 붙잡혀 멈췄는지(재시작의 clearAll이 푼다)
local pull = 0
local shape = StandInShapes.Of(STAND_IN)

local stands, serverLength, heads = nil, T.MinLength, false -- 서버가 알린 값(nil = 아직 밤이 아님)
local model, pivot -- 나무 · 뿌리 CFrame
local length = 0
local maxLength = T.MaxLength
local where, returning = "lobby", false
local rebuild = false
local pending -- { id, waited, acc } 복도로 나갈 자리를 기다림

-- ── 공통 질의 ─────────────────────────────────────────
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.RespectCanCollide = true

local function refreshFilter()
	local ignore = { folder }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	rayParams.FilterDescendantsInstances = ignore
	overlap.FilterDescendantsInstances = ignore
end

local function cast(origin, dir, meters)
	return workspace:Raycast(origin, dir * S(meters), rayParams)
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function feetOf()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return nil
	end
	local p = root.Position
	return Vector3.new(p.X, p.Y - root.Size.Y / 2 - hum.HipHeight, p.Z)
end

local function zoneBox(space)
	for _, z in MapData.Zones do
		if z.Space == space and not z.OutOfScope then
			return z.Box
		end
	end
	return nil
end

local function inBox(box, p, grow)
	local h = box.Size / 2 + grow
	local d = p - box.Center
	return math.abs(d.X) <= h.X and math.abs(d.Y) <= h.Y and math.abs(d.Z) <= h.Z
end

-- 화면 안(가장자리 margin 여유)인지 — 뷰포트 비율.
local function onScreen(camera, p, margin)
	local v, front = camera:WorldToViewportPoint(p)
	if not front or v.Z <= 0 then
		return false
	end
	local size = camera.ViewportSize
	local x, y = v.X / size.X, v.Y / size.Y
	return x >= -margin and x <= 1 + margin and y >= -margin and y <= 1 + margin
end

-- TreeSpots.Hidden: 몸 여러 점(아래·가운데·위, 양옆)이 모두 화면 밖(15% 여유)이거나 가려짐.
local function hiddenAt(camera, cf, height)
	local s = height / T.ModelHeight
	local eye = camera.CFrame.Position
	for _, hk in { 0.15, 0.5, 0.95 } do
		for _, xk in { -1, 0, 1 } do
			local p = cf.Position + UP * S(height * hk) + cf.RightVector * S(T.ModelHalfWidth * s * xk * 0.8)
			if onScreen(camera, p, 0.15) then
				local d = p - eye
				if d.Magnitude < S(0.05) then
					return false
				end
				if not workspace:Raycast(eye, d.Unit * math.max(0, d.Magnitude - S(0.1)), rayParams) then
					return false
				end
			end
		end
	end
	return true
end

local function treeSeen(camera)
	return model ~= nil and not hiddenAt(camera, pivot, length)
end

-- HumanTreeGrowth.LookedAt: 시선이 몸통을 향하고(가까우면 몸통 어디든) 거리 안 · 가림 없음. 나무(folder)와 내 몸은 rayParams가 뺀다.
local function lookedAt(camera, degrees, range)
	if not model then
		return false
	end
	local eye = camera.CFrame.Position
	local to = pivot.Position + UP * S(math.max(0.3, length * 0.6)) - eye
	local dist = M(to.Magnitude)
	if dist > range or dist < 0.05 then
		return false
	end
	local tolerance = math.rad(degrees) + math.atan2(length * 0.25, dist)
	if camera.CFrame.LookVector:Angle(to) > tolerance then
		return false
	end
	return dist <= 0.2 or cast(eye, to.Unit, dist - 0.2) == nil
end

local function setGazing(on)
	if on == gazing then
		return
	end
	gazing = on
	if on then
		ScreenFx.Push(GAZE_KEY, ScreenFx.Kind.Wobble, STARE.Wobble, 0.6, -1, 1.2)
	else
		ScreenFx.Release(GAZE_KEY)
	end
end

-- HumanTreeGrowth.GazeTick
local function gazeTick(camera, dt)
	if idle or not lookedAt(camera, STARE.Degrees, STARE.Range) then
		gaze = 0
		setGazing(false)
		return
	end
	setGazing(true)
	gaze += dt
	if gaze >= 1 then
		gaze -= 1
		reportStare()
	end
end

-- ── 현관 ─────────────────────────────────────────────
local function lobbyFloor() -- HumanTreeGrowth.LobbyFloor
	local spot = UnityFrame.PointToRoblox(Vector3.new(T.FloorSpot[1], T.FloorSpot[2], T.FloorSpot[3]))
	local hit = cast(spot, -UP, 6)
	return hit and hit.Position or spot - UP * S(1)
end

local function lobbyCFrame()
	local floor = lobbyFloor()
	local face = flat(UnityFrame.PointToRoblox(Vector3.new(T.Facing[1], T.Facing[2], T.Facing[3])) - floor)
	return CFrame.lookAlong(floor, face.Magnitude > 0.01 and face.Unit or Vector3.zAxis)
end

-- HumanTreeGrowth.SpotSeen: 심을 자리(바닥에서 1.5m 위)가 지금 화면에 보이는지(가림 포함).
local function lobbySpotSeen(camera)
	local p = UnityFrame.PointToRoblox(Vector3.new(T.FloorSpot[1], T.FloorSpot[2] - 1 + 1.5, T.FloorSpot[3]))
	if not onScreen(camera, p, 0.1) then
		return false
	end
	local eye = camera.CFrame.Position
	local d = p - eye
	return not workspace:Raycast(eye, d.Unit * math.max(0, d.Magnitude - S(0.3)), rayParams)
end

-- HumanTreeGrowth.NoticeTick: 현관에서 처음 알아볼 때 한 번.
local function noticeTick(camera)
	if noticed or idle or where ~= "lobby" or not lookedAt(camera, T.NoticeDegrees, T.NoticeRange) then
		return
	end
	noticed = true
	playAt(ProgramCatalog.PeopleTree .. ".confront", pivot.Position + UP * S(math.max(1, length * 0.6)))
end

-- HumanTreeGrowth.LeaveTick
local function leaveTick()
	local feet, home = feetOf(), lobbyFloor()
	if feet and M(flat(feet - home).Magnitude) >= T.LeaveSoundDistance then
		playAt(T.LeaveSound, home + UP * S(2))
	end
end

-- HumanTreeGrowth.PullTick: 가까울수록 세게. 경비실 안 · 벽 너머 · 놀람 연출 중에는 끌지 않는다.
local function pullTick(dt)
	pull = 0
	if not model or idle or ViolationScare.Busy or ClientState.Get("Paused") or ClientState.Get("Caught") or ClientState.Get("Cutscene") then
		return
	end
	local feet = feetOf()
	if not feet then
		return
	end
	local to = flat(pivot.Position - feet)
	local dist = M(to.Magnitude)
	local stop = where == "corridor" and T.CorridorPullStop or T.PullStop
	if dist >= T.PullRadius or dist <= stop then
		return
	end
	local room = zoneBox("SecurityRoom")
	if room and math.abs(feet.X - room.Center.X) <= room.Size.X / 2 and math.abs(feet.Z - room.Center.Z) <= room.Size.Z / 2 then
		return
	end
	local from = feet + UP * S(ROOT_METERS + 1)
	local body = pivot.Position + UP * S(math.clamp(length * 0.5, 0.25, 1)) - from
	if workspace:Raycast(from, body, rayParams) then
		return
	end
	local k = 1 - (dist - stop) / (T.PullRadius - stop)
	pull = PULL_MIN + (T.PullSpeed - PULL_MIN) * k * k
	local root = player.Character.HumanoidRootPart
	root.CFrame += to.Unit * S(math.min(pull * dt, dist - stop))
end

local function applyLength()
	if not model then
		return
	end
	local k = math.max(0.01, length / shape.Size.Y)
	local body = model.PrimaryPart
	body.Size = shape.Size * k / UnityFrame.MetersPerStud
	body.CFrame = pivot * CFrame.new(0, S(shape.CenterY * k), 0)
	StandInModel.Fit(model, math.max(0.01, length / T.ModelHeight), CFrame.new(0, -S(shape.CenterY * k), 0))
end

local function clearModel()
	if model then
		model:Destroy()
	end
	model = nil
	noticed = false
	gaze = 0
	setGazing(false)
	where, returning = "lobby", false
	maxLength = T.MaxLength
end

local function plant()
	pivot = lobbyCFrame()
	model = build(STAND_IN, pivot, 1)
	model.Name = HumanTree.ID
	TreeHeads.Attach(model)
	length = serverLength
	applyLength()
	print(("[HumanTree] 현관 한가운데 바닥에 심음 %.2fm"):format(length))
end

-- HumanTreeGrowth.Tick: 커지는 것은 안 보는 사이 한 번에, 줄어드는 것은 천천히.
local function tick(camera, dt)
	local want = math.min(serverLength, maxLength)
	if want > length then
		if not treeSeen(camera) then
			length = want
		end
	elseif want < length then
		length = math.max(want, length - T.ShrinkSpeed * dt)
	end
	applyLength()
	TreeHeads.Watch(model, not idle and (heads or where == "corridor"))
	gazeTick(camera, dt)
	pullTick(dt)
	noticeTick(camera)
end

local function returnHome()
	where, returning = "lobby", false
	noticed = false
	maxLength = T.MaxLength
	if not stands then
		clearModel()
		return
	end
	pivot = lobbyCFrame()
	applyLength()
	print("[HumanTree] 조우 끝 — 현관으로 돌아감")
end

-- ── 복도 자리(TreeSpots) ────────────────────────────────
local sites -- 미리 훑어 둔 복도 단면들(처음 부를 때 나눠서 훑는다)
local scanning = false
local lockers

-- 옆 벽까지(m) — 무릎·허리 높이에 모두 벽이 있어야 하고(없으면 −1, 문간·갈림길), 어깨(2m)는 맞으면 더 가까운 쪽.
-- 유니티 RaycastAll(수직면만)은 첫 닿음으로 근사 — 첫 닿음이 바닥·경사면이면 벽 없음으로 친다.
local function wall(floor, dir)
	local best = -1
	for k, h in { 0.4, 1.2, 2.0 } do
		local hit = cast(floor + UP * S(h), dir, T.MaxHalfWidth)
		local here = (hit and math.abs(hit.Normal.Y) <= 0.3) and M(hit.Distance) or -1
		if here < 0 then
			if k < 3 then
				return -1
			end
		elseif best < 0 or here < best then
			best = here
		end
	end
	return best
end

local function ceiling(floor)
	local hit = cast(floor + UP * S(0.3), UP, 4.7)
	return hit and math.min(5, M(hit.Distance) + 0.3) or 5
end

-- TreeSpots.InCorridor: 복도 상자 안 · 방 상자(+0.6m) 밖 · 현관 밖.
local function inCorridor(p, floorY)
	local u = UnityFrame.PointToUnity(p)
	if u.X >= T.LobbyMin[1] and u.X <= T.LobbyMax[1] and u.Z >= T.LobbyMin[2] and u.Z <= T.LobbyMax[2] then
		return false
	end
	local q = Vector3.new(p.X, floorY + S(1), p.Z)
	local box = zoneBox("Corridor")
	if box and not inBox(box, q, Vector3.zero) then
		return false
	end
	for _, room in ROOMS do
		local b = zoneBox(room)
		if b and inBox(b, q, Vector3.new(S(0.6), 0, S(0.6))) then
			return false
		end
	end
	return true
end

local function scan()
	scanning = true
	refreshFilter()
	local box = zoneBox("Corridor")
	local list, seen = {}, {}
	if box then
		local lo, hi = box.Center - box.Size / 2, box.Center + box.Size / 2
		local step = S(T.ScanStep)
		local n = 0
		for x = lo.X, hi.X, step do
			for z = lo.Z, hi.Z, step do
				local hit = cast(Vector3.new(x, lo.Y + S(1.6), z), -UP, 2.2)
				if hit and hit.Normal.Y >= 0.8 then
					local floor = hit.Position
					if #workspace:GetPartBoundsInRadius(floor + UP * S(1), S(0.25), overlap) == 0 and inCorridor(floor, floor.Y) then
						local room = ceiling(floor)
						for a, axis in { Vector3.xAxis, Vector3.zAxis } do
							local across = UP:Cross(axis)
							local left, right = wall(floor, across), wall(floor, -across)
							local width = left + right
							if left >= 0 and right >= 0 and width >= T.H1Radius + T.MinPassage + 0.45 then
								for _, side in { -1, 1 } do
									local wallDir = across * side
									local toWall = side > 0 and left or right
									local wp = floor + wallDir * S(toWall)
									local key = ("%d,%d,%d"):format(math.round(wp.X / step), math.round(wp.Z / step), a * 2 + (side > 0 and 1 or 0))
									if not seen[key] then
										seen[key] = true
										table.insert(list, { floor = floor, axis = axis, wallDir = wallDir, toWall = toWall, width = width, room = room })
									end
								end
							end
						end
					end
				end
				n += 1
				if n % 150 == 0 then
					task.wait()
				end
			end
		end
	end
	sites = list
	scanning = false
	print(("[HumanTree] 복도 단면 %d곳"):format(#list))
end

local function extent(height, forward, dir) -- TreeSpots.Extent(m)
	local s = height / T.ModelHeight
	local right = UP:Cross(forward)
	return s * (T.ModelHalfWidth * math.abs(right:Dot(dir)) + T.ModelHalfDepth * math.abs(forward:Dot(dir)))
end

local function anyOverlap(cf, sizeMeters)
	return #workspace:GetPartBoundsInBox(cf, sizeMeters / UnityFrame.MetersPerStud, overlap) > 0
end

local function blocked(cf, height) -- TreeSpots.Blocked
	local s = height / T.ModelHeight
	local half = Vector3.new(T.ModelHalfWidth * s + 0.02, (height - 0.06) * 0.5, T.ModelHalfDepth * s + 0.02)
	return anyOverlap(cf * CFrame.new(0, S(0.06 + half.Y), 0), half * 2)
end

local function wallBehind(p, wallDir, axis, gap) -- TreeSpots.WallBehind
	for _, along in { -T.WallSpan, 0, T.WallSpan } do
		for _, h in { 0.5, 1.3 } do
			if not cast(p + axis * S(along) + UP * S(h), wallDir, gap + 0.35) then
				return false
			end
		end
	end
	return true
end

local function passageBlocked(p, wallDir, toOtherWall) -- TreeSpots.PassageBlocked
	local from = T.H1Radius
	local to = math.min(from + T.MinPassage, toOtherWall - 0.03)
	if to - from < T.MinPassage * 0.9 then
		return true
	end
	local center = p - wallDir * S((from + to) * 0.5) + UP * S(1.05)
	return anyOverlap(CFrame.fromMatrix(center, wallDir, UP), Vector3.new(to - from, 1.7, 2.0))
end

local function nearAvoid(p) -- TreeSpots.NearAvoid: 문·점검 대상(H1 자신 제외) · 관물대
	for _, inst in CollectionService:GetTagged("JudgeTarget") do
		local id = inst:GetAttribute("JudgeId")
		if inst:IsA("BasePart") and id and id ~= FinalCues.H1Object then
			local d = inst.Position - p
			local radius = id == FinalCues.HallFigureTarget and T.MobRadius or T.AvoidRadius -- FixedMobStare.IsFixedMob
			if math.abs(M(d.Y)) <= 3 and M(flat(d).Magnitude) < radius then
				return true
			end
		end
	end
	if not lockers then
		lockers = {}
		for _, d in workspace:GetDescendants() do
			if (d:IsA("Model") or d:IsA("BasePart")) and string.find(d.Name, T.LockerPrefix, 1, true) == 1 then
				table.insert(lockers, d)
			end
		end
	end
	for _, l in lockers do
		if l.Parent then
			local d = l:GetPivot().Position - p
			if math.abs(M(d.Y)) <= 3 and M(flat(d).Magnitude) < T.LockerRadius then
				return true
			end
		end
	end
	return false
end

local function inSight(feet, p, height) -- TreeSpots.InSight: 눈(1.6m)에서 몸통까지 가림 없음
	local eye = feet + UP * S(1.6)
	local body = p + UP * S(math.clamp(height * 0.5, 0.6, 1.4))
	local d = body - eye
	return not workspace:Raycast(eye, d.Unit * math.max(0, d.Magnitude - S(0.7)), rayParams)
end

-- TreeSpots.Fit: 그 단면 벽에 키 height m 나무를 붙여 세울 수 있는지(앞면은 반대쪽 벽을 보다 플레이어 쪽으로 Yaws°).
local function fit(site, feet, height, requireSight)
	local h = math.min(height, site.room - T.CeilingMargin)
	if h < T.MinLength * 0.9 then
		return nil
	end
	local toPlayer = flat(feet - site.floor):Dot(site.axis) >= 0 and site.axis or -site.axis
	for _, yaw in T.Yaws do
		local a = math.rad(yaw)
		local f = (-site.wallDir * math.cos(a) + toPlayer * math.sin(a)).Unit
		local gap = extent(h, f, site.wallDir) + T.WallMargin
		local passage = site.width - gap - T.H1Radius
		if passage >= T.MinPassage then
			local p = site.floor + site.wallDir * S(site.toWall - gap)
			local cf = CFrame.lookAlong(p, f)
			if not inCorridor(p, site.floor.Y) then
				return nil
			end
			if not blocked(cf, h) then
				if not wallBehind(p, site.wallDir, site.axis, gap) then
					return nil
				end
				if not passageBlocked(p, site.wallDir, site.width - gap) then
					if nearAvoid(p) then
						return nil
					end
					if requireSight and not inSight(feet, p, h) then
						return nil
					end
					return { cf = cf, height = h, passage = passage, distance = M(flat(p - feet).Magnitude) }
				end
			end
		end
	end
	return nil
end

-- TreeSpots.Pick: 플레이어에게서 4.5~13m · 같은 층 · 앞쪽·7m 근처부터, accept(화면 밖)를 만족하는 첫 자리.
local function pick(camera, height, aheadOnly, requireSight)
	local feet = feetOf()
	if not (feet and sites) then
		return nil
	end
	refreshFilter()
	local forward = flat(camera.CFrame.LookVector)
	forward = forward.Magnitude > 0.0001 and forward.Unit or Vector3.zAxis
	local order = {}
	for i, site in sites do
		local d = site.floor - feet
		if math.abs(M(d.Y)) <= 0.3 then
			local dist = M(flat(d).Magnitude)
			if dist >= T.MinDistance and dist <= T.MaxDistance then
				local ahead = flat(d).Unit:Dot(forward) > 0.3
				if ahead or not aheadOnly then
					table.insert(order, { key = (ahead and 0 or 100) + math.abs(dist - T.PreferDistance) + math.random() * 0.6, i = i })
				end
			end
		end
	end
	table.sort(order, function(p, q)
		return p.key < q.key
	end)
	for _, o in order do
		local s = fit(sites[o.i], feet, height, requireSight)
		if s and s.distance >= T.MinDistance and hiddenAt(camera, s.cf, s.height) then
			s.ahead = o.key < 100
			return s
		end
	end
	return nil
end

-- HumanTreeGrowth.WantLength: 안 보이는 사이 자랄 몫까지.
local function wantLength()
	return model and math.max(length, serverLength) or serverLength
end

-- HumanTreeGrowth.ComeOut: 현관(없으면 새로 심어) 나무를 복도 자리로.
local function comeOut(spot)
	if not model then
		plant()
	elseif where == "lobby" then
		leaveTick()
	end
	gaze = 0
	setGazing(false)
	where, returning = "corridor", false
	maxLength = math.max(0.5, spot.height)
	length = math.min(length, maxLength)
	pivot = spot.cf
	applyLength()
end


-- ── 바깥 ─────────────────────────────────────────────
function HumanTree.Init(parent, buildStandIn, onPlaced, onStare, play)
	folder, build, report, reportStare, playAt = parent, buildStandIn, onPlaced, onStare, play
end

-- 지금 끌려가는 빠르기(m/s, 검수용).
function HumanTree.Pull()
	return pull
end

-- 붙잡힘: 재시작까지 울렁임·끌림을 멈춘다.
function HumanTree.Idle()
	idle = true
end

function HumanTree.Gazing()
	return gazing
end

function HumanTree.Model()
	return model
end

function HumanTree.Set(data)
	stands, serverLength, heads = data.stands, data.length, data.heads
end

function HumanTree.Out(data)
	if data.confront and where == "corridor" and model then
		pending, returning = nil, false
		report(data.id, { floor = pivot.Position, look = pivot.LookVector, height = length })
		return
	end
	pending = { id = data.id, waited = 0, acc = POLL }
	if not sites and not scanning then
		task.spawn(scan)
	end
end

function HumanTree.Home()
	pending = nil
	if where == "corridor" then
		returning = true
	end
end

-- 새 밤·재시작·DayEnded(clearAll): 다음 프레임에 그 밤에 맞게 다시 세운다(HumanTreeGrowth.Rebuild).
function HumanTree.Clear()
	pending = nil
	stands = nil
	rebuild = true
	idle, pull = false, 0
	gaze = 0
	setGazing(false)
end

function HumanTree.Update(camera, dt)
	if stands == nil then
		return
	end
	refreshFilter()
	if rebuild then
		rebuild = false
		clearModel()
		if stands then
			plant()
		end
	end

	if pending then
		-- DirectionStage.TreeWhenHidden: 나무가 안 보이고 고른 자리가 화면 밖일 때. 처음 AheadWait초는 앞쪽만, SightWait초 뒤로는 모퉁이 너머도.
		pending.acc += dt
		if pending.acc >= POLL and sites then
			pending.acc -= POLL
			if not ViolationScare.Busy and not treeSeen(camera) then
				local spot = pick(camera, wantLength(), pending.waited < T.AheadWait, pending.waited < T.SightWait)
				if spot then
					local id = pending.id
					pending = nil
					comeOut(spot)
					print(("[HumanTree] 복도로 나옴 %s %.1fm 키 %.2f 통로 %.2f"):format(spot.ahead and "앞" or "뒤·옆", spot.distance, length, spot.passage))
					report(id, { floor = pivot.Position, look = pivot.LookVector, height = length })
					return
				end
			end
			pending.waited += POLL
		end
	end

	if where == "corridor" then
		if returning and not treeSeen(camera) and not lobbySpotSeen(camera) then
			returnHome()
		else
			tick(camera, dt)
			return
		end
	end
	if not stands then
		if model then
			clearModel()
		end
		return
	end
	if not model then
		if lobbySpotSeen(camera) then
			return
		end
		plant()
	end
	tick(camera, dt)
end

return HumanTree
