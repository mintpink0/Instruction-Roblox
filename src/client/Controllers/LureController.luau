--[[
	LureController — 역설 문자의 「점검」 미끼(내 화면). 정본: ParadoxLure.cs.
	서버(ParadoxLureService)가 NightHud "lures"로 보낸 소품을 겨누면 점검 대상처럼 외곽선과 안내가 뜨고, [E]를 누르고 있으면 「점검」한다.
	다 눌러도 서버에 아무것도 보내지 않는다. 외곽선·조준선·안내 줄은 InteractionController가 Step이 돌려준 대상으로 그린다.
	  대상 속성: Prompt = 안내 글, HoldOnly = 짧게 눌러도 아무 일 없음, Quiet = 외곽선·조준선을 켜지 않음. 자식 OutlineTarget = 외곽선을 그릴 소품.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientState = require(Shared.ClientState)
local LureData = require(Shared:WaitForChild("LureData"))
local LureHold = require(Shared:WaitForChild("LureHold"))
local UnityFrame = require(Shared.UnityFrame)
local InteractionRules = require(Shared.Config.InteractionRules)

local AT_SLACK = 0.1 -- 같은 이름의 다른 소품과 가르는 자리 오차(stud)

local LureController = {}

local lures = {} -- key -> { mesh, at, hold, armed, target, outline }
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true -- 보이지 않는 판정 상자는 가리지 않는다(유니티는 트리거를 무시)

-- [E]를 누르고 있는지(시험에서 바꿔 끼운다).
function LureController.Holding()
	return UserInputService:IsKeyDown(InteractionRules.Key)
end

local function show(list)
	for _, l in lures do l.armed = false end
	for _, spec in list do
		local l = lures[spec.key]
		if not l then
			local target = Instance.new("Folder")
			target.Name = "ParadoxLure"
			target:SetAttribute("HoldOnly", true)
			local outline = Instance.new("ObjectValue")
			outline.Name = "OutlineTarget"
			outline.Parent = target
			l = { mesh = spec.mesh, at = spec.at, hold = LureHold.new(), target = target, outline = outline }
			lures[spec.key] = l
		end
		l.armed = true
	end
end

-- 조준선이 처음 맞힌 소품(없으면 nil).
local function aimedPart(camera)
	if ClientState.InteractionBlocked() or ClientState.Get("TabletZoomed") then return nil end
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character }
	local hit = workspace:Spherecast(camera.CFrame.Position, UnityFrame.ToStuds(LureData.AimRadius), camera.CFrame.LookVector * UnityFrame.ToStuds(LureData.Reach), params)
	return hit and hit.Instance
end

-- 매 프레임 한 번. 반환: 겨눈 미끼의 상호작용 대상(없으면 nil).
function LureController.Step(dt, camera)
	if next(lures) == nil then return nil end
	local part = aimedPart(camera)
	local holding = LureController.Holding()
	local found = nil
	for _, l in lures do
		local aimed = part ~= nil and string.find(part.Name, l.mesh, 1, true) ~= nil and (part.Position - l.at).Magnitude <= AT_SLACK
		local text, hot = l.hold:Step(dt, l.armed, aimed, holding)
		if text then
			l.outline.Value = part
			l.target:SetAttribute("Prompt", text)
			l.target:SetAttribute("Quiet", not hot)
			found = l.target
		end
	end
	return found
end

function LureController.Start()
	Shared.Remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		if kind == "lures" then show(payload) end
	end)
end

return LureController
