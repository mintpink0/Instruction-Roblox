-- 5일차 피날레의 순서(FinaleFlow · CaptureFlow:BeginFinale) 테스트. 정본: 유니티 FinaleDirector.Run · ViolationRun. 판정(FinaleWatch)은 CampTests가 본다.
-- 실행: require(game.ServerStorage.DevTools.FinaleTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local FinaleData = require(RS.Shared.FinaleData)
local JudgeSignal = require(RS.Shared.Core.JudgeSignal)
local Vocabulary = require(RS.Shared.Core.Vocabulary)
local CaptureFlow = require(SSS.Core.CaptureFlow)
local FinaleFlow = require(SSS.Core.FinaleFlow)
local NightRun = require(SSS.Core.NightRun)

local A, K, Space = Vocabulary.FearAxis, Vocabulary.SignalKind, Vocabulary.SpaceId
local STEP = 0.05
local RETURN_SECONDS = FinaleData.FadeSeconds * 2 + FinaleData.NoticeSeconds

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

-- 밤 하나와 피날레. log = 무대가 받은 부름, texts = 태블릿 문자, phases = 클라에 보낸 단계.
local function start(day, space)
	local run = NightRun.new(nil, 11)
	local t = { run = run, log = {}, texts = {}, phases = {}, knocks = 0, ended = 0 }
	t.capture = CaptureFlow.new(run, function() error("재시작하면 안 됨") end, function() end)
	t.flow = FinaleFlow.new(run, function(p) table.insert(t.phases, p.phase) end, function() table.insert(t.log, "place") end, t.capture, Random.new(3), {
		Wipe = function() table.insert(t.log, "wipe") end,
		AddColored = function(text, color) table.insert(t.texts, color .. text) end,
	})
	t.flow.Stage = {
		Clear = function() table.insert(t.log, "clear") end,
		Seal = function() table.insert(t.log, "seal") end,
		Unseal = function() table.insert(t.log, "unseal") end,
		ShowWindow = function() table.insert(t.log, "show") end,
		HideWindow = function() table.insert(t.log, "hide") end,
		BlockDoors = function(on) table.insert(t.log, if on then "block" else "unblock") end,
		WipeSound = function() end,
		Knock = function() t.knocks += 1 end,
	}
	run:BeginNight(day, function() return 200 end)
	run:Send(JudgeSignal.OfSpace(K.SpaceEntered, space))
	run:NoteSpace(space)
	run.Bus.MessageSent:Connect(function(m) table.insert(t.texts, m.Text) end)
	run.Bus.DayEnded:Connect(function() t.ended += 1 end)
	return t
end

local function tick(t, seconds)
	for _ = 1, math.round(seconds / STEP) do
		t.capture:Tick(STEP)
		t.flow:Tick(STEP)
	end
end

local function toGaze(t)
	t.flow:Begin()
	tick(t, RETURN_SECONDS + 0.2)
	t.flow:NoteChecked()
	tick(t, FinaleData.K4Lead + STEP)
end

local function suiteBegin()
	for day = 1, 4 do
		local t = start(day, Space.SecurityRoom)
		check(day .. "일차에는 켜지지 않음", not t.flow:Begin() and t.flow.Phase == nil and not t.run.FinaleScene)
	end
	local t = start(5, Space.Corridor)
	check("5일차에 켜짐", t.flow:Begin() and t.run.FinaleScene)
	check("두 번 켜지지 않음", not t.flow:Begin())
	check("복귀 컷 동안은 판정 전", not t.run.Finale.Active)
	tick(t, RETURN_SECONDS + 0.2)
	eq("밖이면 자리로 옮기고 거둔 뒤 잠금", table.concat(t.log, " "), "place clear seal")
	eq("단계", table.concat(t.phases, " "), "fadeOut notice fadeIn wait")
	eq("문자", table.concat(t.texts, "|"), FinaleData.ShiftOverNotice .. "|" .. FinaleData.OpeningNotice)
	check("판정이 열림", t.run.Finale.Active)
	tick(t, 30)
	eq("확인할 때까지 기다림", t.flow.Phase, "wait")
	check("확인은 한 번만", t.flow:NoteChecked() and not t.flow:NoteChecked())

	t = start(5, Space.SecurityRoom)
	t.flow:Begin()
	tick(t, RETURN_SECONDS + 0.2)
	eq("안이면 옮기지 않음", table.concat(t.log, " "), "clear seal")

	t = start(5, Space.SecurityRoom)
	t.run:RequestEndNight()
	check("닫힌 밤에는 켜지지 않음", not t.flow:Begin())
end

local function suiteGaze()
	local t = start(5, Space.SecurityRoom)
	toGaze(t)
	eq("창밖 남자가 섬", t.log[#t.log], "show")
	check("응시 창이 열림", t.run.Finale.GazeWindowOpen)
	local before = #t.texts
	tick(t, FinaleData.LetInMorphSeconds + FinaleData.LetInHoldSeconds - 0.3)
	eq("끝까지 진행", t.flow.Phase, "gaze")
	eq("두드림 두 번", t.knocks, 2)
	eq("끝 문구", t.texts[#t.texts], FinaleData.LetInLine)
	local sent = #t.texts - before
	check("0.2초마다 한 통", sent >= 20 and sent <= 23, sent)
	check("퇴근 안내 전에는 전화로 못 끝냄", not t.flow:Checkout())
	tick(t, 0.6)
	eq("안 봤다/퇴근 안내", t.flow.Phase, "checkout")
	eq("안 봤다/안내 문자", t.texts[#t.texts], FinaleData.CheckoutNotice)
	eq("안 봤다/남자를 거두고 문을 막음", table.concat(t.log, " "), "clear seal show wipe block hide")
	check("안 봤다/빈칸이 채워짐", t.run.FinaleBlankFilled)
	tick(t, 60)
	check("안 봤다/전화할 때까지 기다림", t.flow.Phase == "checkout" and t.run.FinaleCheckout and t.ended == 0)
	t.run:Send(JudgeSignal.OfSpace(K.SpaceExited, Space.SecurityRoom))
	eq("안 봤다/기다리는 동안은 위반이 없음", t.flow.Phase, "checkout")
	check("안 봤다/퇴근은 한 번만", t.flow:Checkout() and not t.flow:Checkout())
	tick(t, FinaleData.FadeSeconds + 0.2)
	eq("정산 한 번", t.ended, 1)
	check("안 봤다", not t.run.Finale.Seen and t.run.LastFinaleEnding == 1)
	check("모두 풀림", t.flow.Phase == nil and not t.run.FinaleScene and not t.run.FinaleCheckout and not t.run:IsNightActive())
	eq("문을 풂", t.log[#t.log], "unseal")
	eq("클라 단계", table.concat(t.phases, " ", #t.phases - 2), "checkout leave clear")

	t = start(5, Space.SecurityRoom)
	toGaze(t)
	t.flow:NoteSight(true)
	tick(t, 1)
	t.flow:NoteSight(false)
	tick(t, 1)
	check("1초로는 아직", not t.run.Finale.Seen)
	t.flow:NoteSight(true)
	tick(t, 0.6)
	check("합쳐서 1.5초면 봤다", t.run.Finale.Seen)
	eq("봤다가 되어도 끝까지", t.flow.Phase, "gaze")
	table.clear(t.log)
	for _ = 1, 100 do
		if t.flow.Phase == "gaze" then tick(t, STEP) end
	end
	eq("봤다/문자를 지움", t.flow.Phase .. " " .. table.concat(t.log, " "), "seen wipe block")
	table.clear(t.texts)
	tick(t, FinaleData.SeenClearDelay + 0.1)
	eq("봤다/태블릿을 고정하고 남자가 사라짐", t.flow.Phase .. " " .. t.log[#t.log], "locked hide")
	tick(t, FinaleData.CameInLineGap * 3 + 0.2)
	eq("봤다/들어왔다부터 한 줄씩", table.concat(t.texts, "|"), FinaleData.CameInColor .. FinaleData.CameIn .. "|" .. table.concat(FinaleData.SeenLines, "|"))
	table.clear(t.texts)
	tick(t, FinaleData.BeforeBurstSeconds + 0.1)
	eq("봤다/몰아치기", t.flow.Phase .. " " .. t.texts[1], "burst " .. FinaleData.IncidentLine)
	local waited = 0
	while t.flow.Phase == "burst" and waited < 30 do
		tick(t, STEP)
		waited += STEP
	end
	check("봤다/몰아치기 길이", math.abs(waited - 6) < 0.6, waited)
	local count = {}
	for _, text in t.texts do count[text] = (count[text] or 0) + 1 end
	check("봤다/확인됨이 연달아", count[FinaleData.ConfirmedLine] >= 14 and count[FinaleData.ConfirmedLine] <= 18, count[FinaleData.ConfirmedLine])
	eq("봤다/계약 해지는 한 번", count[FinaleData.TerminatedLine], 1)
	eq("봤다/정산 전", t.ended, 0)
	tick(t, FinaleData.FreezeSeconds + FinaleData.BlackSilenceSeconds + FinaleData.FinalLineSeconds + FinaleData.FinalBlackSeconds + 0.4)
	eq("봤다/끝 단계", table.concat(t.phases, " ", #t.phases - 7), "seen locked burst freeze black final dark clear")
	check("봤다/정산과 결말", t.ended == 1 and t.run.LastFinaleEnding == 2 and t.log[#t.log] == "unseal")

	-- 결말 도중 새 밤이면 이어지지 않는다
	t = start(5, Space.SecurityRoom)
	toGaze(t)
	t.flow:NoteSight(true)
	tick(t, 6)
	check("봤다/도는 중", t.flow.Phase ~= nil and t.run.Finale.Seen)
	t.flow:Cancel()
	local sentTexts = #t.texts
	tick(t, 30)
	check("봤다/거둔 뒤 문자도 정산도 없음", #t.texts == sentTexts and t.ended == 0 and t.flow.Phase == nil)
end

local function suiteMorph()
	local flow = start(5, Space.SecurityRoom).flow
	eq("끝은 온전한 문구", flow:MorphLine(1), FinaleData.LetInLine)
	local first = flow:MorphLine(0)
	eq("처음 길이", utf8.len(first), FinaleData.WeirdLength)
	for _, code in utf8.codes(first) do
		check("한글 음절", code >= 0xAC00 and code <= 0xD7A3, code)
	end
end

local function suiteViolation()
	local t = start(5, Space.SecurityRoom)
	toGaze(t)
	t.run:Send(JudgeSignal.OfSpace(K.SpaceExited, Space.SecurityRoom))
	eq("위반", t.flow.Phase, "violation")
	check("붙잡힘 연출이 돔", t.run.CaptureScene and t.capture.Phase == "rise")
	check("응시 창이 닫힘", not t.run.Finale.GazeWindowOpen)
	table.clear(t.log)
	table.clear(t.texts)
	local waited = 0
	while t.flow.Phase ~= "wait" and waited < 60 do
		tick(t, STEP)
		waited += STEP
	end
	eq("자리로 옮기고 남자를 거둔 뒤 문자부터", table.concat(t.log, " "), "place hide unblock seal")
	eq("첫 문자부터", table.concat(t.texts, "|"), FinaleData.OpeningNotice)
	check("밤은 그대로", t.run:IsNightActive() and t.run.RestartsTonight == 0 and not t.run.CaptureScene and t.run.FinaleScene)
	eq("둘째 시도", t.run.Finale.Attempt, 2)
	t.flow:NoteChecked()
	tick(t, FinaleData.K4Lead + STEP)
	check("다시 응시까지", t.flow.Phase == "gaze" and t.run.Finale.GazeWindowOpen)

	t.run:Send(JudgeSignal.OfSpace(K.SpaceExited, Space.SecurityRoom))
	t.flow:Cancel()
	t.capture:Cancel()
	tick(t, 20)
	check("새 밤이면 이어지지 않음", t.flow.Phase == nil and t.capture.Phase == nil and not t.run.FinaleScene)
end

local function suiteAxis()
	local function axes(a, i, l)
		return { GetValue = function(_, axis) return if axis == A.Auditory then a elseif axis == A.Illuminance then i else l end }
	end
	eq("같으면 청각", FinaleFlow.HighestSensoryAxis(axes(5, 5, 5)), A.Auditory)
	eq("조도와 배치가 같으면 조도", FinaleFlow.HighestSensoryAxis(axes(1, 5, 5)), A.Illuminance)
	eq("배치", FinaleFlow.HighestSensoryAxis(axes(1, 5, 6)), A.Layout)
end

local FinaleTests = {}

function FinaleTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { Begin = suiteBegin, Gaze = suiteGaze, Morph = suiteMorph, Violation = suiteViolation, Axis = suiteAxis } do
		local ok, err = pcall(suite)
		if not ok then check(name .. " 오류: " .. tostring(err), false) end
	end
	table.insert(lines, 1, `FinaleTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return FinaleTests
