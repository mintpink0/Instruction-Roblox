--[[
	DutyController — 근무 지시 물건의 겉모습과 겨눔 상자(내 화면에만). 정본: DutyPickupItem.cs · DutyCards.cs · DutyLogBook.cs · ShiftEndPhone.cs · PhoneRinger.cs.
	서버(DutyService)가 Remotes.NightHud "duty"로 보낸 상태를 그대로 반영한다(멱등). [E]는 InteractionController가 DutyAction 속성을 보고 서버에 보낸다.
	물건: 근무일지·전화(맵 메시에 외곽선) · 도서관 biology 책(맵 메시 — 주우면 내 화면에서만 숨김) · 출입 카드(과학실 교탁 위 / 1-3 서랍 속) · 열쇠함.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapData = require(Shared:WaitForChild("MapData"))
local DutySpots = require(Shared:WaitForChild("DutySpots"))
local Rules = require(Shared.Config.InteractionRules)

local M = 1 / 0.28
local Duty = MapData.Duty
local CARD = Duty.CardSize
local CARD_AIM_SLACK = 0.09 * M -- DutyCards.CardAimSlack
local SEEN_DISTANCE = 16 * M -- 눈앞에서 카드가 생기지 않게
local KEYBOX_OUT = Vector3.zAxis -- 카드함 앞면 방향(맵에서 레이로 확인)

local DutyController = {}

local folder, state
local targets = {} -- 이름 -> 겨눔 상자
local card, cardKind, placedCard
local outlineCache = {}
local nextSearch = {} -- 이름 -> 다시 찾을 시각

local function part(name, size, cf, color, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color = size, cf, color or Color3.new(1, 1, 1)
	p.Transparency = transparency or 0
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = folder
	return p
end

local function aimBox(action, size, cf, reach)
	local p = part("duty.aim." .. action, size, cf, nil, 1)
	p:SetAttribute("DutyAction", action)
	p:SetAttribute("Range", reach)
	p:SetAttribute("Enabled", false)
	p:SetAttribute("NotWhileReading", true) -- 태블릿을 확대한 동안은 겨눌 수 없다(각 물건의 CanInteract)
	local outline = Instance.new("ObjectValue")
	outline.Name = "OutlineTarget"
	outline.Parent = p
	CollectionService:AddTag(p, Rules.Tag)
	targets[action] = p
	return p
end

-- 꺼진 상자는 레이도 통과시킨다(뒤의 문·서랍을 가리지 않게).
local function setTarget(action, on, prompt, outline)
	local p = targets[action]
	p.CanQuery = on
	p:SetAttribute("Enabled", on)
	p:SetAttribute("Prompt", prompt)
	p.OutlineTarget.Value = outline
end

-- 맵 메시(외곽선용). 스트리밍으로 아직 없으면 nil — 다음 상태에서 다시 찾는다.
local function mapMesh(key, point, namePart, reach)
	local found = outlineCache[key]
	if found and found:IsDescendantOf(workspace) then return found end
	local now = os.clock()
	if now < (nextSearch[key] or 0) then return nil end
	nextSearch[key] = now + 1
	-- 책 같은 작은 소품은 CanQuery가 꺼져 있어 공간 질의에 안 잡힌다 → 이름과 거리로 찾는다.
	local map = workspace:FindFirstChild("RobloxTest_Map")
	for _, p in map and map:GetDescendants() or {} do
		if p:IsA("BasePart") and p.Name:find(namePart, 1, true) and (p.Position - point).Magnitude <= reach then
			outlineCache[key] = p
			return p
		end
	end
	return nil
end

-- 출입 카드: 흰 판 + 파란 띠 + 금색 칩 + 회색 사진 칸(DutyCards.BuildCard, x는 좌우 반전).
local function buildCard(name, cf)
	local model = Instance.new("Model")
	model.Name = name
	local function piece(offset, size, color)
		local p = part(name, size, cf * CFrame.new(offset), color)
		p.Parent = model
		return p
	end
	model.PrimaryPart = piece(Vector3.zero, CARD, Color3.new(0.86, 0.88, 0.9))
	local top = CARD.Y / 2 + 0.002
	piece(Vector3.new(0, top, CARD.Z * 0.28), Vector3.new(CARD.X, 0.005, CARD.Z * 0.3), Color3.new(0.12, 0.3, 0.62))
	piece(Vector3.new(CARD.X * 0.28, top, -CARD.Z * 0.08), Vector3.new(0.016 * M, 0.005, 0.013 * M), Color3.new(0.78, 0.62, 0.25))
	piece(Vector3.new(-CARD.X * 0.3, top, -CARD.Z * 0.12), Vector3.new(0.022 * M, 0.005, 0.027 * M), Color3.new(0.35, 0.36, 0.38))
	model.Parent = folder
	return model
end

local function removeCard()
	if card then card:Destroy() end
	card, cardKind = nil, nil
end

local function seenNow(point)
	local camera = workspace.CurrentCamera
	local _, onScreen = camera:WorldToViewportPoint(point)
	local delta = point - camera.CFrame.Position
	if not onScreen or delta.Magnitude > SEEN_DISTANCE then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character, folder }
	local hit = workspace:Raycast(camera.CFrame.Position, delta, params)
	return hit == nil or (hit.Position - point).Magnitude < 1
end

-- 카드와 그 겨눔 상자(서랍 카드는 서랍을 따라 움직이므로 매 프레임 맞춘다).
local function updateCard()
	local want = state and state.card
	if cardKind ~= want then removeCard() end
	local cf, takeable = nil, true
	if want == "science" then
		cf = Duty.ScienceCards[math.clamp(state.day, 1, #Duty.ScienceCards)]
		if not card and seenNow(cf.Position) then cf = nil end
	elseif want == "classroom" then
		local _, drawer = DutySpots.ClassroomDrawer()
		if drawer then
			cf = DutySpots.ClassroomCard(drawer)
			takeable = DutySpots.DrawerIsOpen(drawer)
		end
	end
	if cf and not card then
		card, cardKind = buildCard("duty.card", cf), want
	elseif card and cf then
		card:PivotTo(cf)
	end
	if card and cf then
		setTarget("take", takeable, "[E] 출입 카드 줍기", card)
	else
		setTarget("take", false, "", nil)
	end
	targets.take.CanQuery = false -- 카드는 레이가 아니라 AimedCard로 겨눈다
end

-- 카드를 겨눴으면 그 대상(DutyCards.AimedCard): 조준선에서 떨어진 거리로 보고, 눈에서 카드까지 서랍 말고 가린 것이 없을 때.
function DutyController.AimedCard(camera)
	local target = targets.take
	if not card or not target or not target:GetAttribute("Enabled") then return nil end
	local origin, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local delta = card.PrimaryPart.Position + Vector3.new(0, 0.008 * M, 0) - origin
	local along = delta:Dot(forward)
	if along <= 0 or along > DutySpots.Reach.Pickup then return nil end
	if (delta - forward * along).Magnitude > CARD_AIM_SLACK + 0.03 * along then return nil end
	local ignore = { Players.LocalPlayer.Character, folder }
	if cardKind == "classroom" then
		local _, drawer = DutySpots.ClassroomDrawer()
		table.insert(ignore, drawer)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	if workspace:Raycast(origin, delta.Unit * (delta.Magnitude - 0.005 * M), params) then return nil end
	return target
end

local function apply()
	local log, phone = Duty.LogBook, MapData.ShiftEndPhone
	setTarget("sign", state.sign, "[E] 근무일지 서명", mapMesh("log", log.Center, "BookOpen", 0.8))

	local libraryBook = mapMesh("book", Duty.LibraryBook.Center, "Book16", 0.8)
	if libraryBook then libraryBook.Transparency = state.bookTaken and 1 or 0 end
	setTarget("book", state.book and not state.bookTaken, "[E] biology 책 줍기", libraryBook)

	setTarget("deliver", state.carried, "[E] 출입 카드 넣기", mapMesh("keybox", Duty.KeyBoxDrawer.Center, "LibraryCardCatalog", 2))

	-- 전화: 아직 못 끝내면 안내 문장만 보인다([E]는 서버가 무시).
	setTarget("phone", state.phone ~= "", state.phone, mapMesh("phone", phone, "Telephone", 0.8))

	if state.placed and not placedCard then
		local box = Duty.KeyBoxDrawer
		local at = Vector3.new(box.Center.X, box.Center.Y - box.Size.Y / 2 + 0.018 * M + CARD.Y / 2, box.Center.Z) - KEYBOX_OUT * (box.Size.Z * 0.05)
		placedCard = buildCard("duty.card.placed", CFrame.new(at) * CFrame.Angles(0, math.rad(math.random(-25, 25)), 0))
	elseif not state.placed and placedCard then
		placedCard:Destroy()
		placedCard = nil
	end
end

function DutyController.Start()
	folder = Instance.new("Folder")
	folder.Name = "DutyObjects"
	folder.Parent = workspace

	local Reach = DutySpots.Reach
	local log, book, keys = Duty.LogBook, Duty.LibraryBook, Duty.KeyBoxDrawer
	aimBox("sign", log.Size, CFrame.new(log.Center), Reach.Sign)
	aimBox("book", book.Size + Vector3.new(0.1, 0.15, 0.1), CFrame.new(book.Center), Reach.Pickup)
	aimBox("take", CARD, CFrame.new(), Reach.Pickup)
	aimBox("deliver", Vector3.new(keys.Size.X * 1.35, keys.Size.Y + 0.06 * M, keys.Size.Z * 1.35), CFrame.new(keys.Center + Vector3.new(0, 0.02 * M, 0)), Reach.Pickup)
	aimBox("phone", Vector3.new(1.3, 0.7, 1.3), CFrame.new(MapData.ShiftEndPhone + Vector3.new(0, 0.28, 0)), Reach.Phone)

	Shared.Remotes:WaitForChild("NightHud").OnClientEvent:Connect(function(kind, payload)
		if kind ~= "duty" then return end
		state = payload
		apply()
	end)
	RunService.RenderStepped:Connect(function()
		if state then updateCard() end
	end)
end

return DutyController
