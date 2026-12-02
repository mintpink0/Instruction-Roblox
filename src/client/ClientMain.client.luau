-- 클라이언트 시작점: 컨트롤러 순서대로 시작
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientState = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ClientState"))

-- 우상단은 배터리 HUD 자리 — 기본 플레이어 목록을 끈다
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

-- Esc(Roblox 메뉴) = 일시정지로 취급
GuiService.MenuOpened:Connect(function()
	ClientState.Set("Paused", true)
end)
GuiService.MenuClosed:Connect(function()
	ClientState.Set("Paused", false)
end)

local Controllers = script.Parent:WaitForChild("Controllers")
for _, name in ipairs({ "CameraController", "MovementController", "InteractionController", "FlashlightController", "BatteryController", "SensorController" }) do
	require(Controllers:WaitForChild(name)).Start()
end
