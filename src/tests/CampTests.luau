-- 경비실 버티기(GuardRoomLoiter·NightRunCamp) · 현관 나무 응시 축 · 5일차 피날레 판정(FinaleWatch) 테스트.
-- 유니티 EditMode GuardRoomLoiterTests·FinaleTests를 같은 시나리오로 옮기고, NightRun 연결은 손 시나리오로 본다.
-- 실행: require(game.ServerStorage.DevTools.CampTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared, Server = RS.Shared.Core, SSS.Core

local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local JudgeSignal = require(Shared.JudgeSignal)
local ProgramCatalog = require(Shared.ProgramCatalog)
local Loiter = require(Server.GuardRoomLoiter)
local FinaleWatch = require(Server.FinaleWatch)
local NightRun = require(Server.NightRun)
local ParadoxRun = require(Server.ParadoxRun)
local ParadoxPlanner = require(Server.ParadoxPlanner)

local C, TREE = CoreData.Encounter.Camp, CoreData.Encounter.TreeStare
local A, Space, K = Vocabulary.FearAxis, Vocabulary.SpaceId, Vocabulary.SignalKind
local Stage, Ending = Loiter.Stage, FinaleWatch.Ending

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
local function near(name, got, want) check(name, math.abs(got - want) <= 0.01, `{got} (기대 {want})`) end

-- ── GuardRoomLoiterTests ────────────────────────────────
local function stay(g, seconds, o)
	o = o or {}
	local t = 0
	while t < seconds - 1e-4 do
		g:Tick(0.5, o.inside ~= false, o.far == true, o.counting ~= false, o.exempt == true, o.day or 2)
		t += 0.5
	end
end
local FAR = { inside = false, far = true }

local function suiteLoiter()
	local g = Loiter.new()
	stay(g, C.FlickerSeconds - 1)
	eq("loiter/깜빡임 전", g:CurrentStage(), Stage.None)
	stay(g, 2)
	eq("loiter/깜빡임", g:CurrentStage(), Stage.Flicker)
	stay(g, C.FaceSeconds - C.FlickerSeconds)
	eq("loiter/CCTV 얼굴", g:CurrentStage(), Stage.CctvFace)
	stay(g, C.BlackoutSeconds - C.FaceSeconds)
	eq("loiter/정전", g:CurrentStage(), Stage.Blackout)
	check("loiter/정전 직후엔 붙잡지 않음", not g:ConsumeCapture())
	stay(g, C.CaptureGraceSeconds)
	check("loiter/정전 뒤에도 남으면 붙잡힘", g:ConsumeCapture())
	check("loiter/한 번만", not g:ConsumeCapture())

	g = Loiter.new()
	stay(g, 200, { day = 1 })
	eq("loiter/1일차는 정전까지만", g:CurrentStage(), Stage.Blackout)
	check("loiter/1일차는 붙잡지 않음", not g:ConsumeCapture())

	g = Loiter.new()
	stay(g, 20)
	stay(g, 100, { counting = false })
	near("loiter/세지 않는 때는 멈춤", g.Seconds, 20)
	eq("loiter/세지 않는 때는 연출 없음", g:CurrentStage(), Stage.None)
	stay(g, 50, { exempt = true })
	near("loiter/면제 중에는 멈춤", g.Seconds, 20)

	g = Loiter.new()
	stay(g, C.ExemptBudgetSeconds + 40, { exempt = true })
	near("loiter/면제 한도를 넘긴 만큼은 센다", g.Seconds, 40)
	g:NoteDutyDone()
	stay(g, 10, { exempt = true })
	near("loiter/지시를 끝내면 한도가 다시 찬다", g.Seconds, 0)

	g = Loiter.new()
	stay(g, 70)
	for _ = 1, 10 do
		stay(g, 2, FAR)
		stay(g, 1)
	end
	near("loiter/문턱을 오가면 안에 있던 시간만", g.Seconds, 80)
	eq("loiter/문턱을 오가도 연출 유지", g:CurrentStage(), Stage.CctvFace)

	g = Loiter.new()
	stay(g, 40)
	stay(g, 2, FAR)
	stay(g, 1, { inside = false })
	stay(g, 2, FAR)
	eq("loiter/끊긴 밖은 나간 것이 아님", g:CurrentStage(), Stage.Flicker)
	stay(g, 1, FAR)
	eq("loiter/이어서 3초면 나간 것", g:CurrentStage(), Stage.None)

	g = Loiter.new()
	stay(g, 50)
	stay(g, 20, FAR)
	near("loiter/나가 있으면 시간은 멈춤", g.Seconds, 50)
	stay(g, 10)
	eq("loiter/돌아오면 이어서", g:CurrentStage(), Stage.CctvFace)
	g:NoteOtherSpace()
	near("loiter/다른 공간에 가면 0", g.Seconds, 0)

	g = Loiter.new()
	stay(g, 95)
	stay(g, 10, FAR)
	g:NoteOtherSpace()
	near("loiter/정전 기억 안이면 얼굴 단계부터", g.Seconds, C.FaceSeconds)
	g = Loiter.new()
	stay(g, 95)
	stay(g, C.MemorySeconds + 10, FAR)
	g:NoteOtherSpace()
	near("loiter/기억이 지나면 처음부터", g.Seconds, 0)

	g = Loiter.new()
	stay(g, C.BlackoutSeconds + C.CaptureGraceSeconds + 1)
	check("loiter/붙잡힘 알림", g:ConsumeCapture())
	g:DeferCapture()
	stay(g, 0.5)
	check("loiter/미루면 다음 판단에 다시", g:ConsumeCapture())
	g:Reset()
	eq("loiter/새 밤은 처음으로", g:CurrentStage(), Stage.None)
	g:NoteOtherSpace()
	near("loiter/새 밤엔 정전 기억도 없다", g.Seconds, 0)
end

-- ── NightRun 연결 ───────────────────────────────────────
local function night(day, seed)
	local box = { v = 30 }
	local run = NightRun.new(nil, seed)
	run.InspectionDripEnabled = true
	run.DutiesEnabled = true
	run.LobbyStareEnabled = true
	run:BeginNight(day, function() return box.v end)
	return run, box
end

local function senses(run) return run.Axes:GetValue(A.Auditory) + run.Axes:GetValue(A.Illuminance) + run.Axes:GetValue(A.Layout) end

local function suiteCamp()
	local run = night(2, 21)
	check("camp/출근 전에는 세지 않음", not run:CampCounting())
	run:Send(JudgeSignal.OfSpace(K.SpaceEntered, Space.Corridor))
	check("camp/출근 뒤 남은 일이 있으면 셈", run:CampCounting())
	run.DirectorAutoRun = false
	check("camp/자동 연출을 끄면 세지 않음", not run:CampCounting())
	run.DirectorAutoRun = true

	run:SetCampPresence(true, false)
	run:DebugAddCampSeconds(C.FlickerSeconds + 1)
	eq("camp/깜빡임 단계", run:CampStage(), Stage.Flicker)
	run:Send(JudgeSignal.OfSpace(K.SpaceEntered, Space.Corridor))
	check("camp/복도는 0으로 만들지 않음", run:CampSeconds() > 0)
	run:Send(JudgeSignal.OfSpace(K.SpaceEntered, Space.Library))
	near("camp/다른 방에 가면 0", run:CampSeconds(), 0)

	run:DebugAddCampSeconds(C.BlackoutSeconds + C.CaptureGraceSeconds + 1)
	eq("camp/정전 단계", run:CampStage(), Stage.Blackout)
	check("camp/붙잡힘 알림", run:ConsumeCampCapture())
	run:CaptureByEncounter(A.Illuminance, C.CaptureSource)
	check("camp/붙잡힘", run:IsCaptured() and not run:IsNightActive())
	eq("camp/붙잡힘 출처", run.Axes.Cause.SourceId, C.CaptureSource)
	eq("camp/붙잡힘 축", run.Axes.Cause.Axis, A.Illuminance)
	run:RestartAfterCapture()
	near("camp/재시작하면 처음으로", run:CampSeconds(), 0)
	eq("camp/재시작 뒤 연출 없음", run:CampStage(), Stage.None)

	-- 104차 QA: CCTV 역설이 와 있으면 버티기 면제. K3 판정은 다른 수칙을 겨눈 역설에만 쉰다(K3 역설은 함정)
	run = night(2, 21)
	run.Paradox = ParadoxRun.new(ParadoxPlanner.ParadoxPlan.new(1, "110031", false, true, nil, nil, nil, nil, "시험"))
	eq("camp/K3 역설 패턴", run.Paradox:Pattern(), "Cctv")
	check("camp/문자 전에는 면제 아님", not run:_campExempt())
	run.Paradox:ForceSend()
	check("camp/CCTV 역설 면제", run:_campExempt())
	check("camp/K3 역설은 K3 판정을 쉬지 않음", not run:_guardRoomDwellPaused(Space.SecurityRoom))
	run.Paradox.RuleId = "110012"
	check("camp/다른 수칙의 CCTV 역설은 쉼", run:_guardRoomDwellPaused(Space.SecurityRoom))
	run.Paradox:ForceRead()
	check("camp/안전한 읽기 뒤에는 면제 끝", not run:_campExempt() and not run:_guardRoomDwellPaused(Space.SecurityRoom))
end

local function suiteTree()
	local run, box = night(3, 22)
	local before = run.Axes:GetValue(A.Layout)
	check("tree/응시 1초에 축이 오름", run:AddLobbyTreeStare(A.Layout, TREE.Min))
	eq("tree/오른 양", run.Axes:GetValue(A.Layout) - before, TREE.Min)
	check("tree/신뢰 축은 아님", not run:AddLobbyTreeStare(A.Trust, TREE.Min))
	check("tree/0은 무시", not run:AddLobbyTreeStare(A.Layout, 0))
	run.LobbyStareEnabled = false
	check("tree/스위치가 꺼지면 무시", not run:AddLobbyTreeStare(A.Layout, TREE.Min))
	run.LobbyStareEnabled = true
	box.v = CoreData.NightClock.JudgingEnd + 1
	check("tree/판정 시간창 밖에서는 무시", not run:AddLobbyTreeStare(A.Layout, TREE.Min))
end

-- ── FinaleTests ─────────────────────────────────────────
local function openFinale(seed)
	local run, box = night(FinaleWatch.Day, seed)
	run:Send(JudgeSignal.OfSpace(K.SpaceEntered, Space.SecurityRoom))
	check("finale/열림", run:BeginFinale())
	return run, box
end
local function sight(run, visible, n)
	for _ = 1, n do run.Finale:FeedSight(visible, 0.1) end
end
local function blank(run)
	for _, r in run:DisplayDeck() do
		if r.Id == ProgramCatalog.FinaleBlankRule then return r.Text end
	end
	return nil
end

local function suiteFinale()
	local run = night(4, 30)
	check("finale/5일차가 아니면 열지 않음", not run:BeginFinale() and not run.Finale.Active)
	check("finale/4일차에는 G3 없음", blank(run) == nil and not run:FillFinaleBlank())

	run = openFinale(31)
	check("finale/한 번만 열림", not run:BeginFinale())
	eq("finale/첫 시도", run.Finale.Attempt, 1)
	check("finale/피날레 중에는 판정하지 않음", not run:IsJudgingNow())
	check("finale/피날레 중에는 버티기를 세지 않음", not run:CampCounting())
	local before, fired = senses(run), 0
	run.Finale.Violation:Connect(function() fired += 1 end)
	run:Send(JudgeSignal.OfSpace(K.SpaceExited, Space.SecurityRoom))
	run:Send(JudgeSignal.OfSpace(K.SpaceEntered, Space.Corridor))
	check("finale/경비실을 나가면 K4 위반", run.Finale.Violated)
	eq("finale/한 시도에 한 번만", fired, 1)
	eq("finale/K4에는 축이 없음", senses(run), before)
	check("finale/밤은 닫히지 않음", run:IsNightActive())

	run = openFinale(32)
	run.Finale:OpenGazeWindow()
	sight(run, true, 15)
	run:Send(JudgeSignal.Channel("cctv.ch1"))
	run:Send(JudgeSignal.OfSpace(K.SpaceExited, Space.SecurityRoom))
	run:RestartFinale()
	local f = run.Finale
	check("finale/다시 하면 모두 지움", not f.Violated and not f.Seen and f.GazeTotal == 0 and not f.GazeWindowOpen and f.ChannelsSeen == 0)
	eq("finale/시도가 늘어남", f.Attempt, 2)

	run = openFinale(33)
	sight(run, true, 30)
	check("finale/창이 열리기 전에는 세지 않음", run.Finale.GazeTotal == 0 and not run.Finale.Seen)
	run.Finale:OpenGazeWindow()
	for _ = 1, 30 do
		run:Send(JudgeSignal.Gaze(FinaleWatch.WindowTarget, 0.1))
		run:Send(JudgeSignal.Beam(FinaleWatch.WindowTarget, 0.1))
	end
	check("finale/조준점 응시·비춤은 세지 않음", run.Finale.GazeTotal == 0)
	local need = math.round(CoreData.Encounter.Finale.GazeSeconds / 0.1)
	sight(run, true, need - 1)
	sight(run, false, 5)
	check("finale/0.1초 모자라면 아직", not run.Finale.Seen)
	sight(run, true, 1)
	check("finale/끊겨도 합쳐서 봤다", run.Finale.Seen)

	run = openFinale(34)
	run:Send(JudgeSignal.Channel("cctv.ch1"))
	run:Send(JudgeSignal.CctvView("cctv.ch2", 0.1))
	run:Send(JudgeSignal.Channel("cctv.ch1"))
	eq("finale/넘겨 본 채널", run.Finale.ChannelsSeen, 2)
	local empty = blank(run)
	check("finale/5일차에 G3", empty ~= nil and empty ~= CoreData.Encounter.Finale.BlankFilledText)
	check("finale/빈칸 채움", run:FillFinaleBlank() and blank(run) == CoreData.Encounter.Finale.BlankFilledText)

	local ended, got = 0, nil
	run.Bus.DayEnded:Connect(function(s) ended += 1; got = s end)
	run.Finale:OpenGazeWindow()
	sight(run, true, need)
	check("finale/결말에서 정산", run:EndFinale())
	eq("finale/정산 한 번", ended, 1)
	check("finale/밤이 닫힘", not run:IsNightActive())
	eq("finale/창을 본 결말", run.LastFinaleEnding, Ending.ShiftChange)
	local k4 = nil
	for _, row in got and got.DutyLog or {} do
		if row.RuleId == ProgramCatalog.FinaleRule then k4 = row.Verdict end
	end
	eq("finale/근무일지에 K4 지킴", k4, "Complied")
	check("finale/두 번 닫지 않음", not run:EndFinale())
	run:BeginNight(1, function() return 30 end)
	eq("finale/새 회차면 지난 결말을 지움", run.LastFinaleEnding, Ending.None)

	run = openFinale(35)
	check("finale/보지 않은 결말 정산", run:EndFinale())
	eq("finale/보지 않은 결말", run.LastFinaleEnding, Ending.ShiftOver)
end

local CampTests = {}

function CampTests.run()
	pass, fail, lines = 0, 0, {}
	for _, s in { { "loiter", suiteLoiter }, { "camp", suiteCamp }, { "tree", suiteTree }, { "finale", suiteFinale } } do
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	table.insert(lines, 1, `CampTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return CampTests
