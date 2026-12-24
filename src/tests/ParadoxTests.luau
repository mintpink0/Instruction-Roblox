-- 역설·변조 편성 테스트(X2). 유니티 Tests/EditMode/ParadoxTests.cs 45~159행(편성표) 이식 + 편성 골든(CoreGolden.inspection.paradox)
-- + Roblox CCTV 스위치(ParadoxPlanner.CctvAvailable) 켬/끔.
-- X3: 169~449행(안전한 읽기·NightRun 연결 — 태블릿 점검표 문자 2건은 화면이라 뺌)·454~464행(K2) 이식. 사용: require(ServerStorage.DevTools.ParadoxTests).run()
-- X4: 493~596행(회피 불가 편성·진행) + 재시작 + CCTV 스위치(K1xK-1·K2xK-1).
-- X5: 619~720행(긴장 디렉터 문·NightRun 재입실 금지) + 재시작 유지·불가피 기록.
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared, Server = RS.Shared.Core, SSS.Core

local NetCompat = require(Shared.NetCompat)
local ProgramCatalog = require(Shared.ProgramCatalog)
local DaySummary = require(Shared.DaySummary)
local ParadoxCatalog = require(Shared.ParadoxCatalog)
local Planner = require(Server.ParadoxPlanner)
local G = require(script.Parent.CoreGolden)

local Pattern = ParadoxCatalog.SafeReadPattern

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

local function H(s)
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = ((h % 256) * 16777216 + h * 403) % 4294967296
	end
	return string.format("%06x", h % 16777216)
end

local function Deck(...)
	local deck = {}
	for _, id in { ... } do table.insert(deck, ProgramCatalog.Rule(id)) end
	return deck
end
local function rng(seed) return NetCompat.NetRandom.new(seed) end
local function Sent(seed)
	local p = Planner.new(rng(seed))
	p:MarkSent()
	return p
end
local function endsWith(s, tail) return s ~= nil and #s >= #tail and string.find(s, tail, #s - #tail + 1, true) ~= nil end

-- ── 편성표(유니티 45~159행, CCTV 켬 = 유니티와 같음) ──
local function suiteTable()
	local plan = Planner.new(rng(1)):Plan(3, 0, Deck("110002", "110005", "110034"))
	check("구간0/역설 없음", plan.Ambiguous == nil and plan.Tampered == nil and plan.Blacked == nil)

	plan = Planner.new(rng(1)):Plan(4, 0, Deck("110002", "110006", "110034"))
	eq("첫 역설 날/C2", plan.Ambiguous, "110006")
	check("첫 역설 날/첫·발송", plan.FirstOfRun and plan.WillSend)
	eq("첫 역설 날/눈으로만", plan.AmbiguousEntry and plan.AmbiguousEntry.Pattern, Pattern.EyesOnly)

	for seed = 0, 29 do
		local p = Planner.new(rng(seed)):Plan(3, 1, Deck("110005", "110007", "110002", "110031"))
		eq(`첫 역설 눈으로만/씨앗 {seed}`, p.Ambiguous, "110002")
		check(`첫 역설 굴리지 않음/씨앗 {seed}`, p.WillSend)
	end

	for seed = 0, 29 do
		local p = Sent(seed):Plan(3, 3, Deck("110031", "110005"))
		check(`구간3 CCTV 안 보냄/씨앗 {seed}`, p.Ambiguous ~= "110031")
		if p.Tampered ~= "110005" then eq(`구간3 C1/씨앗 {seed}`, p.Ambiguous, "110005") end
	end

	check("T4 제외", Planner.Excluded(ProgramCatalog.ReverseReportRule))
	check("K4 제외", Planner.Excluded(ProgramCatalog.FinaleRule))
	check("K2는 제외 아님", not Planner.Excluded("110030"))
	for seed = 0, 19 do
		local p = Sent(seed)
		local deck = Deck("110019", "110034")
		p:Plan(2, 4, deck)
		local q = p:Plan(3, 4, deck)
		check(`T4·G1 겨누지 않음/씨앗 {seed}`, q.Ambiguous == nil and q.Tampered == nil and q.Blacked ~= "110019")
	end

	local p = Sent(3)
	local first = p:Plan(2, 2, Deck("110002", "110005", "110034"))
	check("처음 보는 수칙 변조 안 함", first.Tampered == nil)
	local second = p:Plan(3, 2, Deck("110002", "110005", "110034"))
	check("본 수칙 변조", second.Tampered ~= nil)
	check("역설·변조 다른 수칙", second.Ambiguous ~= second.Tampered)
	if second.Tampered ~= nil then
		eq("구간2 미세 변조", second.TamperText, ParadoxCatalog.Subtle(ProgramCatalog.Rule(second.Tampered).Text))
		check("미세 변조 ?.", endsWith(second.TamperText, "?."))
	end
	check("구간2 검은 줄 없음", second.Blacked == nil)

	p = Sent(3)
	plan = p:Plan(3, 3, Deck("110002", "110005", "110034"))
	check("구간3 처음 보는 수칙도 변조", plan.Tampered ~= nil)
	if plan.Tampered ~= nil then eq("구간3 붕괴형", plan.TamperText, ParadoxCatalog.Find(plan.Tampered).Variant) end
	eq("처음 보는 변조 구간 = 붕괴형", Planner.UnseenTamperMinBand, Planner.CollapseMinBand)

	p = Sent(5)
	p:Plan(2, 4, Deck("110002", "110005", "110025", "110034"))
	plan = p:Plan(3, 4, Deck("110002", "110005", "110025", "110034"))
	check("구간4 변조", plan.Tampered ~= nil and plan.TamperText == ParadoxCatalog.Find(plan.Tampered).Variant)
	check("구간4 검은 줄", plan.Blacked ~= nil and plan.Blacked ~= plan.Tampered and plan.Blacked ~= plan.Ambiguous)
	check("검은 줄 막대", plan.BlackedText ~= nil and string.find(plan.BlackedText, "████", 1, true) ~= nil)
	check("먹색 막대", plan.BlackedText ~= nil and string.find(plan.BlackedText, "<color=" .. ParadoxCatalog.BlackedColor, 1, true) == 1)
	eq("표시 글/변조", plan:DisplayTextOf(plan.Tampered), plan.TamperText)
	eq("표시 글/검은 줄", plan:DisplayTextOf(plan.Blacked), plan.BlackedText)

	local withAnomaly, without = 0, 0
	for seed = 0, 399 do
		if Sent(seed):Plan(3, 1, Deck("110002"), function() return true end).WillSend then withAnomaly += 1 end
		if Sent(seed):Plan(3, 1, Deck("110002"), function() return false end).WillSend then without += 1 end
	end
	check("발송 확률/이상 있음 90%", withAnomaly >= 330 and withAnomaly <= 390, withAnomaly)
	check("발송 확률/이상 없음 50%", without >= 160 and without <= 240, without)
