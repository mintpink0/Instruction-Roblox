import io
p="src/tests/TabletTests.luau"
s=io.open(p,encoding="utf-8",newline="").read()
crlf="\r\n" in s
s=s.replace("\r\n","\n")
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
r('''local TabletTests = {}
''','''-- 지지직 신호(TabletBridge의 글리치와 소리).
local function suiteEffects()
	local G = TabletData.Glitch
	local run, tablet, later, id
	for seed = 1, 20 do
		run, tablet, later = open(3, {v = 20}, seed)
		for _, def in run.Program.Deck do
			local e = ParadoxCatalog.Find(def.Id)
			if e and e.HasMessage and run.Final:Judge(def.Id) and not def.IsThreat then id = def.Id break end
		end
		if id then break end
	end
	local got = {}
	tablet.Effect:Connect(function(e) table.insert(got, e) end)
	tablet:NoteHour(1)
	run:DebugIssueOrder()
	eq("지지직/정시·지시에는 없음", #got, 0)
	run:DebugSendParadox(id)
	check("지지직/역설 문자", #got == 1 and got[1].level == G.MessageGlitch and got[1].seconds == G.GlitchHoldSeconds and got[1].sounds == nil)
	run:DebugSafeRead()
	check("지지직/안전한 읽기 = 약하게 진동", #got == 3 and got[2].level == G.ConfirmGlitch and got[2].soft and got[2].sounds[1] == "tablet.buzz")
	check("지지직/역설 끝 = 세게", #got == 3 and got[3].level == G.EndGlitch and got[3].seconds == G.EndGlitchSeconds and got[3].sounds[1] == "tablet.corrupt")
	run.Bus.ParadoxEnded:Fire(id)
	eq("지지직/끝은 한 번만", #got, 3)
	if later[1] then later[1].fn() end
	eq("지지직/문자를 지울 때는 없음", #got, 3)
	for _, e in got do
		for k in e do check("지지직/까닭은 보내지 않음", k == "level" or k == "seconds" or k == "soft" or k == "sounds", k) end
	end

	-- 처음 확대할 때의 깨짐: 변조·검게 지운 줄이 있는 편성마다 한 번
	table.clear(got)
	run.Paradox = {Plan = {Tampered = nil, Blacked = nil}}
	tablet:NoteOpened()
	eq("깨짐/변조가 없으면 없음", #got, 0)
	run.Paradox = {Plan = {Tampered = "110001"}}
	tablet:NoteOpened()
	tablet:NoteOpened()
	check("깨짐/변조가 있으면 한 번", #got == 1 and got[1].seconds == G.CorruptHoldSeconds and got[1].sounds[1] == "tablet.corrupt")
	run.Paradox = {Plan = {Blacked = "110001"}}
	tablet:NoteOpened()
	eq("깨짐/새 편성이면 다시", #got, 2)
end

local TabletTests = {}
''')
r("hour = suiteHour}","hour = suiteHour, effects = suiteEffects}")
io.open(p,"w",encoding="utf-8",newline="").write(s.replace("\n","\r\n") if crlf else s)
