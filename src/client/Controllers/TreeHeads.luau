--[[
	TreeHeads — 인체 나무의 흔들림(mob.tree.loop)과, 나무에 박힌 얼굴 일곱(이름이 _Head로 끝나는 뼈)의 고개 돌림(내 화면에만). 정본: TreeHeads.cs.
	얼굴마다 다른 빠르기·늦음으로 하나씩 돌아본다. 켜고 끄는 것은 HumanTree가 Watch로 한다(HumanTreeGrowth.Tick). 뼈가 없는 상자 대역이면 아무것도 하지 않는다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UnityFrame = require(ReplicatedStorage:WaitForChild("Shared").UnityFrame)
local StandInModel = require(script.Parent.StandInModel)
local ClipPlayer = require(script.Parent.ClipPlayer)

local TreeHeads = {}

-- 유니티 상수(TreeHeads.cs)
TreeHeads.MaxYaw = 70
TreeHeads.MaxPitch = 35
TreeHeads.Range = 14
TreeHeads.MaxDelay = 1.8
TreeHeads.ReturnSpeed = 30
local H = TreeHeads

local AXES = { Vector3.zAxis, -Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis }

local random = Random.new()
local states = setmetatable({}, { __mode = "k" }) -- model -> { watching, watchFor, heads = { { name, face(뼈 기준 얼굴 방향), yaw, pitch(유니티 부호, 도), speed, delay } } }

local function flatten(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function moveTowards(from, to, step)
	return from + math.clamp(to - from, -step, step)
end

-- TreeHeads.FaceAxis: 뼈의 축 중 수평으로 나무 정면에 가장 가까운 것 = 그 얼굴이 보는 쪽.
local function faceAxis(frame, front)
	local best, bestDot = AXES[1], -math.huge
	for _, axis in AXES do
		local w = flatten(frame:VectorToWorldSpace(axis))
		if w.Magnitude >= 0.01 and w.Unit:Dot(front) > bestDot then
			best, bestDot = axis, w.Unit:Dot(front)
		end
	end
	return best
end

-- TreeHeads.LateUpdate. ClipPlayer가 매 프레임 바탕부터 다시 놓으므로 더한 회전은 쌓이지 않는다.
local function turn(model, dt, camera)
	local s = states[model]
	local eye, body = camera.CFrame.Position, model.PrimaryPart.CFrame
	local watch = s.watching and UnityFrame.ToMeters(flatten(eye - body.Position).Magnitude) <= H.Range
	s.watchFor = watch and s.watchFor + dt or 0
	for _, h in s.heads do
		local looking = watch and s.watchFor >= h.delay
		if not looking and h.yaw == 0 and h.pitch == 0 then
			continue
		end
		local frame = StandInModel.Bone(model, h.name).TransformedWorldCFrame
		local face = frame:VectorToWorldSpace(h.face)
		local flat = flatten(face)
		flat = if flat.Magnitude < 0.01 then body.LookVector else flat.Unit
		local right = flat:Cross(Vector3.yAxis)
		local wantYaw, wantPitch, rate = 0, 0, H.ReturnSpeed
		if looking then
			rate = h.speed
			local to = eye - frame.Position
			local away = flatten(to)
			if UnityFrame.ToMeters(away.Magnitude) > 0.1 then
				wantYaw = math.clamp(math.deg(math.atan2(away:Dot(right), away:Dot(flat))), -H.MaxYaw, H.MaxYaw)
				wantPitch = math.clamp(math.deg(math.asin(math.clamp(face.Y, -1, 1)) - math.atan2(to.Y, away.Magnitude)), -H.MaxPitch, H.MaxPitch)
			end
		end
		h.yaw = moveTowards(h.yaw, wantYaw, rate * dt)
		h.pitch = moveTowards(h.pitch, wantPitch, rate * dt)
		local yaw = StandInModel.AxisTurn(Vector3.yAxis, h.yaw)
		StandInModel.TurnBone(model, h.name, StandInModel.AxisTurn(yaw * right, h.pitch) * yaw)
	end
end

-- 막 심은 나무에 붙인다. 상태를 돌려준다(검수용).
function TreeHeads.Attach(model)
	local front = flatten(model.PrimaryPart.CFrame.LookVector).Unit
	local heads = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") and d.Name:match("_Head$") then
			table.insert(heads, {
				name = d.Name, face = faceAxis(d.TransformedWorldCFrame, front), yaw = 0, pitch = 0,
				speed = random:NextNumber(35, 80), delay = random:NextNumber(0, H.MaxDelay),
			})
		end
	end
	if #heads == 0 then
		return nil
	end
	states[model] = { watching = false, watchFor = 0, heads = heads }
	ClipPlayer.Play(model, (ClipPlayer.Clip("mob.tree", "Loop")))
	ClipPlayer.SetLayer(model, "head", turn)
	return states[model]
end

function TreeHeads.Watch(model, on)
	if states[model] then
		states[model].watching = on
	end
end

return TreeHeads
