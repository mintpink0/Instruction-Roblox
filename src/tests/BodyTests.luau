-- 몸 계기 테스트: 유니티 BodyRulesTests와 같은 시나리오 + BodyMeter의 층·경계 신호 판단(BodyWatch).
-- 실행: require(game.ServerStorage.DevTools.BodyTests).run()  → {pass, fail, lines}
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local CoreData = require(Shared.CoreData)
local BodyRules = require(Shared.BodyRules)
local A = require(Shared.Vocabulary).FearAxis
local BodyWatch = require(game:GetService("ServerScriptService").Core.BodyWatch)

local pass, fail, lines = 0, 0, {}
local function eq(name, got, want)
	if got == want then
		pass += 1
	else
		fail += 1
		if #lines < 30 then table.insert(lines, ("[실패] %s — %s (기대 %s)"):format(name, tostring(got), tostring(want))) end
	end
end

local floors, bounds = CoreData.Body.TierFloors, CoreData.Body.Boundaries

local function suiteRules()
	eq("rules/0은 층 0", BodyRules.Tier(0), 0)
	for i, f in floors do
		eq("rules/층 하한 바로 아래 " .. i, BodyRules.Tier(f - 1), i - 1)
		eq("rules/층 하한 " .. i, BodyRules.Tier(f), i)
	end
	eq("rules/100은 층 4", BodyRules.Tier(100), 4)
	for t = 1, 4 do eq("rules/심박이 층마다 빨라짐 " .. t, BodyRules.HeartRate(t) > BodyRules.HeartRate(t - 1), true) end
	eq("rules/먹먹함 1", BodyRules.EarPressure(1), false)
	eq("rules/먹먹함 2", BodyRules.EarPressure(2), true)
	eq("rules/먹먹함 4", BodyRules.EarPressure(4), true)
	eq("rules/이명 2", BodyRules.Tinnitus(2), false)
	eq("rules/이명 3", BodyRules.Tinnitus(3), true)
	eq("rules/흔들림 3", BodyRules.PulseShake(3), false)
	eq("rules/흔들림 4", BodyRules.PulseShake(4), true)
	eq("rules/에코 3", BodyRules.EchoLate(3), false)
	eq("rules/에코 4", BodyRules.EchoLate(4), true)
	eq("rules/경계 아래", BodyRules.CrossedBoundaries(60, bounds[1] - 1, 0), 0)
	eq("rules/첫 경계", BodyRules.CrossedBoundaries(60, bounds[1], 0), 1)
	eq("rules/둘을 한 번에", BodyRules.CrossedBoundaries(60, 90, 0), 3)
	eq("rules/이미 낸 경계", BodyRules.CrossedBoundaries(60, 90, 1), 2)
	eq("rules/내려갈 때", BodyRules.CrossedBoundaries(90, 60, 0), 0)
	eq("rules/한 층 약하게", BodyRules.Weakened(3), 2)
	eq("rules/층 0은 그대로", BodyRules.Weakened(0), 0)
end

local function suiteWatch()
	local w, plan = BodyWatch.new(), {}
	local v = { [A.Auditory] = 0, [A.Illuminance] = bounds[1], [A.Layout] = 0 }
	local function sample(live, now, p) return w:Sample(function(a) return v[a] end, live, p or plan, now) end

	local t, s = sample(true, 0)
	eq("watch/청각 층 0", t[1], 0)
	eq("watch/조도 층", t[2], BodyRules.Tier(bounds[1]))
	eq("watch/이미 넘은 경계는 밤 시작에 울리지 않음", #s, 0)

	v[A.Auditory] = bounds[1]
	t, s = sample(true, 1)
	eq("watch/처음 넘으면 신호 하나", #s, 1)
	eq("watch/그 축의 신호", s[1], A.Auditory)
	v[A.Auditory] = 0
	sample(true, 2)
	v[A.Auditory] = bounds[1]
	t, s = sample(true, 3)
	eq("watch/그 밤에는 다시 내지 않음", #s, 0)
	v[A.Auditory] = 95
	t, s = sample(true, 4)
	eq("watch/둘째 경계", #s, 1)
	eq("watch/층 4", t[1], 4)

	t, s = sample(false, 5)
	eq("watch/붙잡힌 동안 층 0", t[1] + t[2] + t[3], 0)
	eq("watch/붙잡힌 동안 신호 없음", #s, 0)

	w:OnRestarted(A.Auditory, 10)
	t, s = sample(true, 10)
	eq("watch/재시작 뒤 붙잡힌 축은 한 층 약하게", t[1], 3)
	eq("watch/다른 축은 그대로", t[2], BodyRules.Tier(bounds[1]))
	eq("watch/재시작에 신호 없음", #s, 0)
	t = sample(true, 10 + BodyRules.RestartWeakSeconds + 0.1)
	eq("watch/시간이 지나면 제 층", t[1], 4)

	v[A.Auditory] = 0
	sample(true, 60, {})
	v[A.Auditory] = bounds[1]
	t, s = sample(true, 61, w._plan)
	eq("watch/새 밤에는 다시 낼 수 있음", #s, 1)
end

local BodyTests = {}

function BodyTests.run()
	pass, fail, lines = 0, 0, {}
	for name, suite in { rules = suiteRules, watch = suiteWatch } do
		local ok, err = pcall(suite)
		if not ok then eq("오류/" .. name, tostring(err), "") end
	end
	table.insert(lines, 1, ("BodyTests: 통과 %d · 실패 %d"):format(pass, fail))
	return { pass = pass, fail = fail, lines = lines }
end

return BodyTests
