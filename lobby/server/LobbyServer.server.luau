--[[
	LobbyServer — 팀 생성·참가·승낙·강퇴·출발(서버 권한)과 게시판 표시.
	클라이언트 요청은 Remotes.Action(종류, 값), 현황은 State, 안내는 Notice로 보낸다.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.LobbyShared.LobbyConfig)

local remotes = Instance.new("Folder")
remotes.Name = "LobbyRemotes"
local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local actionRemote, stateRemote, noticeRemote = remote("Action"), remote("State"), remote("Notice")
remotes.Parent = ReplicatedStorage

local teams = {} -- [번호 1..MaxTeams] = { id, open, capacity, members = {Player}, requests = {[Player]=true}, launching }
local lastAction = {}

local function teamOf(player)
	for id, team in pairs(teams) do
		if table.find(team.members, player) then
			return team, id
		end
	end
	return nil
end

local function notice(player, text)
	noticeRemote:FireClient(player, text)
end

local function person(p)
	return { userId = p.UserId, name = p.DisplayName }
end

---------------------------------------------------------------- 게시판
local board = workspace:WaitForChild("Alley"):WaitForChild("Props"):WaitForChild("NoticeBoard")
for _, child in ipairs(board:GetChildren()) do
	if child:IsA("SurfaceGui") or child:IsA("ProximityPrompt") or child:IsA("Attachment") then
		child:Destroy()
	end
end

local gui = Instance.new("SurfaceGui")
gui.Face = Enum.NormalId.Front
gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
gui.PixelsPerStud = 40
gui.LightInfluence = 0.35
gui.Parent = board

local HAND = Font.new("rbxasset://fonts/families/IndieFlower.json")
local BOLD = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Bold)
local INK = Color3.fromRGB(30, 28, 26)

local function label(parent, pos, size, text, font, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AutoLocalize = false
	l.Position, l.Size = pos, size
	l.Text = text
	l.FontFace = font or BOLD
	l.TextColor3 = color or INK
	l.TextScaled = true
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function sheet(pos, size, rotation)
	local f = Instance.new("Frame")
	f.Position, f.Size = pos, size
	f.Rotation = rotation or 0
	f.BackgroundColor3 = Color3.fromRGB(235, 231, 218)
	f.BorderSizePixel = 0
	f.Parent = gui
	return f
end

-- 왼쪽: 모집 글
local poster = sheet(UDim2.fromScale(0.015, 0.04), UDim2.fromScale(0.3, 0.92))
label(poster, UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.9, 0.13), "파견 근무자 모집", BOLD, Color3.fromRGB(220, 45, 45), Enum.TextXAlignment.Center)
for i, line in ipairs({ "철거 전 폐교 야간 순찰 - 5일", "지원 : 우측 게시판에 팀 신청 후", "          PC로 확정", "급료 : 9!99@#9&9 로벅스", "", "함께 지원할 경우 하나의 구역에", "작성바랍니다." }) do
	label(poster, UDim2.fromScale(0.06, 0.2 + (i - 1) * 0.082), UDim2.fromScale(0.9, 0.07), line).TextScaled = true
end

-- 오른쪽: 팀 카드 10칸(5 × 2). 정원이 1인 팀은 붙이지 않는다.
local cards = {}
local TILT = { -3, 2, -1.5, 3, -2, 2.5, -2.5, 1.5, -3, 2 }
for id = 1, Config.MaxTeams do
	local col, row = (id - 1) % 5, math.floor((id - 1) / 5)
	local card = sheet(UDim2.fromScale(0.335 + col * 0.132, 0.05 + row * 0.47), UDim2.fromScale(0.122, 0.43), TILT[id])
	card.Visible = false
	local title = label(card, UDim2.fromScale(0.06, 0.04), UDim2.fromScale(0.6, 0.12), "신청 팀 " .. id)
	local count = label(card, UDim2.fromScale(0.66, 0.04), UDim2.fromScale(0.3, 0.11), "", HAND, INK, Enum.TextXAlignment.Right)
	local names = {}
	for i = 1, Config.MaxTeamSize do
		names[i] = label(card, UDim2.fromScale(0.08, 0.2 + (i - 1) * 0.15), UDim2.fromScale(0.86, 0.13), "", HAND)
	end
	local footer = label(card, UDim2.fromScale(0.06, 0.85), UDim2.fromScale(0.9, 0.11), "", HAND)
	cards[id] = { card = card, title = title, count = count, names = names, footer = footer }
end

local prompt = Instance.new("ProximityPrompt")
prompt.Name = "ApplyPrompt"
prompt.ObjectText = "모집 게시판"
prompt.ActionText = "신청하기"
prompt.MaxActivationDistance = 22
prompt.RequiresLineOfSight = false
local anchor = Instance.new("Attachment")
anchor.Name = "PromptPoint"
anchor.CFrame = CFrame.new(0, -board.Size.Y / 2 + 1, -2)
anchor.Parent = board
prompt.Parent = anchor

