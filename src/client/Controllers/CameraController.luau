--[[
	CameraController — 1인칭 고정 시점. 정본: FPController.CameraLook.
	눈높이 = 발바닥 + EyeHeight, 상하 −85°~85°, 몸은 좌우 회전만 따라감.
	Roblox 기본 카메라는 상하 80°에서 막히므로 Scriptable로 직접 움직인다.

	CameraController.Enabled = false 면 카메라를 건드리지 않는다(연출이 카메라를 가져갈 때).
	CameraController.Offsets[이름] = { Shift = Vector3(월드 stud), Rotation = CFrame(시선 기준) } — 연출의 흔들림·넘어짐(ViolationScare·ScreenFx).
	ClientState Cutscene이면 마우스 시점을 받지 않는다.
	ClientState DocumentOpen이면 마우스를 풀고 커서를 보이게 한다(문서 UI 조작용).
	Studio Play에서는 게임 화면을 클릭할 때까지 커서를 묶지 않는다(같은 PC로 다른 일을 할 수 있게). 창 포커스를 잃으면 다시 푼다.

	서버가 순간이동·연출 뒤 시선을 정할 때: 캐릭터 속성 "FaceLook" = Vector3(yaw°, pitch°, 아무 값)
	— 값이 바뀔 때마다 그 방향으로 돌린다(같은 방향을 다시 주려면 Z를 바꾼다).
	yaw 0 = −Z 방향, −90 = +X, 90 = −X.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerRules = require(ReplicatedStorage.Shared.Config.PlayerRules)
local ClientState = require(ReplicatedStorage.Shared.ClientState)

local CameraController = {}
CameraController.Enabled = true
CameraController.Offsets = {}

local player = Players.LocalPlayer
local character, humanoid, root
local yaw, pitch = 0, 0 -- 도
local mouseHeld = not RunService:IsStudio() -- 커서를 묶어도 되는지. 게시된 게임은 늘 true

-- 내 몸은 내 화면에서 숨긴다(다른 플레이어에겐 보임). bind 때 한 번 + DescendantAdded로 새로 붙은 조각만 처리한다.
-- Roblox 기본 투명도 컨트롤러가 값을 되돌리니(Play에서 확인), 바뀔 때만 다시 1로 잡는다 — 매 프레임 순회 없이 이벤트로.
local function hideLocal(d)
	if d:IsA("BasePart") or d:IsA("Decal") then
		d.LocalTransparencyModifier = 1
		d:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
			if d.LocalTransparencyModifier ~= 1 then
				d.LocalTransparencyModifier = 1
			end
		end)
	end
end

local function bind(char)
	character = char
	humanoid = char:WaitForChild("Humanoid")
	root = char:WaitForChild("HumanoidRootPart")
	humanoid.AutoRotate = false
	local _, y = root.CFrame:ToOrientation()
	yaw, pitch = math.deg(y), 0
	for _, d in ipairs(char:GetDescendants()) do
		hideLocal(d)
	end
	char.DescendantAdded:Connect(hideLocal)
	char:GetAttributeChangedSignal("FaceLook"):Connect(function()
		local v = char:GetAttribute("FaceLook")
		if typeof(v) == "Vector3" then
			CameraController.SetLook(v.X, v.Y)
		end
	end)
end

function CameraController.GetLook()
	return yaw, pitch
end

function CameraController.SetLook(newYaw, newPitch)
	yaw = newYaw
	pitch = math.clamp(newPitch, PlayerRules.PitchMin, PlayerRules.PitchMax)
end

-- 발바닥 기준 눈 위치
function CameraController.GetEyePosition()
	if not (root and humanoid) then
		return nil
	end
	local p = root.Position
	local feetY = p.Y - root.Size.Y / 2 - humanoid.HipHeight
	return Vector3.new(p.X, feetY + PlayerRules.EyeHeight, p.Z)
end

local function update()
	local camera = workspace.CurrentCamera
	if not CameraController.Enabled or not (root and root.Parent and humanoid) then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable

	local documentOpen = ClientState.Get("DocumentOpen")
	local showCursor = documentOpen == true or not mouseHeld
	if UserInputService.MouseIconEnabled ~= showCursor then
		UserInputService.MouseIconEnabled = showCursor
	end
	if showCursor then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	elseif not ClientState.Get("Paused") then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		if not ClientState.Get("Caught") and not ClientState.Get("Cutscene") and not ClientState.Get("ControlsHeld") then
			local d = UserInputService:GetMouseDelta()
			local s = PlayerRules.LookDegreesPerPixel
			yaw -= d.X * s
			pitch = math.clamp(pitch - d.Y * s, PlayerRules.PitchMin, PlayerRules.PitchMax)
		end
	end

	local yawCF = CFrame.Angles(0, math.rad(yaw), 0)
	local shift, rot = Vector3.zero, CFrame.identity
	for _, o in CameraController.Offsets do
		shift += o.Shift or Vector3.zero
		rot *= o.Rotation or CFrame.identity
	end
	camera.CFrame = CFrame.new(CameraController.GetEyePosition() + shift) * yawCF * CFrame.Angles(math.rad(pitch), 0, 0) * rot
	root.CFrame = CFrame.new(root.Position) * yawCF
end

function CameraController.Start()
	UserInputService.MouseIconEnabled = not mouseHeld
	if RunService:IsStudio() then
		-- UI를 누른 클릭도 센다: 계약서를 클릭으로 닫으면 전처럼 바로 묶인다.
		UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				mouseHeld = true
			end
		end)
		UserInputService.WindowFocusReleased:Connect(function()
			mouseHeld = false
		end)
	end
	if player.Character then
		task.spawn(bind, player.Character)
	end
	player.CharacterAdded:Connect(bind)
	RunService:BindToRenderStep("NightDutyCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return CameraController
