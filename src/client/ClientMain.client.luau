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
-- 컨트롤러마다 따로 시작한다: 한 곳의 WaitForChild(HUD 등)가 지연돼도 뒤 컨트롤러(SensorController 등)가 멈추지 않는다.
-- task.spawn은 처음 양보하기 전까지 바로 실행하므로 시작 순서는 그대로다.
for _, name in ipairs({ "CameraController", "MovementController", "InteractionController", "FlashlightController", "BatteryController", "BatteryStashController", "DeskStarterController", "LureController", "SensorController", "InspectionController", "TabletController", "DutyController", "DirectionController", "RoomDarkness", "MovedProps", "OddLights", "OddWater", "ContractController", "CaptureController", "FinaleController","ResultController", "DevController" }) do
	task.spawn(function()
		require(Controllers:WaitForChild(name)).Start()
	end)
end
