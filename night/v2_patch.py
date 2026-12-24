p='src/client/Controllers/DutyController.luau'
s=open(p,encoding='utf-8',newline='').read()
crlf='\r\n' in s
s=s.replace('\r\n','\n')
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r('도서관 biology 책(맵에 메시가 없어 임시 파트)','도서관 biology 책(맵 메시 — 주우면 내 화면에서만 숨김)')
r('local CARD_AIM = CARD + Vector3.one * (0.09 * M) -- DutyCards.CardAimSlack\n','local CARD_AIM_SLACK = 0.09 * M -- DutyCards.CardAimSlack\n')
r('local libraryBook, card, cardKind, placedCard\nlocal outlineCache = {}\n','local card, cardKind, placedCard\nlocal outlineCache = {}\nlocal nextSearch = {} -- 이름 -> 다시 찾을 시각\n')
r('''	for _, p in workspace:GetPartBoundsInRadius(point, 0.8) do
		if p.Name:find(namePart, 1, true) then
			outlineCache[key] = p
			return p
		end
	end
	return nil
''','''	local now = os.clock()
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
''')
r('local function mapMesh(key, point, namePart)','local function mapMesh(key, point, namePart, reach)')
r('''	local aim, aimSize = nil, CARD_AIM
''','')
r('''		aim = cf
''','')
i=s.index('			-- 서랍 메시의 충돌이 속의'); j=s.index('		end\n	end\n	if cf and not card')
s=s[:i]+s[j:]
r('''		targets.take.Size, targets.take.CFrame = aimSize, aim
		setTarget''','''		setTarget''')
r('''		setTarget("take", false, "", nil)
	end
end
''','''		setTarget("take", false, "", nil)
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
''')
r('mapMesh("log", log.Center, "BookOpen")','mapMesh("log", log.Center, "BookOpen", 0.8)')
r('''	libraryBook.Transparency = state.bookTaken and 1 or 0
''','''	local libraryBook = mapMesh("book", Duty.LibraryBook.Center, "Book16", 0.8)
	if libraryBook then libraryBook.Transparency = state.bookTaken and 1 or 0 end
''')
r('mapMesh("keybox", Duty.KeyBoxDrawer.Center, "LibraryCardCatalog")','mapMesh("keybox", Duty.KeyBoxDrawer.Center, "LibraryCardCatalog", 2)')
r('mapMesh("phone", phone, "Telephone")','mapMesh("phone", phone, "Telephone", 0.8)')
r('''	libraryBook = part("duty.library.book", book.Size, CFrame.new(book.Center), Color3.fromRGB(46, 82, 56))
''','')
r('aimBox("take", CARD_AIM, CFrame.new(), Reach.Pickup)','aimBox("take", CARD, CFrame.new(), Reach.Pickup)')
open(p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s)
p='src/client/Controllers/InteractionController.luau'
s=open(p,encoding='utf-8',newline='').read()
crlf='\r\n' in s
s=s.replace('\r\n','\n')
r('''local ClientState = require(ReplicatedStorage.Shared.ClientState)
''','''local ClientState = require(ReplicatedStorage.Shared.ClientState)
local DutyController = require(script.Parent.DutyController)
''')
r('''	local camera = workspace.CurrentCamera
	params.Filter''','''	local camera = workspace.CurrentCamera
	local dutyCard = DutyController.AimedCard(camera) -- 출입 카드가 서랍·교탁보다 먼저([E]가 서랍을 같이 닫지 않게)
	if dutyCard then
		return dutyCard
	end
	params.Filter''')
open(p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s)
