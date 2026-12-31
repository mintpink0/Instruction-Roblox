--[[
	MovementController — 걷기/달리기(Shift)·태블릿 확대 감속·점프 금지. 정본: FPController.PlayerMove.
	이동 자체는 Roblox 기본 ControlModule(WASD, 카메라 기준)을 그대로 쓴다.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerRules = require(ReplicatedStorage.Shared.Config.PlayerRules)
local ClientState = require(ReplicatedStorage.Shared.ClientState)

local MovementController = {}

local player = Players.LocalPlayer
local humanoid

local function bind(char)
	humanoid = char:WaitForChild("Humanoid")
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
end

function MovementController.CurrentSpeed()
	if ClientState.Get("Caught") or ClientState.Get("Paused") or ClientState.Get("Cutscene") or ClientState.Get("DocumentOpen") or ClientState.Get("ControlsHeld") then
		return 0
	end
	local running = UserInputService:IsKeyDown(PlayerRules.RunKey) and not UserInputService:GetFocusedTextBox()
	local speed = running and PlayerRules.RunSpeed or PlayerRules.WalkSpeed
	local zoom = ClientState.Get("TabletZoomAmount") or 0
	return speed + (PlayerRules.TabletZoomSpeed - speed) * zoom
end

function MovementController.Start()
	if player.Character then
		task.spawn(bind, player.Character)
	end
	player.CharacterAdded:Connect(bind)
	RunService.Heartbeat:Connect(function()
		if humanoid and humanoid.Parent then
			humanoid.WalkSpeed = MovementController.CurrentSpeed()
		end
	end)
end

return MovementController
