--[[
	BoyHeadBang — 앉은 소년의 머리 박기(클라이언트). 정본: BoyHeadBang.cs(아트 동작 없는 옛 절차 꺾기 경로).
	임시 대역은 상자 하나라 척추·가슴·목 꺾기(가중치 합 1)를 골반 높이를 축으로 몸 상자 전체를 앞으로 숙이는 것으로 갈음한다.
	박을 때마다 머리 소리(120002.headbang)·화면 툭, 첫 박기에 강한 스팅어. 3초 이어 바라보면 놀람(WatchedToEnd).
	untilGone(조우가 건 머리 박기)이면 대역이 거둬질 때까지 멈추지 않고, 아니면(C2 위반) 세 번 박고 엎드려 멈춘다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgramCatalog = require(Shared.Core.ProgramCatalog)
local UnityFrame = require(Shared.UnityFrame)
local EncounterImpact = require(script.Parent.EncounterImpact)
local CameraController = require(script.Parent.CameraController)

local S = UnityFrame.ToStuds

local BoyHeadBang = {}

-- 유니티 상수(BoyHeadBang.cs · BodyMeter.Jolt · StandInPrefabBuilder.SeatedPelvisHeight)
BoyHeadBang.Bangs = 3 -- Bangs
BoyHeadBang.DownDegrees = 48 -- DownDegrees
local DOWN_TIME, HOLD_TIME, UP_TIME, PAUSE_TIME = 0.09, 0.08, 0.42, 0.22 -- DownTime · HoldTime · UpTime · PauseTime
BoyHeadBang.RestDegrees = 8 -- RestDegrees
BoyHeadBang.Cycle = DOWN_TIME + HOLD_TIME + UP_TIME + PAUSE_TIME
BoyHeadBang.WatchToScare = 3 -- WatchToScare(초)
local WATCH_GAP = 0.3 -- 이만큼(초) 미만 눈을 뗀 것은 이어서 센다
BoyHeadBang.WatchDegrees = 16 -- WatchDegrees
BoyHeadBang.WatchMeters = 25
local JOLT_DEGREES = 1.3 -- JoltDegrees
local MAX_SPEED = 3.2 -- MaxSpeed(아트 동작 경로에서만 빨라진다 — 옛 경로는 속도 1)
local JOLT_DECAY = 6 -- BodyMeter: _kick이 초당 6씩 줄어든다
local PELVIS_METERS = 0.51 -- 앉은 대역 바닥에서 골반까지
local HEAD_BELOW_TOP = 0.15
local SOUND = ProgramCatalog.BoyBang .. ".headbang"
local OFFSET = "BoyHeadBang"

local random = Random.new()
local active = {} -- model -> 상태
local playAt -- Init에서(name, position)
local kick, kickDegrees, kickSide, clock = 0, JOLT_DEGREES, 0, 0

-- 시간 t(초)의 숙인 각(°)과 이번 박기 번호. index가 nil이면 엎드려 멈춘 상태(BoyHeadBang.LateUpdate 옛 경로).
function BoyHeadBang.Angle(t, untilGone, scared)
	local index = math.floor(t / BoyHeadBang.Cycle)
	if index >= BoyHeadBang.Bangs and (not untilGone or scared) then
		return BoyHeadBang.DownDegrees * 0.85, nil
	end
	local c = t - index * BoyHeadBang.Cycle
	local down, rest = BoyHeadBang.DownDegrees, BoyHeadBang.RestDegrees
	local a
	if c < DOWN_TIME then
		local x = math.clamp(c / DOWN_TIME, 0, 1)
		a = rest + (down - rest) * x * x
	elseif c < DOWN_TIME + HOLD_TIME then
		a = down
	elseif c < DOWN_TIME + HOLD_TIME + UP_TIME then
		local x = math.clamp((c - DOWN_TIME - HOLD_TIME) / UP_TIME, 0, 1)
		a = down + (rest - down) * (1 - (1 - x) * (1 - x))
	else
		a = rest
	end
	return a, index, c >= DOWN_TIME
end

-- 박을 때 화면 툭의 세기(°): 가까울수록 세게(10m 넘으면 없음). 옛 경로는 속도 1이라 빠르기 몫은 0.
function BoyHeadBang.JoltFor(meters, speed)
	local near = math.clamp(1.25 - meters / 10, 0, 1)
	local fast = math.clamp((speed - 1) / (MAX_SPEED - 1), 0, 1)
	return JOLT_DEGREES * near * (0.55 + 0.45 * fast)
end

function BoyHeadBang.Init(play)
	playAt = play
end

-- 머리 박기를 시작한다(이미 하고 있으면 그대로). untilGone이면 대역이 거둬질 때까지 멈추지 않는다.
function BoyHeadBang.Play(model, untilGone)
	if not model or not model.PrimaryPart then
		return nil
	end
	local s = active[model]
	if not s then
		local body = model.PrimaryPart
		local base = model:GetPivot()
		s = {
			base = base,
			hinge = base * CFrame.new(0, S(PELVIS_METERS) - body.Size.Y / 2, 0),
			t = 0, played = 0, watchRun = 0, lastSeenAt = -math.huge, scared = false, untilGone = false,
		}
		active[model] = s
	end
	if untilGone then
		s.untilGone = true
	end
	return s
end

function BoyHeadBang.Playing(model)
	return active[model]
end

local function headOf(model)
	local body = model.PrimaryPart
	return body.CFrame * Vector3.new(0, body.Size.Y / 2 - S(HEAD_BELOW_TOP), 0)
end

local function thud(model, index, camera)
	local at = headOf(model)
	if playAt then
		playAt(SOUND, at)
	end
	if index == 0 then
		EncounterImpact.PlayTier(EncounterImpact.Tier.Strong)
	end
	local d = UnityFrame.ToMeters((camera.CFrame.Position - at).Magnitude)
	local deg = BoyHeadBang.JoltFor(d, 1)
	if deg > 0 then
		kick, kickDegrees, kickSide = 1, deg, random:NextNumber(-1, 1)
	end
end

-- 매 프레임. watched(head) = 플레이어가 그 머리를 바라보는가. onWatched(model) = 3초 이어 바라봄(놀람).
function BoyHeadBang.Update(camera, dt, watched, onWatched)
	clock += dt
	for model, s in active do
		if not model.Parent or not model.PrimaryPart then
			active[model] = nil
			continue
		end
		s.t += dt
		if not s.scared then
			local seen = watched(headOf(model))
			if seen then
				s.lastSeenAt = s.t
				s.watchRun += dt
			elseif s.t - s.lastSeenAt > WATCH_GAP then
				s.watchRun = 0
			end
			if s.watchRun >= BoyHeadBang.WatchToScare then
				s.scared = true
				onWatched(model)
			end
		end
		local a, index, hit = BoyHeadBang.Angle(s.t, s.untilGone, s.scared)
		model:PivotTo(s.hinge * CFrame.Angles(-math.rad(a), 0, 0) * s.hinge:Inverse() * s.base)
		if index and hit and s.played <= index then
			s.played = index + 1
			thud(model, index, camera)
		end
	end
	-- BodyMeter.Jolt: 고개가 위로 툭 들리고 옆으로 살짝.
	kick = math.max(0, kick - dt * JOLT_DECAY)
	if kick > 0.001 then
		local k = kick * kick
		CameraController.Offsets[OFFSET] = {
			Rotation = CFrame.Angles(math.rad(kickDegrees * k), -math.rad(kickDegrees * k * (0.3 * math.sin(clock * 37) + 0.5 * kickSide)), 0),
		}
	else
		CameraController.Offsets[OFFSET] = nil
	end
end

function BoyHeadBang.Clear()
	table.clear(active)
	kick = 0
	CameraController.Offsets[OFFSET] = nil
end

return BoyHeadBang
