--[[
	LibraryDuck — 도서관 노란 얼굴(120006)이 대면 뒤 걸어온다(플레이어 한 명분). 정본: LibraryDuck.cs · RuntimeNav.cs · StandInExit.cs(RunFar).
	단계는 Core/DuckApproach, 여기서는 재기(빛·거리·화면), 길 찾기, 판정 대상 옮기기, 조우 창 닫기를 맡는다. DirectionService가 만들고 샘플마다 부른다.
	모습은 클라이언트 Controllers/LibraryDuck: Remotes.Direction "duckMove"(id, at, speed) · "duckPause" · "duckFlee" · "duckRun"(id, points, leave) · "duckCatch".
	- 3초 비추면 코앞까지 왔다가 문 밖으로 달아나고 창을 닫는다(L3 통과). 창이 먼저 끝나도 달아난다(DirectionService.clear).
	- 붙잡으면 죽지 않는다: EncounterCaught(L3 실패) → 창 닫기 → 클라이언트가 얼굴을 덮치고 넘어뜨린다. 그동안 밤 시계는 선다(run.KnockedDown).
	길은 문을 없는 것으로 보고 찾는다(RuntimeNav.Skip). 길이 없으면 NavWaitSeconds 뒤 곧장 걷되 앞이 막히면 선다.
]]

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Vocabulary = require(Shared.Core.Vocabulary)
local FinalCues = require(Shared.Core.FinalCues)
local JudgeSignal = require(Shared.Core.JudgeSignal)
local StandInShapes = require(Shared.StandInShapes)
local UnityFrame = require(Shared.UnityFrame)
local DuckApproach = require(ServerScriptService.Core.DuckApproach)
local SensorService = require(script.Parent.SensorService)

local S, M = UnityFrame.ToStuds, UnityFrame.ToMeters
local UP = Vector3.yAxis
local FACE_HEIGHT = S(StandInShapes.Of("mob.duck").AimY)

local AGENT_RADIUS, AGENT_HEIGHT = 0.28, 1.85 -- RuntimeNav(m)
local CLIMB = 0.35 -- RuntimeNav.AgentClimb(m)
local NAV_WAIT_SECONDS = 2
local REPATH_SECONDS = 0.3
local ACCELERATION = 8 -- m/s²
local EXIT_FAR_PROBE, EXIT_FAR_MAX_SECONDS, EXIT_WALL_GAP = 40, 10, 0.6 -- StandInExit.FarProbe·FarMaxSeconds
local KNOCKDOWN_SECONDS = 3.5 -- 클라이언트 놀람(얼굴 0.6 + 물러남 0.15 + 쓰러짐 0.38 + 누움 1.6 + 일어남 0.75)

local LibraryDuck = {}
LibraryDuck.__index = LibraryDuck

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function castParams()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ignore = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	return params
end

-- 길의 점들(바닥 높이는 y로 맞춤). 없으면 nil. 기다린다(yield).
local function findPath(from, to)
	local path = PathfindingService:CreatePath({
		AgentRadius = S(AGENT_RADIUS), AgentHeight = S(AGENT_HEIGHT), AgentCanJump = false,
		PathSettings = { SupportPartialPath = true },
	})
	local ok = pcall(path.ComputeAsync, path, from, to)
	if not ok or path.Status == Enum.PathStatus.NoPath then
		return nil
	end
	local points = {}
	for _, w in path:GetWaypoints() do
		table.insert(points, Vector3.new(w.Position.X, from.Y, w.Position.Z))
	end
	return #points >= 2 and points or nil
end

-- 지금 자리에서 길의 어느 점부터 갈지: 가장 가까운 구간의 끝점(길을 찾는 사이 걸은 만큼 건너뛴다).
local function nextIndex(points, pos)
	local best, bestD = 2, math.huge
	for i = 2, #points do
		local a, ab = points[i - 1], points[i] - points[i - 1]
		local k = ab.Magnitude > 1e-3 and math.clamp((pos - a):Dot(ab) / ab:Dot(ab), 0, 1) or 0
		local d = (a + ab * k - pos).Magnitude
		if d < bestD then
			best, bestD = i, d
		end
	end
	return best