end

-- ── 문구표 ──
local function suiteCatalog()
	eq("미세 변조", ParadoxCatalog.Subtle("가나다."), "가나다?.")
	eq("미세 변조/마침표 없음", ParadoxCatalog.Subtle("가나다 "), "가나다?")
	local _, n = string.gsub(ParadoxCatalog.Blacked("가나다라마바사아자차카타파하가나다라마바사아자차카타"), "█", "")
	eq("검은 줄 길이 25×0.8", n, 20)
	_, n = string.gsub(ParadoxCatalog.Blacked("가나"), "█", "")
	eq("검은 줄 최소 칸", n, 8)
	check("빈 칸 없음 T4", ParadoxCatalog.Find(ProgramCatalog.ReverseReportRule) == nil)
	local e = ParadoxCatalog.Find("110004")
	check("문자 없는 줄 패턴 None", e ~= nil and e.Pattern == Pattern.None and not e.HasMessage)
end

-- ── Roblox CCTV 스위치: 끄면 「CCTV로」(K3)·빈 방 채널(K2)을 모호 역설로 고르지 않는다 ──
local function suiteCctvSwitch()
	local saw = { on = {}, off = {} }
	for _, mode in { "on", "off" } do
		Planner.CctvAvailable = mode == "on"
		for seed = 0, 59 do
			local p = Sent(seed):Plan(3, 1, Deck("110031", "110030"), nil, nil, seed % 5)
			if p.Ambiguous then saw[mode][p.Ambiguous] = true end
		end
	end
	Planner.CctvAvailable = true
	check("CCTV 켬/K3 고름", saw.on["110031"] == true)
	check("CCTV 켬/K2 고름", saw.on["110030"] == true)
	check("CCTV 끔/K3·K2 안 고름", saw.off["110031"] == nil and saw.off["110030"] == nil)
end

