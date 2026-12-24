--[[
	BoyHeadBang — 앉은 소년의 머리 박기(클라이언트). 정본: BoyHeadBang.cs.
	올린 모델이면 머리 박기 클립(PlayClip): 박자가 불규칙하고, 바라보면 빨라지고, 한 번 멈춰 고개를 플레이어 쪽으로 돌린다. 몸(Body)은 움직이지 않는다.
	모델이 없는 상자 대역이면 옛 절차 꺾기: 골반 높이를 축으로 몸 상자 전체를 앞으로 숙인다.
	박을 때마다 머리 소리(120002.headbang)·화면 툭, 첫 박기에 강한 스팅어. 3초 이어 바라보면 놀람(WatchedToEnd).
	untilGone(조우가 건 머리 박기)이면 대역이 거둬질 때까지 멈추지 않고, 아니면(C2 위반) 클립은 MinSeconds 뒤 눈을 떼면, 상자는 세 번 박고 엎드려 멈춘다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgramCatalog = require(Shared.Core.ProgramCatalog)
local UnityFrame = require(Shared.UnityFrame)
local EncounterImpact = require(script.Parent.EncounterImpact)
local CameraController = require(script.Parent.CameraController)
local ClipPlayer = require(script.Parent.ClipPlayer)
local StandInModel = require(script.Parent.StandInModel)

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
local MAX_SPEED = 3.2 -- MaxSpeed(클립에서만 빨라진다 — 상자는 속도 1)
local JOLT_DECAY = 6 -- BodyMeter: _kick이 초당 6씩 줄어든다
local PELVIS_METERS = 0.51 -- 앉은 대역 바닥에서 골반까지
local HEAD_BELOW_TOP = 0.15
-- 클립 경로
BoyHeadBang.MinSeconds, BoyHeadBang.MaxSeconds = 6, 14 -- MinSeconds · MaxSeconds
local SPEED_UP, SPEED_DOWN = 0.45, 0.6 -- SpeedUpPerSecond · PlayClip의 되돌아오는 빠르기
local LOOK_AWAY_GRACE = 1.5 -- LookAwayGrace
local WRAP_BLEND = 0.15 -- WrapBlend
local BEAT_MIN, BEAT_MAX = 0.72, 1.4 -- BeatMulMin · BeatMulMax
local PAUSE_MIN, PAUSE_MAX = 0.9, 1.5 -- PauseMin · PauseMax
BoyHeadBang.HeadTurnMaxDegrees = 75 -- HeadTurnMaxDegrees
local HEAD_TURN_RATE = 4 -- HeadTurnRate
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

-- 박을 때 화면 툭의 세기(°): 가까울수록·빠를수록 세게(12.5m부터 없음).
function BoyHeadBang.JoltFor(meters, speed)
	local near = math.clamp(1.25 - meters / 10, 0, 1)
	local fast = math.clamp((speed - 1) / (MAX_SPEED - 1), 0, 1)
	return JOLT_DEGREES * near * (0.55 + 0.45 * fast)
end

-- 클립 경로의 상태(BoyHeadBang.Awake). 뼈가 없는 상자 대역이면 nil.
function BoyHeadBang.ClipState(model)
	local clip, entry = ClipPlayer.Clip(model.Name, "Bang")
	local head = clip and StandInModel.Bone(model, "Head")
	if not head then
		return nil
	end
	ClipPlayer.Stop(model) -- 숨·흔들림은 박는 동안 쉰다
	ClipPlayer.Sample(model, clip, 0)
	return {
		clip = clip, thuds = entry.Thuds, cycle = math.min(clip.Length, entry.Thuds[#entry.Thuds] + 0.3),
		head = head, wrap = StandInModel.GetPose(model),
		face = head.TransformedWorldCFrame:VectorToObjectSpace(model.PrimaryPart.CFrame.LookVector), -- 얼굴 앞 = 몸 앞(처음 자세 기준)
		t = 0, speed = 1, beat = 1, turn = 0, lastWatched = -math.huge,
		pauseAfter = random:NextInteger(3, 5), pauseUntil = -math.huge, pauseAt = 0, pauseDone = false,
	}
end

-- 클립 자세 위에서 머리를 eye 쪽으로 c.turn 몫만큼 돌린다(BoyHeadBang.TurnHead).
local function turnHead(model, c, on, dt, eye)
	local step = HEAD_TURN_RATE * dt
	c.turn = if on then math.min(1, c.turn + step) else math.max(0, c.turn - step)
	if c.turn < 0.001 then
		return
	end
	local at = c.head.TransformedWorldCFrame
	local want = eye - at.Position
	if want.Magnitude < 1e-3 then
		return
	end
	local axis, angle = CFrame.fromRotationBetweenVectors(at:VectorToWorldSpace(c.face), want.Unit):ToAxisAngle()
	StandInModel.TurnBone(model, "Head", CFrame.fromAxisAngle(axis, math.min(angle, math.rad(BoyHeadBang.HeadTurnMaxDegrees)) * c.turn))
end

-- 멈춘 동안의 자세: 고개만 플레이어 쪽으로.
function BoyHeadBang.PausePose(model, c, dt, eye)
	ClipPlayer.Sample(model, c.clip, c.pauseAt)
	turnHead(model, c, true, dt, eye)
end

-- 박는 동안의 자세: 끝 무렵에는 처음 자세로 섞어 들어가고, 돌렸던 고개는 풀어 준다.
function BoyHeadBang.BangPose(model, c, dt, eye)
	ClipPlayer.Sample(model, c.clip, c.t)
	local left = c.cycle - c.t
	if left < WRAP_BLEND then
		StandInModel.BlendFrom(model, c.wrap, left / WRAP_BLEND)
	end
	turnHead(model, c, false, dt, eye)
end

-- 클립으로 박는 한 프레임(BoyHeadBang.PlayClip). s.t = 시작한 뒤 초, onThud(번호) = 머리가 닿음, onEnd() = 끝까지 바라본 채 멈춤.
function BoyHeadBang.PlayClip(model, s, dt, seen, eye, onThud, onEnd)
	local c = s.clip
	if s.stopped then
		ClipPlayer.Sample(model, c.clip, c.holdAt)
		return
	end
	if seen then
		c.lastWatched = s.t
	end
	c.speed = if seen then math.min(MAX_SPEED, c.speed + SPEED_UP * dt) else math.max(1, c.speed - SPEED_DOWN * dt)
	local lookedAway = s.t - c.lastWatched > LOOK_AWAY_GRACE
	if not c.stopping and not s.untilGone and s.t >= BoyHeadBang.MinSeconds and (s.t >= BoyHeadBang.MaxSeconds or lookedAway) then
		c.stopping = true
		c.watchedToEnd = s.t >= BoyHeadBang.MaxSeconds and not lookedAway
	end
	if s.t < c.pauseUntil then
		BoyHeadBang.PausePose(model, c, dt, eye)
		return
	end

	local prev, cycle = c.t, c.cycle
	c.t += dt * c.speed * c.beat
	for _, th in c.thuds do -- 머리가 닿는 순간을 지났는지(되풀이 경계 포함)
		local crossed = (prev < th and c.t >= th) or (c.t - cycle >= th and prev - cycle < th)
		if not crossed then
			continue
		end
		onThud(s.played)
		s.played += 1
		c.beat = random:NextNumber(BEAT_MIN, BEAT_MAX) -- 다음 박기까지의 박자
		if c.stopping then
			s.stopped, c.holdAt = true, th
			ClipPlayer.Sample(model, c.clip, th)
			if c.watchedToEnd and not s.scared then
				s.scared = true
				onEnd()
			end
			return
		end
		if not c.pauseDone and s.played >= c.pauseAfter and not s.scared then
			c.pauseDone = true
			c.pauseUntil = s.t + random:NextNumber(PAUSE_MIN, PAUSE_MAX)
			c.pauseAt = math.min(th + 0.14, cycle - 0.02) -- 머리가 막 들리는 자세
		end
	end
	if s.t < c.pauseUntil then
		BoyHeadBang.PausePose(model, c, dt, eye)
		return
	end
	if c.t >= cycle then
		c.t -= cycle
	end
	BoyHeadBang.BangPose(model, c, dt, eye)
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
			clip = BoyHeadBang.ClipState(model), stopped = false,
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

-- 덮친 뒤 사라진 소년은 더 박지 않는다(유니티는 대역을 지운다). 모델은 서버가 거둘 때까지 남아 있어 다시 시작하지 않게 표시만 한다.
function BoyHeadBang.Stop(model)
	local s = active[model]
	if s then
		s.gone = true
	end
end

-- 뼈의 자리. 상자 대역이면 머리 높이로 어림한다.
local function headOf(model, name)
	local bone = StandInModel.Bone(model, name)
	if bone then
		return bone.TransformedWorldCFrame.Position
	end
	local body = model.PrimaryPart
	return body.CFrame * Vector3.new(0, body.Size.Y / 2 - S(HEAD_BELOW_TOP), 0)
end

local function thud(model, index, camera, speed)
	local at = headOf(model, "Neck")
	if playAt then
		playAt(SOUND, at)
	end
	if index == 0 then
		EncounterImpact.PlayTier(EncounterImpact.Tier.Strong)
	end
	local d = UnityFrame.ToMeters((camera.CFrame.Position - at).Magnitude)
	local deg = BoyHeadBang.JoltFor(d, speed)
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
		if s.gone then
			continue
		end
		s.t += dt
		local seen = false
		if not s.scared and not s.stopped then
			seen = watched(headOf(model, "Head"))
			if seen then
				s.lastSeenAt = s.t
				s.watchRun += dt
			elseif s.t - s.lastSeenAt > WATCH_GAP then
				s.watchRun = 0
			end
			if s.watchRun >= BoyHeadBang.WatchToScare then
				s.scared = true
				if s.clip then
					s.stopped, s.clip.holdAt = true, s.clip.t
				end
				onWatched(model)
			end
		end
		if s.clip then
			BoyHeadBang.PlayClip(model, s, dt, seen, camera.CFrame.Position, function(index)
				thud(model, index, camera, s.clip.speed)
			end, function()
				onWatched(model)
			end)
			continue
		end
		local a, index, hit = BoyHeadBang.Angle(s.t, s.untilGone, s.scared)
		model:PivotTo(s.hinge * CFrame.Angles(-math.rad(a), 0, 0) * s.hinge:Inverse() * s.base)
		if index and hit and s.played <= index then
			s.played = index + 1
			thud(model, index, camera, 1)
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
