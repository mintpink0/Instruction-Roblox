--[[
	HallFigure — 복도 끝 모형의 목 꺾임(내 화면에만). 정본: HallFigure.cs LateUpdate.
	오래 바라봤는지는 서버가 센다(FixedMobStare → "neck"). 꺾인 뒤에는 눈을 떼도 카메라를 계속 따라 본다.
	모형을 지우면(새 밤·재시작) 끝난다 — 다시 선 모형은 쉬는 자세다. 뼈가 없는 상자 대역이면 아무것도 하지 않는다.
]]

local StandInModel = require(script.Parent.StandInModel)

local HallFigure = {}

-- 유니티 상수(HallFigure.cs)
HallFigure.NeckTurnSeconds = 0.45
HallFigure.NeckMaxYaw = 130
HallFigure.NeckMaxPitch = 35
HallFigure.NeckShare = 0.35
HallFigure.NeckSoundKey = "model.neck"
local H = HallFigure

local current -- { model, t = 꺾이기 시작한 뒤 초 }

-- 꺾이기 시작한 뒤 t초의 자세. 좌우·위아래 각도(유니티 부호, 도)를 돌려준다.
function HallFigure.Pose(model, eye, t)
	local k = math.clamp(t / H.NeckTurnSeconds, 0, 1)
	local w = k * k * (3 - 2 * k)
	StandInModel.SetBone(model, "neck", CFrame.identity)
	StandInModel.SetBone(model, "head", CFrame.identity)
	local body = model.PrimaryPart.CFrame
	local to = (eye - StandInModel.Bone(model, "head").TransformedWorldCFrame.Position).Unit
	local yaw = math.clamp(math.deg(math.atan2(to:Dot(body.RightVector), to:Dot(body.LookVector))), -H.NeckMaxYaw, H.NeckMaxYaw)
	local pitch = math.clamp(-math.deg(math.asin(math.clamp(to:Dot(body.UpVector), -1, 1))), -H.NeckMaxPitch, H.NeckMaxPitch)
	local turn = StandInModel.AxisTurn(body.UpVector, yaw * w) * StandInModel.AxisTurn(body.RightVector, pitch * w)
	local share = CFrame.identity:Lerp(turn, H.NeckShare)
	StandInModel.TurnBone(model, "neck", share)
	StandInModel.TurnBone(model, "head", turn * share:Inverse()) -- 목이 이미 돌린 몫을 뺀다(유니티는 머리의 세계 회전을 통째로 넣는다)
	return yaw, pitch
end

-- 목이 꺾이기 시작한다. playAt = (소리 키, 위치).
function HallFigure.Turn(model, playAt)
	local head = StandInModel.Bone(model, "head")
	if not head or (current and current.model == model) then
		return
	end
	current = { model = model, t = 0 }
	playAt(H.NeckSoundKey, head.TransformedWorldCFrame.Position)
end

function HallFigure.Update(camera, dt)
	if not current then
		return
	end
	if not current.model.Parent then
		current = nil
		return
	end
	H.Pose(current.model, camera.CFrame.Position, current.t)
	current.t += dt
end

function HallFigure.Clear()
	current = nil
end

return HallFigure
