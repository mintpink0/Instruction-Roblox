--[[
	ProceduralIdle — 서 있거나 앉은 대역의 숨과 흔들림(내 화면에만). 정본: ProceduralIdle.cs + 유니티 애니메이터의 기본 상태 Loop.
	Attach가 대역을 세울 때 한 번: Loop가 있는 대역은 Loop를 틀고, 노란 얼굴·창밖 얼굴·앉은 소년은 그 위에 숨·무게 옮김·머리 흔들림을 덧붙인다(ClipPlayer의 breath 자리).
	걷기 클립으로 바뀌면 쉬고, 머리 박기가 시작하면 ClipPlayer.Stop으로 끝난다. 뼈가 없는 상자 대역이면 아무것도 하지 않는다.
]]

local ClipPlayer = require(script.Parent.ClipPlayer)
local StandInModel = require(script.Parent.StandInModel)

local ProceduralIdle = {}

local SEATED = { ["mob.duck"] = false, ["mob.windowman"] = false, ["mob.boy"] = true } -- 숨을 덧붙이는 대역(AttachFor) → 앉았는가

local random = Random.new()

-- 유니티 Mathf.PerlinNoise(0~1).
local function perlin(x, y)
	return (math.noise(x, y) + 0.69) / 1.483
end

-- 가끔 고치는 자세(CurrentShift). X = 옆으로 갸웃, Y = 위아래.
local function shiftAt(s)
	local k = math.clamp((s.t - s.shiftFrom) / math.max(0.05, s.shiftDur), 0, 1)
	return s.shiftPrev:Lerp(s.shift, k * k * (3 - 2 * k))
end

local function newState(seated)
	return {
		seated = seated, t = 0, seed = random:NextNumber(0, 100), period = random:NextNumber(3.8, 4.6),
		nextShift = random:NextNumber(4, 9), shiftFrom = -99, shiftDur = 1, shift = Vector2.zero, shiftPrev = Vector2.zero,
	}
end

-- 지금 자세 위에 s.t 때의 숨·흔들림을 덧붙인다(ProceduralIdle.LateUpdate). 각도는 유니티 부호(도).
local function breathe(model, s)
	local body = model.PrimaryPart.CFrame
	local right, up, fwd = body.RightVector, body.UpVector, body.LookVector
	local function rotate(bone, axis, degrees)
		StandInModel.TurnBone(model, bone, StandInModel.AxisTurn(axis, degrees))
	end
	local seated, t, seed = s.seated, s.t, s.seed

	-- 숨: 들숨이 날숨보다 조금 짧다. -1(내쉼) ~ 1(들이쉼)
	local phase = (t / s.period + seed) % 1
	local breath = 2 * (if phase < 0.42 then math.sin(phase / 0.42 * math.pi / 2) else math.cos((phase - 0.42) / 0.58 * math.pi / 2)) - 1
	local chest = if seated then 1 else 1.3
	local clavicle = if seated then 0.8 else 1.3
	local arm = if seated then 0.3 else 0.9
	rotate("Spine", right, -breath * chest * 0.45)
	rotate("Chest", right, -breath * chest)
	rotate("Neck", right, breath * chest * 0.5) -- 고개는 제자리에 남게 되돌림
	rotate("Clavicle.L", fwd, breath * clavicle)
	rotate("Clavicle.R", fwd, -breath * clavicle)
	rotate("UpperArm.L", fwd, -breath * arm)
	rotate("UpperArm.R", fwd, breath * arm)

	if not seated then -- 무게를 아주 천천히 옮긴다
		local sway = math.sin(t * 0.6 + seed) * 0.7 + (perlin(seed, t * 0.15) - 0.5) * 0.8
		rotate("Pelvis", fwd, sway)
		rotate("Spine", fwd, -sway * 0.6)
	end

	-- 머리: 느린 흔들림
	local speed = if seated then 0.09 else 0.16
	local yaw = (perlin(seed + 3.1, t * speed) - 0.5) * 2 * (if seated then 1.3 else 2.6)
	local pitch = (perlin(seed + 7.7, t * speed) - 0.5) * 2 * (if seated then 0.9 else 1.6)

	-- 가끔: 서 있으면 고개를 갸웃, 앉아 있으면 아주 작게 고쳐 앉는다
	if t >= s.nextShift then
		s.shiftPrev = shiftAt(s)
		s.shift = if seated
			then Vector2.new(random:NextNumber(-1.2, 1.2), random:NextNumber(-1, 1))
			else Vector2.new(random:NextNumber(-4, 4), random:NextNumber(-2.5, 2.5))
		s.shiftFrom = t
		s.shiftDur = if seated then random:NextNumber(0.9, 1.4) else random:NextNumber(0.35, 0.6)
		s.nextShift = t + (if seated then random:NextNumber(9, 18) else random:NextNumber(6, 13))
	end
	local shift = shiftAt(s)
	rotate("Head", up, yaw)
	rotate("Head", right, pitch + shift.Y)
	rotate("Head", fwd, shift.X)
	if seated then
		rotate("Spine", fwd, shift.X * 0.4)
	end
end

-- 막 세운 대역에 붙인다. 숨을 덧붙이는 대역이면 그 상태를 돌려준다(검수용).
function ProceduralIdle.Attach(model, standIn)
	if not StandInModel.Bone(model, "Head") then
		return nil
	end
	local loop = ClipPlayer.Clip(standIn, "Loop")
	if loop and ClipPlayer.Clip(standIn, "Walk") then -- Walk가 없는 옆걸음 소녀는 Loop가 걸음이다(DirectionWalker)
		ClipPlayer.Play(model, loop)
	end
	if SEATED[standIn] == nil then
		return nil
	end
	local s = newState(SEATED[standIn])
	ClipPlayer.SetLayer(model, "breath", function(_, dt)
		s.t += dt
		if ClipPlayer.Playing(model).clip == loop then -- 걷는 동안은 쉰다(Resting)
			breathe(model, s)
		end
	end)
	return s
end

return ProceduralIdle
