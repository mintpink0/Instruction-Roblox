--[[
	CharacterService — 캐릭터 몸을 유니티 키(1.95 m ≈ 7 stud)에 맞추고 점프를 막는다.
	아바타마다 키가 다르므로 실제 키를 재서 Model:ScaleTo로 맞춘다. 발 높이는 그대로 둔다.
	충돌은 아바타 모양과 상관없이 유니티 캡슐 크기의 원통 하나가 맡는다.
	(네모난 몸통이 시선을 따라 돌면 벽·소품을 밀어 튀기 때문)
]]

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerRules = require(ReplicatedStorage.Shared.Config.PlayerRules)

local CharacterService = {}

local NO_COLLIDE = "PlayerBody" -- 아무것과도 부딪히지 않는 그룹. Humanoid가 CanCollide를 되돌려 놓아 그룹으로 막는다
local SCALES = { BodyHeightScale = 1, BodyWidthScale = 1, BodyDepthScale = 1, HeadScale = 1, BodyTypeScale = 0, BodyProportionScale = 0 }

-- 발바닥 Y와 키(정수리까지). 액세서리(모자 등)는 빼고 잔다.
function CharacterService.Measure(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local head = character:FindFirstChild("Head")
	if not (humanoid and root and head) then
		return nil
	end
	local feetY = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	local topY = head.Position.Y + head.Size.Y / 2
	return feetY, topY - feetY
end

-- 키를 맞춘 뒤 부른다. 다시 불러도 원통은 하나다.
local function setupCollision(character, humanoid, root)
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			d.CollisionGroup = NO_COLLIDE
		end
	end
	local radius = PlayerRules.BodyRadius
	-- 바닥 감지는 HumanoidRootPart가 하므로 충돌을 남기고, 돌아도 원통 밖으로 나오지 않게 줄인다(높이는 그대로).
	root.Size = Vector3.new(radius, root.Size.Y, radius)

	local length = PlayerRules.Height - PlayerRules.StepHeight
	local collider = character:FindFirstChild("BodyCollider")
	if not collider then
		collider = Instance.new("Part")
		collider.Name = "BodyCollider"
		collider.Shape = Enum.PartType.Cylinder
		collider.Transparency = 1
		collider.Massless = true
		collider.CanQuery = false
		collider.CanTouch = false
		collider.CastShadow = false
		collider.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1)
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = collider
		weld.Parent = collider
	end
	collider.CollisionGroup = "Default"
	collider.Size = Vector3.new(length, radius * 2, radius * 2)
	local feetOffset = -root.Size.Y / 2 - humanoid.HipHeight
	collider.Weld.C0 = CFrame.new(0, feetOffset + PlayerRules.StepHeight + length / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
	collider.Parent = character
end

local function setup(character)
	local humanoid = character:WaitForChild("Humanoid")
	local root = character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Head")

	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 0

	humanoid.AutomaticScalingEnabled = true
	-- 아바타 설정의 키·폭·머리 비율을 없앤다
	if character:GetAttribute("BodyHeight") == nil then
		for name, value in pairs(SCALES) do
			local scale = humanoid:FindFirstChild(name)
			if scale then
				scale.Value = value
			end
		end
	end

	-- 머리 메시·HipHeight가 비례로 안 변해 한 번에 안 맞을 수 있어 몇 번 나눠 맞춘다.
	for _ = 1, 4 do
		local feetY, height = CharacterService.Measure(character)
		if not height or height <= 0 then
			return
		end
		local factor = PlayerRules.Height / height
		if math.abs(factor - 1) < 0.005 then
			break
		end
		character:ScaleTo(character:GetScale() * factor)
		-- ScaleTo는 피벗(몸통 중심) 기준이라 발이 바닥에 묻힌다 → 원래 발 높이로 되돌린다.
		local newFeetY = CharacterService.Measure(character)
		if newFeetY then
			character:PivotTo(character:GetPivot() + Vector3.new(0, feetY - newFeetY + 0.05, 0))
		end
	end
	-- 몸통이 유난히 넓은 아바타는 폭·두께만 줄인다
	local torso = character:FindFirstChild("UpperTorso")
	if torso then
		for name, size in pairs({ BodyWidthScale = torso.Size.X, BodyDepthScale = torso.Size.Z }) do
			local scale = humanoid:FindFirstChild(name)
			if scale and size > PlayerRules.MaxTorsoWidth * 1.005 then
				scale.Value *= PlayerRules.MaxTorsoWidth / size
			end
		end
	end
	humanoid.WalkSpeed = PlayerRules.WalkSpeed -- ScaleTo가 걷기 속도도 곱하므로 크기를 맞춘 뒤에 정한다

	local _, finalHeight = CharacterService.Measure(character)
	character:SetAttribute("BodyHeight", finalHeight)
	setupCollision(character, humanoid, root)
	humanoid.AutomaticScalingEnabled = false -- 뒤에 비율 값이 바뀌어도 몸과 원통이 다시 늘지 않게
end

function CharacterService.Start()
	PhysicsService:RegisterCollisionGroup(NO_COLLIDE)
	PhysicsService:CollisionGroupSetCollidable(NO_COLLIDE, "Default", false)
	PhysicsService:CollisionGroupSetCollidable(NO_COLLIDE, NO_COLLIDE, false)
	local function onPlayer(player)
		player.CharacterAppearanceLoaded:Connect(setup)
		if player.Character and player:HasAppearanceLoaded() then
			task.spawn(setup, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
end

return CharacterService
