--[[
	DutyService — 근무 지시 물건(책·출입 카드·열쇠함·근무일지)과 경비실 전화(조기 퇴근·W19 벨). 서버 권한.
	정본: DutyPickupItem.cs · DutyCards.cs · DutyLogBook.cs · ShiftEndPhone.cs · PhoneRinger.cs · PhoneDuty.cs.
	- 물건 겉모습·겨눔 상자는 플레이어마다 다르므로 클라이언트(DutyController)가 만든다. 여기서는 상태를 보내고(Remotes.NightHud "duty")
	  요청(Remotes.DutyAction)을 상태·머리 거리로 검증한 뒤 NightRun에 넘긴다.
	- 벨 시각·길이는 CoreData.Duty(DT 390190~390193). 벨 소리는 아직 없다(에셋 없음) — 임시 HUD가 글로 알린다.
	- 5일차의 근무 종료 보고는 피날레로 간다(NightService.EndShift). 피날레 「안 봤다」 결말의 퇴근도 이 전화로 한다. K5 연출 벨은 아직 없다.
	외부 API: Start
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Core = Shared.Core
local DutyCatalog = require(Core.DutyCatalog)
local JudgeSignal = require(Core.JudgeSignal)
local FinaleData = require(Shared.FinaleData)
local MapData = require(Shared.MapData)
local DutySpots = require(Shared.DutySpots)
local Rules = require(Shared.Config.InteractionRules)
local NightService = require(script.Parent.NightService)

local D = DutyCatalog.D
local BOOK_DUTY = "130009" -- DutyStage.Build의 biology 책 지시
local CONFIRM_SECONDS = 3 -- ShiftEndPhone.ConfirmSeconds
local PUSH_SECONDS = 0.2

local DutyService = {}

local hud = Shared.Remotes:WaitForChild("NightHud")
local action = Shared.Remotes:WaitForChild("DutyAction")
local random = Random.new()
local states = {} -- player -> { run, duties, placedDuty, ringUntil, ringAt, wasRinging, armedUntil, lastRequest }

local function stateOf(player, run)
	local s = states[player]
	if not s or s.run ~= run then
		s = { run = run, ringUntil = 0, ringAt = nil, wasRinging = false, armedUntil = 0, lastRequest = 0 }
		states[player] = s
	end
	if s.duties ~= run.Duties then -- 새 밤: 지난 밤의 카드·벨·확인 상태를 버린다
		s.duties = run.Duties
		s.placedDuty, s.bookPicked, s.ringUntil, s.ringAt, s.wasRinging, s.armedUntil = nil, false, 0, nil, false, 0
	end
	return s
end

local function open(run)
	return run:IsNightActive() and not run:IsCaptured()
end

-- W19: 지금 지시가 «전화 받기»면 잠시 뒤 울리고, 받지 않고 그치면 다시 울린다.
local function tickPhone(s, run, now)
	if not open(run) then
		s.ringUntil, s.ringAt, s.wasRinging = 0, nil, false
		return
	end
	local active = run.Duties and run.Duties.Active
	if not active or active.Kind ~= "PhoneAnswer" then
		s.ringAt, s.wasRinging = nil, false
		return
	end
	local ringing = s.ringUntil > now
	if s.wasRinging and not ringing then s.ringAt = now + D.PhoneRetrySeconds end
	s.wasRinging = ringing
	if ringing then return end
	if s.ringAt == nil then s.ringAt = now + random:NextNumber(D.PhoneFirstDelayMin, D.PhoneFirstDelayMax) end
	if now < s.ringAt then return end
	s.ringAt = math.huge
	s.ringUntil = now + D.PhoneRingSeconds
	s.wasRinging = true
end

-- 전화를 겨눴을 때의 안내와 [E]가 하는 일("answer"·"end"·nil).
local function phoneOf(s, run, now)
	if not open(run) then return "", nil end
	if s.ringUntil > now then return "[E] 전화 받기", "answer" end
	-- 피날레 중에는 평소 조기 퇴근을 받지 않는다. 「안 봤다」 결말의 퇴근 안내 뒤에만 퇴근한다
	local finale = run.FinaleScene or run.Finale.Active
	if finale then
		if not run.FinaleCheckout then return "", nil end
	elseif not run:CanEndShiftEarly() then
		return if run:InstructionsPending() then D.PhoneLockedLine else "", nil
	end
	local steps = string.split(if finale then FinaleData.CheckoutPrompt else D.PhoneEndPrompt, " → ")
	return (if s.armedUntil > now then steps[2] or steps[1] else steps[1]), "end"
end

local function snapshot(s, run, now)
	local duties = run.Duties
	local prompt, act = phoneOf(s, run, now)
	local card = nil
	if run:DutyWantsCard(D.ScienceCardTarget) then
		card = "science"
	elseif run:DutyWantsCard(D.ClassroomCardTarget) then
		card = "classroom"
	end
	return {
		day = run.Day,
		sign = run:CanSignCheckpointNow(),
		book = run:DutyWants(D.LibraryBookTarget),
		-- 이 밤에 실제로 주웠을 때만 숨긴다(시간이 지나 조용히 닫힌 지시도 Finished다).
		bookTaken = duties ~= nil and s.bookPicked == true and duties:Finished(BOOK_DUTY),
		card = card,
		carried = run:DutyCardCarried() ~= nil,
		placed = duties ~= nil and s.placedDuty ~= nil and duties:Finished(s.placedDuty),
		phone = prompt,
		phoneHot = act ~= nil,
		ringing = s.ringUntil > now,
	}
end

local function headNear(player, point, reach)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return head ~= nil and humanoid ~= nil and humanoid.Health > 0 and (head.Position - point).Magnitude <= reach + Rules.ServerRangeSlack
end

local handlers = {}

function handlers.sign(player, s, run)
	if headNear(player, MapData.Duty.LogBook.Center, DutySpots.Reach.Sign) then run:SignCheckpoint() end
end

function handlers.book(player, s, run)
	if headNear(player, MapData.Duty.LibraryBook.Center, DutySpots.Reach.Pickup) and run:PickUpDutyItem(D.LibraryBookTarget) then s.bookPicked = true end
end

function handlers.take(player, s, run)
	if run:DutyWantsCard(D.ScienceCardTarget) then
		local spot = MapData.Duty.ScienceCards[math.clamp(run.Day, 1, #MapData.Duty.ScienceCards)]
		if headNear(player, spot.Position, DutySpots.Reach.Pickup) then run:TakeDutyCard(D.ScienceCardTarget) end
	elseif run:DutyWantsCard(D.ClassroomCardTarget) then
		local _, part = DutySpots.ClassroomDrawer()
		if part and DutySpots.DrawerIsOpen(part) and headNear(player, DutySpots.ClassroomCard(part).Position, DutySpots.Reach.Pickup) then
			run:TakeDutyCard(D.ClassroomCardTarget)
		end
	end
end

function handlers.deliver(player, s, run)
	if not run:DutyCardCarried() or not headNear(player, MapData.Duty.KeyBoxDrawer.Center, DutySpots.Reach.Pickup) then return end
	local dutyId = run.Duties.Active and run.Duties.Active.Id
	if run:DeliverDutyCard() then s.placedDuty = dutyId end
end

function handlers.phone(player, s, run)
	if not headNear(player, MapData.ShiftEndPhone, DutySpots.Reach.Phone) then return end
	local now = os.clock()
	local _, act = phoneOf(s, run, now)
	if act == "answer" then
		s.ringUntil = 0
		run:Send(JudgeSignal.PhoneAnswer())
	elseif act == "end" then
		if s.armedUntil > now then
			s.armedUntil = 0
			NightService.EndShift(player)
		else
			s.armedUntil = now + CONFIRM_SECONDS
		end
	end
end

function DutyService.Start()
	action.OnServerEvent:Connect(function(player, name)
		local handler = type(name) == "string" and handlers[name]
		local run = handler and NightService.RunOf(player)
		if not run or not open(run) then return end
		local s = stateOf(player, run)
		local now = os.clock()
		if now - s.lastRequest < Rules.RequestCooldown then return end
		s.lastRequest = now
		handler(player, s, run)
	end)

	Players.PlayerRemoving:Connect(function(p)
		states[p] = nil
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < PUSH_SECONDS then return end
		acc = 0
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local run = NightService.RunOf(player)
			if not run then continue end
			local s = stateOf(player, run)
			tickPhone(s, run, now)
			-- 상태는 작고 클라이언트 적용이 멱등이라 그대로 되풀이해 보낸다(늦게 스트리밍된 물건도 다음 번에 맞춰진다).
			hud:FireClient(player, "duty", snapshot(s, run, now))
		end
	end)
end

return DutyService
