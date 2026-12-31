--[[
	ScienceModel — 근무 내내 과학실에 서 있는 인체 모형(플레이어 한 명분). 정본: ScienceModel.cs. DirectionService가 만들고 샘플마다 부른다.
	- 밤마다 시작 자리에 서고, 2일차부터 과학실을 나갈 때마다 자리를 옮긴다(Core/ModelProgress).
	- 2일차부터 같은 과학실에서 화면에 안 보인 채 몇 초 지나면 한 걸음 다가선다(MapData.ScienceModel.Creep).
	- 복도 끝 모형·모형 급습의 밤에는 없다(그 모형이 복도로 나간 것).
	- S3 대상(rule.S3.model)은 이 모형이다. 맵 바닥의 토르소와 그 기준점은 첫 밤부터 그 플레이어에게서 숨긴다.
	모습은 클라이언트 DirectionController(spawn·move·clear), 토르소 숨김은 MovedProps("gone").
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Vocabulary = require(Shared.Core.Vocabulary)
local FinalCues = require(Shared.Core.FinalCues)
local ProgramCatalog = require(Shared.Core.ProgramCatalog)
local MapData = require(Shared.MapData)
local UnityFrame = require(Shared.UnityFrame)
local ModelProgress = require(ServerScriptService.Core.ModelProgress)
local SensorService = require(script.Parent.SensorService)

local Space = Vocabulary.SpaceId
local DATA = MapData.ScienceModel
local S = UnityFrame.ToStuds
local UP = Vector3.yAxis

local ID = "science.model"
local STAND_IN = "mob.dummy.stand"
local TORSO_MESH = "Anatomical_Human_Torso"
local TORSO_SEARCH_STUDS = 1.5
local CHECK_SECONDS = 0.2 -- 보이는지 재는 간격(Creep의 _nextCreepCheck)
local WALL_MARGIN = 0.35 -- 공간 상자에서 이만큼(m) 안쪽까지만(InsideArea)
local BODY_RADIUS, BODY_LOW, BODY_HIGH = 0.3, 0.4, 1.6 -- 몸이 들어갈 자리를 재는 캡슐(m, Blocked)
local FLOOR_FROM, FLOOR_DOWN, FLOOR_DEFAULT = 3.4, 4, 1.5 -- 바닥을 쏘는 높이·길이·못 찾을 때(m, FloorY)
local STEP_TURNS = { 0, 35, -35, 70, -70 } -- 막히면 틀어 보는 각도(TryStep)

local ScienceModel = {}
ScienceModel.__index = ScienceModel

local random = Random.new()
local torso, staticTarget -- 맵 바닥의 토르소와 옛 S3 기준점

local roomBox
for _, z in MapData.Zones do
	if z.Space == "ScienceRoom" then
		roomBox = z.Box
		break
	end
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function findTorso()
	local map = workspace:FindFirstChild("RobloxTest_Map")
	staticTarget = map and map.JudgeTargets:FindFirstChild("JT_" .. FinalCues.ModelTarget)
	if not staticTarget then
		warn("[ScienceModel] 맵에 " .. FinalCues.ModelTarget .. " 기준점이 없습니다.")
		return
	end
	local bestD = TORSO_SEARCH_STUDS
	for _, p in map:GetDescendants() do
		if p:IsA("MeshPart") and string.find(p.Name, TORSO_MESH, 1, true) then
			local d = (p.Position - staticTarget.Position).Magnitude
			if d < bestD then
				torso, bestD = p, d
			end
		end
	end
end

-- 재는 데서 뺄 것: 캐릭터와 숨긴 토르소.
local function ignored()
	local list = { torso }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	return list
end

local function floorY(p)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ignore = ignored()
	for _ = 1, 16 do
		params.FilterDescendantsInstances = ignore
		local r = workspace:Raycast(Vector3.new(p.X, S(FLOOR_FROM), p.Z), -UP * S(FLOOR_DOWN), params)
		if not r then
			break
		end
		if r.Normal.Y >= 0.7 then
			return r.Position.Y
		end
		table.insert(ignore, r.Instance)
	end
	return S(FLOOR_DEFAULT)
end

local function insideRoom(p)
	local d, h = p - roomBox.Center, roomBox.Size / 2
	return math.abs(d.X) <= h.X - S(WALL_MARGIN) and math.abs(d.Z) <= h.Z - S(WALL_MARGIN)
end

-- 그 자리에 모형 몸(캡슐)이 들어갈 수 없는지. 맵 메시는 상자가 방을 덮기도 해서 실제 모양으로 잰다.
local function blocked(p)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = ignored()
	local d, hit = S(BODY_RADIUS * 2), false
	for _, shape in {
		{ Enum.PartType.Cylinder, Vector3.new(S(BODY_HIGH - BODY_LOW), d, d), (BODY_LOW + BODY_HIGH) / 2 },
		{ Enum.PartType.Ball, Vector3.new(d, d, d), BODY_LOW },
		{ Enum.PartType.Ball, Vector3.new(d, d, d), BODY_HIGH },
	} do
		local probe = Instance.new("Part")
		probe.Shape, probe.Size = shape[1], shape[2]
		probe.CFrame = CFrame.new(p + UP * S(shape[3])) * CFrame.Angles(0, 0, math.rad(90))
		probe.Anchored, probe.Transparency = true, 1
		probe.CanCollide, probe.CanQuery, probe.CanTouch = false, false, false
		probe.Parent = workspace
		hit = hit or #workspace:GetPartsInPart(probe, params) > 0
		probe:Destroy()
	end
	return hit
end

-- send(cmd, data) = 이 플레이어의 Remotes.Direction. gaze = 발·앞(-Z) 기준 몸 상자 { Center, Size }(stud).
function ScienceModel.new(player, run, send, gaze)
	return setmetatable({
		_player = player, _run = run, _send = send, _gaze = gaze,
		_fresh = true, _spot = 0, _base = 0, _max = 0, _rushed = false, _lastSpace = Space.None, _door = DATA.WestDoor,
		_checkIn = 0, Creeps = 0,
	}, ScienceModel)
end

function ScienceModel:_hideTorso()
	if self._torsoHidden then
		return
	end
	self._torsoHidden = true
	if not staticTarget then
		findTorso()
	end
	if staticTarget then
		SensorService.SetHidden(self._player, staticTarget, true)
	end
	if torso then
		SensorService.SetHidden(self._player, torso, true)
		Shared.Remotes.NightHud:FireClient(self._player, "gone", { { folder = torso.Parent.Name, name = torso.Name, at = torso.Position } })
	end
end

function ScienceModel:_moveTo(at, look)
	self.CFrame = CFrame.lookAlong(at, look)
	if self._box then
		self._box.CFrame = self.CFrame * CFrame.new(self._gaze.Center)
		self._point.CFrame = self._box.CFrame
		self._send("move", { id = ID, cframe = self.CFrame })
	end
end

function ScienceModel:_place()
	local spot = self._spot
	local at = if spot == 0 then DATA.Corner elseif spot == 1 then DATA.Tape else DATA.Aisle
	local face = flat((if spot == 0 then DATA.Tape else self._door) - at)
	self:_moveTo(Vector3.new(at.X, floorY(at), at.Z), face.Unit)
	self._unseen, self._displaced = nil, false
end

function ScienceModel:_show(on)
	if on == (self._box ~= nil) then
		return
	end
	if on then
		local body = self.CFrame * CFrame.new(self._gaze.Center)
		-- 비춤(S3)은 기준점, 응시와 가림은 몸 상자로 잰다.
		self._point = SensorService.AddRuntimeTarget(self._player, FinalCues.ModelTarget, "Point", body.Position, Vector3.one * 0.2)
		self._box = SensorService.AddRuntimeTarget(self._player, FinalCues.ModelTarget, "Box", body.Position, self._gaze.Size)
		self._point.CFrame, self._box.CFrame = body, body
		self._send("spawn", { id = ID, standIn = STAND_IN, cframe = self.CFrame, solid = self._gaze })
	else
		self:_drop()
		self._send("clear", { id = ID })
	end
end

function ScienceModel:_drop()
	if self._box then
		SensorService.RemoveRuntimeTarget(self._box)
		SensorService.RemoveRuntimeTarget(self._point)
		self._box, self._point = nil, nil
	end
end

-- 클라이언트가 연출을 모두 거뒀다(clearAll). 서 있어야 하면 다음 샘플에 다시 세운다.
function ScienceModel:Cleared()
	self:_drop()
end

function ScienceModel:NewNight()
	self._fresh = true
end

-- 재시작하면 그 밤의 시작 자리로. 자리로 옮겨지는 것을 「과학실을 나갔다」로 세지 않는다.
function ScienceModel:Restarted()
	if self._fresh then
		return
	end
	self._spot, self._rushed, self._lastSpace = self._base, false, Space.None
	self:_place()
end

function ScienceModel:_begin(rushNight)
	local run = self._run
	self._fresh = false
	self:_hideTorso()
	local start, max = ModelProgress.Spots(run.Day, run.Bands.Shown:GetBand(Vocabulary.FearAxis.Layout), rushNight)
	-- 복도로 나오는 것은 복도 끝 모형뿐이다 — 여기서는 과학실 안(0~2)만.
	self._max = math.min(max, ModelProgress.HallSpot - 1)
	self._base = math.min(start, self._max)
	self._spot, self._rushed, self._lastSpace, self.Creeps = self._base, false, Space.None, 0
	self:_place()
	print(("[ScienceModel] %d일차 모형 자리 %d(최대 %d)"):format(run.Day, self._spot, self._max))
end

function ScienceModel:_trackSpace(feet)
	local now = Vocabulary.Canonical(self._run:CurrentSpace())
	if now == self._lastSpace then
		return
	end
	if now == Space.ScienceRoom then
		local x = (SensorService.CameraOf(self._player) or feet).X
		self._door = if math.abs(x - DATA.WestDoor.X) <= math.abs(x - DATA.EastDoor.X) then DATA.WestDoor else DATA.EastDoor
	elseif self._lastSpace == Space.ScienceRoom then
		if self._max > self._base and not self._rushed and not self._run.Sandbox then
			self._spot = ModelProgress.NextSpot(self._spot, self._base, self._max, random:NextInteger(0, 999))
			self:_place()
			print("[ScienceModel] 모형이 움직였다 → 자리 " .. self._spot)
		elseif self._displaced then
			self:_place() -- 다가섰던 모형은 제자리로(다음에 들어올 때 문간을 막지 않게)
		end
	end
	self._lastSpace = now
end

function ScienceModel:_tryStep(feet)
	local from = self.CFrame.Position
	local to = flat(feet - from)
	local dist = UnityFrame.ToMeters(to.Magnitude)
	if dist <= DATA.CreepMinDistance + 0.05 then
		return
	end
	local step = S(math.min(DATA.Creep[math.min(self._run.Day, #DATA.Creep)].Step, dist - DATA.CreepMinDistance))
	for _, turn in STEP_TURNS do
		local p = from + CFrame.Angles(0, math.rad(-turn), 0):VectorToWorldSpace(to.Unit) * step
		p = Vector3.new(p.X, floorY(p), p.Z)
		if insideRoom(p) and not blocked(p) then
			self:_moveTo(p, flat(feet - p).Unit)
			self.Creeps += 1
			self._displaced = true
			print("[ScienceModel] 보지 않는 사이 다가섰다 " .. self.Creeps)
			return
		end
	end
end

function ScienceModel:_creep(dt, feet)
	self._checkIn -= dt
	if self._checkIn > 1e-6 then
		return
	end
	self._checkIn = CHECK_SECONDS
	if Vocabulary.Canonical(self._run:CurrentSpace()) ~= Space.ScienceRoom or SensorService.SeesModel(self._player, self._box) then
		self._unseen = nil
		return
	end
	self._unseen = if self._unseen then self._unseen + CHECK_SECONDS else 0
	if self._unseen >= DATA.Creep[math.min(self._run.Day, #DATA.Creep)].Delay - 1e-6 then
		self._unseen = 0
		self:_tryStep(feet)
	end
end

-- 0.1초 샘플마다. rushPresented·rushStaged = 모형 급습 대역이 서서 기다리는지·대면했는지.
function ScienceModel:Sample(dt, feet, rushPresented, rushStaged)
	local run = self._run
	if not run:IsNightActive() then
		self:_show(false)
		return
	end
	local program, P = run.Program, ProgramCatalog
	local rushNight = program ~= nil and (program:HasEncounter(P.ModelRush) or program:IsStanding(P.ModelRush))
	if self._fresh then
		self:_begin(rushNight)
	end
	self:_trackSpace(feet)
	if rushStaged then
		self._rushed = true
	end
	local outside = rushNight or (program ~= nil and (program:HasEncounter(P.HallEndFigure) or program:IsStanding(P.HallEndFigure)))
	local show = not outside and not self._rushed and not rushPresented
	self:_show(show)
	if show and not run.Sandbox and run.Day >= DATA.CreepFromDay then
		self:_creep(dt, feet)
	else
		self._unseen = nil
	end
end

function ScienceModel:Describe()
	return ("자리 %d(%d~%d) · %s · 다가선 걸음 %d"):format(self._spot, self._base, self._max, if self._box then "보임" else "숨음", self.Creeps)
end

return ScienceModel
