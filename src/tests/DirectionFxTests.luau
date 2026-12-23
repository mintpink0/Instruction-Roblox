-- 연출 ③ 화면 효과·점프스케어·넘어짐 테스트(클라이언트 모듈의 순수 계산만). 정본: DirectionScreenFx.cs · EncounterImpact.cs · ViolationScare.EyesOpen.
-- 기대값은 유니티 식을 손으로 푼 값(smooth = x²(3−2x)).
-- 실행: require(game.ServerStorage.DevTools.DirectionFxTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Controllers
local P = require(RS.Shared.Core.ProgramCatalog)

local pass, fail, lines = 0, 0, {}
local function check(label, ok, detail)
	if ok then pass += 1 else
		fail += 1
		table.insert(lines, "FAIL " .. label .. (if detail then ": " .. detail else ""))
	end
end
local function near(label, got, exp)
	check(label, math.abs(got - exp) < 1e-4, `got={got} exp={exp}`)
end
local function eq(label, got, exp)
	check(label, got == exp, `got={tostring(got)} exp={tostring(exp)}`)
end

local function run()
	pass, fail, lines = 0, 0, {}
	local ScreenFx = require(Controllers.ScreenFx)
	local Impact = require(Controllers.EncounterImpact)
	local Scare = require(Controllers.ViolationScare)
	local K = ScreenFx.Kind

	-- 1. Push(0.8, 1.5초 오름, 유지, 1.5초 내림)
	ScreenFx.ClearAll()
	ScreenFx.Push("a", K.Suffocate, 0.8, 1.5, -1, 1.5)
	ScreenFx.Step(0.75)
	near("push 반 오름", ScreenFx.WeightOf(K.Suffocate), 0.4) -- 0.8 × smooth(0.5)
	ScreenFx.Step(1.25)
	near("push 유지", ScreenFx.WeightOf(K.Suffocate), 0.8)
	ScreenFx.Release("a") -- t=2.0에서 내림 시작
	ScreenFx.Step(0.375)
	near("release 1/4 내림", ScreenFx.WeightOf(K.Suffocate), 0.8 * (1 - 0.15625))
	ScreenFx.Step(1.2)
	eq("release 끝 → 0", ScreenFx.WeightOf(K.Suffocate), 0)

	-- 1b. 놀람 중이 아니면 Holds는 거짓(UnseenDespawn 83차)
	eq("Holds 놀람 아님", Scare.Holds(Instance.new("Model")), false)
	eq("Holds nil", Scare.Holds(nil), false)

	-- 2. 종류마다 가장 큰 세기
	ScreenFx.ClearAll()
	ScreenFx.Push("x", K.Wrongness, 0.6, 0, -1, 1)
	ScreenFx.Push("y", K.Wrongness, 0.3, 0, -1, 1)
	ScreenFx.Step(0.1)
	near("max 세기", ScreenFx.WeightOf(K.Wrongness), 0.6)

	-- 3. Flash 두 번: 0.2초 간격, 0.05 오름 + 0.05 내림
	ScreenFx.ClearAll()
	ScreenFx.Flash("f", K.Blackout, 2, 1)
	ScreenFx.Step(0.05)
	near("flash 1 꼭대기", ScreenFx.WeightOf(K.Blackout), 1)
	ScreenFx.Step(0.1)
	eq("flash 사이 0", ScreenFx.WeightOf(K.Blackout), 0)
	ScreenFx.Step(0.1) -- 둘째 t=0.05
	near("flash 2 꼭대기", ScreenFx.WeightOf(K.Blackout), 1)

	-- 4. 조우별 화면 톤
	ScreenFx.ClearAll()
	eq("fx 120008", ScreenFx.ForEncounter(P.ModelRush), "enc.120008")
	eq("fx 120009", ScreenFx.ForEncounter(P.ScienceBlackout), "enc.120009")
	eq("fx 120006", ScreenFx.ForEncounter(P.YellowFace), "enc.120006")
	eq("fx 120003 없음", ScreenFx.ForEncounter(P.ToiletGirl), nil)
	ScreenFx.Step(1)
	near("fx 노란 얼굴 울렁임", ScreenFx.WeightOf(K.Wobble), 0.4)
	ScreenFx.ClearAll()

	-- 5. 점프스케어 갈래·세기
	eq("tier 120008", Impact.TierOf(P.ModelRush), Impact.Tier.Strong)
	eq("tier 120003", Impact.TierOf(P.ToiletGirl), Impact.Tier.Mid)
	eq("tier 120002", Impact.TierOf(P.BoyBang), Impact.Tier.Weak)
	eq("tier 120004", Impact.TierOf(P.Footsteps), Impact.Tier.None)
	eq("kind 120012", Impact.KindOf(P.CeilingLegs), Impact.Kind.Hit)
	eq("kind 120013", Impact.KindOf(P.PhantomDoor), Impact.Kind.Creep)
	eq("kind 120010", Impact.KindOf(P.ToiletBlackout), Impact.Kind.Dark)
	eq("kind 120005", Impact.KindOf(P.CallingVoice), Impact.Kind.Sound)
	eq("own 120006", Impact.OwnStinger(P.YellowFace), "stinger.yellowface")
	eq("own 120008 없음", Impact.OwnStinger(P.ModelRush), nil)
	Impact.ResetNight()
	eq("강 첫 번", Impact.TierKey(Impact.Tier.Strong), "stinger.strong")
	eq("강 두 번째 → 중", Impact.TierKey(Impact.Tier.Strong), "stinger.mid")
	Impact.ResetNight()
	eq("새 밤 강", Impact.TierKey(Impact.Tier.Strong), "stinger.strong")
	Impact.ResetNight()

	-- 6. 눈 뜨기(검은 판 불투명도)
	near("eyes 0", Scare.EyesOpen(0), 1)
	near("eyes 0.3", Scare.EyesOpen(0.3), 0.35)
	near("eyes 0.45", Scare.EyesOpen(0.45), 0.85)
	near("eyes 1", Scare.EyesOpen(1), 0)

	-- 7. 소년 머리 박기(BoyHeadBang 옛 경로: 한 박기 0.81초, 내림 0.09 · 머묾 0.08 · 올림 0.42)
	local Bang = require(Controllers.BoyHeadBang)
	near("bang cycle", Bang.Cycle, 0.81)
	local a, i, hit = Bang.Angle(0, true, false)
	near("bang 0초", a, 8); eq("bang 0초 번호", i, 0); eq("bang 0초 아직 안 닿음", hit, false)
	near("bang 내림 절반", (Bang.Angle(0.045, true, false)), 18)
	a, i, hit = Bang.Angle(0.1, true, false)
	near("bang 닿음", a, 48); eq("bang 닿음 소리", hit, true)
	near("bang 올림 절반", (Bang.Angle(0.38, true, false)), 18)
	near("bang 쉼", (Bang.Angle(0.7, true, false)), 8)
	a, i = Bang.Angle(2.53, false, false)
	near("bang C2 세 번 뒤 엎드림", a, 40.8); eq("bang 엎드림 번호 없음", i, nil)
	a, i = Bang.Angle(2.53, true, false)
	near("bang untilGone 네 번째", a, 48); eq("bang untilGone 번호", i, 3)
	a, i = Bang.Angle(2.53, true, true)
	near("bang 놀람 뒤 엎드림", a, 40.8); eq("bang 놀람 뒤 번호 없음", i, nil)
	near("jolt 2m", Bang.JoltFor(2, 1), 0.715)
	near("jolt 10m", Bang.JoltFor(10, 1), 0.17875)
	near("jolt 13m 없음", Bang.JoltFor(13, 1), 0)
	near("jolt 최대 속도", Bang.JoltFor(2, 3.2), 1.3)

	-- 8. 원거리 힐끗(DistantGlimpse: 2일차 소년·소녀, 3일차부터 넷 · 떠날 때)
	local G = require(Controllers.DistantGlimpse)
	eq("glimpse 2일차 후보", #G.Pool(2), 2)
	eq("glimpse 3일차 후보", #G.Pool(3), 4)
	eq("glimpse 3일차 노란 얼굴", G.Pool(3)[3], "mob.duck")
	eq("glimpse 머묾", G.ShouldLeave(0.29, false, 1, 3, 15), false)
	eq("glimpse 똑바로 봄 0.3초", G.ShouldLeave(0.3, false, 1, 3, 15), true)
	eq("glimpse 수명", G.ShouldLeave(0, false, 3, 3, 15), true)
	eq("glimpse 8m 안", G.ShouldLeave(0, false, 1, 3, 7.9), true)
	eq("glimpse 8m 딱", G.ShouldLeave(0, false, 1, 3, 8), false)

	-- 9. 불 꺼진 교실(RoomDarkness): 두 교실 등만 끄고, 물든 동안만 켜고, 다른 코드가 되켜도 다시 끈다
	local Dark = require(Controllers.RoomDarkness)
	local function lampAt(x, y, z)
		local part = Instance.new("Part")
		part.Position = Vector3.new(x, y, z)
		local light = Instance.new("SpotLight")
		light.Brightness, light.Color = 1, Color3.new(1, 1, 1)
		light.Parent = part
		Dark.Track(light)
		return light
	end
	local c13, c11 = lampAt(-91, 19, 32), lampAt(-70, 19, 90)
	local science, corridor = lampAt(-95, 19, 46), lampAt(-95, 19, 60)
	Dark.Step()
	eq("dark 1-3 끔", c13.Enabled, false)
	eq("dark 1-1 끔", c11.Enabled, false)
	eq("dark 과학실 그대로", science.Enabled, true)
	eq("dark 복도 그대로", corridor.Enabled, true)
	local untint = Dark.Tint("Classroom_1_3", Color3.new(0, 1, 0), 0.5)
	Dark.Step()
	eq("dark 물든 1-3 켜짐", c13.Enabled, true)
	near("dark 물든 세기", c13.Brightness, 0.5)
	eq("dark 물든 색", c13.Color, Color3.new(0, 1, 0))
	eq("dark 물들지 않은 1-1 끔", c11.Enabled, false)
	local was = c13.Enabled -- 물든 동안 소등이 겹쳤다가 물듦이 먼저 끝나고 소등이 「끄기 전 상태」(켜짐)로 되돌림
	c13.Enabled = false
	untint()
	c13.Enabled = was
	Dark.Step()
	eq("dark 되켜도 끔", c13.Enabled, false)
	near("dark 세기 복원", c13.Brightness, 1)
	eq("dark 색 복원", c13.Color, Color3.new(1, 1, 1))
	for _, light in { c13, c11, science, corridor } do
		light.Parent:Destroy()
	end

	return { pass = pass, fail = fail, lines = lines }
end

return { run = run }
