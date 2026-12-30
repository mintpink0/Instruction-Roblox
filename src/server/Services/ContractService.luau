--[[
	ContractService — 리스폰 방 PC의 파견 근무 계약서와 출근 승인.

	- "Contract" 상호작용: 계약서 화면은 클라이언트(ContractController)가 연다. 서버는 핸들러만 등록.
	- 출근 승인(Remotes.ContractSigned, 서명 점 수): 처음이면 서명 길이를 확인하고 플레이어 속성 ContractSigned = true.
	  승인하면 플레이어 속성 ClockInApproved = true.
	- 승인 취소(Remotes.ClockInCancel): 대기 팝업의 X/취소 → ClockInApproved = false. 다시 [출근]을 눌러야 한다.
	- 현황: ReplicatedStorage.Shared.ClockInState 속성 Ready(승인한 사람 수) · Total(서버 인원). 입장·퇴장 즉시 다시 센다.
	- Ready == Total 이면 출발:
	  1) Remotes.ClockInComplete("loading", LOAD_TIME) → 클라이언트가 팝업에 로딩 막대를 채우고 화면을 어둡게 한다.
	  2) LOAD_TIME 뒤 밤 시작(NightService.BeginDay — 일차 소개, 경비실 출근 자리 MapData.PlayerStart로 옮긴다)
	     + 여럿이면 서로 안 겹치게 벌려 세운다. 일차 = 플레이어 속성 NightDay(없으면 1).
	  3) Remotes.ClockInComplete("done") → 클라이언트가 창을 닫고 화면을 밝힌다. ContractService.AllClockedIn(players)를 쏜다.
	  로딩 중에는 취소를 받지 않는다. 그사이 나간 사람은 빼고, 들어온 사람은 다음 차례를 기다린다.

	Studio에 있어야 하는 인스턴스(Rojo 밖): Remotes.ContractSigned · Remotes.ClockInCancel · Remotes.ClockInComplete (RemoteEvent),
	Shared.ClockInState (Configuration, 속성 Ready·Total).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InteractionService = require(ServerScriptService.Services.InteractionService)
local NightService = require(ServerScriptService.Services.NightService)
local MapData = require(ReplicatedStorage.Shared.MapData)
local Remotes = ReplicatedStorage.Shared.Remotes
local requestRemote = Remotes:WaitForChild("ContractSigned")
local cancelRemote = Remotes:WaitForChild("ClockInCancel")
local completeRemote = Remotes:WaitForChild("ClockInComplete")
local state = ReplicatedStorage.Shared:WaitForChild("ClockInState")

local ContractService = {}

local allClockedIn = Instance.new("BindableEvent")
ContractService.AllClockedIn = allClockedIn.Event -- ({ Player })

local MIN_STROKE_POINTS = 8 -- 너무 짧은 서명(점 하나)은 받지 않는다
local SPREAD = 2.6 -- 여럿을 옮길 때 서로 겹치지 않게 벌리는 간격(stud)
local LOAD_TIME = 1 -- 출발 전 로딩 연출(초)

local approved = {} -- [player] = true
local leaving = nil -- PlayerRemoving 중인 플레이어(GetPlayers에 아직 들어 있다)
local launching = false

-- 로비에서 팀으로 온 경우: 팀원이 다 도착할 때까지 출발하지 않는다(안 오면 ARRIVE_WAIT 뒤 포기)
local LOBBY_PLACE_ID = 85140916320333
local ARRIVE_WAIT = 90
local expected = 0 -- 와야 하는 팀 인원(0 = 기다리지 않음)
local expectedSet = false

local function present()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= leaving then
			table.insert(list, p)
		end
	end
	return list
end