end

-- 세워 둘 때 부른다: 문을 길에서 빼고 첫 길 찾기를 미리 돌린다(PrepareNav).
-- 문틀도 뺀다 — 틀의 충돌 모양이 문간을 막아 옆 벽을 뚫는 길이 나왔다(night/notes/PT8.md).
function LibraryDuck.Prepare(door, at, feet)
	for _, part in door and door:GetDescendants() or {} do
		if part:IsA("BasePart") and not part:FindFirstChildOfClass("PathfindingModifier") then
			local modifier = Instance.new("PathfindingModifier")
			modifier.PassThrough = true
			modifier.Parent = part
		end
	end
	task.spawn(findPath, at, Vector3.new(feet.X, at.Y, feet.Z))
end

-- at = 문 밖 자리(발), look = 도서관 쪽, target = 판정 대상(rule.L3.face), send(cmd, data).
function LibraryDuck.new(player, run, id, at, look, target, send)
	local self = setmetatable({
		_player = player, _run = run, _id = id, _door = at, _look = look, _target = target, _send = send,
		_logic = DuckApproach.new(), Position = at, _speed = 0, _navWait = NAV_WAIT_SECONDS, _repath = 0,
	}, LibraryDuck)
	send("duckMove", { id = id, at = at, speed = 0 }) -- 추격 소리 시작
	return self
end

function LibraryDuck:State()
	return self._logic.State
end

function LibraryDuck:_requestPath(eye)
	self._computing = true
	local to = Vector3.new(eye.X, self.Position.Y, eye.Z)
	task.spawn(function()
		local points = findPath(self.Position, to)
		self._computing = false
		if points then
			self._points, self._index = points, nextIndex(points, self.Position)
		end
	end)
end

-- 길을 따라 meters만큼. 길이 없으면 잠시 기다렸다 곧장(StepDirect).
function LibraryDuck:_advance(eye, meters, dt)
	local left = S(meters)
	if not self._points then
		self._navWait -= dt
		local to = flat(eye - self.Position)
		if self._navWait > 0 or to.Magnitude < S(0.1) then
			return false
		end
		if workspace:Spherecast(self.Position + UP * S(1), S(0.25), to.Unit * S(0.6), castParams()) then
			return false
		end
		self.Position += to.Unit * left
		return true
	end
	local moved = false
	while left > 1e-4 and self._index <= #self._points do
		local to = self._points[self._index] - self.Position
		if to.Magnitude <= left then
			self.Position = self._points[self._index]
			self._index += 1
			left -= to.Magnitude
			moved = moved or to.Magnitude > 1e-3
		else
			self.Position += to.Unit * left
			left, moved = 0, true
		end
	end
	return moved
end

-- 발 자리: CLIMB까지의 낮은 물건(상자·쓰러진 책)은 밟고 넘는다. Position의 높이는 문 밖 바닥 그대로 둔다.
function LibraryDuck:_feet()
	local climb = S(CLIMB)
	local r = workspace:Raycast(self.Position + UP * (climb + 0.1), -UP * (climb + 0.1), castParams())
	return r and r.Distance > 0 and Vector3.new(self.Position.X, r.Position.Y, self.Position.Z) or self.Position
end

function LibraryDuck:_walk(eye, want, dt)
	if want > 0 then
		self._repath -= dt
		if self._repath <= 0 and not self._computing then
			self._repath = REPATH_SECONDS
			self:_requestPath(eye)
		end
		self._speed = math.min(want, self._speed + ACCELERATION * dt)
		if not self:_advance(eye, self._speed * dt, dt) then
			self._speed = 0
		end
	else
		self._speed = 0
	end
	if self._speed > 0 or self._moving then
		self._moving = self._speed > 0
		self._target.Position = self.Position + UP * FACE_HEIGHT
		self._send("duckMove", { id = self._id, at = self:_feet(), speed = self._speed })
	end
