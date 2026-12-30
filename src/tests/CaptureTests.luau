-- 붙잡힘 → 재시작의 순서(CaptureFlow) 테스트. 정본: 유니티 CaptureDirector.Run.
-- 실행: require(game.ServerStorage.DevTools.CaptureTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local CaptureData = require(RS.Shared.CaptureData)
local CoreData = require(RS.Shared.Core.CoreData)
local NightClock = require(RS.Shared.Core.NightClock)
local RestartPolicy = require(RS.Shared.Core.RestartPolicy)
local Vocabulary = require(RS.Shared.Core.Vocabulary)
local CaptureFlow = require(SSS.Core.CaptureFlow)
local NightRun = require(SSS.Core.NightRun)

local A = Vocabulary.FearAxis
local CAMP = CoreData.Encounter.Camp
local STEP = 0.05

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

-- 밤 하나와 연출. sent = 클라에 보낸 것 전부.
local function start(day)
	local run = NightRun.new(nil, 7)
	local minute, sent = { now = 0 }, {}
	local flow = CaptureFlow.new(run, function()
		local r = run:RestartAfterCapture()
		if r.StartMinute >= 0 then minute.now = r.StartMinute end
		return r
	end, function(p) table.insert(sent, p) end)
	run.Bus.Captured:Connect(function(axis) flow:Begin(axis) end)
	run:BeginNight(day, function() return minute.now end)
	return run, flow, sent, minute
end

local function tick(flow, seconds)
	for _ = 1, math.round(seconds / STEP) do flow:Tick(STEP) end
end

-- 끝까지 돌리고 걸린 초를 돌려준다.
local function finish(flow)
	local t = 0
	while flow.Phase and t < 60 do
		flow:Tick(STEP)
		t += STEP
	end
	return t
end

local function phases(sent)
	local names = {}
	for _, p in sent do table.insert(names, p.phase) end
	return table.concat(names, " ")
end

local function cardOf(sent)
	for i = #sent, 1, -1 do
		if sent[i].phase == "card" then return sent[i] end
	end
	return nil
end

local function suiteAxes()
	for _, axis in { A.Auditory, A.Illuminance, A.Layout } do
		local name = "축" .. axis
		local run, flow, sent = start(2)
		run:CaptureByEncounter(axis, "시험")
		eq(name .. "/붙잡히면 흔들림부터", flow.Phase, "rise")
		check(name .. "/연출 중", run.CaptureScene and run:IsCaptured())
		tick(flow, CaptureData.RiseSeconds + CaptureData.SilenceSeconds + 0.2)
		eq(name .. "/암전 뒤 카드", flow.Phase, "card")
		check(name .. "/카드 동안 이미 재시작됨", not run:IsCaptured() and run:IsNightActive() and run.CaptureScene)
		eq(name .. "/재시작 1번", run.RestartsTonight, 1)
		local card = cardOf(sent)
		eq(name .. "/제목", card.title, "2" .. CaptureData.DayText .. NightClock.Clock(0))
		eq(name .. "/서명", card.sign, CaptureData.SignNone)
		eq(name .. "/까닭은 적지 않음", card.line, nil)
		finish(flow)
		eq(name .. "/순서", phases(sent), "rise black card cardOut wake clear")
		check(name .. "/끝나면 풀림", not run.CaptureScene and flow.Phase == nil)
	end
end

local function suiteCard()
	local run, flow, sent, minute = start(3)
	minute.now = NightClock.Call2 - 1 -- 서명은 02:16 직전 이완 구간에서만 된다
	check("체크포인트/서명", run:SignCheckpoint())
	minute.now = 200
	run:CaptureByEncounter(A.Layout, "시험")
	tick(flow, CaptureData.RiseSeconds + CaptureData.SilenceSeconds + 0.2)
	local card = cardOf(sent)
	eq("체크포인트/제목", card.title, "3" .. CaptureData.DayText .. NightClock.Clock(NightClock.Call2))
	eq("체크포인트/서명 줄", card.sign, CaptureData.SignCheckpoint .. NightClock.Clock(NightClock.Call2))
	eq("체크포인트/시계", minute.now, NightClock.Call2)

	check("넘기기/너무 이르면 거절", not flow:Skip())
	tick(flow, CaptureData.FadeSeconds + CaptureData.CardMinSeconds)
	check("넘기기/받음", flow:Skip())
	eq("넘기기/카드가 걷힘", flow.Phase, "cardOut")
	check("넘기기/한 번만", not flow:Skip())
	finish(flow)
	check("넘기기/돌지 않을 때 거절", not flow:Skip())
	eq("넘기기/재시작은 한 번", run.RestartsTonight, 1)

	run, flow, sent = start(2)
	run:CaptureByEncounter(A.Illuminance, CAMP.CaptureSource)
	check("흔들림에는 넘기기 없음", not flow:Skip())
	local t = finish(flow)
	eq("경비실 버티기/한 줄", cardOf(sent).line, CAMP.CaptureLine)
	local want = CaptureData.RiseSeconds + CaptureData.SilenceSeconds + CaptureData.CardAutoSeconds + CaptureData.FadeSeconds * 3
	check("넘기지 않으면 저절로", math.abs(t - want) < 0.4, `{t} (기대 {want})`)
end

local function suiteRepeat()
	local run, flow, sent = start(2)
	run:CaptureByEncounter(A.Auditory, "시험")
	finish(flow)
	run:CaptureByEncounter(A.Auditory, "시험")
	eq("같은 축 두 번째는 짧게", sent[#sent].seconds, CaptureData.RiseRepeatSeconds)
	finish(flow)
	run:CaptureByEncounter(A.Layout, "시험")
	eq("다른 축은 처음처럼", sent[#sent].seconds, CaptureData.RiseSeconds)

	-- 카드가 떠 있는 동안 다시 붙잡히면 끝난 뒤 이어서 돈다
	tick(flow, CaptureData.RiseSeconds + CaptureData.SilenceSeconds + 0.2)
	eq("이어서/카드", flow.Phase, "card")
	run:CaptureByEncounter(A.Illuminance, "시험")
	eq("이어서/카드는 그대로", flow.Phase, "card")
	for _ = 1, 400 do
		if flow.Phase == "rise" then break end
		flow:Tick(STEP)
	end
	eq("이어서/다시 흔들림", flow.Phase, "rise")
	eq("이어서/그 축으로", sent[#sent].axis, A.Illuminance)
	finish(flow)
	check("이어서/끝나면 근무", run:IsNightActive() and not run:IsCaptured() and not run.CaptureScene)
end

local function suiteAbsent()
	local run, flow, sent = start(2)
	local ended = 0
	run.Bus.DayEnded:Connect(function(s)
		ended += 1
		eq("결근/요약", s.Outcome, Vocabulary.NightOutcome.Absent)
	end)
	for i = 1, RestartPolicy.AbsenceAfterRestarts do
		run:CaptureByEncounter(A.Auditory, "시험")
		finish(flow)
		eq("결근 전/재시작 " .. i, run.RestartsTonight, i)
	end
	eq("결근 전/끝나지 않음", ended, 0)
	run:CaptureByEncounter(A.Auditory, "시험")
	finish(flow)
	eq("결근/하루 끝", ended, 1)
	eq("결근/카드 없이", sent[#sent].phase, "absent")
	eq("결근/앞 단계는 암전", sent[#sent - 1].phase, "black")
	check("결근/밤이 닫힘", not run:IsNightActive() and not run.CaptureScene)
	flow:Cancel()
	eq("결근/새 밤이 암전을 걷음", sent[#sent].phase, "clear")
end

local function suiteDev()
	-- 개발 명령이 흔들림 동안 먼저 재시작: 카드 없이 밝아지고 재시작은 한 번
	local run, flow, sent = start(2)
	run:CaptureByEncounter(A.Auditory, "시험")
	eq("개발 재시작/바로 됨", run:RestartAfterCapture().Kind, Vocabulary.RestartKind.FromNightStart)
	finish(flow)
	eq("개발 재시작/카드 없음", phases(sent), "rise black wake clear")
	eq("개발 재시작/한 번만", run.RestartsTonight, 1)

	run, flow, sent = start(2)
	run:CaptureByEncounter(A.Auditory, "시험")
	flow:Cancel()
	tick(flow, 5)
	eq("새 밤/거둠", phases(sent), "rise clear")
	check("새 밤/풀림", not run.CaptureScene)
end

local CaptureTests = {}

function CaptureTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { axes = suiteAxes, card = suiteCard, ["repeat"] = suiteRepeat, absent = suiteAbsent, dev = suiteDev } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류", false, err) end
	end
	table.insert(lines, 1, `CaptureTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return CaptureTests
