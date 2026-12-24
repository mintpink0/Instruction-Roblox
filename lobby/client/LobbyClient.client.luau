--[[
	LobbyClient — 게시판 [신청하기] 팝업(참가 / 생성)과 좌하단 소속 팀 패널.
	판단은 전부 서버(LobbyServer)가 하고, 여기서는 보여주고 요청만 보낸다.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Config = require(ReplicatedStorage:WaitForChild("LobbyShared"):WaitForChild("LobbyConfig"))
local remotes = ReplicatedStorage:WaitForChild("LobbyRemotes")
local actionRemote = remotes:WaitForChild("Action")
local player = Players.LocalPlayer

local state = { teams = {}, requests = {} }
local view = nil -- nil(닫힘) | "ask" | "join" | "create"
local createOpen, createSize = true, Config.MaxTeamSize

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(16, 16, 18)
local GRAY = Color3.fromRGB(70, 70, 76)
local ACCENT = Color3.fromRGB(214, 160, 40)
local RED = Color3.fromRGB(190, 55, 50)

local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do
		i[k] = v
	end
	i.Parent = parent
	return i
end

local screen = new("ScreenGui", { Name = "LobbyGui", ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))

local function panel(props)
	local f = new("Frame", { BackgroundColor3 = DARK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false, AutomaticSize = Enum.AutomaticSize.Y }, screen)
	for k, v in pairs(props) do
		f[k] = v
	end
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, f)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, f)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	return f
end

local popup = panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 0) })
local side = panel({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.fromOffset(270, 0) })

local order = 0
local function clear(f)
	for _, c in ipairs(f:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
local function text(parent, str, height, size, color)
	order += 1
	return new("TextLabel", {
		Text = str, LayoutOrder = order, Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, AutoLocalize = false,
		Font = Enum.Font.GothamBold, TextSize = size or 15, TextColor3 = color or WHITE, TextWrapped = true,
	}, parent)
end
local function row(parent, height)
	order += 1
	local f = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1 }, parent)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalFlex = Enum.UIFlexAlignment.Fill, SortOrder = Enum.SortOrder.LayoutOrder }, f)
	return f
