-- 역설 문자의 「점검」 미끼(ParadoxLures · LureHold) 테스트. 정본: 유니티 ParadoxLure.cs · ToiletFlushCue.cs.
-- 실행: require(game.ServerStorage.DevTools.LureTests).run()  → {pass, fail, lines}
local SSS = game:GetService("ServerScriptService")
local Shared = game:GetService("ReplicatedStorage").Shared
local LureData = require(Shared.LureData)
local LureHold = require(Shared.LureHold)
local FearAxis = require(Shared.Core.Vocabulary).FearAxis
local Space = require(Shared.Core.Vocabulary).SpaceId
local NightRun = require(SSS.Core.NightRun)
local ParadoxLures = require(SSS.Core.ParadoxLures)

local pass, fail, lines = 0, 0, {}
local function check(name, ok)
	if ok then
		pass += 1
	else
		fail += 1
		table.insert(lines, "[실패] " .. name)
	end
end

local function none() return false end

-- 그 수칙이 덱에 있는 밤.
local function openWith(ruleId)
	for seed = 1, 60 do
		for day = 2, 4 do
			local run = NightRun.new(nil, seed)
			run:BeginNight(day, function() return 20 end)
			if run.Final:Judge(ruleId) then return run end
		end
	end
	error("덱에 " .. ruleId .. "이 있는 밤을 못 찾음")
end

local function suiteShelf()
	local run = openWith(LureData.ShelfRule)
	local lures = ParadoxLures.new(run)
	check("책장/밤 전에는 없음", #lures:View(0) == 0)
	lures:NewNight()
	check("책장/문자 전에는 꺼짐", #lures:View(0) == 0)
	check("책장/문자 발송", run:DebugSendParadox(LureData.ShelfRule))
	local view = lures:View(1e6)
	check("책장/문자 뒤 켜짐(시간 제한 없음)", #view == 1 and view[1].at == LureData.Shelf.At)
	check("책장/수칙 ID를 보내지 않음", view[1].rule == nil)
	local key = view[1].key
	run.Final:Judge(LureData.ShelfRule).Violated = true
	check("책장/어기면 꺼짐", #lures:View(0) == 0)
	run.Final:Judge(LureData.ShelfRule).Violated = false
	run.Axes:Apply(FearAxis.Auditory, 100, "x", Space.None)
	check("책장/붙잡히면 꺼짐", run:IsCaptured() and #lures:View(0) == 0)
	run:RestartAfterCapture()
	view = lures:View(0)
	check("책장/재시작 뒤 같은 미끼", #view == 1 and view[1].key == key)
	lures:NewNight()
	view = lures:View(0)
	check("책장/새 밤에는 새 미끼", #view == 1 and view[1].key ~= key)
	run:RequestEndNight()
	check("책장/밤이 끝나면 꺼짐", #lures:View(0) == 0)
end

local function suiteFlush()
	local run = openWith(LureData.FlushRule)
	local lures = ParadoxLures.new(run)
	lures:NewNight()
	local want = LureData.Toilets[2]
	local toilet = lures:Flush(want.Pivot + Vector3.new(0.5, 0, -3), 8, 100, none)
	check("변기/가장 가까운 것", toilet == want)
	check("변기/문자가 없으면 꺼짐", #lures:View(101) == 0)
	check("변기/문자 발송", run:DebugSendParadox(LureData.FlushRule))
	check("변기/물이 내려가는 동안 켜짐", #lures:View(108) == 1 and lures:View(108)[1].at == want.At)
	check("변기/물이 다 내려가면 꺼짐", #lures:View(108.1) == 0)
	local other = lures:Flush(want.Pivot, 8, 200, function(t) return t == want end)
	check("변기/핏물 변기는 빼고", other ~= nil and other ~= want)
	check("변기/모두 핏물이면 없음", lures:Flush(want.Pivot, 8, 200, function() return true end) == nil)
	check("변기/다른 수칙의 문자에는 책장이 안 켜짐", #lures:View(201) == 1)
end

local function suiteHold()
	local dt = LureData.HoldSeconds / 10
	local h = LureHold.new()
	check("누르기/꺼져 있으면 없음", h:Step(dt, false, true, true) == nil)
	check("누르기/안 겨누면 없음", h:Step(dt, true, false, true) == nil)
	local text, hot = h:Step(dt, true, true, false)
	check("누르기/안내", text == LureData.HoldText and hot)
	for _ = 1, 5 do text = h:Step(dt, true, true, true) end
	check("누르기/진행", text == LureData.HoldingText .. "50%")
	h:Step(dt, true, true, false)
	check("누르기/떼면 처음부터", h:Step(dt, true, true, true) == LureData.HoldingText .. "10%")
	h:Step(dt, true, false, true)
	check("누르기/눈을 떼면 처음부터", h:Step(dt, true, true, true) == LureData.HoldingText .. "10%")
	for _ = 1, 10 do text, hot = h:Step(dt, true, true, true) end
	check("누르기/끝", h.Done and text == LureData.DoneText and not hot)
	check("누르기/끝난 글은 꺼져도 보임", h:Step(0.1, false, true, false) == LureData.DoneText)
	check("누르기/끝난 글도 겨눌 때만", h:Step(0.1, true, false, false) == nil)
	h:Step(LureData.DoneSeconds, true, true, true)
	check("누르기/다시 점검할 수 없음", h:Step(dt, true, true, true) == nil)
end

local LureTests = {}

function LureTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { ["책장"] = suiteShelf, ["변기"] = suiteFlush, ["누르기"] = suiteHold } do
		local ok, err = pcall(suite)
		if not ok then check("오류/" .. name .. " " .. tostring(err), false) end
	end
	table.insert(lines, 1, `LureTests: 통과 {pass} · 실패 {fail}`)
	return { pass = pass, fail = fail, lines = lines }
end

return LureTests
