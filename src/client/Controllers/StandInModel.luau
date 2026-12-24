--[[
	StandInModel — 대역에 올린 모델을 붙인다. ReplicatedStorage.StandInModels에 모델이 없으면 아무것도 하지 않는다(상자 대역 그대로).
	Body(PrimaryPart)는 보이지 않는 이동용 파트로 남고, 모델의 MeshPart는 Body에 Weld로 붙어 따라다닌다. 판정·움직임은 계속 Body만 본다.
	대역을 숨기는 것도 여기 함수로만 한다(MeshPart가 여러 개인 모델이 있다).
	템플릿 = 올린 모델 그대로(앞 = MeshPart의 -Z). 프리팹 원점은 StandInModelInfo의 상자 중심으로 되찾는다.
	메시가 여러 개인 모델은 업로드 때 투명한 RootPart(뼈의 부모)와 Motor6D가 생긴다. 크기·앞은 MeshPart로만 재고, Motor6D에 매달린 메시는 RootPart를 따라가게 둔다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Info = require(ReplicatedStorage:WaitForChild("Shared").StandInModelInfo)

local SIZE_TOLERANCE = 0.05 -- 올린 모델의 상자가 GLB와 이만큼(비율) 넘게 다르면 알린다

local StandInModel = {}
StandInModel.StoreName = "StandInModels" -- 시험은 다른 이름의 폴더를 쓴다

local visuals = setmetatable({}, { __mode = "k" }) -- 대역 모델 -> { root, base, box, joints = { { weld, rel } }, scale }

local function templateFor(standIn)
	local store = ReplicatedStorage:FindFirstChild(StandInModel.StoreName)
	local shared = Info.Alias[standIn]
	return store and shared and (store:FindFirstChild(standIn) or store:FindFirstChild(shared)), Info.Box[shared]
end

-- 메시들을 감싸는 상자의 가운데(방향 = 첫 메시)와 크기.
local function boundsOf(meshes)
	local frame = meshes[1].CFrame
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, m in meshes do
		local rel = frame:ToObjectSpace(m.CFrame)
		local h = m.Size / 2
		local r, u, b = rel.RightVector * h.X, rel.UpVector * h.Y, rel.LookVector * h.Z
		local reach = r:Abs() + u:Abs() + b:Abs()
		lo, hi = lo:Min(rel.Position - reach), hi:Max(rel.Position + reach)
	end
	return frame * CFrame.new((lo + hi) / 2), hi - lo
end

-- 모델의 배율을 맞추고, 프리팹 원점이 Body 기준 origin에 오게 둔다. 모델이 없는 대역이면 아무것도 안 한다.
function StandInModel.Fit(model, scale, origin)
	local v = visuals[model]
	if not v or v.scale == scale then
		return
	end
	v.scale = scale
	local body = model.PrimaryPart
	local at = body.CFrame
	v.root:ScaleTo(v.base * scale) -- 붙은 파트를 옮기면 Body까지 끌려갈 수 있어 자리를 되돌린다
	body.CFrame = at
	local center = origin * CFrame.new(v.box.Center * scale)
	for _, j in v.joints do
		j.weld.C0 = center * (j.rel.Rotation + j.rel.Position * scale)
	end
end

-- standIn의 모델이 있으면 붙이고 true. origin = Body 기준 프리팹 원점.
function StandInModel.Attach(model, standIn, scale, origin)
	local template, box = templateFor(standIn)
	if not template then
		return false
	end
	local root = template:Clone()
	local parts, meshes, hung = {}, {}, {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			if d:IsA("MeshPart") then
				table.insert(meshes, d)
			end
		elseif d:IsA("Motor6D") and d.Part0 and d.Part1 then
			hung[d.Part1] = true
		end
	end
	if #meshes == 0 then
		meshes = parts -- 메시 없이 파트로만 된 모델(시험용 템플릿)
	end
	if #meshes == 0 then
		warn("[대역 모델] 파트 없음 — 상자로 대신함: " .. standIn)
		root:Destroy()
		return false
	end
	local center, size = boundsOf(meshes)
	if (size - box.Size).Magnitude > box.Size.Magnitude * SIZE_TOLERANCE then
		warn(("[대역 모델] %s 크기가 GLB와 다름: %.2f,%.2f,%.2f"):format(standIn, size.X, size.Y, size.Z))
	end
	local body = model.PrimaryPart
	local v = { root = root, base = root:GetScale(), box = box, joints = {} }
	for _, m in parts do
		m.CanCollide, m.CanQuery, m.CanTouch, m.Massless = false, false, false, true
		if not hung[m] then
			local weld = Instance.new("Weld")
			weld.Name = "StandInWeld"
			weld.Part0, weld.Part1 = body, m
			weld.Parent = body
			table.insert(v.joints, { weld = weld, rel = center:ToObjectSpace(m.CFrame) })
		end
		m.Anchored = false
	end
	body.Transparency = 1
	body.CastShadow = false
	body.RootPriority = 1 -- 시체처럼 고정을 풀어도 Body가 움직임의 중심
	root.Name = "Visual"
	visuals[model] = v
	StandInModel.Fit(model, scale, origin)
	root.Parent = model
	return true
end

-- 천장에서 떨어지는 시체(CorpseDrop.Spawn의 회전): 상자의 +X = 모델의 발 쪽, +Y = 모델의 앞. 상자 가운데에 맞춘다.
function StandInModel.CorpseOrigin(standIn, scale)
	local box = Info.Box[Info.Alias[standIn]]
	return CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, -Vector3.xAxis, -Vector3.yAxis) * CFrame.new(-box.Center * scale)
end

-- 뼈 움직임. 한 프레임의 순서: ResetPose → SetBone(클립) → TurnBone(덧붙이기). ResetPose를 빼면 덧붙인 회전이 매 프레임 쌓인다.
-- 유니티와는 좌우가 뒤집혀 있어 회전의 방향이 반대다. 유니티 각도·쿼터니언은 AxisTurn·UnityRotation으로만 바꾼다.

local function boneKey(name) -- 모형 "upper_arm.L"과 소년 "UpperArm.L"을 같게 본다
	return (name:lower():gsub("_", ""))
end

-- 대역의 뼈. 모델이 없는 상자 대역이거나 그 뼈가 없으면 nil.
function StandInModel.Bone(model, name)
	local v = visuals[model]
	if not v then
		return nil
	end
	if not v.bones then
		v.bones = {}
		for _, d in v.root:GetDescendants() do
			if d:IsA("Bone") then
				v.bones[boneKey(d.Name)] = d
			end
		end
	end
	return v.bones[boneKey(name)]
end

-- 유니티 Quaternion.AngleAxis(degrees, axis). axis는 Roblox 세계 방향(몸 기준이면 Body의 RightVector·UpVector·LookVector).
function StandInModel.AxisTurn(axis, degrees)
	return CFrame.fromAxisAngle(axis, -math.rad(degrees))
end

-- 유니티 뼈의 로컬 회전 (x,y,z,w) → Roblox 뼈의 로컬 회전.
function StandInModel.UnityRotation(x, y, z, w)
	return CFrame.new(0, 0, 0, x, -y, -z, w)
end

-- 유니티 bone.rotation = turn * bone.rotation. turn은 세계 기준 회전. 이미 돌아간 자세 위에 더한다.
function StandInModel.TurnBone(model, name, turn)
	local bone = StandInModel.Bone(model, name)
	if bone then
		local world = bone.TransformedWorldCFrame.Rotation
		bone.Transform *= world:Inverse() * turn.Rotation * world
	end
end

-- 바탕(파일) 자세 기준 로컬 자세를 넣는다. 회전 = 유니티 Inverse(바탕 localRotation) * localRotation을 UnityRotation으로 바꾼 값, 이동 = stud(배율 1 기준).
function StandInModel.SetBone(model, name, pose)
	local bone = StandInModel.Bone(model, name)
	if bone then
		bone.Transform = pose.Rotation + pose.Position * visuals[model].scale
	end
end

-- 지금 뼈 자세를 적어 둔다(BlendFrom용).
function StandInModel.GetPose(model)
	StandInModel.Bone(model, "") -- 뼈 목록을 만들어 둔다
	local pose = {}
	local v = visuals[model]
	for key, bone in v and v.bones or {} do
		pose[key] = bone.Transform
	end
	return pose
end

-- 적어 둔 자세에서 지금 자세로 섞는다(weight 1 = 지금 자세 그대로).
function StandInModel.BlendFrom(model, pose, weight)
	for key, from in pose do
		local bone = visuals[model].bones[key]
		bone.Transform = from:Lerp(bone.Transform, weight)
	end
end

-- 모든 뼈를 바탕 자세로 되돌린다.
function StandInModel.ResetPose(model)
	StandInModel.Bone(model, "") -- 뼈 목록을 만들어 둔다
	local v = visuals[model]
	for _, bone in v and v.bones or {} do
		bone.Transform = CFrame.identity
	end
end

-- 대역을 아주 숨긴다(되돌리지 않음). 이름표도 끈다.
function StandInModel.Vanish(model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1
		elseif d:IsA("BillboardGui") then
			d.Enabled = false
		end
	end
end

-- 잠깐 숨겼다 되돌린다. store에 숨기기 전 값을 둔다.
function StandInModel.SetHidden(model, hidden, store)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if hidden then
				if store[d] == nil then
					store[d] = d.LocalTransparencyModifier
				end
				d.LocalTransparencyModifier = 1
			elseif store[d] ~= nil then
				d.LocalTransparencyModifier = store[d]
			end
		elseif d:IsA("BillboardGui") then
			d.Enabled = not hidden
		end
	end
end

return StandInModel
