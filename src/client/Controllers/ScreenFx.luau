--[[
	ScreenFx — 연출 화면 효과(내 화면에만). 정본: DirectionScreenFx.cs · DirectionStage.ApplyScreenFx.
	요청을 이름(key)으로 쌓고 종류마다 가장 큰 세기를 쓴다. 판정에는 아무 영향이 없다(위반 결과에는 붙이지 않는다).
	임시: 유니티 볼륨 프로필(김진선님 VP_Horror_*) 대신 ColorCorrectionEffect 세기로 근사 · 울렁임은 카메라를 살짝 기울인다.
	세기 계산(Push·Flash·Release·Step)은 순수 — 서버 시험(DirectionFxTests)이 require한다. 그리기는 Init 뒤에만.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local P = require(ReplicatedStorage:WaitForChild("Shared").Core.ProgramCatalog)

local ScreenFx = {}

ScreenFx.Kind = { Suffocate = 1, Blackout = 2, Wrongness = 3, Creep = 4, Wobble = 5 }
local KIND_COUNT = 5

local requests = {} -- key -> { request }
local weights = table.create(KIND_COUNT, 0)

local function list(key)
	local l = requests[key]
	if not l then
		l = {}
		requests[key] = l
	end
	return l
end

-- 세기를 올린다. hold가 음수면 Release까지 유지. 같은 key로 다시 부르면 하나 더 쌓인다.
function ScreenFx.Push(key, kind, peak, fadeIn, hold, fadeOut)
	table.insert(list(key), {
		kind = kind, peak = math.clamp(peak, 0, 1), fadeIn = math.max(0, fadeIn), hold = hold,
		fadeOut = math.max(0.01, fadeOut), t = 0, releasedAt = -1,
	})
end

-- 순간 암전 — 0.1초 동안 0 → 1 → 0을 times번(0.2초 간격).
function ScreenFx.Flash(key, kind, times, peak)
	for i = 0, times - 1 do
		table.insert(list(key), {
			kind = kind, peak = math.clamp(peak, 0, 1), fadeIn = 0.05, hold = 0, fadeOut = 0.05, t = -0.2 * i, releasedAt = -1,
		})
	end
end

-- 그 key의 유지 요청을 내린다.
function ScreenFx.Release(key)
	local l = requests[key]
	if not l then
		return
	end
	for _, r in l do
		if r.releasedAt < 0 then
			r.releasedAt = r.t
		end
	end
end

local function smooth(x)
	return x * x * (3 - 2 * x)
end

-- 요청 하나의 지금 세기. 끝났으면 nil.
local function evaluate(r)
	if r.t < 0 then
		return 0 -- 아직 시작 전
	end
	local rise = r.fadeIn <= 0 and 1 or math.clamp(r.t / r.fadeIn, 0, 1)
	local level = r.peak * smooth(rise)
	local fallStart
	if r.releasedAt >= 0 then
		fallStart = math.max(r.releasedAt, r.fadeIn)
	elseif r.hold >= 0 then
		fallStart = r.fadeIn + r.hold
	else
		return level
	end
	if r.t < fallStart then
		return level
	end
	local fall = (r.t - fallStart) / r.fadeOut
	if fall >= 1 then
		return nil
	end
	return level * (1 - smooth(fall))
end

-- dt초 진행하고 종류별 세기를 다시 잰다.
function ScreenFx.Step(dt)
	for k = 1, KIND_COUNT do
		weights[k] = 0
	end
	for key, l in requests do
		for i = #l, 1, -1 do
			local r = l[i]
			r.t += dt
			local w = evaluate(r)
			if w == nil then
				table.remove(l, i)
			elseif w > weights[r.kind] then
				weights[r.kind] = w
			end
		end
		if #l == 0 then
			requests[key] = nil
		end
	end
end

function ScreenFx.WeightOf(kind)
	return weights[kind]
end

-- 모두 즉시 끈다(밤 종료·재시작).
function ScreenFx.ClearAll()
	table.clear(requests)
	for k = 1, KIND_COUNT do
		weights[k] = 0
	end
end

-- 조우 대면의 화면 톤(DirectionStage.ApplyScreenFx). 붙였으면 그 key를, 아니면 nil.
function ScreenFx.ForEncounter(encounterId)
	local key = "enc." .. encounterId
	local K = ScreenFx.Kind
	if encounterId == P.ModelRush or encounterId == P.HallEndFigure then
		ScreenFx.Push(key, K.Suffocate, 0.8, 1.5, -1, 1.5) -- 인체모형 — 숨막힘 1.5초에 0.8 → 유지 → 1.5초에 0
	elseif encounterId == P.ScienceBlackout or encounterId == P.ToiletBlackout then
		ScreenFx.Flash(key, K.Blackout, 2, 1) -- 불이 나가는 순간 — 순간 암전 두 번
	elseif encounterId == P.YellowFace or encounterId == P.SuitMan then
		ScreenFx.Push(key, K.Wrongness, 0.6, 1, -1, 1.5) -- 노란 남자 — 이질감 0.6 + 울렁임 0.4
		ScreenFx.Push(key, K.Wobble, 0.4, 1, -1, 1.5)
	else
		return nil
	end
	return key
end

-- ── 그리기(클라이언트) ────────────────────────────────
-- 임시 근사: 숨막힘 = 채도 빠짐·어둡게 · 암전 = 거의 검게(노출 −3) · 이질감 = 청록 · 잠식 = 조금 어둡게.
local LOOKS = {
	{ Saturation = -0.7, Brightness = -0.12, Contrast = 0.15, Tint = Color3.new(0.85, 0.85, 0.85) },
	{ Saturation = 0, Brightness = 0, Contrast = 0, Tint = Color3.new(0.125, 0.125, 0.125) },
	{ Saturation = -0.2, Brightness = 0, Contrast = 0.1, Tint = Color3.new(0.7, 0.95, 0.9) },
	{ Saturation = -0.3, Brightness = -0.1, Contrast = 0, Tint = Color3.new(0.9, 0.9, 0.9) },
}
local effects
local clock = 0

function ScreenFx.Init(lighting)
	effects = {}
	for k, look in LOOKS do
		local e = Instance.new("ColorCorrectionEffect")
		e.Name = "DirectionFx" .. k
		e.Enabled = false
		e.Parent = lighting
		effects[k] = { effect = e, look = look }
	end
end

-- 매 프레임: 세기를 재고 효과에 싣는다. 울렁임 회전(시선 기준 CFrame)을 돌려준다.
function ScreenFx.Update(dt)
	ScreenFx.Step(dt)
	clock += dt
	for k, fx in effects do
		local w, e, look = weights[k], fx.effect, fx.look
		e.Enabled = w > 0.001
		if e.Enabled then
			e.Saturation = look.Saturation * w
			e.Brightness = look.Brightness * w
			e.Contrast = look.Contrast * w
			e.TintColor = Color3.new(1, 1, 1):Lerp(look.Tint, w)
		end
	end
	local wob = weights[ScreenFx.Kind.Wobble]
	if wob <= 0.001 then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(1.2 * wob * math.sin(clock * 1.3)), math.rad(0.8 * wob * math.sin(clock * 0.9)), math.rad(2 * wob * math.sin(clock * 0.7)))
end

return ScreenFx
