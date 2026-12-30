# PT2: NightService·ContractService·InspectionController·ClientState·ClientMain·RunAllTests의 바뀐 줄만 고친다.
from pathlib import Path

SRC = Path(__file__).resolve().parents[1] / "src"


def edit(path, pairs):
    p = SRC / path
    t = p.read_bytes().decode("utf-8")
    crlf = "\r\n" in t
    t = t.replace("\r\n", "\n")
    for old, new in pairs:
        assert t.count(old) == 1, (path, t.count(old), old[:60])
        t = t.replace(old, new)
    p.write_bytes((t.replace("\n", "\r\n") if crlf else t).encode("utf-8"))


edit("server/Services/NightService.luau", [
    ("수칙 목록·하루 요약은 Remotes.NightHud(\"rules\"·\"summary\")로 보낸다.\n\t  가짜 수칙 표시는 클라이언트에 보내지 않고, 요약에는 수치 없이 말만 싣는다.\n",
     "수칙 목록은 Remotes.NightHud(\"rules\")로 보낸다. 가짜 수칙 표시는 클라이언트에 보내지 않는다.\n"),
    ("클라가 보내는 것은 \"captureSkip\"(카드 넘기기)뿐이다.\n",
     "클라는 \"captureSkip\"(카드 넘기기)을 보낸다.\n"
     "\t- \"result\" {phase, …}: 밤이 정산된 뒤의 근무 일지와 일차 소개(ResultFlow). 클라는 \"resultNext\"(확인)를 보낸다.\n"
     "\t  확인하면 다음 일차의 밤을 열고, 마지막 날이면 새 회차로 비우고 계약서 방에서 다시 태어난다(유니티의 메인 화면 자리).\n"
     "\t- 지금 일차는 플레이어 속성 NightDay(유니티 GameSession.CurrentDay). 밤을 열 때마다 적고 새 회차에 1로 되돌린다.\n"),
    ("Begin(player, day, seed?), End(player)", "Begin(player, day, seed?), BeginDay(player, day), StartNewRun(player), End(player)"),
    ("local DaySummary = require(Core.DaySummary)\n", ""),
    ("local TabletIntroHold = require(", "local ResultFlow = require(ServerScriptService.Core.ResultFlow)\nlocal TabletIntroHold = require("),
    ("capture = 붙잡힘 연출 }", "capture = 붙잡힘 연출, result = 근무 일지와 일차 소개 }"),
    ('''local function pushSummary(player, summary)
	local times, lines = {}, {}
	for _, m in summary.ViolationMinutes do table.insert(times, DaySummary.FormatMinutes(m)) end
	for _, row in summary.DutyLog do
		-- 유니티 결과창(NightDutyResultMapper): 어긴 수칙은 빨간 줄 + 「지시를 따름」·「불가피」, 안전한 읽기를 마쳤으면 「확인함 → …」
		table.insert(lines, { text = row.Text, struck = row.Verdict == "Violated", mark = DaySummary.MarkOf(row), note = row.Note })
	end
	hudRemote:FireClient(player, "summary", {
		day = summary.Day,
		absent = summary.Outcome == Vocabulary.NightOutcome.Absent,
		reported = summary.Reported,
		total = summary.Total,
		times = times,
		lines = lines,
	})
end

''', ""),
    ('''		run.Bus.Captured:Connect(function(axis) e.capture:Begin(axis) end)
''', '''		run.Bus.Captured:Connect(function(axis) e.capture:Begin(axis) end)
		e.result = ResultFlow.new(function(nextDay) NightService.BeginDay(player, nextDay) end, function() leaveToContract(player) end, function(payload)
			hudRemote:FireClient(player, "result", payload)
		end)
'''),
    ("run.Bus.DayEnded:Connect(function(summary) pushSummary(player, summary) end)", "run.Bus.DayEnded:Connect(function(summary) e.result:Begin(summary) end)"),
    ('''	e.capture:Cancel() -- 결근 뒤 남은 암전도 걷는다
''', '''	player:SetAttribute("NightDay", e.day)
	e.capture:Cancel() -- 결근 뒤 남은 암전도 걷는다
	e.result:Cancel()
'''),
    ('''	pushRules(player, e.run)
	hudRemote:FireClient(player, "summary", nil)
	return e.run
end
''', '''	pushRules(player, e.run)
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
'''),
    ('''function NightService.Begin(player, day, seed)
''', '''-- 회차가 끝났다: 계약서 방(스폰)으로 돌아가 다시 출근할 수 있게 한다.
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
'''),
    ('''		if e and kind == "captureSkip" then e.capture:Skip() end
''', '''		if not e then return end
		if kind == "captureSkip" then
			e.capture:Skip()
		elseif kind == "resultNext" then
			e.result:Next()
		end
'''),
    ('''			e.intro:Tick(dt, SensorService.PacketAge(player))
			e.capture:Tick(dt)
			if run:IsNightActive()''', '''			local held = e.result:Holding() -- 일차 소개 동안은 시계도 판정도 멈춘다(유니티 GameTime.Hold)
			e.result:Tick(dt)
			if not held then e.intro:Tick(dt, SensorService.PacketAge(player)) end
			e.capture:Tick(dt)
			if held then
				-- 아직 근무가 시작되지 않았다
			elseif run:IsNightActive()'''),
])

