--[[
	DeskStarterService — 경비실 책상 위 1일차 시작 물품(손전등·예비 배터리)의 줍기(서버 권한). 정본: DeskStarterKit.cs. 상태는 NightRun.DeskKit.
	Player 속성(클라이언트 DeskStarterController·BatteryController가 읽음):
	  NoFlashlight(손전등을 아직 안 주움 — 켤 수 없음), DeskFlashlight·DeskBatteries(지금 책상에 보일 것), BatteriesLeft(칸에 남은 배터리 수, 계획이 없으면 nil)
	줍기: Remotes.DutyAction("deskFlashlight") · ("deskBattery"). 거리·주머니는 여기서 확인한다.
	손전등 모양은 맵의 소품을 시작할 때 복제해 ReplicatedStorage.DeskFlashlight에 둔다(스트리밍 때문에 클라이언트에는 맵 소품이 없을 수 있다).
	외부 API: Start
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Desk = require(Shared.MapData).DeskKit
local BatteryRules = require(Shared.Config.BatteryRules)
local BatterySpots = require(Shared.BatterySpots)
local InteractionRules = require(Shared.Config.InteractionRules)
local NightService = require(script.Parent.NightService)
local BatteryService = require(script.Parent.BatteryService)
local FlashlightService = require(script.Parent.FlashlightService)

local PUSH_SECONDS = 0.1
local BODY, LENS = "P442_Flashlight_Flashlight_LOD1", "P443_Flashlight_Flashlight_LOD1" -- 유니티 Interior/Corridors/Flashlight의 몸통·렌즈

local DeskStarterService = {}

-- 맵 소품을 복제해 원점에 렌즈 쪽이 앞(LookVector)이 되게 둔다.
local function makeTemplate()
	local chunk = workspace.RobloxTest_Map.Chunk8
	local model = Instance.new("Model")
	model.Name = "DeskFlashlight"
	local body, lens = chunk[BODY]:Clone(), chunk[LENS]:Clone()
	for _, part in { body, lens } do
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.Parent = model
	end
	model.WorldPivot = CFrame.lookAlong(body.Position, lens.Position - body.Position, body.CFrame.UpVector)
	model:PivotTo(CFrame.identity)
	model.Parent = ReplicatedStorage
end

local function live(run)
	return run:IsNightActive() and not run:IsCaptured()
end

local function push(player, run)
	local kit = if live(run) then run.DeskKit else nil
	player:SetAttribute("NoFlashlight", not run:HasFlashlight())
	player:SetAttribute("DeskFlashlight", kit ~= nil and kit.FlashlightOnDesk)
	player:SetAttribute("DeskBatteries", if kit then kit.BatteryCount else 0)
	player:SetAttribute("BatteriesLeft", if run.BatteryPlan and run.BatteryPlan.Filled then run.BatteryPlan:Remaining() else nil)
	if not run:HasFlashlight() and FlashlightService.IsOn(player) then FlashlightService.Set(player, false) end -- 켜진 채 밤에 들어온 경우
end

local function onAction(player, name)
	if name ~= "deskFlashlight" and name ~= "deskBattery" then return end
	local run = NightService.RunOf(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not run or not live(run) or not head or not humanoid or humanoid.Health <= 0 then return end
	local isLight = name == "deskFlashlight"
	local point = if isLight then Desk.Flashlight.Position else Desk.Batteries[1].Position
	if (head.Position - point).Magnitude > BatterySpots.Reach + InteractionRules.ServerRangeSlack then return end
	if isLight then
		if not run:PickUpFlashlight() then return end
	else
		local _, spare = BatteryService.Get(player)
		if not run:TakeDeskBattery(spare >= BatteryRules.PocketMax) then return end
		BatteryService.AddSpare(player)
	end
	push(player, run)
	local hint = BatteryRules.EmptyHint(player) or (if isLight then BatteryRules.Text.FlashlightReady else nil)
	if hint then Shared.Remotes.Notice:FireClient(player, hint) end
end

function DeskStarterService.Start()
	makeTemplate()
	Shared.Remotes:WaitForChild("DutyAction").OnServerEvent:Connect(onAction)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < PUSH_SECONDS then return end
		acc = 0
		for _, player in Players:GetPlayers() do
			local run = NightService.RunOf(player)
			if run then push(player, run) end
		end
	end)
end

return DeskStarterService
