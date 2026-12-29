import io
def edit(path, pairs):
    s = io.open(path, encoding="utf-8", newline="").read()
    crlf = "\r\n" in s
    s = s.replace("\r\n", "\n")
    for a, b in pairs:
        assert s.count(a) == 1, (path, s.count(a), a[:80])
        s = s.replace(a, b)
    if crlf: s = s.replace("\n", "\r\n")
    io.open(path, "w", encoding="utf-8", newline="").write(s)

edit("src/server/Core/TabletMessages.luau", [
("-- 화면·알람·지지직은 모른다 — 바뀌면 Changed만 알리고, 보내는 것은 구동기(NightService)가 한다.\n",
 "-- 화면·알람은 모른다 — 목록이 바뀌면 Changed, 화면이 지지직거릴 때면 Effect만 알리고, 보내는 것은 구동기(NightService)가 한다.\n"),
("\t\tChanged = Signal.new(), -- () 목록이 바뀌었다\n",
 "\t\tChanged = Signal.new(), -- () 목록이 바뀌었다\n"
 "\t\tEffect = Signal.new(),  -- ({level = 세기, seconds = 길이, soft = 이미 지지직거리면 세기는 그대로, sounds = 앞에서부터 있는 것 하나를 낼 소리 키}) 지지직\n"),
("\tbus.ParadoxEnded:Connect(function(ruleId) self:_onParadoxEnded(ruleId) end)\n",
 "\tbus.ParadoxEnded:Connect(function(ruleId) self:_onParadoxEnded(ruleId) end)\n"
 "\tbus.SafeReadConfirmed:Connect(function() self.Effect:Fire({level = G.ConfirmGlitch, seconds = G.ConfirmHoldSeconds, soft = true, sounds = {\"tablet.buzz\"}}) end)\n"),
("local TRUST_LINE = ", "local G = TabletData.Glitch\nlocal TRUST_LINE = "),
("\tself.Changed:Fire()\nend\n\nfunction TabletMessages:_onParadoxEnded(ruleId)\n",
 "\tself.Changed:Fire()\n\tself.Effect:Fire({level = G.MessageGlitch, seconds = G.GlitchHoldSeconds})\nend\n\nfunction TabletMessages:_onParadoxEnded(ruleId)\n"),
("\tself._later(TabletData.Glitch.EndRemoveDelay, function()",
 "\tself.Effect:Fire({level = G.EndGlitch, seconds = G.EndGlitchSeconds, sounds = {\"tablet.corrupt\", \"tablet.buzz\"}})\n\tself._later(G.EndRemoveDelay, function()"),
("-- 정시 알림(시 1~3).",
 "-- 태블릿을 확대했다(ShowCorruptOnce). 변조·검게 지운 줄이 있는 편성이면 처음 한 번만 깨진다.\n"
 "function TabletMessages:NoteOpened()\n"
 "\tif not self._run:IsNightActive() then return end\n"
 "\tlocal plan = self._run.Paradox.Plan\n"
 "\tif plan == self._corruptShownFor then return end\n"
 "\tself._corruptShownFor = plan\n"
 "\tif plan.Tampered == nil and plan.Blacked == nil then return end\n"
 "\tself.Effect:Fire({level = G.ConfirmGlitch, seconds = G.CorruptHoldSeconds, soft = true, sounds = {\"tablet.corrupt\"}})\n"
 "end\n\n-- 정시 알림(시 1~3)."),
])

edit("src/server/Services/NightService.luau", [
("\t- \"night\" {day, minute, live, busy}",
 "\t- \"tabletFx\" {level, seconds, soft, sounds}: 태블릿 지지직과 소리 키(TabletMessages.Effect). 까닭은 보내지 않는다.\n\t- \"night\" {day, minute, live, busy}"),
("\t\trun.Bus.NightRestarted:Connect(function() pushRules(player, run) end)\n",
 "\t\ttablet.Effect:Connect(function(effect) hudRemote:FireClient(player, \"tabletFx\", effect) end)\n"
 "\t\trun.Bus.NightRestarted:Connect(function() pushRules(player, run) end)\n"
 "\t\trun.Bus.SafeReadConfirmed:Connect(function() pushRules(player, run) end) -- 태블릿 글을 다시 읽는다(맨 위로)\n"),
("\t\te.run:Send(signal)\n\tend)\n",
 "\t\te.run:Send(signal)\n\t\tif signal.Kind == K.TabChanged and signal.Flag then e.tablet:NoteOpened() end\n\tend)\n"),
])
