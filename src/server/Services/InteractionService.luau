--[[
	InteractionService — [E] 요청을 받아 검증하고 종류별 핸들러에 넘긴다(서버 권한).

	다른 서비스가 등록한다:
	  InteractionService.Register("Door", function(player, target) ... end)

	검증: 태그·Enabled · 요청 간격 · 머리에서 대상 상자(AimBody가 있으면 그 몸통도, 가까운 쪽)까지 거리 ≤ Range + 여유.
	자세한 규칙(잠김·열쇠 등)은 각 핸들러가 판단한다.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.Config.InteractionRules)
local remote = ReplicatedStorage.Shared.Remotes.InteractRequest

local InteractionService = {}

local handlers = {}
local lastRequest = {}

function InteractionService.Register(kind, handler)
	assert(handlers[kind] == nil, "이미 등록된 상호작용 종류: " .. tostring(kind))
	handlers[kind] = handler
end

-- 점에서 대상(모델 또는 파트)의 회전 상자까지 거리
function InteractionService.DistanceTo(target, point)
	local cf, size
	if target:IsA("Model") then
		cf, size = target:GetBoundingBox()
	elseif target:IsA("BasePart") then
		cf, size = target.CFrame, target.Size
	else
		return math.huge
	end
	local p = cf:PointToObjectSpace(point)
	local h = size / 2
	local q = Vector3.new(math.clamp(p.X, -h.X, h.X), math.clamp(p.Y, -h.Y, h.Y), math.clamp(p.Z, -h.Z, h.Z))
	return (p - q).Magnitude
end

local function onRequest(player, target)
	if typeof(target) ~= "Instance" or not target:IsDescendantOf(workspace) then
		return
	end
	if not CollectionService:HasTag(target, Rules.Tag) or target:GetAttribute("Enabled") == false then
		return
	end

	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < Rules.RequestCooldown then
		return
	end
	lastRequest[player] = now

	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid or humanoid.Health <= 0 then
		return
	end

	local range = (target:GetAttribute("Range") or Rules.DefaultRange) + Rules.ServerRangeSlack
	local distance = InteractionService.DistanceTo(target, head.Position)
	local body = target:FindFirstChild("AimBody")
	if body and body.Value then
		distance = math.min(distance, InteractionService.DistanceTo(body.Value, head.Position))
	end
	if distance > range then
		return
	end

	local kind = target:GetAttribute("InteractKind")
	local handler = handlers[kind]
	if not handler then
		warn("[InteractionService] 핸들러 없음:", kind, target:GetFullName())
		return
	end
	handler(player, target)
end

function InteractionService.Start()
	remote.OnServerEvent:Connect(onRequest)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)
end

return InteractionService
