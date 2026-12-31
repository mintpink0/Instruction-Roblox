--[[
	NightService — 플레이어마다 밤 상태(NightRun)를 들고 시계를 돌린다. 정본: NightRunDriver(시계 구동 부분). P3-1 최소판.
	- NightRun.new(player)를 플레이어마다 한 개. 밤 시작은 DevMode(또는 뒤 단계의 흐름)가 Begin(player, day)로 부른다.
	- 시계: 실시간 초를 Heartbeat로 누산하고, 분 = floor(NightClock.MinuteAtRealSeconds(초, 일차)). 일차별 배속은 NightClock이 정한다.
	  04:00(ShiftEnd)에 닿으면 RequestEndNight. 재시작이 되면 결과의 StartMinute로 시계를 되돌린다.
	- 신호: 센서가 낸 모든 판정 신호를 그 플레이어의 NightRun:Send로 넘긴다(공간 진입은 NoteSpace도). 매 프레임 NightRun:Tick(dt)(P3-3a 수칙 판정).
- 기준점: run.AnchorProvider = 센서의 PointOf(stud) → 유니티 m(UnityFrame). 없는 기준점은 nil.
	- 밤 편성(NightRun.Program)은 NightRun이 밤 시작에 만든다(P3-2). 아직 없음(뒤 단계): 조우 연출·결과창·일시정지 반영.
	- 조우 시점(P5-2): 씬 고정 연출 자리를 StagePoints(유니티 m)에 적고, 디렉터의 연출 알림은 서버 출력에만 적는다(연출은 아직 없다).
	- 점검 순차 지시: 여기서 켠다(InspectionDripEnabled). 시작 붙듦 동안(NightRun:ClockHeld)은 밤 시계를 누산하지 않는다.
	- 근무 지시: 여기서 켠다(DutiesEnabled). 수칙 목록은 Remotes.NightHud("rules")로 보낸다. 가짜 수칙 표시는 클라이언트에 보내지 않는다.
	- 태블릿 문자함(TabletMessages): 바뀔 때마다 NightHud "tablet"으로 목록 전체를 최신순으로 보낸다.
	- "tabletFx" {level, seconds, soft, sounds}: 태블릿 지지직과 소리 키(TabletMessages.Effect). 까닭은 보내지 않는다.
	- "night" {day, minute, live, busy, intro}: 태블릿을 보일지와 시계, 주요 연출 중인지(확대를 푼다). 바뀔 때만 보낸다.
	  intro = 1일차 태블릿 안내의 번호(TabletIntroHold가 시계를 붙드는 동안만).
	- "glyphs" 글자 수: 태블릿 글자가 잠깐 깨진다(TabletGlyphs). 신뢰 값은 보내지 않는다.
	- "capture" {phase, …}: 붙잡힘 연출의 단계(CaptureFlow). 도는 동안 밤 시계는 멈춘다. 클라는 "captureSkip"(카드 넘기기)을 보낸다.
	- "result" {phase, …}: 밤이 정산된 뒤의 근무 일지와 일차 소개, 피날레 뒤의 엔딩 크레딧(ResultFlow). 클라는 "resultNext"(확인·넘기기)를 보낸다.
	  확인하면 다음 일차의 밤을 열고, 마지막 날이면 새 회차로 비우고 계약서 방에서 다시 태어난다(유니티의 메인 화면 자리).
	- "finale" {phase}: 5일차 피날레의 단계(FinaleFlow). 도는 동안 밤 시계는 멈춘다. 클라는 "finaleChecked"(메시지란을 봄)와 "finaleSight" 참·거짓(창밖 남자가 보임)을 보낸다.
	- "props": 점검 이상으로 내 화면에서만 옮겨 놓은 소품 목록. "glows": 내 화면에만 켜지는 약한 빛 목록. 보내는 곳은 InspectionAnomalyService.
	- "lures" {key, mesh, at} 목록: 겨누면 「점검」할 수 있는 소품. 보내는 곳은 ParadoxLureService.
	- 지금 일차는 플레이어 속성 NightDay(유니티 GameSession.CurrentDay). 밤을 열 때마다 적고 새 회차에 1로 되돌린다.
	- 정시 알림: NightClockTracker가 01·02·03시를 지날 때 문자함에 넣는다. 시계를 옮기면(재시작·개발자 모드) 지나친 정시는 울리지 않는다.
	- 밤 시작·재시작은 유니티처럼 출근 자리(MapData.PlayerStart, 경비실 CCTV 화면 앞)에서 화면을 보며. 스폰은 복도라 옮기지 않으면 시작 붙듦이 바로 풀린다.
	외부 API: Start, RunOf(player), TabletOf(player), Begin(player, day, seed?), BeginDay(player, day), StartNewRun(player), End(player), Restart(player), PlaceAtStart(player, position?), SetMinute(player, minute), ForceOrder(player), ForceDuty(player), Describe(player)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Core = ReplicatedStorage.Shared.Core
local Vocabulary = require(Core.Vocabulary)
local NightClock = require(Core.NightClock)
local InspectionCatalog = require(Core.InspectionCatalog)
local DutyCatalog = require(Core.DutyCatalog)
local NightRun = require(ServerScriptService.Core.NightRun)
local NightClockTracker = require(ServerScriptService.Core.NightClockTracker)
local TabletMessages = require(ServerScriptService.Core.TabletMessages)
local CaptureFlow = require(ServerScriptService.Core.CaptureFlow)
local FinaleFlow = require(ServerScriptService.Core.FinaleFlow)
local ResultFlow = require(ServerScriptService.Core.ResultFlow)
local TabletIntroHold = require(ServerScriptService.Core.TabletIntroHold)
local TabletGlyphs = require(ServerScriptService.Core.TabletGlyphs)
local TensionDirector = require(ServerScriptService.Core.TensionDirector)
local StagePoints = require(ServerScriptService.Core.StagePoints)
local UnityFrame = require(ReplicatedStorage.Shared.UnityFrame)
local MapData = require(ReplicatedStorage.Shared.MapData)
local SensorService = require(script.Parent.SensorService)
local DoorService = require(script.Parent.DoorService)
local BatteryService = require(script.Parent.BatteryService)

local K = Vocabulary.SignalKind

local NightService = {}
NightService.RunCreated = require(Core.Signal).new() -- (player, run) 플레이어의 NightRun을 처음 만들었을 때(DirectionService)

local runs = {} -- player -> { run, real = 실시간 초, day, tablet = 태블릿 문자함, tracker = 정시 추적기, intro = 1일차 안내, glyphs = 글자 깨짐, capture = 붙잡힘 연출, result = 근무 일지와 일차 소개 }
local hudRemote = ReplicatedStorage.Shared.Remotes:WaitForChild("NightHud")
local faceTurn = 0 -- FaceLook의 셋째 값(같은 방향을 다시 줄 때도 속성이 바뀌어야 한다)

function NightService.RunOf(player)
	local e = runs[player]
	return e and e.run or nil
end

-- 그 플레이어의 태블릿 문자함(TabletMessages).
function NightService.TabletOf(player)
	local e = runs[player]
	return e and e.tablet or nil
end

local function minuteOf(e)
	return math.floor(NightClock.MinuteAtRealSeconds(e.real, e.day))
end

local function pushTablet(player, tablet)
	hudRemote:FireClient(player, "tablet", tablet:View())
end

-- 태블릿이 보일지(밤이 열려 있고 붙잡히지 않음)와 문서 머리·시계에 쓸 일차와 분. 바뀔 때만 보낸다.
local function pushNight(player, e)
	local live = e.run:IsNightActive() and not e.run:IsCaptured() and not e.run.CaptureScene and not e.run.KnockedDown
	local busy = live and e.run:DirectorBusy()
	local minute = minuteOf(e)
	local intro = if live and e.intro.Active then e.intro.Serial else nil
	if e.sentLive == live and e.sentBusy == busy and e.sentMinute == minute and e.sentDay == e.day and e.sentIntro == intro then return end
	e.sentLive, e.sentBusy, e.sentMinute, e.sentDay, e.sentIntro = live, busy, minute, e.day, intro
	hudRemote:FireClient(player, "night", { day = e.day, minute = minute, live = live, busy = busy, intro = intro })
end

-- 태블릿 수칙 목록(본문만 — Id·Fake는 보내지 않는다).
local function pushRules(player, run)
	local lines = {}
	for _, r in run:DisplayDeck() do table.insert(lines, r.Text) end
	hudRemote:FireClient(player, "rules", lines)
end

-- 출근 자리에 세우고 CCTV 화면을 보게 한다(StartView.FaceCctv). position = 자리만 바꿀 때.
-- 센서를 비우기 전에 부른다(옮긴 자리의 공간이 첫 신호로 나가게).
function NightService.PlaceAtStart(player, position)
	local character = player.Character
	if not character then return end
	local start = MapData.PlayerStart
	character:PivotTo(CFrame.lookAlong(position or start.Position, start.Look))
	faceTurn += 1
	-- CameraController: yaw 0 = −Z, −90 = +X, pitch는 위가 +
	character:SetAttribute("FaceLook", Vector3.new(math.deg(math.atan2(-start.Look.X, -start.Look.Z)), start.Pitch, faceTurn))
end

-- 회차가 끝났다: 계약서 방(스폰)으로 돌아가 다시 출근할 수 있게 한다.
local function leaveToContract(player)
	NightService.StartNewRun(player)
	SensorService.SetActive(player, false)
	task.spawn(function()
		player:LoadCharacterAsync()
		local e = runs[player]
		if e then e.result:Cancel() end
	end)
end

function NightService.Begin(player, day, seed)
	local e = runs[player]
	if not e then
		e = { run = NightRun.new(player, seed or (os.time() % 100000)), real = 0, day = 1, tracker = NightClockTracker.new() }
		e.run.AnchorProvider = function(id)
			local p = SensorService.PointOf(id, player)
			return p and UnityFrame.PointToUnity(p) or nil
		end
		e.run.InspectionDripEnabled = true
		local run = e.run
		run.DutiesEnabled = true
		run.BatteryEnabled = true
		run.LobbyStareEnabled = true
		local tablet = TabletMessages.new(run, task.delay)
		e.tablet = tablet
		e.intro = TabletIntroHold.new(run)
		e.glyphs = TabletGlyphs.new(math.random)
		e.capture = CaptureFlow.new(run, function() return NightService.Restart(player) end, function(payload)
			hudRemote:FireClient(player, "capture", payload)
		end)
		run.Bus.Captured:Connect(function(axis) e.capture:Begin(axis) end)
		e.finale = FinaleFlow.new(run, function(payload)
			hudRemote:FireClient(player, "finale", payload)
		end, function()
			NightService.PlaceAtStart(player)
			SensorService.NoteTeleport(player)
		end, e.capture, Random.new(), {
			Wipe = function()
				tablet:Clear()
				pushRules(player, run)
			end,
			AddColored = function(text, color) tablet:AddColored(text, color) end,
		})
		e.result = ResultFlow.new(function(nextDay) NightService.BeginDay(player, nextDay) end, function() leaveToContract(player) end, function(payload)
			hudRemote:FireClient(player, "result", payload)
		end)
		tablet.Changed:Connect(function() pushTablet(player, tablet) end)
		tablet.Effect:Connect(function(effect) hudRemote:FireClient(player, "tabletFx", effect) end)
		run.Bus.NightRestarted:Connect(function() pushRules(player, run) end)
		run.Bus.SafeReadConfirmed:Connect(function() pushRules(player, run) end) -- 태블릿 글을 다시 읽는다(맨 위로)
		e.tracker.HourStruck:Connect(function(hour)
			if not run.Finale.Active then tablet:NoteHour(hour) end
		end)
		run.Bus.DayEnded:Connect(function(summary) e.result:Begin(summary, run.LastFinaleEnding) end)
		run.Bus.DirectionEmitted:Connect(function(ev)
			print(("[연출] %s %s %s"):format(player.Name, NightClock.Clock(math.max(0, run:NightMinute())), TensionDirector.DescribeEvent(ev)))
		end)
		runs[player] = e
		NightService.RunCreated:Fire(player, run)
	end
	e.day =math.max(1, math.floor(day))
	e.real = 0
	player:SetAttribute("NightDay", e.day)
	e.finale:Cancel()
	e.capture:Cancel() -- 결근 뒤 남은 암전도 걷는다
	e.result:Cancel()
	e.tablet:Clear() -- 지난 밤의 문자를 비운다
	e.tracker:Reset(0)
	BatteryService.CancelSwap(player) -- 지난 밤에 갈던 배터리가 새 밤에서 끝나지 않게
	NightService.PlaceAtStart(player)
	SensorService.SetActive(player, true)
	e.run:BeginNight(e.day, function() return minuteOf(e) end)
	e.intro:Begin()
	BatteryService.Bind(player, e.run) -- 1일차 0%, 그 뒤는 전날 충전량·예비 이월(NightRunBattery)
	DoorService.ResetAll() -- 새 밤 = 유니티의 근무 씬 다시 열기. 연출 정리(clearAll의 문 닫기·재잠금)가 끝난 뒤에 덮는다. Restart에서는 부르지 않는다.
	pushRules(player, e.run)
	return e.run
end

-- 근무 씬을 여는 것과 같다: 밤을 열고 일차 소개를 띄운다. 소개가 걷힐 때까지 밤이 흐르지 않는다.
function NightService.BeginDay(player, day)
	local run = NightService.Begin(player, day)
	runs[player].result:Intro(run.Day)
	return run
end

-- 새 회차: 축·경고·점검 기억·배터리를 비우고 1일차로 되돌린다. 밤은 열지 않는다.
function NightService.StartNewRun(player)
	local e = runs[player]
	if not e then return end
	BatteryService.CancelSwap(player)
	e.run:StartNewRun()
	e.day, e.real = 1, 0
	e.capture:Cancel()
	e.tablet:Clear()
	player:SetAttribute("NightDay", e.day)
end

-- 근무가 끝났다(04:00 또는 경비실 전화). 5일차는 정산하지 않고 피날레로 간다 — 피날레가 끝에 정산한다.
-- 피날레가 전화 퇴근을 기다리는 중이면 그 퇴근이다.
function NightService.EndShift(player)
	local e = runs[player]
	return e ~= nil and (e.finale:Checkout() or e.finale:Begin() or e.run:RequestEndNight())
end

-- 그 플레이어의 피날레 순서(FinaleFlow).
function NightService.FinaleOf(player)
	local e = runs[player]
	return e and e.finale or nil
end

function NightService.End(player)
	local e = runs[player]
	return e ~= nil and e.run:RequestEndNight()
end

-- 붙잡힌 밤을 다시 시작(CaptureFlow의 암전 동안, 또는 개발자 모드). 센서 기억을 비우고 시계를 StartMinute로 되돌린다.
function NightService.Restart(player)
	local e = runs[player]
	if not e then return nil end
	BatteryService.CancelSwap(player)
	e.intro:Stop() -- 안내는 그 밤에 한 번만
	local result = e.run:RestartAfterCapture()
	BatteryService.Sync(player) -- 스냅샷에서 되돌린 충전량·예비·책상 손전등
	if result.StartMinute >= 0 then
		e.real = NightClock.RealSecondsAt(result.StartMinute, e.day)
		e.tracker:Reset(result.StartMinute)
		NightService.PlaceAtStart(player)
		SensorService.Reset(player)
	end
	return result
end

-- 개발자 모드: 시계를 그 분으로 옮긴다.
function NightService.SetMinute(player, minute)
	local e = runs[player]
	if not e then return false end
	e.real = NightClock.RealSecondsAt(math.clamp(minute, 0, NightClock.ShiftEnd), e.day)
	e.tracker:Reset(minuteOf(e))
	return true
end

-- 개발자 모드: 다음 점검 지시를 지금 낸다.
function NightService.ForceOrder(player)
	local e = runs[player]
	return e ~= nil and e.run:DebugIssueOrder()
end

-- 개발자 모드: 오늘의 근무 지시 가운데 아직 안 끝난 첫 항목을 지금 낸다.
function NightService.ForceDuty(player)
	local e = runs[player]
	local duties = e and e.run.Duties
	if not duties or duties.Active then return false end
	for _, def in DutyCatalog.All do
		if def.Kind ~= "LogSign" and DutyCatalog.OnDay(def, e.run.Day) and not duties:Finished(def.Id) then
			return e.run:DebugIssueDuty(def.Id)
		end
	end
	return false
end

function NightService.Describe(player)
	local e = runs[player]
	if not e then return "밤 없음" end
	local run = e.run
	local rows = { ("%d일차 %s %s — 점검 %d개(보고 %d)"):format(run.Day, NightClock.Clock(math.max(0, run:NightMinute())), run:IsNightActive() and "진행 중" or "닫힘", run.Board:Total(), run.Board:ReportedCount()) }
	if run.Board.Plan then
		for _, a in run.Board.Plan.Assignments do
			local item = a.Item
			table.insert(rows, ("  %s %s [%s] %s%s state=%s"):format(a.Id, item.Name, tostring(Vocabulary.SpaceIdName[item.Space]), a.IsAnomaly and "이상" or "정상", a.IsLate and " 늦음" or "", tostring(Vocabulary.InspectionStateName[run.Board:StateOf(a.Id)])))
		end
	end
	if run.Orders then
		local issued = {}
		for _, order in run.Orders.Orders do table.insert(issued, run.Orders.OrderText(order)) end
		table.insert(rows, ("  %s%s"):format(run.Orders:Describe(run:NightMinute(), run.Unavoidable.Banned), run:StartHeld() and " · 시작 붙듦" or ""))
		table.insert(rows, "  낸 지시: " .. table.concat(issued, " / "))
	end
	local duties = run.Duties
	if duties then
		table.insert(rows, ("  근무 지시 진행=%s 낸 것[%s]%s · 퇴근 %s"):format(duties.Active and duties.Active.Id or "-", table.concat(duties.IssuedIds, " "), duties.LogOpen and " · 일지" or "", run:CanEndShiftEarly() and "가능" or "아직"))
	end
	if run.BatteryPlan then table.insert(rows, "  " .. run.BatteryPlan:Report()) end
	local prog = run.Program
	if prog then
		local deck, slots, extras = {}, {}, {}
		for _, r in prog.Deck do table.insert(deck, r.Id) end
		for _, sl in prog.Slots do table.insert(slots, sl.Encounter.Id) end
		for _, x in prog.Extras do table.insert(extras, x.Id) end
		table.insert(rows, ("  편성 덱[%s] 조우[%s] 겹침[%s] 서 있음[%s]"):format(table.concat(deck, " "), table.concat(slots, " "), table.concat(extras, " "), table.concat(prog.Standing, " ")))
	end
	if run.Final then
		local trig, viol = {}, {}
		for _, j in run.Final:Judges() do
			if j.Violated then table.insert(viol, j.Def.Id) elseif j.Triggered then table.insert(trig, j.Def.Id) end
		end
		table.insert(rows, ("  수칙 판정 발동[%s] 위반[%s] 기록 %d"):format(table.concat(trig, " "), table.concat(viol, " "), #run.Final:Results()))
	end
	local t = run.Tension
	if t then
		local encounters = {}
		for _, r in t:Runs() do
			table.insert(encounters, ("%s %s%s"):format(r.Def.Id, Vocabulary.EncounterRunStateName[r.State], r.State == Vocabulary.EncounterRunState.Waiting and r.Waiting ~= "" and "(" .. r.Waiting .. ")" or ""))
		end
		local head = t:Head()
		table.insert(rows, ("  디렉터 %.0f초 차례=%s%s · %s · 가짜 %d · 자동=%s"):format(t.Now, head and head.Def.Id or "-", t:Busy() and " 진행 중" or "", t.Pacer:Describe(), t:FakesUsed(), tostring(run.DirectorAutoRun)))
		table.insert(rows, "  조우: " .. table.concat(encounters, " / "))
	end
	table.insert(rows, ("  축 청각=%d 조도=%d 배치=%d 신뢰=%d · 경고 %d"):format(run.Axes:GetValue(0), run.Axes:GetValue(1), run.Axes:GetValue(2), run.Axes:GetValue(3), run.Ledger.Count))
	return table.concat(rows, "\n")
end

function NightService.Start()
	for _, a in MapData.StageAnchors do
		StagePoints.Set(a.Id, UnityFrame.PointToUnity(a.Position))
	end

	Players.PlayerRemoving:Connect(function(p)
		runs[p] = nil
	end)

	SensorService.Emitted:Connect(function(player, signal)
		local e = runs[player]
		if not e then return end
		if signal.Kind == K.SpaceEntered then
			e.run:NoteSpace(signal.Space)
		end
		e.run:Send(signal)
		if signal.Kind == K.TabChanged then
			if signal.Flag then e.tablet:NoteOpened() end
			e.intro:NoteTablet(signal.Flag)
		end
	end)

	hudRemote.OnServerEvent:Connect(function(player, kind, value)
		local e = runs[player]
		if not e then return end
		if kind == "captureSkip" then
			e.capture:Skip()
		elseif kind == "resultNext" then
			e.result:Next()
		elseif kind == "finaleChecked" then
			e.finale:NoteChecked()
		elseif kind == "finaleSight" then
			e.finale:NoteSight(value == true)
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		for player, e in pairs(runs) do
			local run = e.run
			local held = e.result:Holding() -- 일차 소개 동안은 시계도 판정도 멈춘다(유니티 GameTime.Hold)
			e.result:Tick(dt)
			if not held then e.intro:Tick(dt, SensorService.PacketAge(player)) end
			e.capture:Tick(dt)
			if held then
				-- 아직 근무가 시작되지 않았다
			elseif run:IsNightActive() and not run:IsCaptured() then
				e.tracker:Advance(minuteOf(e))
				run:Tick(dt)
				if not run:ClockHeld() and not run.CaptureScene and not run.KnockedDown and not run.FinaleScene then e.real += dt end
				e.finale:Tick(dt)
				if minuteOf(e) >= NightClock.ShiftEnd and not run.FinaleScene then
					NightService.EndShift(player)
				end
			else
				BatteryService.CancelSwap(player) -- 붙잡혔거나 끝난 밤에서는 갈기가 취소된다(FlashlightPower.Update의 live)
			end
			pushNight(player, e)
			local glyphs = e.glyphs:Tick(dt, run.Axes:GetValue(Vocabulary.FearAxis.Trust), run:IsNightActive() and not run:IsCaptured())
			if glyphs then hudRemote:FireClient(player, "glyphs", glyphs) end
		end
	end)
end

return NightService