edit("server/Services/ContractService.luau", [
    ("2) LOAD_TIME 뒤 밤 시작(NightService.Begin — ", "2) LOAD_TIME 뒤 밤 시작(NightService.BeginDay — 일차 소개, "),
    ("pcall(NightService.Begin, p, ", "pcall(NightService.BeginDay, p, "),
])

edit("client/Controllers/InspectionController.luau", [
    ("임시 HUD: 가운데 하루 요약과 오른쪽 위 「[임시] 전화벨」(Remotes.NightHud).", "임시 HUD: 오른쪽 위 「[임시] 전화벨」(Remotes.NightHud). 밤이 열려 있는 동안만 보인다."),
    ("-- 임시 HUD: 오른쪽 위에 전화벨, 가운데에 하루 요약.\n", "-- 임시 HUD: 오른쪽 위에 전화벨.\n"),
    ("\t\tsummary = textBlock(orderGui, 18, 0),\n", ""),
    ('''	hud.summary.AnchorPoint = Vector2.new(0.5, 0.5)
	hud.summary.Position = UDim2.new(0.5, 0, 0.45, 0)
	hud.summary.Size = UDim2.new(0, 560, 0, 0)
	hud.summary.BackgroundTransparency = 0.15

''', "\n"),
    ('''local function escape(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- 결과에는 수치 없이 말만. 어긴 수칙은 빨간 줄(유니티 결과창과 같다). 제목·항목 말은 임시 표기.
local function summaryRows(s)
	local rows = { ("<b>%d일차 %s</b>"):format(s.day, s.absent and "결근" or "근무 종료"), ("점검 %d/%d"):format(s.reported, s.total) }
	if #s.times > 0 then table.insert(rows, "어긴 시각 " .. table.concat(s.times, " · ")) end
	for i, line in s.lines do
		local text = escape(line.text)
		if line.struck then text = '<font color="#E06464"><s>' .. text .. "</s></font>" end
		if line.mark ~= "" then text ..= '  <font color="#9AA5AB">— ' .. line.mark .. "</font>" end
		if line.note ~= "" then text ..= '  <font color="#7FA6B8">(' .. escape(line.note) .. ")</font>" end
		table.insert(rows, ("%d. %s"):format(i, text))
	end
	return rows
end

''', ""),
    ('''		if kind == "summary" then
			setBlock(hud.summary, payload and summaryRows(payload) or {})
			hud.column.Visible = payload == nil -- 밤이 끝났으니 오른쪽 위는 감춘다
''', '''		if kind == "night" then
			hud.column.Visible = payload.live
'''),
])

edit("client/Controllers/CaptureController.luau", [
    ("ORDER, ORDER_BEHIND = 500, 10 -- 다른 화면 위 · 결근: 하루 요약(19) 아래", "ORDER = 500 -- 다른 화면 위. 근무 일지(ResultController)만 이보다 위다"),
    ('''		-- 결근: 암전은 그대로 두고 결과가 그 위에 보이게 한다. 조작은 새 밤까지 막혀 있다.
		gui.DisplayOrder = ORDER_BEHIND
''', '''		-- 결근: 암전은 그대로 두고 근무 일지가 그 위에 뜬다. 조작은 새 밤까지 막혀 있다.
'''),
    ("\tgui.Enabled = false\n\tgui.DisplayOrder = ORDER\n\tClientState", "\tgui.Enabled = false\n\tClientState"),
])

edit("shared/Shared/ClientState.luau", [
    ("\tDocumentOpen     문서(계약서 등) 화면 열림 — 마우스 커서 풀림 · 이동·시점·상호작용 막음 (ContractController)\n",
     "\tDocumentOpen     문서(계약서·근무 일지) 화면 열림 — 마우스 커서 풀림 · 이동·시점·상호작용 막음 (ContractController·ResultController)\n"
     "\tDayIntro         일차 소개 화면이 덮고 있음 — 상호작용 막음(이동·시점은 함께 켜는 Cutscene이 막는다). ResultController가 쓴다\n"),
    ("\tDocumentOpen = false,\n", "\tDocumentOpen = false,\n\tDayIntro = false,\n"),
    ("state.Paused or state.DocumentOpen", "state.Paused or state.DocumentOpen or state.DayIntro"),
])
edit("client/ClientMain.client.luau", [('"CaptureController", ', '"CaptureController", "ResultController", ')])
edit("tests/RunAllTests.luau", [('"CaptureTests" }', '"CaptureTests", "ResultTests" }')])
print("ok")
