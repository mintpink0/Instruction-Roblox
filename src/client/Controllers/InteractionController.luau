--[[
	InteractionController — 조준선 상호작용. 정본: PlayerInteractor / InteractionHud / InteractionOutline.
	- 카메라에서 구(반경 AimRadius)를 한 번 쏘서 "처음 맞은 것 하나"만 대상. 벽 뒤·옆은 자연히 제외.
	- 맞은 조각의 조상 중 "Interactable" 태그가 붙은 것이 대상, 거리 ≤ 대상 Range.
	  조각에 InteractTarget(ObjectValue)이 있으면 그것이 대상(교탁 몸통 → 서랍, DoorService.linkBody).
	- 대상이 있으면 조준선 밝히기 + 안내 한 줄(Prompt 속성) + Highlight 외곽선.
	- [E] → 서버에 InteractRequest(대상). 결과 반영은 서버가 한다.
	  DutyAction 속성이 있는 대상(DutyController가 내 화면에만 만든 상자)은 Remotes.DutyAction으로 그 이름을 보낸다.
	  DutyArg 속성이 있으면 같이 보낸다(배터리 칸 ID — BatteryStashController).
	  OutlineTarget(ObjectValue) 자식이 있으면 외곽선은 그 대상에 그린다.
	  HoldOnly 속성이 있는 대상(LureController의 「점검」 미끼)은 [E]를 눌러도 아무것도 보내지 않는다. Quiet 속성이면 안내 줄만 보인다.
	- 붙잡힘·일시정지 중에는 대상 없음. 태블릿을 읽는 중에는 NotWhileReading 속성이 있는 대상(근무 지시 물건·전화)만 빠진다 — 문·배터리는 된다.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Config.InteractionRules)
local ClientState = require(ReplicatedStorage.Shared.ClientState)
local DutyController = require(script.Parent.DutyController)
local BatteryStashController = require(script.Parent.BatteryStashController)
local DeskStarterController = require(script.Parent.DeskStarterController)
local LureController = require(script.Parent:WaitForChild("LureController"))
local remote = ReplicatedStorage.Shared.Remotes.InteractRequest
local dutyRemote = ReplicatedStorage.Shared.Remotes:WaitForChild("DutyAction")

local InteractionController = {}

local player = Players.LocalPlayer
local targetChanged = Instance.new("BindableEvent")
local interacted = Instance.new("BindableEvent")
InteractionController.TargetChanged = targetChanged.Event -- (target | nil)
InteractionController.Interacted = interacted.Event -- (target) 클라이언트 쪽 즉시 반응용

local currentTarget = nil
local outlineT = 0
local crosshair, promptLabel
local highlight
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local maxRange = math.max(Rules.DefaultRange, Rules.PickupRange)

local function findInteractable(inst)
	local link = inst:FindFirstChild("InteractTarget")
	if link and link.Value then
		return link.Value
	end
	while inst and inst ~= workspace do
		if CollectionService:HasTag(inst, Rules.Tag) then
			return inst
		end
		inst = inst.Parent
	end
	return nil
end

local function aim()
	if ClientState.InteractionBlocked() then
		return nil
	end
	local camera = workspace.CurrentCamera
	local reading = ClientState.Get("TabletZoomed")
	local dutyCard = DutyController.AimedCard(camera) -- 출입 카드가 서랍·교탁보다 먼저([E]가 서랍을 같이 닫지 않게)
	if dutyCard and not reading then
		return dutyCard
	end
	local deskItem = DeskStarterController.AimedItem(camera)
	if deskItem then
		return deskItem
	end
	local battery = BatteryStashController.AimedBattery(camera)
	if battery then
		return battery
	end
	params.FilterDescendantsInstances = { player.Character }
	local origin = camera.CFrame.Position
	local hit = workspace:Spherecast(origin, Rules.AimRadius, camera.CFrame.LookVector * maxRange, params)
	if not hit then
		return nil
	end
	local target = findInteractable(hit.Instance)
	if not target or target:GetAttribute("Enabled") == false or (reading and target:GetAttribute("NotWhileReading")) then
		return nil
	end
	local range = target:GetAttribute("Range") or Rules.DefaultRange
	if hit.Distance > range then
		return nil
	end
	return target
end

function InteractionController.GetTarget()
	return currentTarget
end

local function setTarget(target)
	if target == currentTarget then
		return
	end
	if currentTarget then
		currentTarget:SetAttribute("Aimed", nil)
	end
	currentTarget = target
	if target then
		target:SetAttribute("Aimed", true) -- 가까운 배터리의 흐린 외곽선이 겹치지 않게(BatteryStashController)
	end
	outlineT = 0
	local outline = target and target:FindFirstChild("OutlineTarget")
	highlight.Adornee = outline and outline.Value or target
	highlight.Enabled = target ~= nil and not target:GetAttribute("Quiet")
	targetChanged:Fire(target)
end

local function update(dt)
	local lure = LureController.Step(dt, workspace.CurrentCamera)
	setTarget(aim() or lure)
	local quiet = currentTarget ~= nil and currentTarget:GetAttribute("Quiet") == true
	if quiet then highlight.Enabled = false end -- 누르는 도중에 끝날 수 있다(대상은 그대로)

	-- 조준선 밝기
	local goal = currentTarget and not quiet and Rules.CrosshairActiveAlpha or Rules.CrosshairIdleAlpha
	if crosshair then
		local a = 1 - crosshair.BackgroundTransparency
		a += (goal - a) * math.min(1, dt * Rules.CrosshairFadeSpeed)
		crosshair.BackgroundTransparency = 1 - a
	end

	-- 안내 한 줄
	if promptLabel then
		local text = currentTarget and currentTarget:GetAttribute("Prompt") or ""
		promptLabel.Text = text
		promptLabel.Visible = text ~= ""
	end

	-- 외곽선 페이드
	if currentTarget then
		outlineT = math.min(1, outlineT + dt / Rules.OutlineFade)
		highlight.OutlineTransparency = 1 - Rules.OutlineAlpha * outlineT
	end
end

local function onInteract(_, inputState)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if not currentTarget or currentTarget:GetAttribute("HoldOnly") or ClientState.InteractionBlocked() then
		return Enum.ContextActionResult.Pass
	end
	local duty = currentTarget:GetAttribute("DutyAction")
	if duty then
		dutyRemote:FireServer(duty, currentTarget:GetAttribute("DutyArg"))
	else
		remote:FireServer(currentTarget)
	end
	interacted:Fire(currentTarget)
	return Enum.ContextActionResult.Sink
end

function InteractionController.Start()
	-- HUD가 늦게 와도 상호작용·외곽선은 바로 동작하도록 UI 바인딩만 따로 기다린다(update는 crosshair·promptLabel이 nil이면 건너뜀).
	task.spawn(function()
		local hud = player:WaitForChild("PlayerGui"):WaitForChild("HUD")
		crosshair = hud:WaitForChild("Crosshair")
		promptLabel = hud:WaitForChild("Prompt")
	end)

	highlight = Instance.new("Highlight")
	highlight.Name = "InteractOutline"
	highlight.FillTransparency = 1
	highlight.OutlineColor = Rules.OutlineColor
	highlight.OutlineTransparency = 1
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = workspace.CurrentCamera

	ContextActionService:BindAction("NightDutyInteract", onInteract, false, Rules.Key)
	RunService:BindToRenderStep("NightDutyInteract", Enum.RenderPriority.Camera.Value + 2, update)
end

return InteractionController
