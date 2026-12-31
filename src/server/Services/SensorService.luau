--[[
	SensorService — 플레이어 센서 허브(서버 권한). 정본: SpaceZones.cs, PlayerSensors.cs, GazeProbe.cs, FinalRuleRelay.cs, DoorRelay.cs.

	구조(D안, 2026-12-03 확정)
	- 위치 기반(공간·구역·자세·달리기)은 서버가 참조 캐릭터 위치로 직접 재는다.
	- 클라이언트(SensorController)는 카메라 상태(CFrame·시야각·태블릿)만 10Hz로 보낸다. 서버는 이 패킷에서
	  «최신 카메라 상태»만 갱신한다. 레이캐스트와 GazeSample 발행은 아래 Heartbeat 누산기가 한다(패킷 도착 시각과 무관).
	- 누산기는 유니티 PlayerSensors와 같은 방식(acc += dt; while acc >= 0.1)이다. Time.time 게이트는 쓰지 않는다.
	- Core로 나가는 값은 모두 유니티 미터·유니티 yaw다(UnityFrame 한 곳에서만 환산). 센서 내부 판정(상자·레이)은 stud 그대로.

	한 샘플의 신호 순서(유니티 실행 순서를 따름):
	  (Tick — NightRunDriver, 아직 없음) → 신호 구역 ZoneEntered/Exited → 공간 SpaceExited → SpaceEntered → GazeSample
	  → PlayerPose → LookPitch → Running(바뀔 때만) → BeamSample. 문 명령(DoorCommandAccepted)은 문이 수락한 자리에서 바로.

	다인: 모든 신호에 대상 플레이어를 싣는다(JudgeSignal.ForPlayer). 플레이어 없이 온 연출 문 명령은 귀속을 추정하지 않고 보내지 않는다(다인 규칙 스펙 대기).
	센서는 기본이 꺼짐 — 밤이 시작할 때(P3) 또는 DevMode가 SetActive(player, true)를 부른다.

	외부 API: Start, SetActive(player, on), IsActive(player), Reset(player), Emitted:Connect(function(player, signal)),
			SetLog(on), GetDebug(player), NoteTeleport(player),
			Sampled:Connect(function(player, step, gazeId, feet, feetU)) — 한 샘플의 응시 신호 직후, PointOf(judgeId, player?) — 대상 기준점(stud)
	연출용(플레이어별): AddRuntimeTarget(player, id, kind, position, size) · RemoveRuntimeTarget(part)
		SetRuntimeZone(player, id, center, size) · ClearRuntimeZone(player, id)
		SetHidden(player, inst, on) — 그 플레이어에게는 없는 파트(화면에서 옮긴 소품의 원래 자리) · Sees(player, part, judge) — 화면에 보이는지
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Core = Shared.Core
local MapData = require(Shared.MapData)
local UnityFrame = require(Shared.UnityFrame)
local PlayerRules = require(Shared.Config.PlayerRules)
local Signal = require(Core.Signal)
local Vocabulary = require(Core.Vocabulary)
local JudgeSignal = require(Core.JudgeSignal)
local SensingRules = require(Core.SensingRules)
local DoorService = require(script.Parent.DoorService)
local FlashlightService = require(script.Parent.FlashlightService)
local BatteryService = require(script.Parent.BatteryService)
local BatteryRules = require(Shared.Config.BatteryRules)

local K = Vocabulary.SignalKind
local Space = Vocabulary.SpaceId
local Src = Vocabulary.ActionSource

local STEP = MapData.SampleSeconds -- 0.1·바꾸지 말 것(PlayerSensors.stepSeconds)
local MAX_STEPS_PER_FRAME = 50
local RUN_SPEED_MPS = 3.5 -- FinalRuleRelay.RunSpeed
local GAZE_MAX_METERS = 30 -- GazeProbe.maxDistance
local CAMERA_CLAMP_STUDS = 3.5 -- 클라이언트 카메라가 서버 눈에서 이보다 멀면 서버 눈으로 보정
local CAMERA_STALE_SECONDS = 0.5
local PACKET_MIN_INTERVAL = 0.03
local MAX_RAY_SKIPS = 16
local SEES_ASPECT = 2.4 -- Sees가 잡는 화면 가로세로비
-- 빔 가림 검사: 유니티는 «첫 충돌이 기준점의 소품(부모 아래)이면 보인다». Roblox 기준점 파트는 소품 밖에 있어
-- 소품을 찾을 수 없다 → 기준점 근처(이 거리 이내)에서 맞은 첚 하는 충돌은 소품으로 본다. 근사치 — P3 때 Play에서 확인.
local BEAM_PROP_SLACK_METERS = 1.0

local SensorService = {}
SensorService.Emitted = Signal.new() -- (player, signal)
SensorService.Sampled = Signal.new() -- (player, step, gazeId, feetStuds, feetUnity) 샘플의 응시 신호를 낸 직후(유니티 PlayerSensors.Sampled)

local cameraRemote = Shared.Remotes:WaitForChild("CameraSample")

local states = {} -- player -> 상태
local logOn = false
local autoOpen = {} -- 문 model -> { player, id, reported }

-- ── 맵 데이터 ──
local function makeBox(b)
	local h = b.Size / 2
	return { min = b.Center - h, max = b.Center + h }
end

-- 유니티 Bounds.Contains는 경계를 포함한다.
local function inBox(b, p)
	return p.X >= b.min.X and p.X <= b.max.X and p.Y >= b.min.Y and p.Y <= b.max.Y and p.Z >= b.min.Z and p.Z <= b.max.Z
end

local zones = {}
for _, z in ipairs(MapData.Zones) do
	local space = Space[z.Space]
	assert(space ~= nil, "MapData Zone Space 없음: " .. tostring(z.Space))
	table.insert(zones, { space = z.OutOfScope and Space.None or space, box = makeBox(z.Box) })
end
local signalZones = {}
for _, z in ipairs(MapData.SignalZones) do
	table.insert(signalZones, { id = z.Id, box = makeBox(z.Box) })
end
local building = makeBox(MapData.Building)

-- SpaceZones.SpaceAt: 방 상자를 순서대로 검사해 처음 포함하는 것, 없으면 건물 안이면 복도, 밖이면 None.
-- (경계에서 직전 공간을 유지하는 규칙은 없다 — 소스 확인 2026-12-03.)
local function spaceAt(p)
	for _, z in ipairs(zones) do
		if inBox(z.box, p) then
			return z.space
		end
	end
	return inBox(building, p) and Space.Corridor or Space.None
end
SensorService.SpaceAt = spaceAt

-- ── 판정 대상 레지스트리 ──
-- kind: Box(단단한 콜라이더=응시 후보·가림) / Point(기준점만) / Door(Openable 모델). 
-- 응시 후보는 Box·Door만 — 유니티도 «트리거가 아닌 콜라이더가 있는 대상»만 후보다.
-- 연출이 세우는 대상(클라이언트 전용 대역을 대신하는 투명 파트)은 속성 OwnerUserId를 갖고 그 플레이어의 응시·비춤·기준점에만 쓴다.
local candidates = {} -- inst -> { inst, id, kind, userId }
local byId = {} -- JudgeId -> 후보(점검 센서가 대상 기준점을 찾는다)
local ownedById = {} -- userId -> { JudgeId -> 후보 }
local hidden = {} -- userId -> { 파트 -> true }

-- 문 모델의 움직이는 문짝(ClosedCFrame 파트). 등록 때 한 번 모아 두고 centerOf가 이 배열만 읽는다(0.1초 핫패스에서 GetDescendants 금지).
local function collectDoorParts(model)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("ClosedCFrame") then
			table.insert(parts, d)
		end
	end
	return parts
end

local function register(inst)
	local id = inst:GetAttribute("JudgeId")
	if type(id) ~= "string" or id == "" then
		return
	end
	local kind = inst:IsA("Model") and "Door" or inst:GetAttribute("JudgeKind")
	if kind ~= "Box" and kind ~= "Point" and kind ~= "Door" then
		return
	end
	local userId = inst:GetAttribute("OwnerUserId")
	local c = { inst = inst, id = id, kind = kind, userId = userId, parts = kind == "Door" and collectDoorParts(inst) or nil }
	candidates[inst] = c
	if userId then
		ownedById[userId] = ownedById[userId] or {}
		ownedById[userId][id] = c
	else
		byId[id] = c
	end
end

local function unregister(inst)
	local c = candidates[inst]
	if not c then
		return
	end
	local map = c.userId and ownedById[c.userId] or byId
	if map and map[c.id] == c then
		map[c.id] = nil
	end
	candidates[inst] = nil
end

local function centerOf(c)
	if c.kind ~= "Door" then -- Box와 Point(문짝이 없는 Point를 문으로 재면 기준점이 nil이 되어 L1·L4·S1이 판정되지 않는다)
		return c.inst.Position
	end
	-- 문: 움직이는 문짝(ClosedCFrame 파트)의 중심(유니티 콜라이더 bounds 중심과 0.05 m 안팀 — SensorTests에서 확인)
	-- 레지스트리 밖에서 만든 항목(SensorTests 등)은 parts가 없으니 한 번 모아서 쓴다.
	local parts = c.parts
	if not parts then
		parts = collectDoorParts(c.inst)
		c.parts = parts
	end
	local sum, n = Vector3.zero, 0
	for _, d in ipairs(parts) do
		sum += d.Position
		n += 1
	end
	return n > 0 and sum / n or nil
end
SensorService.CenterOf = centerOf

-- JudgeId의 기준점(stud). 씬에 없으면 nil. (유니티 AnchorPosition의 근사 — 상자 위치. 문서에 기록.)
function SensorService.PointOf(id, player)
	local mine = player and ownedById[player.UserId]
	local c = mine and mine[id] or byId[id]
	return c and centerOf(c) or nil
end

function SensorService.AddRuntimeTarget(player, id, kind, position, size)
	local folder = workspace:FindFirstChild("DirectionRuntime")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "DirectionRuntime"
		folder.Parent = workspace
	end
	local p = Instance.new("Part")
	p.Name = id
	p.Size = size
	p.CFrame = CFrame.new(position)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p:SetAttribute("JudgeId", id)
	p:SetAttribute("JudgeKind", kind)
	p:SetAttribute("OwnerUserId", player.UserId)
	p.Parent = folder
	register(p) -- 태그 신호를 기다리지 않는다: 같은 틱에 판정 단서가 기준점을 읽는다
	CollectionService:AddTag(p, "JudgeTarget")
	return p
end

function SensorService.RemoveRuntimeTarget(p)
	unregister(p)
	p:Destroy()
end

function SensorService.SetHidden(player, inst, on)
	local mine = hidden[player.UserId] or {}
	hidden[player.UserId] = mine
	mine[inst] = on or nil
end

local function isHidden(inst, userId)
	local mine = userId and hidden[userId]
	return mine ~= nil and mine[inst] == true
end

local function ownerOf(part)
	local inst = part
	while inst and inst ~= workspace do
		local c = candidates[inst]
		if c then
			return c
		end
		inst = inst.Parent
	end
	return nil
end

-- 단단한 콜라이더로 볼 파트: CanCollide 또는 판정 대상(상자는 CanCollide 꺼져 있음) 또는 움직이는 문짝(움직이는 동안 CanCollide를 끈다).
local function isSolid(part, userId)
	local owner = part:GetAttribute("OwnerUserId")
	if owner and owner ~= userId then
		return false -- 남의 연출 대상은 없는 것으로 본다
	end
	if isHidden(part, userId) then
		return false
	end
	return part.CanCollide or part:GetAttribute("ClosedCFrame") ~= nil or CollectionService:HasTag(part, "JudgeTarget")
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- 척터 자신의 콜라이더와 단단하지 않은 파트를 건너뛴 첫 충돌(유니티 Raycast + QueryTriggerInteraction.Ignore 와 같은 뜯).
local function firstSolid(character, origin, vec, userId)
	local ignore = { character }
	for _ = 1, MAX_RAY_SKIPS do
		rayParams.FilterDescendantsInstances = ignore
		local r = workspace:Raycast(origin, vec, rayParams)
		if not r then
			return nil
		end
		if isSolid(r.Instance, userId) then
			return r
		end
		table.insert(ignore, r.Instance)
	end
	return nil
end

-- ── 플레이어 상태 ──
local function newState()
	return {
		active = false,
		acc = 0,
		cam = nil, -- { cf, fov, tablet, t } 최신 카메라 상태
		lastPacket = 0,
		space = Space.None,
		inZone = {},
		gazeId = "",
		lastFeetU = nil,
		running = false,
		clamped = false, -- 마지막 샘플에서 카메라 위치를 서버 눈으로 보정했는지(디버그)
		runtimeZones = {}, -- id -> 연출이 연 신호 구역 상자
		inRuntime = {}, -- id -> 안에 있음
	}
end

local function emit(player, signal)
	local s = JudgeSignal.ForPlayer(signal, player)
	if logOn then
		print(("[센서] %s %s space=%s id=%q flag=%s value=%.2f"):format(player.Name, tostring(Vocabulary.SignalKindName[s.Kind]), tostring(Vocabulary.SpaceIdName[s.Space]), s.TargetId, tostring(s.Flag), s.Value))
	end
	SensorService.Emitted:Fire(player, s)
end

local function characterParts(player)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 then
		return nil
	end
	return c, root, hum
end

-- 발바닥과 눈 위치(서버 기준). CameraController.GetEyePosition과 같은 식.
local function bodyPoints(root, hum)
	local p = root.Position
	local feetY = p.Y - root.Size.Y / 2 - hum.HipHeight
	return Vector3.new(p.X, feetY, p.Z), Vector3.new(p.X, feetY + PlayerRules.EyeHeight, p.Z)
end

-- 최신 카메라 상태. 패킷이 없거나 끊겼으면 몸 방향(수평)으로 대신한다.
local function cameraState(st, root, eye)
	local cam = st.cam
	if not cam or os.clock() - cam.t > CAMERA_STALE_SECONDS then
		st.clamped = false
		return eye, root.CFrame.LookVector, Vector3.yAxis, 70, false
	end
	local pos = cam.cf.Position
	st.clamped = (pos - eye).Magnitude > CAMERA_CLAMP_STUDS
	if st.clamped then
		pos = eye
	end
	return pos, cam.cf.LookVector, cam.cf.UpVector, cam.fov, cam.tablet
end

-- GazeProbe.Probe: 원뿔 10° 안에서 가려지지 않은 대상 중 각도가 가장 작은 것. 없으면 기준점 레이의 첫 판정 충돌체(벽이면 빈 ID).
-- 기준점 높이 v는 유니티 뷰포트 Y(아래 0 → 위 1). Roblox 픽셀 Y가 아니라 수직 FOV로 직접 계산한다.
local function gazeDir(look, up, fov, tablet)
	local v = SensingRules.GazeViewportY(tablet)
	return (look + up * (math.tan(math.rad(fov) / 2) * (2 * v - 1))).Unit
end

-- 두 번째 값 = 원뿔로 고른 대상의 각도(레이로 맞혔거나 없으면 nil).
local function probeGaze(character, origin, look, up, fov, tablet, userId)
	local dir = gazeDir(look, up, fov, tablet)
	local maxStud = UnityFrame.ToStuds(GAZE_MAX_METERS)
	local minStud = UnityFrame.ToStuds(0.01)

	local best, bestAngle
	for _, c in pairs(candidates) do
		if c.kind == "Point" or (c.userId and c.userId ~= userId) or isHidden(c.inst, userId) then
			continue
		end
		local center = centerOf(c)
		if not center then
			continue
		end
		local to = center - origin
		local dist = to.Magnitude
		if dist > maxStud or dist < minStud then
			continue
		end
		local angle = UnityFrame.AngleDegrees(dir, to)
		if angle > SensingRules.GazeConeDegrees or (bestAngle and angle >= bestAngle) then
			continue
		end
		local hit = firstSolid(character, origin, to, userId)
		local owner = hit and ownerOf(hit.Instance)
		if hit == nil or owner == c then
			best, bestAngle = c, angle
		end
	end
	if best then
		return best.id, bestAngle
	end

	local hit = firstSolid(character, origin, dir * maxStud, userId)
	local owner = hit and ownerOf(hit.Instance)
	return owner and owner.id or ""
end
SensorService.ProbeGaze = probeGaze

-- FinalRuleRelay.LitTarget: 손전등이 켜져 있으면 원뿔 15·사거리 안에서 가려지지 않은 rule.* 기준점 중 가장 가까운 것.
-- 사거리는 NightRun.BeamRange와 같게 배터리 충전량으로 정한다(BatteryRules.BeamRange, m).
local function litTarget(player, character, origin, look)
	if not FlashlightService.IsOn(player) then
		return ""
	end
	local range = BatteryRules.BeamRange(BatteryService.ChargeOrNil(player))
	local originU, forwardU = UnityFrame.PointToUnity(origin), UnityFrame.DirToUnity(look)
	local slack = UnityFrame.ToStuds(BEAM_PROP_SLACK_METERS)
	local best, bestD = "", math.huge
	for _, c in pairs(candidates) do
		if c.kind ~= "Point" or c.id:sub(1, 5) ~= "rule." or (c.userId and c.userId ~= player.UserId) or isHidden(c.inst, player.UserId) then
			continue
		end
		local point = c.inst.Position
		local pointU = UnityFrame.PointToUnity(point)
		if not SensingRules.InBeam(originU, forwardU, pointU, range) then
			continue
		end
		local d = (pointU - originU).Magnitude
		if d >= bestD then
			continue
		end
		local hit = firstSolid(character, origin, point - origin, player.UserId)
		if hit == nil or (hit.Position - point).Magnitude <= slack then
			best, bestD = c.id, d
		end
	end
	return best
end

-- HallFigure.Lit: 마지막 샘플의 손전등 원뿔(배터리 사거리)이 가림 없이 이 점들(stud) 중 하나에 닿는지.
-- 대역은 클라이언트에만 있어 서버 광선에 걸리지 않는다 — 막는 것은 맵뿐.
function SensorService.BeamReaches(player, points)
	local st = states[player]
	local character = player.Character
	if not (st and st.beamOrigin and character and FlashlightService.IsOn(player)) then
		return false
	end
	local origin = st.beamOrigin
	local range = BatteryRules.BeamRange(BatteryService.ChargeOrNil(player))
	local originU, forwardU = UnityFrame.PointToUnity(origin), UnityFrame.DirToUnity(st.beamLook)
	for _, point in points do
		if SensingRules.InBeam(originU, forwardU, UnityFrame.PointToUnity(point), range)
			and firstSolid(character, origin, point - origin, player.UserId) == nil then
			return true
		end
	end
	return false
end

-- 마지막 샘플의 응시가 이 상자(stud)에 닿는지 — 판정 대상으로 등록하지 않고 GazeProbe와 같은 순서로 잰다(원뿔 안 가장 가까운 각도 → 기준점 레이).
function SensorService.GazesAt(player, frame, size)
	local st = states[player]
	local character = player.Character
	if not (st and st.gazeDir and character) then
		return false
	end
	local origin, dir, maxStud = st.beamOrigin, st.gazeDir, UnityFrame.ToStuds(GAZE_MAX_METERS)
	local to = frame.Position - origin
	local angle = UnityFrame.AngleDegrees(dir, to)
	if to.Magnitude <= maxStud and angle <= SensingRules.GazeConeDegrees and not (st.gazeAngle and st.gazeAngle <= angle)
		and firstSolid(character, origin, to, player.UserId) == nil then
		return true
	end
	if st.gazeAngle then
		return false -- 원뿔 안의 다른 대상을 본다
	end
	local o, d, h = frame:PointToObjectSpace(origin), frame:VectorToObjectSpace(dir), size / 2
	local near, far = 0, maxStud
	for _, axis in { "X", "Y", "Z" } do
		if math.abs(d[axis]) < 1e-6 then
			if math.abs(o[axis]) > h[axis] then
				return false
			end
			continue
		end
		local a, b = (-h[axis] - o[axis]) / d[axis], (h[axis] - o[axis]) / d[axis]
		near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
	end
	return near > 0 and near <= far and firstSolid(character, origin, dir * near, player.UserId) == nil
end

-- 마지막으로 받은 카메라 위치(stud). 아직 없으면 nil(WindowFace가 Camera.main 대신 쓴다).
function SensorService.CameraOf(player)
	local st = states[player]
	return st and st.cam and st.cam.cf.Position or nil
end

-- 파트의 상자가 화면 안에 조금이라도 걸치는지(가림은 보지 않음).
-- 화면 비율은 서버가 모르므로 넓은 화면으로 잡는다(보이는 데서 바뀌지 않는 쪽).
local function inView(st, part)
	local cf, h = st.cam.cf, part.Size / 2
	local v = math.tan(math.rad(st.cam.fov) / 2)
	local u = v * SEES_ASPECT
	local right, left, top, bottom, front = 0, 0, 0, 0, 0
	for i = 0, 7 do
		local corner = part.CFrame * Vector3.new(i % 2 == 0 and h.X or -h.X, i % 4 < 2 and h.Y or -h.Y, i < 4 and h.Z or -h.Z)
		local p = cf:PointToObjectSpace(corner)
		if p.X > -p.Z * u then right += 1 end
		if p.X < p.Z * u then left += 1 end
		if p.Y > -p.Z * v then top += 1 end
		if p.Y < p.Z * v then bottom += 1 end
		if p.Z > 0 then front += 1 end
	end
	return not (right == 8 or left == 8 or top == 8 or bottom == 8 or front == 8)
end

-- 화면을 알 수 있는 상태인지. 모르면 부른 쪽은 보인다고 본다.
local function viewOf(player)
	local st = states[player]
	if st and st.cam and player.Character and os.clock() - st.cam.t <= CAMERA_STALE_SECONDS then
		return st
	end
	return nil
end

-- 점이 화면 안인지(가림은 보지 않음). 카메라를 모르면 안이라고 본다.
function SensorService.OnScreen(player, point)
	local st = viewOf(player)
	if not st then
		return true
	end
	local p = st.cam.cf:PointToObjectSpace(point)
	local v = math.tan(math.rad(st.cam.fov) / 2) * -p.Z
	return p.Z < 0 and math.abs(p.Y) < v and math.abs(p.X) < v * SEES_ASPECT
end

-- 소품이 지금 화면에 보이는지(UnseenDespawn.Seen: 화면 안이고 가운데·위·아래 중 한 점이 안 가려짐). 카메라를 모르면 보인다고 본다.
function SensorService.Sees(player, part, judge)
	local st = viewOf(player)
	if not st then
		return true
	end
	if not inView(st, part) then
		return false
	end
	local cf, character = st.cam.cf, player.Character
	for _, dy in { 0, 0.8, -0.8 } do
		local at = judge.Position + Vector3.yAxis * (judge.Size.Y / 2 * dy)
		local hit = firstSolid(character, cf.Position, at - cf.Position, player.UserId)
		if hit == nil or hit.Instance == part or hit.Instance == judge then
			return true
		end
	end
	return false
end

-- 모델(문)이나 파트(대역의 몸 상자)가 지금 화면에 보이는지(UnseenDespawn.VisibleTo). 자신은 가리지 않는다.
-- 투명한 판정 상자는 가림으로 치지 않는다(corridor.door.13 상자가 뚫린 문 자리를 막고 있다).
function SensorService.SeesModel(player, model)
	local st = viewOf(player)
	if not st then
		return true
	end
	local eye = st.cam.cf.Position
	local function clear(at)
		local ignore = { player.Character, model }
		for _ = 1, MAX_RAY_SKIPS do
			rayParams.FilterDescendantsInstances = ignore
			local r = workspace:Raycast(eye, at - eye, rayParams)
			if not r then
				return true
			end
			local part = r.Instance
			if (part.CanCollide or part:GetAttribute("ClosedCFrame") ~= nil) and not isHidden(part, player.UserId) then
				return false
			end
			table.insert(ignore, part)
		end
		return true
	end
	for _, part in if model:IsA("BasePart") then { model } else model:GetDescendants() do
		if part:IsA("BasePart") and inView(st, part) then
			local cf, h = part.CFrame, part.Size / 2
			local up = math.abs(cf.RightVector.Y) * h.X + math.abs(cf.UpVector.Y) * h.Y + math.abs(cf.LookVector.Y) * h.Z
			for _, dy in { 0, 0.8, -0.8 } do
				if clear(cf.Position + Vector3.yAxis * (up * dy)) then
					return true
				end
			end
		end
	end
	return false
end

-- 마지막 카메라 패킷에서 지난 실제 초(받은 적이 없으면 inf).
function SensorService.PacketAge(player)
	local st = states[player]
	return if st and st.cam then os.clock() - st.cam.t else math.huge
end

-- ── 한 샘플(0.1초) ──
local function sample(player, st, character, root, hum)
	local feet, eye = bodyPoints(root, hum)
	local feetU = UnityFrame.PointToUnity(feet)

	-- ① SpaceZones(실행 순서 40): 신호 구역 → 공간
	for i, z in ipairs(signalZones) do
		local inside = inBox(z.box, feet)
		if inside ~= (st.inZone[i] or false) then
			st.inZone[i] = inside
			emit(player, JudgeSignal.Target(inside and K.ZoneEntered or K.ZoneExited, z.id))
		end
	end
	local space = spaceAt(feet)
	if space ~= st.space then
		if st.space ~= Space.None then
			emit(player, JudgeSignal.OfSpace(K.SpaceExited, st.space))
		end
		st.space = space
		if space ~= Space.None then
			emit(player, JudgeSignal.OfSpace(K.SpaceEntered, space))
		end
	end

	-- ② PlayerSensors(50): 응시. 대상이 없어도 빈 ID로 반드시 보낸다.
	local origin, look, up, fov, tablet = cameraState(st, root, eye)
	st.beamOrigin, st.beamLook = origin, look
	st.gazeId, st.gazeAngle = probeGaze(character, origin, look, up, fov, tablet, player.UserId)
	st.gazeDir = gazeDir(look, up, fov, tablet)
	emit(player, JudgeSignal.Gaze(st.gazeId, STEP))
	SensorService.Sampled:Fire(player, STEP, st.gazeId, feet, feetU)

	-- ③ FinalRuleRelay: 자세(몸 방향 yaw, 카메라 아님), 고개, 달리기(바뀔 때만), 비춤
	emit(player, JudgeSignal.Pose(feetU, UnityFrame.YawDegrees(root.CFrame.LookVector)))
	emit(player, JudgeSignal.Pitch(UnityFrame.PitchDegrees(look)))
	if st.lastFeetU then
		local running = SensingRules.HorizontalDistance(feetU, st.lastFeetU) / STEP > RUN_SPEED_MPS
		if running ~= st.running then
			st.running = running
			emit(player, JudgeSignal.Run(running))
		end
	end
	st.lastFeetU = feetU
	-- 연출이 연 신호 구역(FinalRuleRelay): 수평은 상자 안, 높이는 위아래 1m까지. 닫힌 구역 안에 있었으면 ZoneExited.
	local slackY = UnityFrame.ToStuds(1)
	for id, b in pairs(st.runtimeZones) do
		local inside = feet.X >= b.min.X and feet.X <= b.max.X and feet.Z >= b.min.Z and feet.Z <= b.max.Z
			and feet.Y >= b.min.Y - slackY and feet.Y <= b.max.Y + slackY
		if inside ~= (st.inRuntime[id] or false) then
			st.inRuntime[id] = inside or nil
			emit(player, JudgeSignal.Target(inside and K.ZoneEntered or K.ZoneExited, id))
		end
	end
	for id in pairs(st.inRuntime) do
		if not st.runtimeZones[id] then
			st.inRuntime[id] = nil
			emit(player, JudgeSignal.Target(K.ZoneExited, id))
		end
	end
	emit(player, JudgeSignal.Beam(litTarget(player, character, origin, look), STEP))
end

function SensorService.SetRuntimeZone(player, id, center, size)
	local st = states[player]
	if st then
		st.runtimeZones[id] = makeBox({ Center = center, Size = size })
	end
end

function SensorService.ClearRuntimeZone(player, id)
	local st = states[player]
	if st then
		st.runtimeZones[id] = nil
	end
end

local function resetState(st)
	st.acc = 0
	st.space = Space.None
	st.inZone = {}
	st.inRuntime = {}
	st.gazeId = ""
	st.lastFeetU = nil
	st.running = false
	st.tabOpen = nil -- 마지막으로 보낸 태블릿 상태
end

-- 밤이 다시 시작될 때(NightRestarted) 지금 공간·구역 기억을 비워 다음 샘플에 다시 보낸다(SpaceZones.OnNightRestarted).
function SensorService.Reset(player)
	local st = states[player]
	if st then
		resetState(st)
	end
end

function SensorService.SetActive(player, on)
	local st = states[player]
	if not st then
		return
	end
	st.active = on and true or false
	resetState(st)
	if st.active then
		-- 켜는 순간 손전등 현재 상태를 한 번 보낸다(이후는 바뀔 때마다 Changed로).
		emit(player, JudgeSignal.Flashlight(FlashlightService.IsOn(player)))
	end
end

-- 순간이동(DevMode)·강제 이동 직후: 이전 발 위치를 지워 순간 이동이 달리기(Running true)로 읽히지 않게 한다. 전체 Reset은 하지 않는다.
function SensorService.NoteTeleport(player)
	local st = states[player]
	if st then
		st.lastFeetU = nil
	end
end

function SensorService.IsActive(player)
	local st = states[player]
	return st ~= nil and st.active
end

function SensorService.SetLog(on)
	logOn = on and true or false
end

function SensorService.GetDebug(player)
	local st = states[player]
	if not st then
		return nil
	end
	return { space = st.space, gazeId = st.gazeId, running = st.running, clamped = st.clamped, hasCamera = st.cam ~= nil }
end

-- ── 문 신호(DoorRelay) ──
local function onDoorAccepted(model, isClose, source, player)
	local id = model:GetAttribute("JudgeId")
	local st = player and states[player]
	autoOpen[model] = nil
	if type(id) ~= "string" or not st or not st.active then
		return -- JudgeId 없는 문은 판정 대상이 아니다. 플레이어 없는 연출 문은 다인 규칙 스펙 전까지 신호를 만들지 않는다.
	end
	emit(player, JudgeSignal.DoorCommand(id, isClose, source))
	-- 자동 개방을 «보았다» — 연출이 여는 동작이 진행되는 동안 플레이어가 그 문을 응시하면 한 번만.
	if source == Src.Direction and not isClose then
		autoOpen[model] = { player = player, id = id, reported = false }
	end
end

local function stepAutoOpen()
	for model, e in pairs(autoOpen) do
		if not DoorService.IsMoving(model) then
			autoOpen[model] = nil
		elseif not e.reported then
			local st = states[e.player]
			if st and st.active and st.gazeId == e.id then
				e.reported = true
				emit(e.player, JudgeSignal.Target(K.DoorAutoOpenObserved, e.id))
			end
		end
	end
end

local function badVector(v)
	return v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z or v.Magnitude > 1e5
end

local function onCameraPacket(player, cf, fov, tablet)
	local st = states[player]
	if not st or typeof(cf) ~= "CFrame" or type(fov) ~= "number" or type(tablet) ~= "boolean" then
		return
	end
	if fov ~= fov or fov < 20 or fov > 120 then
		return
	end
	local p, look, up = cf.Position, cf.LookVector, cf.UpVector
	if badVector(p) or badVector(look) or badVector(up) then
		return
	end
	if math.abs(look.Magnitude - 1) > 0.01 or math.abs(up.Magnitude - 1) > 0.01 then
		return
	end
	local now = os.clock() -- 벽시계와 같이 흐른다(time()은 Studio에서 벽시계보다 훨씬 느리게 흐른 적이 있었다)
	if now - st.lastPacket < PACKET_MIN_INTERVAL then
		return
	end
	st.lastPacket = now
	-- 최신 상태만 갱신한다. 샘플링과 신호 발행은 Heartbeat 누산기가 한다.
	st.cam = { cf = cf, fov = fov, tablet = tablet, t = now }
	-- 태블릿을 확대하고 내린 순간(TabletBridge.OnToggled). 밤이 시작되거나 되돌려지면 지금 상태를 한 번 다시 보낸다.
	if st.active and tablet ~= st.tabOpen then
		st.tabOpen = tablet
		emit(player, JudgeSignal.Tab(tablet))
	end
end

local function onHeartbeat(dt)
	for player, st in pairs(states) do
		if not st.active then
			continue
		end
		local character, root, hum = characterParts(player)
		if not character then
			st.acc = 0
			continue
		end
		-- 고정 간격 누산: 프레임 지터가 샘플을 밀지 않아 3초 응시가 정확히 3초가 된다.
		st.acc += dt
		local steps = 0
		while st.acc >= STEP do
			st.acc -= STEP
			steps += 1
			if steps > MAX_STEPS_PER_FRAME then
				warn(("[SensorService] 한 프레임에 %d 샘플을 넘겼습니다. 남은 %.2f초를 버립니다."):format(MAX_STEPS_PER_FRAME, st.acc))
				st.acc = 0
				break
			end
			sample(player, st, character, root, hum)
		end
	end
	stepAutoOpen()
end

function SensorService.Start()
	for _, inst in ipairs(CollectionService:GetTagged("JudgeTarget")) do
		register(inst)
	end
	CollectionService:GetInstanceAddedSignal("JudgeTarget"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("JudgeTarget"):Connect(unregister)

	local function onPlayer(player)
		states[player] = states[player] or newState()
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		for model, e in pairs(autoOpen) do
			if e.player == player then
				autoOpen[model] = nil
			end
		end
	end)

	FlashlightService.Changed:Connect(function(player, on)
		local st = states[player]
		if st and st.active then
			emit(player, JudgeSignal.Flashlight(on))
		end
	end)
	cameraRemote.OnServerEvent:Connect(onCameraPacket)
	DoorService.Accepted:Connect(onDoorAccepted)
	RunService.Heartbeat:Connect(onHeartbeat)
end

return SensorService