end

-- 0.1초 샘플마다.
function LibraryDuck:Sample(dt, feet)
	local run, logic = self._run, self._logic
	if not run:IsNightActive() or run:IsCaptured() or logic.State == "Flee" or logic.State == "Caught" then
		return
	end
	local eye = SensorService.CameraOf(self._player) or feet
	local face = self.Position + UP * FACE_HEIGHT
	local toEye = eye - face
	-- 얼굴 자리에는 판정 대상 파트가 있어 그 바로 앞까지만 잰다.
	local lit = SensorService.BeamReaches(self._player, { face + (toEye.Magnitude > 0.5 and toEye.Unit * 0.25 or Vector3.zero) })
	local was = logic.State
	local want = logic:Step(dt, lit, M(flat(eye - self.Position).Magnitude), M(flat(eye - self._door).Magnitude),
		Vocabulary.Canonical(run:CurrentSpace()) == Vocabulary.SpaceId.Library, SensorService.OnScreen(self._player, face))
	if logic.State ~= was then
		print(("[LibraryDuck] %s → %s%s"):format(was, logic.State, logic.Why and " — " .. logic.Why or ""))
	end
	if logic.State == "Caught" then
		self:_catch()
	elseif logic.State == "Flee" then
		self:_leave()
	else
		if logic.State == "Pause" and was ~= "Pause" then
			self._send("duckPause", { id = self._id })
		end
		self:_walk(eye, want, dt)
	end
end

function LibraryDuck:_catch()
	local run = self._run
	-- 창을 닫기 전에 붙잡힘을 알린다 — 안 그러면 한 번 비춘 기록만으로 L3가 통과된다.
	run:Send(JudgeSignal.new(Vocabulary.SignalKind.EncounterCaught, Vocabulary.SpaceId.Library, FinalCues.FaceTarget, Vocabulary.ActionSource.Direction, true, 0))
	if run:IsCaptured() then
		return -- 이 위반으로 정말 붙잡혔다 — 붙잡힘 연출이 잇는다
	end
	run.KnockedDown = true
	task.delay(KNOCKDOWN_SECONDS, function()
		run.KnockedDown = false
	end)
	self._send("duckCatch", { id = self._id })
	run:EndEncounterWindow(self._id)
end

-- 창이 끝났다(시간이 다 됨). 이미 달아나거나 붙잡았으면 그대로.
function LibraryDuck:Flee()
	local logic = self._logic
	if logic.State == "Flee" or logic.State == "Caught" then
		return
	end
	print("[LibraryDuck] " .. logic.State .. " → Flee — 창이 끝남")
	logic.State = "Flee"
	self:_leave()
end

-- 문 밖 자리까지 뛰고, 거기서 좌·우·뒤 중 가장 길게 트인 쪽으로 달려가 사라진다(StandInExit.FarSide).
function LibraryDuck:_leave()
	self._send("duckFlee", { id = self._id }) -- 조우의 clear가 지우지 않게 먼저 떼어 둔다
	self._run:EndEncounterWindow(self._id)
	task.spawn(function()
		local points = findPath(self.Position, self._door) or { self.Position }
		local from = points[#points]
		local right = self._look:Cross(UP)
		local best, clear = right, -1
		for _, dir in { right, -right, -self._look } do
			local r = workspace:Spherecast(from + UP * S(0.9), S(0.25), dir * S(EXIT_FAR_PROBE), castParams())
			local c = r and M(r.Distance) or EXIT_FAR_PROBE
			if c > clear then
				best, clear = dir, c
			end
		end
		self._send("duckRun", {
			id = self._id, points = points, speed = DuckApproach.FleeSpeed, leave = best,
			seconds = math.clamp((clear - EXIT_WALL_GAP) / DuckApproach.FleeSpeed, 0.5, EXIT_FAR_MAX_SECONDS),
		})
	end)
end

return LibraryDuck
