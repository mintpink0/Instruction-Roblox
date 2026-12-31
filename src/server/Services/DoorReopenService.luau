--[[
	DoorReopenService — 플레이어가 닫은 문이 안 볼 때 저절로 다시 열린다. 정본: DoorReopener.cs(때를 정하는 것은 Core/DoorReopener).
	- 닫은 그 플레이어의 거리와 화면만 본다. 출처는 연출(Direction)이라 [E]로 연 문으로 치지 않는다.
	- 새 밤에 비운다(유니티는 근무 씬을 다시 연다). 붙잡힘 재시작에서는 이어진다.
	외부 API: Start
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MapData = require(ReplicatedStorage.Shared.MapData)
local UnityFrame = require(ReplicatedStorage.Shared.UnityFrame)
local SensingRules = require(ReplicatedStorage.Shared.Core.SensingRules)
local Src = require(ReplicatedStorage.Shared.Core.Vocabulary).ActionSource
local DoorReopener = require(ServerScriptService.Core.DoorReopener)
local DoorService = require(script.Parent.DoorService)
local SensorService = require(script.Parent.SensorService)
local NightService = require(script.Parent.NightService)

local DoorReopenService = {}

local entries = {} -- player -> { run, doors = DoorReopener }
local random = Random.new()

-- 문의 자리 = 가장 큰 문짝이 닫혔을 때의 가운데(유니티 문 오브젝트의 자리와 3cm 안쪽으로 같다).
local function placeOf(model)
	local best, size
	for _, p in model:GetDescendants() do
		local closed = p:IsA("BasePart") and p:GetAttribute("ClosedCFrame")
		if closed and (not size or p.Size.Magnitude > size) then
			best, size = closed.Position, p.Size.Magnitude
		end
	end
	return best
end

local function lookFor(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return function(model)
		return {
			Closed = not DoorService.IsOpen(model) and model:GetAttribute("Locked") ~= true,
			Distance = root and SensingRules.HorizontalDistance(UnityFrame.PointToUnity(root.Position), UnityFrame.PointToUnity(placeOf(model))),
			Seen = function() return SensorService.SeesModel(player, model) end,
		}
	end
end

function DoorReopenService.Start()
	NightService.RunCreated:Connect(function(player, run)
		local doors = DoorReopener.new(MapData.DoorReopen, function(min, max) return random:NextNumber(min, max) end)
		entries[player] = { run = run, doors = doors }
		run.Bus.InspectionPlanned:Connect(function() doors:Clear() end) -- 새 밤
	end)
	DoorService.Accepted:Connect(function(model, isClose, source, player)
		local e = player and entries[player]
		if e and isClose and source == Src.Player and DoorReopener.IsRoomDoor(model:GetAttribute("UnityPath")) then
			e.doors:Closed(model, os.clock())
		end
	end)
	RunService.Heartbeat:Connect(function()
		for player, e in entries do
			local run = e.run
			if e.doors:Count() == 0 or not run:IsNightActive() or run:IsCaptured() or run.Sandbox then continue end
			for _, model in e.doors:Tick(os.clock(), lookFor(player)) do
				DoorService.Open(model, player, Src.Direction)
				print("[연출] 닫은 문이 저절로 열림 — " .. model.Name)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		entries[player] = nil
	end)
end

return DoorReopenService