end
local function button(parent, str, color, onClick)
	order += 1
	local b = new("TextButton", {
		Text = str, LayoutOrder = order, Size = UDim2.new(0, 60, 1, 0), BackgroundColor3 = color or GRAY, BorderSizePixel = 0, AutoLocalize = false,
		Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = WHITE,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	b.Activated:Connect(onClick)
	return b
end

local function send(kind, value)
	actionRemote:FireServer(kind, value)
end

local render

local function myTeam()
	for _, t in ipairs(state.teams) do
		if t.id == state.myTeam then
			return t
		end
	end
	return nil
end

local function open(v)
	view = v
	render()
end

local function renderPopup()
	clear(popup)
	popup.Visible = view ~= nil
	if not view then
		return
	end
	if state.myTeam then
		text(popup, ("이미 팀 %d에 신청했어요."):format(state.myTeam), 30, 18)
	elseif state.pending then
		text(popup, ("팀 %d 팀장의 승낙을 기다리는 중..."):format(state.pending), 30, 18)
		button(row(popup, 38), "신청 취소", RED, function()
			send("cancel")
		end)
	elseif view == "ask" then
		text(popup, "근무 신청하겠습니까?", 40, 20)
		local r = row(popup, 70)
		button(r, "팀으로 참가하기", GRAY, function()
			open("join")
		end)
		button(r, "팀 생성하기", GRAY, function()
			open("create")
		end)
	elseif view == "join" then
		text(popup, "참가할 팀", 30, 18)
		local any = false
		for _, t in ipairs(state.teams) do
			if t.capacity > 1 then
				any = true
				local full = #t.members >= t.capacity
				local r = row(popup, 34)
				local info = text(r, ("팀 %d  %d/%d  %s"):format(t.id, #t.members, t.capacity, t.members[1].name), 34, 14)
				info.Size = UDim2.new(0, 240, 1, 0)
				info.TextXAlignment = Enum.TextXAlignment.Left
				info.TextTruncate = Enum.TextTruncate.AtEnd
				button(r, if full then "마감" elseif t.open then "참가" else "신청", if full then GRAY else ACCENT, function()
					if not full then
						send("join", t.id)
					end
				end)
			end
		end
		if not any then
			text(popup, "아직 참가할 수 있는 팀이 없어요.", 30, 14)
		end
	elseif view == "create" then
		text(popup, "팀 설정", 30, 18)
		local r = row(popup, 36)
		button(r, "자유 신청 가능", if createOpen then ACCENT else GRAY, function()
			createOpen = true
			render()
		end)
		button(r, "자유 신청 불가", if createOpen then GRAY else ACCENT, function()
			createOpen = false
			render()
		end)
		text(popup, "팀 최대 인원", 20, 14)
		local sizes = row(popup, 36)
		for n = 1, Config.MaxTeamSize do
			button(sizes, n .. "명", if createSize == n then ACCENT else GRAY, function()
				createSize = n
				render()
			end)
		end
		button(row(popup, 40), "팀 만들기", ACCENT, function()
			send("create", { open = createOpen, capacity = createSize })
		end)
	end
	button(row(popup, 30), if view == "ask" or state.myTeam or state.pending then "닫기" else "뒤로", DARK, function()
		if view == "ask" or state.myTeam or state.pending then
			open(nil)
		else
			open("ask")
		end
	end)
end

local function renderSide()
	clear(side)
	local team = myTeam()
	side.Visible = team ~= nil
	if not team then
		return
	end
	local leader = team.members[1].userId == player.UserId
	text(side, ("팀 %d  (%d/%d)"):format(team.id, #team.members, team.capacity), 24, 17, ACCENT)
	for i, m in ipairs(team.members) do
		local r = row(side, 26)
		local name = text(r, (if i == 1 then "[팀장] " else "") .. m.name, 26, 14)
		name.Size = UDim2.new(0, 190, 1, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		if leader and i > 1 then
			local x = button(r, "X", RED, function()
				send("kick", m.userId)
			end)
			x.Size = UDim2.new(0, 28, 1, 0)
			new("UIFlexItem", { FlexMode = Enum.UIFlexMode.None }, x)
		end
	end
	for _, q in ipairs(state.requests) do
		local r = row(side, 28)
		local name = text(r, "신청: " .. q.name, 28, 13)
		name.Size = UDim2.new(0, 130, 1, 0)
		name.TextTruncate = Enum.TextTruncate.AtEnd
		button(r, "승낙", ACCENT, function()
			send("answer", { userId = q.userId, accept = true })
		end)
		button(r, "거절", GRAY, function()
			send("answer", { userId = q.userId, accept = false })
		end)
	end
	if leader then
		button(row(side, 38), if team.launching then "이동 중..." else "근무하러 가기", ACCENT, function()
			send("start")
		end)
	end
	button(row(side, 28), "팀 나가기", GRAY, function()
		send("leave")
	end)
end

render = function()
	renderPopup()
	renderSide()
end

local toast = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.fromOffset(460, 40), Visible = false,
	BackgroundColor3 = DARK, BackgroundTransparency = 0.2, BorderSizePixel = 0, AutoLocalize = false,
	Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = WHITE, TextWrapped = true,
}, screen)
new("UICorner", {}, toast)
local toastId = 0
remotes:WaitForChild("Notice").OnClientEvent:Connect(function(str)
	toastId += 1
	local mine = toastId
	toast.Text, toast.Visible = str, true
	task.delay(4, function()
		if toastId == mine then
			toast.Visible = false
		end
	end)
end)

remotes:WaitForChild("State").OnClientEvent:Connect(function(newState)
	local joined = newState.myTeam and not state.myTeam
	state = newState
	if joined then
		view = nil
	end
	render()
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "ApplyPrompt" then
		open("ask")
	end
end)

send("sync")
