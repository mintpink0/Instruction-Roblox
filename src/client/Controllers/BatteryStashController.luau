--[[
	BatteryStashController — 칸에 놓인 배터리의 겉모습·겨눔·반짝임·가까운 외곽선(내 화면에만). 정본: BatteryStash.cs.
	서버(BatteryStashService)가 Remotes.NightHud "battery"로 보낸 칸 ID(열린 칸에 남은 것)만 그린다(멱등).
	[E]는 InteractionController가 DutyAction·DutyArg 속성을 보고 서버에 보낸다. 배터리 모양은 임시 파트.
	TODO 줍는 소리(FlashlightPower.PlayPickup, 에셋 업로드 후)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BatterySpots = require(Shared:WaitForChild("BatterySpots"))
local BatteryRules = require(Shared.Config.BatteryRules)
local InteractionRules = require(Shared.Config.InteractionRules)
local SensingRules = require(Shared.Core.SensingRules)
local UnityFrame = require(Shared.UnityFrame)
local FlashlightController = require(script.Parent.FlashlightController)

local M = 1 / 0.28
local AIM_SLACK = 0.1 * M
local TIP = 0.046 * M -- 꼭지 바로 위(반짝임 자리)
local SPARK_ROOM = 1.5 -- 45° 돌린 사각형이 잘리지 않게 판을 넉넉히
local Glint = BatteryRules.Glint

local BatteryStashController = {}

local player = Players.LocalPlayer
local folder
local shown = {} -- 칸 ID -> { model, outline, spark, own, phase }
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true -- 보이지 않는 판정 상자(JudgeTarget)는 가리지 않는다(유니티는 트리거를 무시)

local function cylinder(model, name, y, height, diameter, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder -- 원기둥 축은 X
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size = Vector3.new(height, diameter, diameter) * M
	p.CFrame = CFrame.new(0, y * M, 0) * CFrame.Angles(0, 0, math.pi / 2)
	p.Color, p.Material = color, material
	p.Parent = model
	return p
end

-- 배터리 모양(원점, Y축이 꼭지 쪽). 책상 배터리(DeskStarterController)도 같은 모양이다. 반환: 모델, 몸통
function BatteryStashController.NewModel()
	local model = Instance.new("Model")
	model.Name = "battery"
	model.WorldPivot = CFrame.identity
	local body = cylinder(model, "body", 0, 0.08, 0.036, Color3.new(0.42, 0.16, 0.07), Enum.Material.SmoothPlastic)
	cylinder(model, "cap", 0.042, 0.008, 0.028, Color3.new(0.78, 0.62, 0.28), Enum.Material.Metal)
	return model, body
end

local function build(id)
	local model, body = BatteryStashController.NewModel()
	model:SetAttribute("DutyAction", "battery")
	model:SetAttribute("DutyArg", id)

	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = InteractionRules.OutlineColor
	outline.OutlineTransparency = 1 - InteractionRules.OutlineAlpha * Glint.OutlineStrength
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Adornee = model
	outline.Parent = model

	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(TIP, 0, 0) -- 원기둥 축(X) = 꼭지 쪽
	tip.Parent = body
	local spark = Instance.new("BillboardGui")
	spark.Name = "spark"
	spark.Adornee = tip
	spark.LightInfluence = 0
	spark.StudsOffset = Vector3.new(0, 0, 0.015 * M)
	spark.Enabled = false
	local quad = Instance.new("Frame")
	quad.AnchorPoint = Vector2.new(0.5, 0.5)
	quad.Position = UDim2.fromScale(0.5, 0.5)
	quad.Size = UDim2.fromScale(1 / SPARK_ROOM, 1 / SPARK_ROOM)
	quad.Rotation = 45
	quad.BorderSizePixel = 0
	quad.BackgroundColor3 = Color3.new(1, 0.93, 0.72)
	quad.Parent = spark
	spark.Parent = model

	model.Parent = folder
	return { model = model, outline = outline, spark = spark, own = BatterySpots.OwnBody(id), phase = math.random() * Glint.Period }
end

local function apply(ids)
	local want = {}
	for _, id in ids do
		want[id] = true
		if not shown[id] then shown[id] = build(id) end
	end
	for id, c in shown do
		if not want[id] then
			c.model:Destroy()
			shown[id] = nil
		end
	end
end

-- 눈에서 그 점까지 칸 자기 몸 말고 가린 것이 없는지.
local function clear(c, from, to)
	local ignore = table.clone(c.own)
	table.insert(ignore, player.Character)
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, to - from, params) == nil
end

-- 겨눈 배터리(없으면 nil). 배터리가 작고 서랍 속이라 레이로 맞히지 않고 조준선에서 떨어진 거리로 본다.
function BatteryStashController.AimedBattery(camera)
	local origin, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local best, bestAlong = nil, math.huge
	for _, c in shown do
		local point = c.model.WorldPivot.Position
		local along = (point - origin):Dot(forward)
		if along <= 0 or along > BatterySpots.Reach or along >= bestAlong then continue end
		if (point - origin - forward * along).Magnitude > AIM_SLACK + 0.03 * along then continue end
		if not clear(c, origin, point) then continue end
		best, bestAlong = c.model, along
	end
	return best
end

local function updateGlint(c, camera, now)
	local eye = camera.CFrame.Position
	local point = c.model.WorldPivot * Vector3.new(0, TIP, 0)
	local dist = UnityFrame.ToMeters((point - eye).Magnitude)
	local _, onScreen = camera:WorldToViewportPoint(point)
	local seen = onScreen and dist <= Glint.SeeRange and clear(c, eye, point)
	c.outline.Enabled = seen and dist <= Glint.OutlineRange and c.model:GetAttribute("Aimed") ~= true

	local lit = seen and FlashlightController.IsOn() and dist <= Glint.LitRange
		and SensingRules.InBeam(UnityFrame.PointToUnity(eye), UnityFrame.DirToUnity(camera.CFrame.LookVector), UnityFrame.PointToUnity(point),
			BatteryRules.BeamRange(player:GetAttribute("BatteryCharge")))
	local size, brightness = 0, 0
	if seen then size, brightness = BatteryRules.GlintFor(lit, (now + c.phase) % Glint.Period, now + c.phase) end
	c.spark.Enabled = size >= 0.002
	if c.spark.Enabled then
		c.spark.Size = UDim2.fromScale(size * M * SPARK_ROOM, size * M * SPARK_ROOM)
		c.spark.Brightness = brightness
	end
end

local function update()
	local camera = workspace.CurrentCamera
	local now = os.clock()
	local full = (player:GetAttribute("BatterySpare") or 0) >= BatteryRules.PocketMax
	for id, c in shown do
		c.model:PivotTo(BatterySpots.CFrameOf(id))
		c.model:SetAttribute("Prompt", if full then BatteryRules.Text.PocketFull else BatteryRules.Text.Pickup)
		updateGlint(c, camera, now)
	end
end

function BatteryStashController.Start()
	folder = Instance.new("Folder")
	folder.Name = "BatteryStash"
	folder.Parent = workspace

	Shared.Remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		if kind == "battery" then apply(payload) end
	end)
	-- 조준(InteractionController, Camera + 2)보다 먼저 자리를 맞춘다.
	RunService:BindToRenderStep("NightDutyBatteryStash", Enum.RenderPriority.Camera.Value + 1, update)
end

return BatteryStashController
