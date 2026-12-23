--[[
	BatteryStashService — 배터리가 놓이는 칸과 줍기(서버 권한). 정본: BatteryStash.cs.
	- 밤마다 맵의 칸(BatterySpots)을 모아 NightRun:FillBatteryPlan에 넘기고, 풀린 라커룸 사물함의 잠금을 연다(새 밤의 DoorService.ResetAll이 다시 잠근다).
	- 열린 칸에 남아 있는 배터리 ID만 그 플레이어에게 보낸다(Remotes.NightHud "battery"). 겉모습·겨눔은 클라이언트(BatteryStashController).
	- 줍기: Remotes.DutyAction("battery", 칸 ID). 칸이 열렸는지·거리·주머니를 여기서 확인하고 예비를 하나 늘린다.
	  문은 모두가 함께 쓰지만 배터리 자리는 플레이어(NightRun)마다 다르다.
	외부 API: Start
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local MapData = require(Shared.MapData)
local BatterySpots = require(Shared.BatterySpots)
local Vocabulary = require(Shared.Core.Vocabulary)
local BatteryRules = require(Shared.Config.BatteryRules)
local InteractionRules = require(Shared.Config.InteractionRules)
local BatteryPlan = require(ServerScriptService.Core.BatteryPlan)
local NightService = require(script.Parent.NightService)
local BatteryService = require(script.Parent.BatteryService)
local DoorService = require(script.Parent.DoorService)

local PUSH_SECONDS = 0.1

local BatteryStashService = {}

local hud = Shared.Remotes:WaitForChild("NightHud")
local action = Shared.Remotes:WaitForChild("DutyAction")
local sent = {} -- player -> 마지막으로 보낸 목록(이어 붙인 문자열)

local function collect()
	local list = {}
	for _, c in MapData.BatteryCaches do
		if c.Open or BatterySpots.Model(c.Id) then
			table.insert(list, BatteryPlan.Cache(c.Id, c.Weight, c.Locker, c.Starter, Vocabulary.SpaceId[c.Space]))
		else
			warn("[BatteryStash] 맵에 없는 칸:", c.Id)
		end
	end
	return list
end

local function live(run)
	return run:IsNightActive() and not run:IsCaptured()
end

local function visibleIds(run)
	local ids = {}
	local plan = run.BatteryPlan
	if plan and live(run) then
		for _, id in plan.Placed do
			if plan:Holds(id) and BatterySpots.IsOpen(id) then table.insert(ids, id) end
		end
	end
	return ids
end

local function push(player, run)
	local ids = visibleIds(run)
	local key = table.concat(ids, "\n")
	if sent[player] ~= key then
		sent[player] = key
		hud:FireClient(player, "battery", ids)
	end
end

local function headNear(player, point)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return head ~= nil and humanoid ~= nil and humanoid.Health > 0
		and (head.Position - point).Magnitude <= BatterySpots.Reach + InteractionRules.ServerRangeSlack
end

local function onPick(player, name, id)
	if name ~= "battery" or type(id) ~= "string" or not BatterySpots.Cache(id) then return end
	local run = NightService.RunOf(player)
	if not run or not live(run) or not BatterySpots.IsOpen(id) or not headNear(player, BatterySpots.CFrameOf(id).Position) then return end
	local _, spare = BatteryService.Get(player)
	if run:TakeBattery(id, spare >= BatteryRules.PocketMax) then
		BatteryService.AddSpare(player)
		push(player, run)
	end
end

function BatteryStashService.Start()
	action.OnServerEvent:Connect(onPick)
	Players.PlayerRemoving:Connect(function(p) sent[p] = nil end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < PUSH_SECONDS then return end
		acc = 0
		for _, player in Players:GetPlayers() do
			local run = NightService.RunOf(player)
			if not run then continue end
			local plan = run.BatteryPlan
			if plan and not plan.Filled and run:FillBatteryPlan(collect()) then
				for _, id in plan.Unlocked do DoorService.SetLocked(BatterySpots.Model(id), false) end
				print("[BatteryStash] " .. player.Name .. " " .. plan:Report())
			end
			push(player, run)
		end
	end)
end

return BatteryStashService