---------------------------------------------------------------- 현황
local function refresh()
	for id, c in ipairs(cards) do
		local team = teams[id]
		c.card.Visible = team ~= nil and team.capacity > 1
		if team then
			c.count.Text = ("%d/%d"):format(#team.members, team.capacity)
			for i, l in ipairs(c.names) do
				l.Text = team.members[i] and team.members[i].DisplayName or ""
			end
			c.footer.Text = if #team.members >= team.capacity then "신청 불가(최대 인원)" elseif team.open then "자유 신청 가능" else "자유 신청 불가"
		end
	end

	local list = {}
	for id = 1, Config.MaxTeams do
		local team = teams[id]
		if team then
			local members = {}
			for _, p in ipairs(team.members) do
				table.insert(members, person(p))
			end
			table.insert(list, { id = id, open = team.open, capacity = team.capacity, members = members, launching = team.launching == true })
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do
		local mine, myId = teamOf(p)
		local pending, requests = nil, {}
		for id, team in pairs(teams) do
			if team.requests[p] then
				pending = id
			end
		end
		if mine and mine.members[1] == p then
			for requester in pairs(mine.requests) do
				table.insert(requests, person(requester))
			end
		end
		stateRemote:FireClient(p, { teams = list, myTeam = myId, pending = pending, requests = requests })
	end
end

local function dropRequests(player)
	for _, team in pairs(teams) do
		team.requests[player] = nil
	end
end

local function removeMember(team, id, player)
	local index = table.find(team.members, player)
	if not index then
		return
	end
	table.remove(team.members, index) -- 팀장이 나가면 다음 사람이 팀장(members[1])
	if #team.members == 0 then
		teams[id] = nil
	end
end

local function join(team, player)
	dropRequests(player)
	table.insert(team.members, player)
	if #team.members >= team.capacity then
		table.clear(team.requests)
	end
end

local function nearBoard(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - board.Position).Magnitude <= Config.ApplyDistance
end

---------------------------------------------------------------- 출발
local function launch(team)
	team.launching = true
	refresh()
	local members = table.clone(team.members)
	if RunService:IsStudio() then
		for _, p in ipairs(members) do
			notice(p, "Studio에서는 게임으로 이동할 수 없어요. 게시한 게임에서 확인해 주세요.")
		end
		team.launching = false
		refresh()
		return
	end
	for _, p in ipairs(members) do
		notice(p, "근무지로 이동합니다...")
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false) -- 같은 ID로 보낸 사람은 같은 새 서버에 모인다
	options:SetTeleportData({ teamSize = #members })
	local ok, err
	for _ = 1, 3 do
		ok, err = pcall(TeleportService.TeleportAsync, TeleportService, Config.GamePlaceId, members, options)
		if ok then
			break
		end
		task.wait(2)
	end
	if not ok then
		warn("[Lobby] 이동 실패:", err)
		for _, p in ipairs(members) do
			notice(p, "이동에 실패했어요. 다시 시도해 주세요.")
		end
	end
	task.delay(ok and 30 or 0, function()
		team.launching = false
		refresh()
	end)
end

---------------------------------------------------------------- 요청
local handlers = {}

function handlers.create(player, value)
	if teamOf(player) or type(value) ~= "table" or type(value.open) ~= "boolean" then
		return
	end
	local capacity = value.capacity
	if type(capacity) ~= "number" or capacity % 1 ~= 0 or capacity < 1 or capacity > Config.MaxTeamSize then
		return
	end
	if not nearBoard(player) then
		return notice(player, "게시판 앞에서 신청해 주세요.")
	end
	for id = 1, Config.MaxTeams do
		if not teams[id] then
			dropRequests(player)
			teams[id] = { open = value.open, capacity = capacity, members = { player }, requests = {} }
			return
		end
	end
	notice(player, "팀이 가득 찼어요(최대 10팀).")
end

function handlers.join(player, id)
	local team = type(id) == "number" and teams[id]
	if not team or teamOf(player) or team.launching then
		return
	end
	if #team.members >= team.capacity then
		return notice(player, "이 팀은 인원이 가득 찼어요.")
	end
	if not nearBoard(player) then
		return notice(player, "게시판 앞에서 신청해 주세요.")
	end
	if team.open then
		join(team, player)
	else
		dropRequests(player)
		team.requests[player] = true
		notice(team.members[1], player.DisplayName .. " 님이 참가를 신청했어요.")
	end
end

function handlers.cancel(player)
	dropRequests(player)
end

function handlers.leave(player)
	local team, id = teamOf(player)
	if team and not team.launching then
		removeMember(team, id, player)
	end
end

local function leaderTeam(player)
	local team, id = teamOf(player)
	if team and team.members[1] == player and not team.launching then
		return team, id
	end
	return nil
end

function handlers.answer(player, value)
	local team = leaderTeam(player)
	if not team or type(value) ~= "table" then
		return
	end
	local target = type(value.userId) == "number" and Players:GetPlayerByUserId(value.userId)
	if not target or not team.requests[target] then
		return
	end
	team.requests[target] = nil
	if value.accept == true and not teamOf(target) and #team.members < team.capacity then
		join(team, target)
	else
		notice(target, "참가 신청이 거절됐어요.")
	end
end

function handlers.kick(player, userId)
	local team, id = leaderTeam(player)
	local target = team and type(userId) == "number" and Players:GetPlayerByUserId(userId)
	if target and target ~= player and table.find(team.members, target) then
		removeMember(team, id, target)
		notice(target, "팀에서 내보내졌어요.")
	end
end

function handlers.start(player)
	local team = leaderTeam(player)
	if team then
		task.spawn(launch, team)
	end
end

function handlers.sync() end

actionRemote.OnServerEvent:Connect(function(player, kind, value)
	local handler = type(kind) == "string" and handlers[kind]
	local now = os.clock()
	if not handler or (lastAction[player] and now - lastAction[player] < 0.25) then
		return
	end
	lastAction[player] = now
	handler(player, value)
	refresh()
end)

Players.PlayerRemoving:Connect(function(player)
	lastAction[player] = nil
	dropRequests(player)
	local team, id = teamOf(player)
	if team then
		removeMember(team, id, player)
	end
	task.defer(refresh)
end)

TeleportService.TeleportInitFailed:Connect(function(player, _, message)
	warn("[Lobby] TeleportInitFailed:", player.Name, message)
	local team = teamOf(player)
	if team then
		team.launching = false
		refresh()
	end
	notice(player, "이동에 실패했어요. 다시 시도해 주세요.")
end)
