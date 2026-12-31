-- 밤 끝 → 근무 일지 → 다음 날(ResultFlow)과 결근·새 회차(NightRun) 테스트. 정본: 유니티 PlayResultRouter · ResultController · DayIntro · NightRun.EndAsAbsent · StartNewRun.
-- 실행: require(game.ServerStorage.DevTools.ResultTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local FinaleData = require(RS.Shared.FinaleData)
local ResultData = require(RS.Shared.ResultData)
local NightClock = require(RS.Shared.Core.NightClock)
local RestartPolicy = require(RS.Shared.Core.RestartPolicy)
local Vocabulary = require(RS.Shared.Core.Vocabulary)
local ResultFlow = require(SSS.Core.ResultFlow)
local NightRun = require(SSS.Core.NightRun)

local A, Mark, Outcome = Vocabulary.FearAxis, Vocabulary.LedgerMark, Vocabulary.NightOutcome
local STEP = 0.05
local INTRO = ResultData.IntroFadeInSeconds + ResultData.IntroHoldSeconds + ResultData.IntroFadeOutSeconds

local pass, fail, lines = 0, 0, {}
local function check(name, ok, detail)
	if ok then
		pass += 1
	else
		fail += 1
		if #lines < 30 then table.insert(lines, "[실패] " .. name .. (if detail then " — " .. tostring(detail) else "")) end
	end
end
local function eq(name, got, want) check(name, got == want, `{got} (기대 {want})`) end

local function newRun()
	local run = NightRun.new(nil, 7)
	run.BatteryEnabled = true
	local minute = { now = 0 }
	return run, minute, function(day)
		minute.now = 0
		run:BeginNight(day, function() return minute.now end)
	end
end

local function tick(flow, seconds)
	for _ = 1, math.round(seconds / STEP) do flow:Tick(STEP) end
end

-- 1일차부터 확인만 눌러 끝까지: 1 → 2 → … → 마지막 날 → 메인 한 번.
local function suiteDays()
	local run, _, begin = newRun()
	local days, sent, mains = {}, {}, 0
	local flow
	local function open(day)
		table.insert(days, day)
		begin(day)
		flow:Intro(day)
	end
	flow = ResultFlow.new(open, function() mains += 1 end, function(p) table.insert(sent, p.phase) end)
	run.Bus.DayEnded:Connect(function(s) flow:Begin(s) end)
	open(1)
	check("소개/밤을 붙든다", flow:Holding())
	check("소개/확인을 받지 않음", not flow:Next())
	tick(flow, INTRO + 0.1)
	check("소개/끝나면 풀림", not flow:Holding() and flow.Phase == nil)

	for day = 1, ResultData.FinalDay do
		table.clear(sent)
		check(day .. "일차/끝남", run:RequestEndNight())
		check(day .. "일차/암전 중 확인 없음", not flow:Next())
		tick(flow, ResultData.FadeOutSeconds + 0.1)
		eq(day .. "일차/일지", flow.Phase, "log")
		check(day .. "일차/밝아지기 전 확인 없음", not flow:Next())
		tick(flow, 20)
		eq(day .. "일차/저절로 넘어가지 않음", flow.Phase, "log")
		check(day .. "일차/확인", flow:Next())
		check(day .. "일차/확인은 한 번", not flow:Next())
		if day < ResultData.FinalDay then
			eq(day .. "일차/순서", table.concat(sent, " "), "fade log intro")
			eq(day .. "일차/다음 날", run.Day, day + 1)
			tick(flow, INTRO + 0.1)
		end
	end
	eq("날짜", table.concat(days, " "), "1 2 3 4 5")
	eq("마지막 날 뒤 메인 한 번", mains, 1)
	check("마지막 날 뒤 밤 없음", not run:IsNightActive())
end

-- 피날레로 끝난 밤: 일지 없이 크레딧 → 메인 한 번.
local function suiteCredits()
	local C = FinaleData.Credits
	local sent, mains = {}, 0
	local flow = ResultFlow.new(function() error("다음 날로 가면 안 됨") end, function() mains += 1 end, function(p) table.insert(sent, p.phase .. (p.ending or "")) end)
	flow:Begin({}, 2)
	tick(flow, C.QuitDelay + C.QuitFade - 0.2)
	check("크레딧/QUIT이 나타나기 전에는 못 넘김", not flow:Next())
	tick(flow, 0.3)
	check("크레딧/넘기기는 한 번만", flow:Next() and not flow:Next())
	tick(flow, C.FadeOutSeconds + 0.1)
	eq("크레딧/메인 한 번", mains, 1)
	eq("크레딧/창을 봄 = 엔딩 1", table.concat(sent, " "), "credits1 creditsOut")
	table.clear(sent)
	flow:Begin({}, 1)
	tick(flow, C.FadeInSeconds + C.AutoReturnAfter + C.FadeOutSeconds + 0.3)
	eq("크레딧/저절로 끝남", mains, 2)
	eq("크레딧/안 봄 = 엔딩 2", table.concat(sent, " "), "credits2 creditsOut")
	check("크레딧/끝난 뒤 돌지 않음", flow.Phase == nil)
end

local function suitePayload()
	local run, _, begin = newRun()
	begin(2)
	local item = run.Board.Plan.Assignments[1]
	run.Board._states[item.Id] = Vocabulary.InspectionState.ReportedNormal
	run.Outcomes[item.Id] = nil
	run:RequestEndNight()
	local p = ResultFlow.Payload(run.LastSummary)
	eq("보낼 것/일차", p.day, 2)
	eq("보낼 것/수칙 줄 수", #p.lines, #run.Program.Deck)
	eq("보낼 것/점검 줄 수", #p.notes, #run.Board.Plan.Assignments)
	for _, l in p.lines do
		for key in l do check("보낼 것/줄에는 말만: " .. key, key == "text" or key == "struck" or key == "mark" or key == "note") end
	end
	for key in p do check("보낼 것/그 밖에 없음: " .. key, key == "day" or key == "lines" or key == "notes") end
	eq("점검/판 상태로 정함", run.LastSummary.Marks[1].Mark, if item.IsAnomaly then Mark.Missed else Mark.Correct)
	check("점검/틀림 표시", p.notes[1].wrong == item.IsAnomaly)
	eq("점검/보고 안 한 것", run.LastSummary.Marks[2].Mark, Mark.Unfinished)

	-- 재시작으로 되돌려진 보고는 미완료로 남는다
	run, _, begin = newRun()
	begin(2)
	local id = run.Board.Plan.Assignments[1].Id
	run.Board._states[id] = Vocabulary.InspectionState.ReportedAnomaly
	run.Outcomes[id] = Vocabulary.ReportOutcome.CorrectAnomaly
	run:CaptureByEncounter(A.Layout, "시험")
	run:RestartAfterCapture()
	run:RequestEndNight()
	eq("점검/되돌려진 보고", run.LastSummary.Marks[1].Mark, Mark.Unfinished)
end

local function suiteAbsent()
	local run, _, begin = newRun()
	begin(2)
	local trust, warnings = run.Axes:GetValue(A.Trust), run.Ledger.Count
	local kinds, ended = {}, nil
	run.Bus.NightRestarted:Connect(function(r) table.insert(kinds, r.Kind) end)
	run.Bus.DayEnded:Connect(function(s) ended = s end)
	for _ = 1, RestartPolicy.AbsenceAfterRestarts do
		run:CaptureByEncounter(A.Illuminance, "시험")
		run:RestartAfterCapture()
	end
	run.Axes:Apply(A.Trust, 9, "시험", 0)
	run.Ledger:Add(1)
	run:CaptureByEncounter(A.Illuminance, "시험")
	local result = run:RestartAfterCapture()
	eq("결근/종류", result.Kind, Vocabulary.RestartKind.Absent)
	eq("결근/재시작 알림", kinds[#kinds], Vocabulary.RestartKind.Absent)
	eq("결근/요약", ended and ended.Outcome, Outcome.Absent)
	eq("결근/원인 축", ended and ended.Cause.Axis, A.Illuminance)
	check("결근/잠금 풀림", not run:IsCaptured() and not run:IsNightActive())
	eq("결근/축을 낮춤", run.Axes:GetValue(A.Illuminance), RestartPolicy.AbsenceValue(100))
	eq("결근/신뢰는 밤 시작", run.Axes:GetValue(A.Trust), trust)
	eq("결근/경고는 밤 시작", run.Ledger.Count, warnings)
	begin(3)
	check("결근/다음 밤이 열림", run:IsNightActive() and not run:IsCaptured() and run.RestartsTonight == 0)
	eq("결근/축은 이어짐", run.Axes:GetValue(A.Illuminance), RestartPolicy.AbsenceValue(100))
end

local function suiteNewRun()
	local run, minute, begin = newRun()
	begin(1)
	run:PickUpFlashlight()
	run.Battery:RaiseTo(0.5)
	run:FillBatteryPlan({})
	run.Axes:Apply(A.Auditory, 30, "시험", 0)
	run.Axes:Apply(A.Trust, 12, "시험", 0)
	run.Ledger:Add(1)
	minute.now = NightClock.ShiftEnd
	run:RequestEndNight()
	local auditory, trust, count = run.Axes:GetValue(A.Auditory), run.Axes:GetValue(A.Trust), run.Ledger.Count
	local pending, charge = run.Ledger.PendingPunishments, run.Battery.Charge
	begin(2)
	eq("다음 날/청각 이어짐", run.Axes:GetValue(A.Auditory), auditory)
	eq("다음 날/신뢰 이어짐", run.Axes:GetValue(A.Trust), trust)
	check("다음 날/경고 이어짐", run.Ledger.Count == count and run.Ledger.PendingPunishments == pending)
	eq("다음 날/충전량 이어짐", run.Battery.Charge, charge)

	run:StartNewRun()
	check("새 회차/밤 없음", not run:IsNightActive() and run.Day == 0 and run.Battery == nil)
	for axis = 0, 3 do eq("새 회차/축 " .. axis, run.Axes:GetValue(axis), 0) end
	check("새 회차/경고", run.Ledger.Count == 0 and run.Ledger.PendingPunishments == 0 and run.Ledger.TotalTaken == 0)
	eq("새 회차/도달값", table.concat(run.Bands:ReachedCopy(), ","), "0,0,0")
	eq("새 회차/본 공간", #run.Assigner:SeenSpaces(), 0)
	begin(1)
	check("새 회차/1일차", run:IsNightActive() and run.Day == 1 and run.DeskKit.FlashlightOnDesk and run.Battery.Charge == 0)
end

local ResultTests = {}

function ResultTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { days = suiteDays, payload = suitePayload, credits = suiteCredits, absent = suiteAbsent, newRun = suiteNewRun } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류", false, err) end
	end
	table.insert(lines, 1, `ResultTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return ResultTests
