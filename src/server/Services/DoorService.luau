--[[
	DoorService — 문·수납 여닫기(서버 권한). 정본: DoorHandle.cs, DoorPolicySO.cs, PlayerInteractor.cs(문 부분).

	대상: 태그 "Openable" Model (RobloxTest_Map.Openables). 만드는 법은 tools/rbx_doors_setup.luau.
	  Model 속성: Kind(Storage/Openable/Sealed), OpenTime, CloseTime, OpenedAtStart, KeyEnabled, UnityPath
	  조각 속성: ClosedCFrame, Motion(Hinge: Pivot·Axis·Angle° / Slide: Move)
	상태 속성(서버가 씀): IsOpen, Locked, Prompt

	규칙
	- Sealed는 잠김 → [E]는 덜컹만(「잠겨 있습니다」). OpenedAtStart가 있어도 닫힌 채 시작한다(DoorHandle.ShutIfAjar).
	- 교탁(TeacherTable)은 몸통을 겨눠도 서랍이 열린다(유니티는 DoorScript가 몸통에 붙어 있다). linkBody가 몸통과 서랍 모델을 잇는다.
	- 라커룸 사물함도 기본 잠김(밤마다 몇 개 푼는 건 게임 규칙 쪽에서 SetLocked로).
	- 여닫는 중에도 다시 누르면 그 자리에서 반대로 움직인다(벤더 문과 같음).

	외부 API: Open/Close/Toggle(model, player?, source?), SetLocked(model, bool), IsOpen(model), IsMoving(model), ResetAll(), Changed(model, isOpen, player?)
	명령 수락 신호(유니티 DoorRelay의 DoorCommandAccepted): Accepted:Connect(function(model, isClose, source, player) ... end)
	  source = Vocabulary.ActionSource(Player 0 / Direction 1). 플레이어 E는 Player, 연출·DevMode가 부르면 Direction을 넘긴다.
	  잠긴 문의 덜컹은 명령이 아니므로 신호가 없다(유니티 벤더 문도 애니메이션이 시작되지 않는다). 동기 Signal이라 부른 자리에서 바로 간다.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local InteractionService = require(ServerScriptService.Services.InteractionService)
local CoreShared = game:GetService("ReplicatedStorage").Shared.Core
local Signal = require(CoreShared.Signal)
local Src = require(CoreShared.Vocabulary).ActionSource
local DoorCurves = require(game:GetService("ReplicatedStorage").Shared.Config.DoorCurves)

local DoorService = {}

local changed = Instance.new("BindableEvent")
DoorService.Changed = changed.Event
DoorService.Accepted = Signal.new()

local RATTLE_TIME = 0.35
local RATTLE_DEGREES = 2.5
local BODY_SUFFIX = "_TeacherTable_TeacherTable" -- 교탁 몸통 메시 이름(장식용 _static은 제외)
local BODY_REACH = 2.2 -- 서랍 중심에서 자기 몸통 중심까지(stud, 실측 1.97~1.98)

-- model -> { parts = {...}, progress, from, to, t0, dur, rattleT }
local doors = {}
local active = {} -- 움직이는 문만 매 프레임 갱신

local function isStorage(model)
	return model:GetAttribute("Kind") == "Storage"
end

local function refreshPrompt(model)
	local prompt
	if model:GetAttribute("Locked") then
		prompt = "잠겨 있습니다"
	elseif model:GetAttribute("IsOpen") then
		prompt = isStorage(model) and "[E] 닫기" or "[E] 문 닫기"
	else
		prompt = isStorage(model) and "[E] 열기" or "[E] 문 열기"
	end
	model:SetAttribute("Prompt", prompt)
end

-- progress = 유니티 여는 클립의 재생 위치 0(닫힘)~1(열림), wobble = 덜컹임 각도(°)
local function pose(entry, progress, wobble)
	progress = DoorCurves.Sample(entry.curve, progress)
	for _, part in ipairs(entry.parts) do
		local closed = part:GetAttribute("ClosedCFrame")
		if part:GetAttribute("Motion") == "Hinge" then
			local pivot = part:GetAttribute("Pivot")
			local axis = part:GetAttribute("Axis")
			local deg = part:GetAttribute("Angle") * progress + wobble * math.sign(part:GetAttribute("Angle"))
			part.CFrame = CFrame.new(pivot) * CFrame.fromAxisAngle(axis, math.rad(deg)) * CFrame.new(-pivot) * closed
		else
			local move = part:GetAttribute("Move")
			local m = move * progress
			if wobble ~= 0 and move.Magnitude > 0 then
				m += move.Unit * (wobble * 0.02)
			end
			part.CFrame = closed + m
		end
	end
end

-- 움직이는 동안엔 충돌을 꺼서 플레이어를 밀어내지 않게 한다
local function setCollide(e, on)
	for _, part in ipairs(e.parts) do
		part.CanCollide = on
	end
end

local function moveTo(model, target)
	local e = doors[model]
	if not e then
		return
	end
	setCollide(e, false)
	local full = target > e.progress and model:GetAttribute("OpenTime") or model:GetAttribute("CloseTime")
	e.from, e.to, e.t0 = e.progress, target, os.clock()
	e.dur = math.max(0.05, (full or 1) * math.abs(target - e.progress))
	active[model] = true
end

function DoorService.IsOpen(model)
	return model:GetAttribute("IsOpen") == true
end

-- 움직이는 중인지(열기·닫기 애니메이션 진행 중). 덜컹임은 포함하지 않는다.
function DoorService.IsMoving(model)
	local e = doors[model]
	return e ~= nil and e.to ~= nil
end

function DoorService.Open(model, player, source)
	if not doors[model] or DoorService.IsOpen(model) then
		return
	end
	model:SetAttribute("IsOpen", true)
	moveTo(model, 1)
	refreshPrompt(model)
	changed:Fire(model, true, player)
	DoorService.Accepted:Fire(model, false, source or Src.Player, player)
end

function DoorService.Close(model, player, source)
	if not doors[model] or not DoorService.IsOpen(model) then
		return
	end
	model:SetAttribute("IsOpen", false)
	local e = doors[model]
	e.progress = math.min(e.progress, e.curve.CloseFrom)
	moveTo(model, 0)
	refreshPrompt(model)
	changed:Fire(model, false, player)
	DoorService.Accepted:Fire(model, true, source or Src.Player, player)
end

function DoorService.Toggle(model, player, source)
	if DoorService.IsOpen(model) then
		DoorService.Close(model, player, source)
	else
		DoorService.Open(model, player, source)
	end
end

function DoorService.Rattle(model)
	local e = doors[model]
	if e then
		e.rattleT = os.clock()
		active[model] = true
	end
end

function DoorService.SetLocked(model, locked)
	model:SetAttribute("Locked", locked and true or false)
	refreshPrompt(model)
end

-- 새 밤: 모든 문을 시작 상태(열림 정도·잠김)로 즉시 되돌린다. 유니티는 날마다 근무 씬을 새로 열어 문이 씬 초기 상태로 돌아간다.
-- 씬을 다시 연 것과 같으므로 명령 신호(Accepted·Changed)는 내지 않는다. 붙잡힘 재시작에서는 부르지 않는다(NightRunDriver.OnNightRestarted).
function DoorService.ResetAll()
	for model, e in pairs(doors) do
		e.progress, e.to, e.rattleT = e.startProgress, nil, nil
		active[model] = nil
		setCollide(e, true)
		pose(e, e.progress, 0)
		model:SetAttribute("IsOpen", e.progress > 0.5)
		model:SetAttribute("Locked", e.startLocked)
		refreshPrompt(model)
	end
end

local function step()
	local now = os.clock()
	for model in pairs(active) do
		local e = doors[model]
		local busy = false
		if e.to then
			local a = math.clamp((now - e.t0) / e.dur, 0, 1)
			e.progress = e.from + (e.to - e.from) * a -- 가감속은 클립 곡선(pose)에 있다. 닫기는 같은 클립의 역재생
			if a >= 1 then
				e.to = nil
				setCollide(e, true)
			else
				busy = true
			end
		end
		local wobble = 0
		if e.rattleT then
			local r = (now - e.rattleT) / RATTLE_TIME
			if r >= 1 then
				e.rattleT = nil
			else
				wobble = math.sin(r * math.pi * 4) * (1 - r) * RATTLE_DEGREES
				busy = true
			end
		end
		pose(e, e.progress, wobble)
		if not busy then
			active[model] = nil
		end
	end
end

-- 교탁 몸통 ↔ 서랍 모델: 몸통의 InteractTarget은 클라이언트 조준이, 모델의 AimBody는 서버 거리 검증이 쓴다.
local function linkBody(model, drawer)
	local at = drawer:GetAttribute("ClosedCFrame").Position
	local body, best = nil, BODY_REACH
	for _, p in workspace:GetPartBoundsInRadius(at, BODY_REACH) do
		local d = (p.Position - at).Magnitude
		if d <= best and string.find(p.Name, BODY_SUFFIX, 1, true) then
			body, best = p, d
		end
	end
	if not body then
		warn("[DoorService] 교탁 몸통을 못 찾음:", model:GetFullName())
		return
	end
	for name, pair in { InteractTarget = { body, model }, AimBody = { model, body } } do
		local link = Instance.new("ObjectValue")
		link.Name = name
		link.Value = pair[2]
		link.Parent = pair[1]
	end
end

local function register(model)
	if doors[model] then
		return
	end
	local parts = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("ClosedCFrame") then
			table.insert(parts, p)
		end
	end
	if #parts == 0 then
		return
	end
	local kind = model:GetAttribute("Kind")
	local path = model:GetAttribute("UnityPath") or ""
	local locked = kind == "Sealed" or (path:find("LockerRoom/Locker", 1, true) ~= nil)
	local start = model:GetAttribute("OpenedAtStart")
	local progress = type(start) == "number" and start or (start == true and 1 or 0)
	if kind == "Sealed" then
		progress = 0
	end
	doors[model] = { parts = parts, curve = DoorCurves.For(path), progress = progress, startProgress = progress, startLocked = locked }
	model:SetAttribute("IsOpen", progress > 0.5) -- 시작 자세와 상태 속성을 맞춘다
	model:SetAttribute("Locked", locked)
	model:SetAttribute("InteractKind", "Door")
	refreshPrompt(model)
	CollectionService:AddTag(model, "Interactable")
	pose(doors[model], doors[model].progress, 0)
	if string.find(parts[1].Name, "TeacherTable_Drawer", 1, true) then
		linkBody(model, parts[1])
	end
end

local function onInteract(player, model)
	if not doors[model] then
		return
	end
	if model:GetAttribute("Locked") then
		DoorService.Rattle(model)
		return
	end
	DoorService.Toggle(model, player)
end

function DoorService.Start()
	InteractionService.Register("Door", onInteract)
	for _, m in ipairs(CollectionService:GetTagged("Openable")) do
		register(m)
	end
	CollectionService:GetInstanceAddedSignal("Openable"):Connect(register)
	RunService.Heartbeat:Connect(step)
end

return DoorService
