--[[
	SensorController — 카메라 상태를 10Hz로 서버에 보낸다(CameraSample, UnreliableRemoteEvent). 정본: PlayerSensors의 응시 기준 카메라.
	클라이언트는 측정만 한다 — 응시·빔 판정과 신호 발행은 서버(SensorService)가 한다. 서버는 최신 패킷만 쓴다.
	태블릿 플래그: 지금은 ClientState.TabletZoomed. 태블릿 UI(P4)가 생기면 유니티 TabletRaised(Tab으로 올린 상태)와 같은 뜯인지 맞춘다.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientState = require(ReplicatedStorage.Shared.ClientState)
local remote = ReplicatedStorage.Shared.Remotes:WaitForChild("CameraSample")

local SEND_INTERVAL = 0.1

local SensorController = {}

function SensorController.Start()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < SEND_INTERVAL then
			return
		end
		acc = acc % SEND_INTERVAL
		local camera = workspace.CurrentCamera
		if camera then
			remote:FireServer(camera.CFrame, camera.FieldOfView, ClientState.Get("TabletZoomed") == true)
		end
	end)
end

return SensorController
