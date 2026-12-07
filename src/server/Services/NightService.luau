--[[
	NightService — 플레이어마다 밤 상태(NightRun)를 들고 시계를 돌린다. 정본: NightRunDriver(시계 구동 부분). P3-1 최소판.
	- NightRun.new(player)를 플레이어마다 한 개. 밤 시작은 DevMode(또는 뒤 단계의 흐름)가 Begin(player, day)로 부른다.
	- 시계: 실시간 초를 Heartbeat로 누산하고, 분 = floor(NightClock.MinuteAtRealSeconds(초, 일차)). 일차별 배속은 NightClock이 정한다.
	  04:00(ShiftEnd)에 닿으면 RequestEndNight. 재시작이 되면 결과의 StartMinute로 시계를 되돌린다.
	- 신호: 센서가 낸 모든 판정 신호를 그 플레이어의 NightRun:Send로 넘긴다(공간 진입은 NoteSpace도). 매 프레임 NightRun:Tick(dt)(P3-3a 수칙 판정).
- 기준점: run.AnchorProvider = 센서의 PointOf(stud) → 유니티 m(UnityFrame). 없는 기준점은 nil.
	- 밤 편성(NightRun.Program)은 NightRun이 밤 시작에 만든다(P3-2). 아직 없음(뒤 단계): 조우 실행·순차 지시기(드립)·붙잡힘 연출·결과창·일시정지 반영.
	외부 API: Start, RunOf(player), Begin(player, day, seed?), End(player), Restart(player), SetMinute(player, minute), Describe(player)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Core = ReplicatedStorage.Shared.Core
local Vocabulary = require(Core.Vocabulary)
local NightClock = require(Core.NightClock)
local InspectionCatalog = require(Core.InspectionCatalog)
local NightRun = require(ServerScriptService.Core.NightRun)
local UnityFrame = require(ReplicatedStorage.Shared.UnityFrame)
local SensorService = require(script.Parent.SensorService)

local K = Vocabulary.SignalKind

local NightService = {}

local runs = {} -- player -> { run, real = 실시간 초, day }

function NightService.RunOf(player)
	local e = runs[player]
	return e and e.run or nil
end

local function minuteOf(e)
	return math.floor(NightClock.MinuteAtRealSeconds(e.real, e.day))
end

function NightService.Begin(player, day, seed)
	local e = runs[player]
	if not e then
		e = { run = NightRun.new(player, seed or (os.time() % 100000)), real = 0, day = 1 }
		e.run.AnchorProvider = function(id)
			local p = SensorService.PointOf(id)
			return p and UnityFrame.PointToUnity(p) or nil
		end
		runs[player] = e
	end
	e.day = math.max(1, math.floor(day))
	e.real = 0
	SensorService.SetActive(player, true)
	e.run:BeginNight(e.day, function() return minuteOf(e) end)
	return e.run
end

function NightService.End(player)
	local e = runs[player]
	return e ~= nil and e.run:RequestEndNight()
end

-- 붙잡힌 밤을 다시 시작(개발자 모드). 센서 기억을 비우고 시계를 StartMinute로 되돌린다.
function NightService.Restart(player)
	local e = runs[player]
	if not e then return nil end
	local result = e.run:RestartAfterCapture()
	if result.StartMinute >= 0 then
		e.real = NightClock.RealSecondsAt(result.StartMinute, e.day)
		SensorService.Reset(player)
	end
	return result
end

-- 개발자 모드: 시계를 그 분으로 옮긴다.
function NightService.SetMinute(player, minute)
	local e = runs[player]
	if not e then return false end
	e.real = NightClock.RealSecondsAt(math.clamp(minute, 0, NightClock.ShiftEnd), e.day)
	return true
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
	table.insert(rows, ("  축 청각=%d 조도=%d 배치=%d 신뢰=%d · 경고 %d"):format(run.Axes:GetValue(0), run.Axes:GetValue(1), run.Axes:GetValue(2), run.Axes:GetValue(3), run.Ledger.Count))
	return table.concat(rows, "\n")
end

function NightService.Start()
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
	end)

	RunService.Heartbeat:Connect(function(dt)
		for _, e in pairs(runs) do
			local run = e.run
			if run:IsNightActive() and not run:IsCaptured() then
				run:Tick(dt)
				e.real += dt
				if minuteOf(e) >= NightClock.ShiftEnd then
					run:RequestEndNight()
				end
			end
		end
	end)
end

return NightService
