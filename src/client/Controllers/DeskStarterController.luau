--[[
	DeskStarterController — 경비실 책상 위 손전등·예비 배터리의 겉모습·겨눔·옅은 외곽선(내 화면에만). 정본: DeskStarterKit.cs.
	보일 것은 서버(DeskStarterService)가 Player 속성 DeskFlashlight·DeskBatteries로 정한다. 자리는 MapData.DeskKit.
	[E]는 InteractionController가 DutyAction 속성을 보고 서버에 보낸다.
	TODO 줍는 소리(FlashlightPower.PlayPickup, 에셋 업로드 후)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Desk = require(Shared:WaitForChild("MapData")).DeskKit
local BatteryRules = require(Shared.Config.BatteryRules)
local BatterySpots = require(Shared.BatterySpots)
local ClientState = require(Shared.ClientState)
local InteractionRules = require(Shared.Config.InteractionRules)
local BatteryStashController = require(script.Parent.BatteryStashController)

local M = 1 / 0.28
local AIM_SLACK = 0.12 * M
local TOP_EDGE = 0.12 * M -- 물건에 이만큼 가까운 데서 막힌 것은 책상 윗면 가장자리로 본다
local LIFT = Vector3.new(0, 0.03 * M, 0)
local HINT_STRENGTH = 0.65

local DeskStarterController = {}

local player = Players.LocalPlayer
local flashlight -- { model, outline, shown }
local batteries = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true -- 점검 대상 상자(모니터 K-1)는 가리지 않는다

local function item(model, name, action, cframe)
	model.Name = name
	model:PivotTo(cframe)
	model:SetAttribute("DutyAction", action)
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = InteractionRules.OutlineColor
	outline.OutlineTransparency = 1 - InteractionRules.OutlineAlpha * HINT_STRENGTH
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Adornee = model
	outline.Parent = model
	return { model = model, outline = outline, shown = false }
end

local function setShown(c, shown, folder)
	c.shown = shown
	c.model.Parent = if shown then folder else nil
end

-- 남은 수에 맞춘다: 넘치면 방금 겨눈 것부터, 그다음 뒤에서부터 숨기고, 모자라면 앞에서부터 다시 보인다.
local function syncBatteries(left, folder)
	local shown = 0
	for _, c in batteries do
		if c.shown then shown += 1 end
	end
	for pass = 1, 2 do
		for i = #batteries, 1, -1 do
			local c = batteries[i]
			if shown > left and c.shown and (pass == 2 or c.model:GetAttribute("Aimed")) then
				setShown(c, false, folder)
				shown -= 1
			end
		end
	end
	for _, c in batteries do
		if shown < left and not c.shown then
			setShown(c, true, folder)
			shown += 1
		end
	end
end

local function clear(from, to)
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(from, to - from, params)
	return hit == nil or (hit.Position - to).Magnitude < TOP_EDGE
end

-- 겨눈 책상 물품(없으면 nil). 1일차 태블릿 안내 중에는 외곽선도 줍기도 없다.
function DeskStarterController.AimedItem(camera)
	if ClientState.Get("TabletIntro") then return nil end
	local origin, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local best, bestAlong = nil, math.huge
	for _, c in { flashlight, table.unpack(batteries) } do
		if not c.shown then continue end
		local point = c.model:GetPivot().Position
		local along = (point - origin):Dot(forward)
		if along <= 0 or along > BatterySpots.Reach or along >= bestAlong then continue end
		if (point - origin - forward * along).Magnitude > AIM_SLACK + 0.03 * along then continue end
		if not clear(origin, point + LIFT) then continue end
		best, bestAlong = c.model, along
	end
	return best
end

function DeskStarterController.Start()
	local folder = Instance.new("Folder")
	folder.Name = "DeskStarterKit"
	folder.Parent = workspace

	for _, b in Desk.Batteries do
		table.insert(batteries, item(BatteryStashController.NewModel(), "desk battery", "deskBattery",
			CFrame.fromMatrix(b.Position, Vector3.yAxis:Cross(b.Axis).Unit, b.Axis)))
	end

	-- 조준(InteractionController, Camera + 2)보다 먼저 맞춘다.
	local function update()
		local showLight = player:GetAttribute("DeskFlashlight") == true
		if flashlight.shown ~= showLight then setShown(flashlight, showLight, folder) end
		syncBatteries(player:GetAttribute("DeskBatteries") or 0, folder)

		local full = (player:GetAttribute("BatterySpare") or 0) >= BatteryRules.PocketMax
		local eye = workspace.CurrentCamera.CFrame.Position
		local intro = ClientState.Get("TabletIntro")
		for _, c in { flashlight, table.unpack(batteries) } do
			if not c.shown then continue end
			c.model:SetAttribute("Prompt", if c == flashlight then BatteryRules.Desk.PickupFlashlight
				elseif full then BatteryRules.Text.PocketFull else BatteryRules.Text.Pickup)
			c.outline.Enabled = not intro and (c.model:GetPivot().Position - eye).Magnitude <= BatteryRules.Desk.HintRange * M and c.model:GetAttribute("Aimed") ~= true
		end
	end

	task.spawn(function()
		local at = Desk.Flashlight
		flashlight = item(ReplicatedStorage:WaitForChild("DeskFlashlight"):Clone(), "desk flashlight", "deskFlashlight", CFrame.lookAlong(at.Position, at.Look))
		RunService:BindToRenderStep("NightDutyDeskStarter", Enum.RenderPriority.Camera.Value + 1, update)
	end)
end

return DeskStarterController