-- 경비실 출근 자리 둘레에서 비어 있는 자리를 차례로 고른다
local function startSpots(count)
	local start = MapData.PlayerStart
	local look = start.Look.Unit
	local right = look:Cross(Vector3.yAxis).Unit
	local offsets = { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, -1 }, { -1, -1 }, { 2, 0 }, { -2, 0 }, { 2, -1 }, { -2, -1 }, { 0, 1 }, { 1, 1 }, { -1, 1 } }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local chars = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(chars, p.Character)
		end
	end
	params.FilterDescendantsInstances = chars
	params.RespectCanCollide = true

	local spots = {}
	for _, o in ipairs(offsets) do
		local pos = start.Position + right * (o[1] * SPREAD) + look * (o[2] * SPREAD)
		if #workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(2, 4.5, 2), params) == 0 then
			table.insert(spots, pos)
		end
		if #spots >= count then
			break
		end
	end
	while #spots < count do
		table.insert(spots, start.Position)
	end
	return spots, look
end

local function sendToGuardRoom(players)
	local spots, look = startSpots(#players)
	-- 카메라 시선 속성(CameraController): yaw 0 = −Z, −90 = +X
	local yaw = math.deg(math.atan2(-look.X, -look.Z))
	for i, p in ipairs(players) do
		local character = p.Character
		if character then
			character:PivotTo(CFrame.lookAlong(spots[i], look))
			character:SetAttribute("FaceLook", Vector3.new(yaw, 0, os.clock() % 1))
		end
	end
end

local function publish()
	local list = present()
	local ready = 0
	for _, p in ipairs(list) do
		if approved[p] then
			ready += 1
		end
	end
	state:SetAttribute("Ready", ready)
	local total = math.max(#list, expected)
	state:SetAttribute("Total", total)

	if launching or #list == 0 or ready < total then
		return
	end
	-- 모두 승인 → 로딩 후 경비실에서 밤 시작
	launching = true
	task.defer(function()
		local everyone = present()
		for _, p in ipairs(everyone) do
			if not approved[p] then
				launching = false
				return -- 그 사이 누가 들어오거나 취소했다
			end
		end
		for _, p in ipairs(everyone) do
			completeRemote:FireClient(p, "loading", LOAD_TIME)
		end
		task.wait(LOAD_TIME)

		local going = {}
		for _, p in ipairs(everyone) do
			if p.Parent == Players then
				table.insert(going, p)
			end
		end
		for _, p in ipairs(going) do
			local ok, err = pcall(NightService.BeginDay, p, p:GetAttribute("NightDay") or 1)
			if not ok then
				warn("[ContractService] 밤 시작 실패:", p.Name, err)
			end
		end
		sendToGuardRoom(going) -- Begin은 모두 같은 자리에 세운다 — 겹치지 않게 벌린다(같은 경비실 안)
		for _, p in ipairs(going) do
			approved[p] = nil
			p:SetAttribute("ClockInApproved", false)
			completeRemote:FireClient(p, "done")
		end
		launching = false
		publish()
		allClockedIn:Fire(going)
	end)
end

local function setApproved(player, on)
	approved[player] = on or nil
	player:SetAttribute("ClockInApproved", on == true)
	publish()
end

local function noteTeam(player)
	local join = player:GetJoinData()
	local data = join.TeleportData
	if expectedSet or join.SourcePlaceId ~= LOBBY_PLACE_ID or type(data) ~= "table" or type(data.teamSize) ~= "number" then
		return
	end
	expectedSet = true
	expected = math.clamp(math.floor(data.teamSize), 1, 4)
	task.delay(ARRIVE_WAIT, function()
		expected = 0
		publish()
	end)
end

function ContractService.Start()
	InteractionService.Register("Contract", function()
		-- 화면은 클라이언트가 연다
	end)

	requestRemote.OnServerEvent:Connect(function(player, pointCount)
		if not player:GetAttribute("ContractSigned") then
			if type(pointCount) ~= "number" or pointCount < MIN_STROKE_POINTS then
				return
			end
			player:SetAttribute("ContractSigned", true)
		end
		if not approved[player] then
			setApproved(player, true)
		end
	end)

	cancelRemote.OnServerEvent:Connect(function(player)
		if approved[player] and not launching then -- 로딩이 시작되면 취소할 수 없다
			setApproved(player, false)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		noteTeam(player)
		publish()
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		noteTeam(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		approved[player] = nil
		expected = math.max(0, expected - 1) -- 나간 팀원은 더 기다리지 않는다
		leaving = player
		publish()
		leaving = nil
	end)
	publish()
end

return ContractService
