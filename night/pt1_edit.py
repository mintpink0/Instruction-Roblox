# PT1에서 한 번 쓴 임시 스크립트: 붙잡힘 연출을 기존 파일에 잇는다.
import sys
from pathlib import Path

R = Path("G:/Instruction-Roblox/Instruction-Roblox/src")


def sub(path, pairs):
    p = R / path
    raw = p.read_bytes().decode("utf-8")
    crlf = "\r\n" in raw
    t = raw.replace("\r\n", "\n")
    for a, b, *n in pairs:
        want = n[0] if n else 1
        if t.count(a) != want:
            sys.exit(f"{path}: {t.count(a)} != {want}: {a[:60]!r}")
        t = t.replace(a, b)
    if crlf:
        t = t.replace("\n", "\r\n")
    return p, t.encode("utf-8")


jobs = [
    sub("server/Core/CaptureFlow.luau", [("self:_send(", "self._send(", 2)]),
    sub("server/Core/NightRun.luau", [
        ("\t\tStartHoldPinned = false, ",
         "\t\tCaptureScene = false,        -- 붙잡힘 연출·재시작 카드가 도는 중(CaptureFlow가 쓴다). 재시작 뒤에도 카드가 걷힐 때까지 참\n\t\tStartHoldPinned = false, "),
    ]),
    sub("server/Services/BatteryService.luau", [
        ("\treturn run ~= nil and run:IsNightActive() and not run:IsCaptured()\n",
         "\treturn run ~= nil and run:IsNightActive() and not run:IsCaptured() and not run.CaptureScene -- 재시작 카드가 떠 있는 동안에도 닳지 않는다\n"),
    ]),
    sub("server/Services/DirectionService.luau", [
        ("-- 임시: 유니티의 「붙잡힘·넘어짐 연출 중」(CaptureDirector.IsPlaying)은 서버가 모른다 — 넘어진 동안에도 시간이 쌓인다.\n",
         "-- 붙잡힘 연출·재시작 카드 중(run.CaptureScene)에는 경비실에 있지 않은 것으로 본다(그동안 시간이 쌓이지 않게).\n"),
        ("\tlocal run, box = st.run, spaceBox(Space.SecurityRoom)\n\tif not box then\n\t\treturn\n\tend\n",
         "\tlocal run, box = st.run, spaceBox(Space.SecurityRoom)\n\tif not box then\n\t\treturn\n\tend\n\tlocal busy = run.CaptureScene\n"),
        ("run:SetCampPresence(gap.Magnitude == 0, UnityFrame.ToMeters(gap.Magnitude) >= CAMP_FAR_METERS)",
         "run:SetCampPresence(gap.Magnitude == 0 and not busy, not busy and UnityFrame.ToMeters(gap.Magnitude) >= CAMP_FAR_METERS)"),
        ("\tif run:ConsumeCampCapture() then\n\t\tif run:IsCaptured() then\n",
         "\tif run:ConsumeCampCapture() then\n\t\tif busy or run:IsCaptured() then\n"),
        ("\tlocal want = run:IsCaptured() and GuardRoomLoiter.Stage.None or run:CampStage()\n",
         "\tlocal want = (busy or run:IsCaptured()) and GuardRoomLoiter.Stage.None or run:CampStage()\n"),
    ]),
    sub("server/Services/NightService.luau", [
        ("조우 연출·붙잡힘 연출·결과창·일시정지 반영.\n", "조우 연출·결과창·일시정지 반영.\n"),
        ("\t- 정시 알림: NightClockTracker",
         "\t- \"capture\" {phase, …}: 붙잡힘 연출의 단계(CaptureFlow). 도는 동안 밤 시계는 멈춘다. 클라가 보내는 것은 \"captureSkip\"(카드 넘기기)뿐이다.\n\t- 정시 알림: NightClockTracker"),
        ("local TabletIntroHold = require(",
         "local CaptureFlow = require(ServerScriptService.Core.CaptureFlow)\nlocal TabletIntroHold = require("),
        ("glyphs = 글자 깨짐 }", "glyphs = 글자 깨짐, capture = 붙잡힘 연출 }"),
        ("\tlocal live = e.run:IsNightActive() and not e.run:IsCaptured()\n",
         "\tlocal live = e.run:IsNightActive() and not e.run:IsCaptured() and not e.run.CaptureScene\n"),
        ("\t\ttablet.Changed:Connect(",
         "\t\te.capture = CaptureFlow.new(run, function() return NightService.Restart(player) end, function(payload)\n\t\t\thudRemote:FireClient(player, \"capture\", payload)\n\t\tend)\n\t\trun.Bus.Captured:Connect(function(axis) e.capture:Begin(axis) end)\n\t\ttablet.Changed:Connect("),
        ("\te.tablet:Clear() -- 지난 밤의 문자를 비운다\n",
         "\te.capture:Cancel() -- 결근 뒤 남은 암전도 걷는다\n\te.tablet:Clear() -- 지난 밤의 문자를 비운다\n"),
        ("-- 붙잡힌 밤을 다시 시작(개발자 모드).", "-- 붙잡힌 밤을 다시 시작(CaptureFlow의 암전 동안, 또는 개발자 모드)."),
        ("\tRunService.Heartbeat:Connect(function(dt)\n",
         "\thudRemote.OnServerEvent:Connect(function(player, kind)\n\t\tlocal e = runs[player]\n\t\tif e and kind == \"captureSkip\" then e.capture:Skip() end\n\tend)\n\n\tRunService.Heartbeat:Connect(function(dt)\n"),
        ("\t\t\te.intro:Tick(dt, SensorService.PacketAge(player))\n",
         "\t\t\te.intro:Tick(dt, SensorService.PacketAge(player))\n\t\t\te.capture:Tick(dt)\n"),
        ("\t\t\t\tif not run:ClockHeld() then e.real += dt end\n",
         "\t\t\t\tif not run:ClockHeld() and not run.CaptureScene then e.real += dt end\n"),
    ]),
    sub("client/ClientMain.client.luau", [
        ('"ContractController", "DevController"', '"ContractController", "CaptureController", "DevController"')]),
    sub("tests/RunAllTests.luau", [('"TabletTests" }', '"TabletTests", "CaptureTests" }')]),
]
for p, data in jobs:
    p.write_bytes(data)
print("ok", len(jobs))