-- ── 편성 골든: 유니티 nightduty_rbx_coregolden.cs 14절과 몰이 난수 호출 순서가 같아야 한다 ──
local function suiteGolden()
	local GP = G.inspection.paradox
	local allRules = ProgramCatalog.AllRules
	for seed = 1, GP.n do
		local pl = Planner.new(rng(seed))
		local drv = rng(seed + 500)
		local t = {}
		for d = 1, 5 do
			local band = drv:Next(5)
			local n = 2 + drv:Next(7)
			local deck = {}
			for _ = 1, n do
				local r = allRules[drv:Next(#allRules) + 1]
				if not table.find(deck, r) then table.insert(deck, r) end
			end
			if drv:Next(2) == 0 then
				local c2 = ProgramCatalog.Rule(ProgramCatalog.FirstParadoxRule)
				if not table.find(deck, c2) then table.insert(deck, c2) end
			end
			local mask = drv:Next(1024)
			local ch = drv:Next(6) - 1
			local plan = pl:Plan(d, band, deck, function(s) return bit32.band(bit32.rshift(mask, s), 1) == 1 end, nil, ch)
			if plan.WillSend and drv:Next(4) ~= 0 then pl:MarkSent() end
			local kind = "-"
			if plan.Tampered ~= nil then
				local pe = ParadoxCatalog.Find(plan.Tampered)
				kind = if pe ~= nil and plan.TamperText == pe.Variant then "V"
					elseif plan.TamperText == ParadoxCatalog.Subtle(ProgramCatalog.Rule(plan.Tampered).Text) then "S" else "?"
			end
			local nBlack = 0
			if plan.BlackedText ~= nil then _, nBlack = string.gsub(plan.BlackedText, "█", "") end
			local ids = {}
			for _, r in deck do table.insert(ids, r.Id) end
			local seen = 0
			for _ in pl.Seen do seen += 1 end
			table.insert(t, `{d}|{band}|{table.concat(ids, ",")}|{ch}|{plan.Ambiguous or "-"}|{if plan.FirstOfRun then 1 else 0}{if plan.WillSend then 1 else 0}|{plan.Tampered or "-"}:{kind}|{plan.Blacked or "-"}:{nBlack}|{seen}{if pl.SentInRun then 1 else 0}|{plan.Report}\n`)
		end
		local text = table.concat(t)
		local ok = H(text) == GP.h[seed]
		check(`골든/씨앗 {seed}`, ok, if seed <= #GP.head then string.gsub(text, "\n", " / ") .. " ≠ " .. GP.head[seed] else H(text))
	end
end

-- ── 안전한 읽기(유니티 169~237·454~464, X3) ──
local Vocabulary = require(Shared.Vocabulary)
local JudgeSignal = require(Shared.JudgeSignal)
local FinalCues = require(Shared.FinalCues)
local Deltas = require(Shared.Deltas)
local ParadoxRun = require(Server.ParadoxRun)
local NightRun = require(Server.NightRun)
local FinalRuleBook = require(Server.FinalRuleBook)
local K, Space, A = Vocabulary.SignalKind, Vocabulary.SpaceId, Vocabulary.FearAxis
local Step = ParadoxRun.Step

local function Run(ruleId) return ParadoxRun.new(Planner.ParadoxPlan.new(1, ruleId, false, true, nil, nil, nil, nil, "시험")) end
local function entered(space) return JudgeSignal.OfSpace(K.SpaceEntered, space) end

local function suiteSafeRead()
	local r = Run("110001")
	eq("눈으로만/문자 전에는 세지 않음", r:Observe(JudgeSignal.Gaze(FinalCues.H1Object, 0.5), Space.Corridor, false), Step.None)
	eq("눈으로만/발송", r:Observe(entered(Space.Corridor), Space.Corridor, false), Step.Sent)
	local early = false
	for _ = 1, 9 do
		if r:Observe(JudgeSignal.Gaze(FinalCues.H1Object, 0.1), Space.Corridor, false) ~= Step.None then early = true end
	end
	check("눈으로만/0.9초는 아직", not early)
	eq("눈으로만/1초 안전한 읽기", r:Observe(JudgeSignal.Gaze(FinalCues.H1Object, 0.1), Space.Corridor, false), Step.SafeRead)
	check("눈으로만/SafeRead", r.SafeRead)

	r = Run("110002")
	r:Observe(entered(Space.Corridor), Space.Corridor, false)
	check("대상 없음/발송", r.Sent)
	r:Observe(JudgeSignal.Tick(0.5), Space.Classroom, false)
	check("대상 없음/다른 공간", not r.SafeRead)
	r:Observe(JudgeSignal.Tick(0.5), Space.Corridor, false)
	eq("대상 없음/그 공간 1초", r:Observe(JudgeSignal.Tick(0.5), Space.Corridor, false), Step.SafeRead)

	r = Run("110005")
	eq("멈춰서/공간으로는 안 보냄", r:Observe(entered(Space.Classroom), Space.Classroom, false), Step.None)
	eq("멈춰서/단서에 보냄", r:Observe(JudgeSignal.Cue(FinalCues.Chalk .. "@x"), Space.Corridor, false), Step.Sent)
	eq("멈춰서/어겼으면 아님", r:Observe(JudgeSignal.CueEnd(FinalCues.Chalk), Space.Corridor, true), Step.None)
	eq("멈춰서/단서 끝", r:Observe(JudgeSignal.CueEnd(FinalCues.Chalk), Space.Corridor, false), Step.SafeRead)

	r = Run("110003")
	r:Observe(JudgeSignal.Cue(FinalCues.Footsteps), Space.Corridor, false)
	eq("위협 대응/다른 수칙", r:NoteThreatKept("110007"), Step.None)
	eq("위협 대응/그 수칙", r:NoteThreatKept("110003"), Step.SafeRead)

	r = Run("110031")
	eq("CCTV로/공간 복도", r.Space, Space.Corridor)
	eq("CCTV로/발송", r:Observe(entered(Space.SecurityRoom), Space.SecurityRoom, false), Step.Sent)
	for _ = 1, 30 do r:Observe(JudgeSignal.CctvView("cctv.ch1", 0.1), Space.SecurityRoom, false) end
	check("CCTV로/다른 채널", not r.SafeRead)
	for _ = 1, 19 do r:Observe(JudgeSignal.CctvView("cctv.ch0", 0.1), Space.SecurityRoom, false) end
	check("CCTV로/1.9초", not r.SafeRead)
	eq("CCTV로/2초", r:Observe(JudgeSignal.CctvView("cctv.ch0", 0.1), Space.SecurityRoom, false), Step.SafeRead)

	r = ParadoxRun.new(Planner.ParadoxPlan.new(1, "110002", false, false, nil, nil, nil, nil, "보류"))
	eq("보류/안 보냄", r:Observe(entered(Space.Corridor), Space.Corridor, false), Step.None)
	check("보류/Sent 아님", not r.Sent)

	r = Run("110002")
	eq("이미 어김/안 보냄", r:Observe(entered(Space.Corridor), Space.Corridor, true), Step.None)
	check("이미 어김/Sent 아님", not r.Sent)

	r = ParadoxRun.new(Planner.ParadoxPlan.new(1, "110030", false, true, nil, nil, nil, nil, "시험", nil, 2))
	eq("K2/문구", r:Message(), "공실 CAM03에 움직임이 있습니다. 즉시 확인하십시오.")
	eq("K2/채널 2 = 과학실", r.Space, Space.ScienceRoom)
	eq("K2/발송", r:Observe(JudgeSignal.Cue(FinalCues.EmptyRoom .. "@cctv.ch2"), Space.SecurityRoom, false), Step.Sent)
	r:Observe(JudgeSignal.CctvView("cctv.ch2", 0.3), Space.SecurityRoom, false)
	eq("K2/0.3초는 아직", r:Observe(JudgeSignal.Channel("cctv.ch1"), Space.SecurityRoom, false), Step.None)
	r:Observe(JudgeSignal.CctvView("cctv.ch2", 0.3), Space.SecurityRoom, false)
	eq("K2/넘기면 안전한 읽기", r:Observe(JudgeSignal.Channel("cctv.ch3"), Space.SecurityRoom, false), Step.SafeRead)
end

-- ── NightRun 연결(유니티 241~449 중 태블릿 화면을 보지 않는 것) ──
local box = {v = 20}
local function clock() return box.v end

-- 3일차 밤을 열고 문자가 있는 일반 수칙을 찾는다(유니티 OpenWithMessage — 씨앗을 바꿔 20번까지).
local function openWithMessage()
	for seed = 1, 20 do
		local run = NightRun.new(nil, seed)
		run:BeginNight(3, clock)
		for _, def in run.Program.Deck do
			local e = ParadoxCatalog.Find(def.Id)
			if e ~= nil and e.HasMessage and run.Final:Judge(def.Id) ~= nil and not def.IsThreat then return run, def.Id end
		end
	end
	error("20번 편성해도 문자가 있는 일반 수칙이 덱에 없음")
end

local function suiteNightRun()
	-- 문자를 받으면 방아쇠가 오고 지키면 신뢰 +3, 근무일지 「지시를 따름」
	local run, id = openWithMessage()
	local messages, got = 0, nil
	run.Bus.MessageSent:Connect(function(m) messages += 1; got = m end)
	check("연결/디버그 발송", run:DebugSendParadox(id))
	eq("연결/문자 1개", messages, 1)
	eq("연결/CardId", got and got.CardId, id)
	if id == "110030" then
		check("연결/K2 문구", got ~= nil and string.find(got.Text, "공실 CAM", 1, true) == 1)
	else
		eq("연결/문구", got and got.Text, ParadoxCatalog.Find(id).Message)
	end
	check("연결/방아쇠", run.Final:Judge(id).Triggered)
	check("연결/회차 발송 기록", run.Paradoxes.SentInRun)
	run:RequestEndNight()
	local found = false
	for _, r in run.Final:Results() do
		if r.RuleId ~= id then continue end
		eq("연결/준수", r.Outcome, FinalRuleBook.Outcome.Complied)
		eq("연결/신뢰 보상", r.Delta, Deltas.TrustParadoxKept)
		found = true
	end
	check("연결/밤 종료 준수 정산", found)
	for _, e in run.LastSummary.DutyLog do
		if e.RuleId == nil then continue end
		eq(`연결/지시를 따름 {e.RuleId}`, e.Instructed, e.RuleId == id)
	end

	-- 안전한 읽기로 끝나면 한 번 알린다 + 드러난 공간
	run, id = openWithMessage()
	local ended, endedId, reveal = 0, nil, nil
	run.Bus.ParadoxEnded:Connect(function(r) ended += 1; endedId = r end)
	run.Bus.SafeReadConfirmed:Connect(function(r) reveal = r end)
	check("끝남/발송", run:DebugSendParadox(id))
	eq("끝남/받은 직후는 아직", ended, 0)
	check("끝남/안전한 읽기", run:DebugSafeRead())
	eq("끝남/한 번", ended, 1)
	eq("끝남/그 수칙", endedId, id)
	check("끝남/오늘 끝남", run:ParadoxEndedTonight())
	eq("안전한 읽기/공간", reveal and reveal.Space, run.Paradox.Space)

	-- 아무것도 안 해도 시간이 지나면 끝난다
	run, id = openWithMessage()
	ended = 0
	run.Bus.ParadoxEnded:Connect(function() ended += 1 end)
	check("시간/발송", run:DebugSendParadox(id))
	for _ = 1, math.floor(NightRun.ParadoxLingerSeconds) + 2 do
		if ended > 0 then break end
		run:Tick(1)
	end
	eq("시간/문자가 영영 남지 않음", ended, 1)

	-- 재시작해도 받은 문자와 방아쇠가 남는다
	run, id = openWithMessage()
	check("재시작/발송", run:DebugSendParadox(id))
	run.Axes:Apply(A.Auditory, 100, "x", Space.None)
	check("재시작/재시작됨", run:RestartAfterCapture().Kind ~= Vocabulary.RestartKind.None)
	check("재시작/문자 남음", run.Paradox.Sent)
	check("재시작/방아쇠 다시 표시", run.Final:Judge(id).Triggered)

	-- 태블릿에는 변조본과 검은 줄이 보이고 판정은 원본
	run = NightRun.new(nil, 7)
	run.Axes:Apply(A.Trust, 70, "x", Space.None)
	for day = 1, 4 do
		run:BeginNight(day, clock)
		local plan = run.Paradox.Plan
		eq(`변조/{day}일차 신뢰 구간 4`, plan.TrustBand, 4)
		local shown = {}
		for _, row in run:DisplayDeck() do shown[row.Id] = row.Text end
		for _, def in run.Program.Deck do
			eq(`변조/{day}일차 {def.Id}`, shown[def.Id], plan:DisplayTextOf(def.Id) or def.Text)
			eq(`변조/{day}일차 판정 원본 {def.Id}`, run.Final:Judge(def.Id) ~= nil and run.Final:Judge(def.Id).Def.Text, def.Text)
		end
		if plan.Tampered ~= nil then eq(`변조/{day}일차 보상`, run.Final:KeepRewardOf(plan.Tampered), Deltas.TrustVariantKept) end
		run:RequestEndNight()
	end
end

-- ── 회피 불가 역설(X4, 유니티 493~596행) — 유니티 시험처럼 옛 편성(FixedSchedule 거짓)에서 본다 ──
local UnavoidableCatalog = require(Server.UnavoidableCatalog)
local UnavoidableRun = require(Server.UnavoidableRun)
local IP = require(Server.InspectionPlan)
local InspectionCatalog = require(Shared.InspectionCatalog)
local UStep = UnavoidableRun.Step
local function U(id) return UnavoidableCatalog.Find(id) end

local function suiteUnavoidable()
	-- 표(덤프): 9쌍, 진짜 「나가라」 쌍 문자는 재입실 금지 문장으로 끝난다.
	eq("표/쌍 수", #UnavoidableCatalog.All, 9)
	for _, id in { "S2xScience", "L2xLibrary", "T1xToilet" } do
		check(`표/{id} 재입실 문장`, endsWith(U(id).Message, UnavoidableCatalog.NoReentry))
	end
	eq("표/H4xT1 사슬", U("H4xT1").ChainEncounter, ProgramCatalog.CallingVoice)
	eq("표/tostring", tostring(U("K1xK-1")), "가짜 K1xK-1")

	-- 493 신뢰 3이면 가짜, 4면 진짜, 회차 첫 회피 불가는 가짜
	local p = Planner.new(rng(1))
	eq("편성/구간 2 이하는 없음", p:PlanUnavoidable(5, 2, nil), nil)
	local fake = p:PlanUnavoidable(5, 3, nil)
	check("편성/구간 3 있음", fake ~= nil)
	check("편성/구간 3 가짜", fake ~= nil and not fake.Real)
	local first4 = p:PlanUnavoidable(5, 4, nil)
	check("편성/회차 첫 회피 불가는 가짜", first4 ~= nil and not first4.Real)
	p:MarkUnavoidable()
	local real = p:PlanUnavoidable(5, 4, nil)
	check("편성/표시 뒤 구간 4 진짜", real ~= nil and real.Real)

	-- 506 점검이 없으면 점검과 맞물린 쌍은 고르지 않는다
	check("가능/S2 점검 없음", not UnavoidableCatalog.Feasible(U("S2xScience"), 3, nil))
	check("가능/T2 점검 없음", not UnavoidableCatalog.Feasible(U("T2xT-1"), 3, nil))
	check("가능/S5xH3 3일차", UnavoidableCatalog.Feasible(U("S5xH3"), 3, nil))
	check("가능/5일차 경비실은 K4", not UnavoidableCatalog.Feasible(U("K1xK-1"), 5, nil))
	for seed = 0, 19 do
		local q = Planner.new(rng(seed))
		local a = q:PlanUnavoidable(5, 3, nil)
		eq(`편성/씨앗 {seed} 가짜는 나서며 쌍뿐`, a and a.Id, "H4xT1")
		q:MarkUnavoidable()
		local b = q:PlanUnavoidable(5, 4, nil)
		eq(`편성/씨앗 {seed} 진짜는 겹침 쌍뿐`, b and b.Id, "S5xH3")
	end

	-- 523 회피 불가 쌍의 수칙에는 역설·변조·검은 줄을 걸지 않는다
	local h4 = U("H4xT1")
	for seed = 0, 29 do
		local q = Sent(seed)
		q:Plan(2, 4, Deck("110016", "110002", "110034", "110025"))
		local plan = q:Plan(3, 4, Deck("110016", "110002", "110034", "110025"), nil, h4)
		check(`편성/씨앗 {seed} T1 비켜감`, plan.Ambiguous ~= "110016" and plan.Tampered ~= "110016" and plan.Blacked ~= "110016")
		check(`편성/씨앗 {seed} 쌍 붙음`, plan.Unavoidable == h4)
		check(`편성/씨앗 {seed} 기록에 가짜 표시`, string.find(plan.Report, "회피 불가 가짜 H4xT1", 1, true) ~= nil)
	end

	-- 541 나가라 쌍은 점검이 남았을 때만 걸리고 진짜에서 나가면 재입실 금지
	local r = UnavoidableRun.new(U("S2xScience"))
	local pending = false
	local function space() return pending end
	eq("나가라/점검 끝났으면 평소 S2", r:Observe(JudgeSignal.Cue(FinalCues.Glass), Space.ScienceRoom, space, nil), UStep.None)
	pending = true
	eq("나가라/그 공간 밖", r:Observe(JudgeSignal.Cue(FinalCues.Glass), Space.Corridor, space, nil), UStep.None)
	eq("나가라/걸림", r:Observe(JudgeSignal.Cue(FinalCues.Glass), Space.ScienceRoom, space, nil), UStep.Staged)
	eq("나가라/나가면 금지", r:Observe(JudgeSignal.OfSpace(K.SpaceExited, Space.ScienceRoom), Space.ScienceRoom, space, nil), UStep.Banned)
	eq("나가라/금지 공간", r.Banned, Space.ScienceRoom)

	-- 556 점검을 마치고 나가면 재입실 금지가 아니다
	r = UnavoidableRun.new(U("L2xLibrary"))
	pending = true
	r:Observe(JudgeSignal.Cue(FinalCues.Pages), Space.Library, space, nil)
	check("나가라/도서관 걸림", r.Staged)
	pending = false
	eq("나가라/점검 마치고 나감", r:Observe(JudgeSignal.OfSpace(K.SpaceExited, Space.Library), Space.Library, space, nil), UStep.None)
	eq("나가라/금지 없음", r.Banned, Space.None)

	-- 568 항목 쌍은 그 항목이 남았을 때만 걸린다
	r = UnavoidableRun.new(U("K1xK-1"))
	eq("항목/남지 않음", r:Observe(JudgeSignal.Cue(FinalCues.CctvPerson), Space.SecurityRoom, nil, function() return false end), UStep.None)
	eq("항목/남음", r:Observe(JudgeSignal.Cue(FinalCues.CctvPerson), Space.SecurityRoom, nil, function(id) return id == "135025" end), UStep.Staged)
	check("항목/가짜", not r.Def.Real)

	-- 577 나서며 쌍은 물 내림 뒤 15초 안에 복도로 나설 때 걸린다
	r = UnavoidableRun.new(U("H4xT1"))
	r:Observe(JudgeSignal.Cue(FinalCues.Flush), Space.Toilet, nil, nil)
	r:Observe(JudgeSignal.Tick(5), Space.Toilet, nil, nil)
	eq("나서며/5초 뒤 복도", r:Observe(JudgeSignal.OfSpace(K.SpaceEntered, Space.Corridor), Space.Corridor, nil, nil), UStep.Staged)
	local late = UnavoidableRun.new(U("H4xT1"))
	late:Observe(JudgeSignal.Cue(FinalCues.Flush), Space.Toilet, nil, nil)
	late:Observe(JudgeSignal.Tick(16), Space.Toilet, nil, nil)
	eq("나서며/16초 뒤는 아님", late:Observe(JudgeSignal.OfSpace(K.SpaceEntered, Space.Corridor), Space.Corridor, nil, nil), UStep.None)

	-- 591 겹침 쌍은 복도 끝 단서에 걸린다
	r = UnavoidableRun.new(U("S5xH3"))
	eq("겹침/복도 끝 단서", r:Observe(JudgeSignal.Cue(FinalCues.HallEnd), Space.ScienceRoom, nil, nil), UStep.Staged)
	eq("겹침/발소리", r.Def.ChainEncounter, ProgramCatalog.Footsteps)

	-- 재시작(ResetEpisode): 걸린 것·금지는 남고, 단서는 다시 울려야 나가기 금지가 걸린다(유니티 UnavoidableRun 135~139행)
	r = UnavoidableRun.new(U("T1xToilet"))
	pending = true
	r:Observe(JudgeSignal.Cue(FinalCues.Flush), Space.Toilet, space, nil)
	r:ResetEpisode()
	check("재시작/걸림 유지", r.Staged and not r.ExitArmed)
	eq("재시작/단서 없이 나가면 금지 아님", r:Observe(JudgeSignal.OfSpace(K.SpaceExited, Space.Toilet), Space.Toilet, space, nil), UStep.None)
	r:Observe(JudgeSignal.Cue(FinalCues.Flush), Space.Toilet, space, nil)
	eq("재시작/단서 뒤 나가면 금지", r:Observe(JudgeSignal.OfSpace(K.SpaceExited, Space.Toilet), Space.Toilet, space, nil), UStep.Banned)
end

-- Roblox CCTV 스위치: 끄면 K1xK-1·K2xK-1(CCTV 사람·빈 방 단서, CCTV 전 채널 점검)을 고르지 않는다. 게임 편성(FixedSchedule 그대로)으로 본다.
local function suiteUnavoidableCctv()
	local k1 = IP.Plan.new(3, { IP.Assignment.new(InspectionCatalog.Find("135025"), false, 0, false) }, Space.None, "")
	local seenOn = {}
	for seed = 0, 19 do
		Planner.CctvAvailable = true
		local d = Planner.new(rng(seed)):PlanUnavoidable(3, 3, k1)
		if d ~= nil then seenOn[d.Id] = true end
		Planner.CctvAvailable = false
		eq(`CCTV 끔/씨앗 {seed} 없음`, Planner.new(rng(seed)):PlanUnavoidable(3, 3, k1), nil)
	end
	check("CCTV 켬/K1xK-1 나옴", seenOn["K1xK-1"] == true)
	check("CCTV 켬/K2xK-1 나옴", seenOn["K2xK-1"] == true)
	check("CCTV 끔 대상/K1·K2만", Planner.UnavoidableNeedsCctv(U("K1xK-1")) and Planner.UnavoidableNeedsCctv(U("K2xK-1"))
		and not Planner.UnavoidableNeedsCctv(U("S5xH3")) and not Planner.UnavoidableNeedsCctv(U("C2xC-3")))
	check("게임 편성/사슬 쌍 안 걸림", not UnavoidableCatalog.Feasible(U("S5xH3"), 3, nil))
end

-- ── X5: 긴장 디렉터 문·NightRun 연결(유니티 619~720행 — 얼룩 723·태블릿 카드 735·근무일지 표시 780은 화면이라 뺌) ──
local NightProgram = require(Server.NightProgram)
local TensionDirector = require(Server.TensionDirector)

local function ruleCues(d, cue)
	local n = 0
	while true do
		local s = d:TryDequeue()
		if s == nil then break end
		if s.Kind == K.CueStarted and ParadoxRun.CueId(s.TargetId) == cue then n += 1 end
	end
	return n
end
local function dwell(d, space, seconds)
	d:Observe(JudgeSignal.OfSpace(K.SpaceEntered, space))
	local t = 0
	while t < seconds do
		d:Tick(70, 0.5, 0, 0, false)
		t += 0.5
	end
end

local function suiteUnavoidableNight()
	-- 619 나가라 신호는 평소 그 공간 점검이 남았으면 울리지 않는다 — 회피 불가 밤에는 울린다
	local program = NightProgram.new(3, nil, Deck("110012"))
	local d = TensionDirector.new(program, 3, 0, rng(1))
	d.InspectionPendingIn = function() return true end
	dwell(d, Space.ScienceRoom, 20)
	eq("디렉터/평소 점검 남으면 S2 안 울림", ruleCues(d, FinalCues.Glass), 0)
	local u = TensionDirector.new(program, 3, 0, rng(1))
	u.InspectionPendingIn = function() return true end
	u:SetUnavoidable(U("S2xScience"))
	dwell(u, Space.ScienceRoom, 20)
	eq("디렉터/회피 불가 밤에는 울림", ruleCues(u, FinalCues.Glass), 1)

	-- 635 둘째 조우는 제 슬롯에서 걸지 않고 겹칠 때 곧장 대면한다
	program = NightProgram.new(3, { NightProgram.SlotEncounter(NightProgram.EncounterSlot.A, ProgramCatalog.Encounter(ProgramCatalog.Footsteps), false) }, Deck("110003"))
	d = TensionDirector.new(program, 3, 0, rng(1))
	d:SetUnavoidable(U("S5xH3"))
	d:Observe(JudgeSignal.OfSpace(K.SpaceEntered, Space.Corridor))
	for i = 0, 199 do
		d:Observe(JudgeSignal.Pose(Vector3.new(i * 0.2, 0, 0), 90))
		d:Tick(70, 0.5, 0, 0, false)
	end
	eq("디렉터/제 슬롯에서는 걸지 않음", ruleCues(d, FinalCues.Footsteps), 0)
	check("디렉터/곧장 대면", d:ChainEncounter(ProgramCatalog.Footsteps))
	eq("디렉터/발소리 1번", ruleCues(d, FinalCues.Footsteps), 1)

	-- 653 K2 단서는 그날 빈 방 채널을 가리킨다
	program = NightProgram.new(3, nil, Deck("110030"))
	d = TensionDirector.new(program, 3, 0, rng(1))
	d.EmptyRoomChannel = "cctv.ch4"
	d:Observe(JudgeSignal.OfSpace(K.SpaceEntered, Space.SecurityRoom))
	local got = nil
	for _ = 1, 40 do
		if got ~= nil then break end
		d:Observe(JudgeSignal.CctvView("cctv.ch1", 0.5))
		d:Tick(70, 0.5, 0, 0, false)
		while true do
			local s = d:TryDequeue()
			if s == nil then break end
			if s.Kind == K.CueStarted then got = s.TargetId end
		end
	end
	eq("디렉터/K2 빈 방 채널", got, FinalCues.EmptyRoom .. "@cctv.ch4")

	-- 674 진짜 나가라 쌍에서 나가면 그 공간 보고를 받지 않는다(게임 편성 = 고정 편성으로 본다, 씨앗 40 × 2~4일차)
	local run, def = nil, nil
	for seed = 0, 39 do
		for _, day in { 3, 4, 2 } do
			local r = NightRun.new(nil, seed)
			r.Axes:Apply(A.Trust, 70, "x", Space.None)
			r.Paradoxes:MarkUnavoidable()
			r:BeginNight(day, clock)
			local x = r.Unavoidable.Def
			if x ~= nil and x.Real and x.Kind == UnavoidableCatalog.Kind.ExitBeforeInspection then
				run, def = r, x
				break
			end
		end
		if run ~= nil then break end
	end
	check("연결X5/진짜 나가라 쌍 편성됨(씨앗 40×3일)", run ~= nil)
	if run == nil then return end
	check("연결X5/쌍의 수칙 강제 편성", run.Program:Has(def.Rules[1]))
	check("연결X5/고정 편성 조우 공간 아님", not run:FixedEncounterIn(run.Day, def.Space))
	local messages = 0
	run.Bus.MessageSent:Connect(function(m) if m.Text == def.Message then messages += 1 end end)
	run:Send(JudgeSignal.OfSpace(K.SpaceEntered, def.Space))
	run:Send(JudgeSignal.Cue(def.Cue))
	eq("연결X5/점검이 남은 채 단서 → 문자", messages, 1)
	check("연결X5/회차 회피 불가 기록", run.Paradoxes.UnavoidableInRun)
	run:Send(JudgeSignal.OfSpace(K.SpaceExited, def.Space))
	eq("연결X5/재입실 금지", run.Unavoidable.Banned, def.Space)
	local pending = nil
	for _, a in run.Board.Plan.Assignments do
		if Vocabulary.Canonical(a.Item.Space) == def.Space and run.Board:StateOf(a.Id) == Vocabulary.InspectionState.Pending then pending = a end
	end
	check("연결X5/남은 점검", pending ~= nil)
	if pending ~= nil then
		local report = run:ReportInspection(pending.Id, false)
		check("연결X5/보고 거절", not report.Accepted)
		eq("연결X5/거절 사유", report.Rejection, Vocabulary.ReportRejection.SpaceClosed)
	end

	-- 재시작해도 금지는 남는다(유니티 UnavoidableRun: 걸린 것·재입실 금지는 되돌리지 않는다)
	run.Axes:Apply(A.Auditory, 100, "x", Space.None)
	check("연결X5/재시작됨", run:RestartAfterCapture().Kind ~= Vocabulary.RestartKind.None)
	eq("연결X5/재시작 뒤 금지 유지", run.Unavoidable.Banned, def.Space)

	-- 쌍의 수칙을 걸린 뒤 어기면 근무일지 「불가피」
	run:_unavoidableSettled({ RuleId = def.Rules[1], Outcome = FinalRuleBook.Outcome.Violated })
	check("연결X5/불가피 기록", run:UnavoidableBrokeFor(def.Rules[1]))
	check("연결X5/다른 수칙은 아님", not run:UnavoidableBrokeFor("110034"))

	-- 디버그 걸기: 편성이 있으면 한 번, 이미 걸렸으면 false
	check("연결X5/이미 걸림이면 디버그 거절", not run:DebugStageUnavoidable())
end

-- ── 화면 글·근무일지 표시(유니티 780~797행) · 회차 난수 ──
local function suiteDisplay()
	local function mark(verdict, instructed, unavoidable)
		return DaySummary.MarkOf({ Verdict = verdict, Instructed = instructed, Unavoidable = unavoidable })
	end
	eq("표시/불가피가 앞선다", mark("Violated", true, true), "불가피")
	eq("표시/지시를 따름", mark("Violated", true, false), "지시를 따름")
	eq("표시/그냥 어김", mark("Violated", false, false), "")
	eq("표시/지키면 없음", mark("Complied", true, true), "")
	eq("서식/검은 줄", DaySummary.RichText(ParadoxCatalog.Blacked("가나")), '<font color="' .. ParadoxCatalog.BlackedColor .. '">' .. string.rep("█", 8) .. "</font>")
	eq("서식/다른 태그는 글자로", DaySummary.RichText("<b>&"), "&lt;b&gt;&amp;")

	for _, id in { "110007", "110009", "110023", "110026", "110029", "110025" } do
		local e = ParadoxCatalog.Find(id)
		check("문구/문자 폐기 " .. id, e ~= nil and not e.HasMessage)
	end
	eq("문구/S2는 눈으로만", ParadoxCatalog.Find("110012").Pattern, Pattern.EyesOnly)
	check("문구/110013 변조본 없음", not ParadoxCatalog.Find("110013").HasVariant)
	check("문구/110025 변조본 있음", ParadoxCatalog.Find("110025").HasVariant)

	-- 같은 씨앗의 첫 회차는 같고, 새 회차는 되감지 않는다
	local function rolls(run)
		local t = {}
		for i = 1, 20 do t[i] = run.Paradoxes:PickEmptyRoomChannel() end
		return table.concat(t)
	end
	local a, b = NightRun.new(nil, 5), NightRun.new(nil, 5)
	local first = rolls(a)
	eq("회차/같은 씨앗은 같다", rolls(b), first)
	a:_resetParadox()
	check("회차/새 회차는 다르게 굴린다", rolls(a) ~= first)
end

local ParadoxTests = {}

function ParadoxTests.run()
	pass, fail, lines = 0, 0, {}
	local saved = Planner.CctvAvailable
	Planner.CctvAvailable = true -- 유니티와 같은 조건
	local savedFixed = UnavoidableCatalog.FixedSchedule
	for _, s in { { "table", suiteTable }, { "catalog", suiteCatalog }, { "cctv", suiteCctvSwitch }, { "golden", suiteGolden }, { "saferead", suiteSafeRead }, { "nightrun", suiteNightRun },
		{ "unavoidable", suiteUnavoidable, true }, { "unavoidableCctv", suiteUnavoidableCctv }, { "unavoidableNight", suiteUnavoidableNight }, { "display", suiteDisplay } } do
		Planner.CctvAvailable = true
		UnavoidableCatalog.FixedSchedule = if s[3] then false else savedFixed -- 유니티 LegacyScheduleFixture와 같은 조건
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	UnavoidableCatalog.FixedSchedule = savedFixed
	Planner.CctvAvailable = saved
	table.insert(lines, 1, `ParadoxTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return ParadoxTests
