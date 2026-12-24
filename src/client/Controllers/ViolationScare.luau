--[[
	ViolationScare — 위반 놀람·넘어짐(내 화면에만). 정본: ViolationScare.cs(+ ScareFace.cs의 시간·시야각 값).
	Play: 입력을 막고 원래 몹을 숨기는 그 순간 놀람 모델이 그 자리에서 눈앞으로 덮쳐 와 화면을 채우고 흔들린다 →
	      그 자리로 물러나 원래 몹으로 바뀌어 도망(onFlee) → 플레이어가 넘어졌다 일어난다.
	Knockdown: 얼굴 없이 넘어졌다 일어나기만(모형 급습이 몸을 뚫고 지나감 — 뒤로 나자빠짐).
	한 번에 하나만. 판정·축에는 아무것도 하지 않는다.
	임시: 놀람 모델 = 대역(StandInModel, 없으면 상자) · 손전등 죽이기·빛·심도는 미이식.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UnityFrame = require(Shared.UnityFrame)
local ClientState = require(Shared.ClientState)
local CameraController = require(script.Parent.CameraController)
local BodyMeter = require(script.Parent.BodyMeter)
local StandInModel = require(script.Parent.StandInModel)
local ClipPlayer = require(script.Parent.ClipPlayer)

local S = UnityFrame.ToStuds

local ViolationScare = {}

-- 유니티 상수(ViolationScare.cs · ScareFace.cs)
local FACE_DISTANCE = 0.34 -- FaceDistance(m)
local FACE_SECONDS = 0.6 -- FaceSeconds
local FACE_SHAKE_DEGREES = 2.5 -- FaceShakeDegrees
local PULL_BACK_SECONDS = 0.15 -- PullBackSeconds
local FALL_SECONDS = 0.38 -- FallSeconds
local DOWN_SECONDS = 1 -- DownSeconds
local RISE_SECONDS = 0.75 -- RiseSeconds
local EYE_ABOVE_FLOOR_DOWN = 0.35 -- EyeAboveFloorDown(m)
local FALL_ROLL_DEGREES = 28 -- FallRollDegrees
local FALL_PITCH_UP_DEGREES = 18 -- FallPitchUpDegrees
local BLACK_DOWN_SECONDS = 1.6 -- BlackDownSeconds
local BACKWARD_PITCH_UP_DEGREES = 38 -- BackwardPitchUpDegrees
local LUNGE_SECONDS = 0.13 -- ScareFace.LungeSeconds
local SETTLE_SECONDS = 0.14 -- ScareFace.SettleSeconds
local OVERSHOOT = 0.62 -- ScareFace.Overshoot
local CREEP = 0.86 -- ScareFace.Creep
local TILT_DEGREES = 7 -- ScareFace.TiltDegrees
local STARE_WEIGHT = 0.85 -- ScareFace.Stare.Weight
local FOV_PUNCH, FOV_HOLD = 16, 7 -- ScareFace.FovPunch · FovHold
local STINGER_SOUND = "stinger.strong" -- StingerSound
local GASP_SOUND = "capture.gasp"
local FALL_BREATH_SOUND = "scare.breath" -- FallBreathSound
local FALL_JOLT_DEGREES = 3 -- 바닥에 닿는 순간 툭(BodyMeter.Jolt)
local OFFSET = "ViolationScare"

local player = Players.LocalPlayer
local random = Random.new()
local buildStandIn, playAt -- Init에서
local black

ViolationScare.Busy = false
local scareMob -- 지금 놀람 연출 중인 몹(Holds)

-- 83차: 놀람 연출이 숨겨 둔 동안은 「안 보임」이 아니다(UnseenDespawn).
function ViolationScare.Holds(model)
	return ViolationScare.Busy and model ~= nil and scareMob == model
end

function ViolationScare.Init(build, play)
	buildStandIn, playAt = build, play
	local gui = Instance.new("ScreenGui")
	gui.Name = "ViolationScareBlack"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 460 -- 붙잡힘 화면(500) 아래
	gui.ResetOnSpawn = false
	black = Instance.new("Frame")
	black.Size = UDim2.fromScale(1, 1)
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BackgroundTransparency = 1
	black.BorderSizePixel = 0
	black.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end

-- 일어서며 눈 뜨기 — 반쯤 떴다(0.35) 한 번 감겼다(0.85) 다 뜬다. 0~1 진행에 대한 검은 판 불투명도.
function ViolationScare.EyesOpen(u)
	u = math.clamp(u, 0, 1)
	if u < 0.3 then
		return 1 + (0.35 - 1) * (u / 0.3)
	elseif u < 0.45 then
		return 0.35 + (0.85 - 0.35) * ((u - 0.3) / 0.15)
	end
	return 0.85 * (1 - (u - 0.45) / 0.55)
end

local function setBlack(a)
	if black then
		black.BackgroundTransparency = 1 - math.clamp(a, 0, 1)
	end
end

local function frame()
	return RunService.RenderStepped:Wait()
end

local function smoothStep(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function floorY(eye)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("DirectionLocal") }
	local r = workspace:Raycast(eye, Vector3.new(0, -S(4), 0), params)
	return r and r.Position.Y or eye.Y - S(1.9)
end

local function setOffset(shift, rot)
	CameraController.Offsets[OFFSET] = { Shift = shift, Rotation = rot }
end

-- 넘어졌다 일어난다 — 눈높이를 바닥 가까이로 떨어뜨리며 옆으로(뒤로) 기울고, 툭·헉 소리, 잠시 뒤 일어나 원래 자세로.
-- blackout이면 쓰러지며 검게 감기고 누운 동안 검다가 일어서며 눈을 뜬다. onBlack은 다 검어진 다음 프레임에.
local function fallAndRise(blackout, backward, onBlack)
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local drop = math.max(0, eye.Y - floorY(eye) - S(EYE_ABOVE_FLOOR_DOWN))
	local side = random:NextNumber() < 0.5 and -1 or 1
	-- 유니티 Euler(−x) = 위를 봄 → Roblox Angles(+x)
	local lying = backward and CFrame.Angles(math.rad(BACKWARD_PITCH_UP_DEGREES), 0, math.rad(FALL_ROLL_DEGREES * 0.35 * side))
		or CFrame.Angles(math.rad(FALL_PITCH_UP_DEGREES), 0, math.rad(FALL_ROLL_DEGREES * side))
	local t = 0
	while t < FALL_SECONDS do
		t += frame()
		local k = math.clamp(t / FALL_SECONDS, 0, 1)
		k *= k
		setOffset(Vector3.new(0, -drop * k, 0), CFrame.identity:Lerp(lying, k))
		if blackout then
			setBlack((k - 0.4) / 0.6)
		end
	end
	BodyMeter.Jolt(FALL_JOLT_DEGREES)
	playAt(GASP_SOUND, camera.CFrame.Position)
	playAt(FALL_BREATH_SOUND, camera.CFrame.Position)
	if blackout then
		setBlack(1)
	end
	if onBlack then
		frame()
		local ok, err = pcall(onBlack)
		if not ok then
			warn("[놀람] " .. tostring(err))
		end
	end
	task.wait(blackout and BLACK_DOWN_SECONDS or DOWN_SECONDS)
	t = 0
	while t < RISE_SECONDS do
		t += frame()
		local u = t / RISE_SECONDS
		local k = smoothStep(u)
		setOffset(Vector3.new(0, -drop * (1 - k), 0), lying:Lerp(CFrame.identity, k))
		if blackout then
			setBlack(ViolationScare.EyesOpen(u))
		end
	end
	CameraController.Offsets[OFFSET] = nil
	setBlack(0)
end

local function begin()
	ViolationScare.Busy = true
	ClientState.Set("Cutscene", true) -- 입력 잠금(FPController 끔)
end

local function finish()
	CameraController.Offsets[OFFSET] = nil
	setBlack(0)
	ClientState.Set("Cutscene", false)
	scareMob = nil
	ViolationScare.Busy = false
end

-- 얼굴 없이 넘어졌다 일어나기만. 다른 놀람 중이면 false.
function ViolationScare.Knockdown(sourceId, backward, blackout)
	if ViolationScare.Busy or not playAt then
		return false
	end
	begin()
	print("[놀람] 넘어짐 — " .. tostring(sourceId))
	task.spawn(function()
		local ok, err = pcall(fallAndRise, blackout == true, backward == true, nil)
		if not ok then
			warn("[놀람] " .. tostring(err))
		end
		finish()
	end)
	return true
end

-- 놀람 모델을 원래 몹 자리(w=0)와 눈앞 distance m(w=1) 사이에 둔다. 몸 윗부분(얼굴)이 시선 위에 온다.
local function pose(face, home, distance, tiltDeg, jitter, w)
	local camera = workspace.CurrentCamera
	local cf = camera.CFrame
	local body = face.PrimaryPart
	local headDrop = body.Size.Y / 2 - S(0.15) -- 몸 가운데에서 얼굴까지
	local toCam = CFrame.lookAlong(cf.Position + cf.LookVector * S(distance), -cf.LookVector)
		* CFrame.Angles(0, 0, math.rad(tiltDeg)) * CFrame.new(jitter) * CFrame.new(0, -headDrop, 0)
	face:PivotTo(home:Lerp(toCam, w))
end

-- 놀람 얼굴의 머리를 카메라 쪽으로(ScareFace.Stare.Apply): 몸 앞을 보던 방향이 카메라를 보게 STARE_WEIGHT만큼 돌린다. 막 세운(바탕 자세) 모델에 붙인다.
function ViolationScare.Stare(model)
	local head = StandInModel.Bone(model, "Head")
	if not head then
		return
	end
	local axis = head.TransformedWorldCFrame:VectorToObjectSpace(model.PrimaryPart.CFrame.LookVector)
	ClipPlayer.SetLayer(model, "head", function(_, _, camera)
		local at = head.TransformedWorldCFrame
		local face, to = at:VectorToWorldSpace(axis), camera.CFrame.Position - at.Position
		local around = face:Cross(to)
		if around.Magnitude > 1e-4 then
			StandInModel.TurnBone(model, "Head", CFrame.fromAxisAngle(around.Unit, math.atan2(around.Magnitude, face:Dot(to)) * STARE_WEIGHT))
		end
	end)
end

-- mob(대역 모델)의 놀람 연출. faceStandIn = 놀람 모델 대역. 시작하지 못하면 false.
function ViolationScare.Play(mob, faceStandIn, mobId, onFlee, blackoutWhileDown)
	if ViolationScare.Busy or not mob or not mob.Parent or not buildStandIn then
		return false
	end
	begin()
	scareMob = mob
	print("[놀람] 위반 놀람 — " .. tostring(mobId))
	task.spawn(function()
		local camera = workspace.CurrentCamera
		local fov0 = camera.FieldOfView
		local hidden = {}
		StandInModel.SetHidden(mob, true, hidden)
		local home = mob:GetPivot()
		local face = buildStandIn(faceStandIn, home * CFrame.new(0, -mob.PrimaryPart.Size.Y / 2, 0))
		face.Name = "놀람 얼굴 · " .. faceStandIn
		ViolationScare.Stare(face)
		local faceHome = face:GetPivot()
		playAt(STINGER_SOUND, camera.CFrame.Position + camera.CFrame.LookVector * S(0.4))
		BodyMeter.Startle()

		local ok, err = pcall(function()
			local hold0 = math.max(0.1, FACE_SECONDS - LUNGE_SECONDS - SETTLE_SECONDS)
			local total = LUNGE_SECONDS + SETTLE_SECONDS + hold0
			local tiltSign = random:NextNumber() < 0.5 and -1 or 1
			local t = 0
			while t < total do
				t += frame()
				StandInModel.SetHidden(mob, true, hidden)
				local punch, hold, shakeK = 0, 0, 0
				if t < LUNGE_SECONDS then
					local u = t / LUNGE_SECONDS
					pose(face, faceHome, FACE_DISTANCE * OVERSHOOT, 0, Vector3.zero, u * u * u) -- 점점 빨라지며 날아와 파고든다
				elseif t < LUNGE_SECONDS + SETTLE_SECONDS then
					local u = (t - LUNGE_SECONDS) / SETTLE_SECONDS
					local back = 1 + 2.2 * (u - 1) ^ 3 + 1.2 * (u - 1) ^ 2 -- 튕기듯(ease-out back)
					pose(face, faceHome, FACE_DISTANCE * (OVERSHOOT + (1 - OVERSHOOT) * back), 0, Vector3.zero, 1)
					punch, hold, shakeK = 1 - u, u, 1
				else
					local u = math.clamp((t - LUNGE_SECONDS - SETTLE_SECONDS) / hold0, 0, 1)
					local d = FACE_DISTANCE * (1 + (CREEP - 1) * smoothStep(u)) -- 머무는 동안 조금씩 더 다가온다
					local tilt = tiltSign * math.sin(u * math.pi * 0.6) * TILT_DEGREES
					local jitter = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), 0) * S(0.004)
					pose(face, faceHome, d, tilt, jitter, 1)
					hold, shakeK = 1, 1 - 0.5 * u
				end
				camera.FieldOfView = fov0 + FOV_HOLD * hold + (FOV_PUNCH - FOV_HOLD) * punch
				if shakeK > 0 then
					local k = shakeK * (0.6 + 0.8 * punch)
					local r = function()
						return random:NextNumber(-1, 1) * FACE_SHAKE_DEGREES * k
					end
					-- 움찔 — 고개가 뒤로 젖혀진다(위를 봄) + 흔들림
					setOffset(Vector3.zero, CFrame.Angles(math.rad(2.5 * math.max(punch, hold * 0.5)), 0, 0)
						* CFrame.Angles(math.rad(r()), math.rad(r()), math.rad(r() * 0.6)))
				end
			end

			-- 놀람 모델이 원래 자리로 물러난다
			t = 0
			while t < PULL_BACK_SECONDS do
				t += frame()
				local w = 1 - smoothStep(t / PULL_BACK_SECONDS)
				pose(face, faceHome, FACE_DISTANCE, 0, Vector3.zero, w)
				camera.FieldOfView = fov0 + FOV_HOLD * w
				local o = CameraController.Offsets[OFFSET]
				setOffset(Vector3.zero, CFrame.identity:Lerp(o and o.Rotation or CFrame.identity, w))
				StandInModel.SetHidden(mob, true, hidden)
			end
			camera.FieldOfView = fov0
			CameraController.Offsets[OFFSET] = nil
		end)
		camera.FieldOfView = fov0
		if not ok then
			warn("[놀람] " .. tostring(err))
		end

		local released = false
		local function release()
			if released then
				return
			end
			released = true
			face:Destroy()
			if mob.Parent then
				StandInModel.SetHidden(mob, false, hidden)
			end
			if onFlee then
				local fine, e = pcall(onFlee)
				if not fine then
					warn("[놀람] " .. tostring(e))
				end
			end
		end
		-- 암전이면 물러난 놀람 모델이 선 채로 쓰러짐을 지켜보다가, 화면이 다 검어진 동안 사라진다.
		if not blackoutWhileDown then
			release()
		end
		local fine, e = pcall(fallAndRise, blackoutWhileDown == true, false, blackoutWhileDown and release or nil)
		if not fine then
			warn("[놀람] " .. tostring(e))
		end
		release()
		finish()
	end)
	return true
end

return ViolationScare
