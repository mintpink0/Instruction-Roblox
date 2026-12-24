--[[
	DoorDuck — 문 여는 노란 얼굴·창밖 얼굴의 고개 돌림(내 화면에만). 정본: DoorDuck.cs LateUpdate.
	몸은 그대로 두고 목·머리만 카메라를 따라 돈다. 달아나기 시작하면 고개를 빠르게 푼다.
	문 안으로 몇 걸음(StepIn)은 유니티에서도 부르는 곳이 없어 옮기지 않았다. 뼈가 없는 상자 대역이면 아무것도 하지 않는다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UnityFrame = require(ReplicatedStorage:WaitForChild("Shared").UnityFrame)
local StandInModel = require(script.Parent.StandInModel)
local ClipPlayer = require(script.Parent.ClipPlayer)
local ViolationScare = require(script.Parent.ViolationScare)

local DoorDuck = {}

-- 유니티 상수(DoorDuck.cs)
DoorDuck.TurnDegreesPerSecond = 140
DoorDuck.MaxYaw = 85
DoorDuck.MaxPitch = 30
DoorDuck.NeckShare = 0.4
DoorDuck.UnwindDegreesPerSecond = 400
local D = DoorDuck

local states = setmetatable({}, { __mode = "k" }) -- model -> { yaw, pitch(유니티 부호, 도), leaving }

local function moveTowards(from, to, step)
	return from + math.clamp(to - from, -step, step)
end

local function turn(model, dt, camera)
	if ViolationScare.Holds(model) then
		return
	end
	local s = states[model]
	local body = model.PrimaryPart.CFrame
	local wantYaw, wantPitch, rate = 0, 0, D.UnwindDegreesPerSecond
	if not s.leaving then
		rate = D.TurnDegreesPerSecond
		local to = camera.CFrame.Position - StandInModel.Bone(model, "Head").TransformedWorldCFrame.Position
		local flat = Vector3.new(to.X, 0, to.Z)
		if UnityFrame.ToMeters(flat.Magnitude) > 0.1 then
			wantYaw = math.clamp(math.deg(math.atan2(flat:Dot(body.RightVector), flat:Dot(body.LookVector))), -D.MaxYaw, D.MaxYaw)
			wantPitch = math.clamp(-math.deg(math.atan2(to.Y, flat.Magnitude)), -D.MaxPitch, D.MaxPitch)
		end
	end
	s.yaw = moveTowards(s.yaw, wantYaw, rate * dt)
	s.pitch = moveTowards(s.pitch, wantPitch, rate * dt)
	for i, share in { D.NeckShare, 1 - D.NeckShare } do -- 목 먼저, 그 위에 머리
		local yaw = StandInModel.AxisTurn(Vector3.yAxis, s.yaw * share)
		StandInModel.TurnBone(model, i == 1 and "Neck" or "Head", StandInModel.AxisTurn(yaw * body.RightVector, s.pitch * share) * yaw)
	end
end

function DoorDuck.Attach(model)
	if not StandInModel.Bone(model, "Head") then
		return
	end
	states[model] = { yaw = 0, pitch = 0, leaving = false }
	ClipPlayer.SetLayer(model, "head", turn)
end

-- 달아나기 시작(StandInExit.Leaving).
function DoorDuck.Leave(model)
	if states[model] then
		states[model].leaving = true
	end
end

-- 지금 돌린 각(좌우, 위아래). 검수용.
function DoorDuck.Angles(model)
	local s = states[model]
	if s then
		return s.yaw, s.pitch
	end
	return nil
end

return DoorDuck
