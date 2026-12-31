-- 서버 시작점: 서비스 순서대로 시작
local Services = script.Parent:WaitForChild("Services")

for _, name in ipairs({ "CharacterService", "InteractionService", "DoorService", "FlashlightService", "BatteryService", "SensorService", "NightService", "DoorReopenService","BatteryStashService", "DeskStarterService","InspectionSensor", "InspectionAnomalyService", "ParadoxLureService","DutyService", "DirectionService", "BodyService", "ContractService", "DevService" }) do
	require(Services:WaitForChild(name)).Start()
end
