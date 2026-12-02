--[[
	CharacterService — 캐릭터 몸을 유니티 키(1.95 m ≈ 7 stud)에 맞추고 점프를 막는다.
	아바타마다 키가 다르므로 실제 키를 재서 Model:ScaleTo로 맞춘다. 발 높이는 그대로 둔다.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerRules = require(ReplicatedStorage.Shared.Config.PlayerRules)

local CharacterService = {}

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

local function setup(character)
	local humanoid = character:WaitForChild("Humanoid")
	character:WaitForChild("HumanoidRootPart")
	character:WaitForChild("Head")

	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 0
	humanoid.WalkSpeed = PlayerRules.WalkSpeed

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
	local _, finalHeight = CharacterService.Measure(character)
	character:SetAttribute("BodyHeight", finalHeight)
end

function CharacterService.Start()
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
