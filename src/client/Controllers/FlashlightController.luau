--[[
	FlashlightController — 좌클릭으로 켜고 끄는 1인칭 손전등(내 화면). 정본: FlashlightRelay.cs.
	켜짐 상태는 서버에 알린다(캐릭터 속성 FlashlightOn) — 배터리 소모·다른 플레이어 표시에 쓴다.

	배터리가 붙는 곳(다음 단계):
	  FlashlightController.CanTurnOn = function() return true end   -- 켜기 허용 여부(빈 배터리·줍기 전 등)
	  FlashlightController.SetOutput(brightnessMul, rangeMul, tint?)  -- 약해짐·깜빡임
	  FlashlightController.Toggled  (on)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Config.FlashlightRules)
local ClientState = require(ReplicatedStorage.Shared.ClientState)
local remote = ReplicatedStorage.Shared.Remotes.FlashlightState

local FlashlightController = {}

local toggled = Instance.new("BindableEvent")
FlashlightController.Toggled = toggled.Event
FlashlightController.CanTurnOn = function()
	return true
end

local player = Players.LocalPlayer
local holder, light, near -- near = 근접 보조등
local isOn = false
local lastLocalToggle = 0
local brightnessMul, rangeMul, tint = 1, 1, nil
local dryFlash = false
local cut = false -- 연출의 순간 끊김(켜짐 상태·배터리 밝기는 그대로)

local function apply()
	if not light then
		return
	end
	light.Enabled = (isOn or dryFlash) and brightnessMul > 0 and not cut
	light.Brightness = Rules.Brightness * brightnessMul
	light.Range = math.min(60, Rules.Range * rangeMul)
	light.Color = tint or Rules.Color
	near.Enabled = light.Enabled
	near.Brightness = Rules.NearBrightness * brightnessMul
	near.Range = Rules.NearBack + Rules.NearReach * rangeMul
	near.Color = light.Color
end

function FlashlightController.IsOn()
	return isOn
end

function FlashlightController.SetOn(on)
	on = on and true or false
	if on == isOn then
		return
	end
	isOn = on
	lastLocalToggle = os.clock()
	apply()
	ClientState.Set("FlashlightOn", on)
	remote:FireServer(on)
	toggled:Fire(on)
end

-- 서버 값(캐릭터 속성 FlashlightOn)을 따른다: 배터리 0·교체 중 강제 끔/교체 끝 다시 켬, 거부된 켜기
local function syncFromServer()
	local c = player.Character
	if not c or os.clock() - lastLocalToggle < 0.5 then
		return
	end
	local server = c:GetAttribute("FlashlightOn") == true
	if server ~= isOn then
		isOn = server
		apply()
		ClientState.Set("FlashlightOn", isOn)
		toggled:Fire(isOn)
	end
end

-- 배터리 0%에서 켜기: 잠깐 희미한 빛(밝기는 SetOutput으로 줌)
function FlashlightController.SetDryFlash(on)
	dryFlash = on
	apply()
end

function FlashlightController.SetCut(on)
	cut = on
	apply()
end

function FlashlightController.SetOutput(bMul, rMul, color)
	brightnessMul, rangeMul, tint = bMul, rMul, color
	apply()
end

local function onToggle(_, inputState)
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if ClientState.Get("Paused") or ClientState.Get("Caught") then
		return Enum.ContextActionResult.Pass
	end
	if not isOn and not FlashlightController.CanTurnOn() then
		toggled:Fire(false) -- 켜기 실패(빈 배터리 딱깍 등은 배터리 쪽에서)
		return Enum.ContextActionResult.Sink
	end
	FlashlightController.SetOn(not isOn)
	return Enum.ContextActionResult.Sink
end

function FlashlightController.Start()
	holder = Instance.new("Part")
	holder.Name = "FlashlightHolder"
	holder.Size = Vector3.new(0.1, 0.1, 0.1)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Angle = Rules.Angle
	light.Shadows = Rules.Shadows
	light.Parent = holder
	local back = Instance.new("Attachment")
	back.Name = "NearBack"
	back.CFrame = CFrame.new(0, 0, Rules.NearBack)
	back.Parent = holder
	near = Instance.new("SpotLight")
	near.Name = "NearLight"
	near.Face = Enum.NormalId.Front
	near.Angle = Rules.Angle
	near.Shadows = false
	near.Parent = back
	holder.Parent = workspace.CurrentCamera
	apply()

	RunService:BindToRenderStep("NightDutyFlashlight", Enum.RenderPriority.Camera.Value + 3, function()
		holder.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(Rules.Offset)
		syncFromServer()
	end)
	ContextActionService:BindAction("NightDutyFlashlight", onToggle, false, Rules.ToggleKey)
	player.CharacterAdded:Connect(function()
		-- 리스폰: 서버 속성이 새로 시작한다. 로컬 상태를 밀어 넣지 않고 서버 값을 따른다(단방향).
		-- 로컬 토글 여유 시간을 지워 매 프레임 syncFromServer가 바로 맞춘다.
		lastLocalToggle = 0
		syncFromServer()
	end)
	if Rules.StartsOn then
		FlashlightController.SetOn(true)
	end
end

return FlashlightController
