-- 역설·변조 편성 테스트(X2). 유니티 Tests/EditMode/ParadoxTests.cs 45~159행(편성표) 이식 + 편성 골든(CoreGolden.inspection.paradox)
-- + Roblox CCTV 스위치(ParadoxPlanner.CctvAvailable) 켬/끔. 사용: require(ServerStorage.DevTools.ParadoxTests).run()
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Shared, Server = RS.Shared.Core, SSS.Core

local NetCompat = require(Shared.NetCompat)
local ProgramCatalog = require(Shared.ProgramCatalog)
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

local ParadoxTests = {}

function ParadoxTests.run()
	pass, fail, lines = 0, 0, {}
	local saved = Planner.CctvAvailable
	Planner.CctvAvailable = true -- 유니티와 같은 조건
	for _, s in { { "table", suiteTable }, { "catalog", suiteCatalog }, { "cctv", suiteCctvSwitch }, { "golden", suiteGolden } } do
		Planner.CctvAvailable = true
		local ok, err = pcall(s[2])
		if not ok then check("오류/" .. s[1], false, tostring(err)) end
	end
	Planner.CctvAvailable = saved
	table.insert(lines, 1, `ParadoxTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return ParadoxTests
