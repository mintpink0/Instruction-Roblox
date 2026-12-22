--[[
	EncounterImpact — 조우 순간의 점프스케어 소리(내 화면에만). 정본: EncounterImpact.cs.
	대면 갈래(덮치기·스며들기·암전·소리)별 스팅어. 강(stinger.strong)은 밤당 한 번 — 두 번째부터 중으로 낮춘다.
	덮치기·암전에는 심박 급등(BodyMeter.Startle)이 같이 난다. 미이식: 엠비언트 덕킹(AmbiencePlayer)·믹서 강조(NightDutyMixer) — Roblox에 아직 없다.
	갈래·세기 고르기는 순수 — 서버 시험(DirectionFxTests)이 require한다. 소리는 Init에서 받은 play2D(key, 배율)로 낸다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local P = require(ReplicatedStorage:WaitForChild("Shared").Core.ProgramCatalog)

local EncounterImpact = {}

EncounterImpact.Tier = { None = 0, Weak = 1, Mid = 2, Strong = 3 }
EncounterImpact.Kind = { Sound = 0, Hit = 1, Creep = 2, Dark = 3 }
local T, K = EncounterImpact.Tier, EncounterImpact.Kind

local TIERS = {
	[P.ModelRush] = T.Strong, [P.CeilingLegs] = T.Strong, -- 천장 다리 → 시체 낙하
	[P.HallEndFigure] = T.Mid, [P.YellowFace] = T.Mid, [P.ToiletGirl] = T.Mid, [P.SuitMan] = T.Mid,
	[P.PeopleTree] = T.Mid, [P.ScienceBlackout] = T.Mid, [P.ToiletBlackout] = T.Mid,
	[P.BoySeated] = T.Weak, [P.BoyBang] = T.Weak, [P.PhantomDoor] = T.Weak, [P.CctvPerson] = T.Weak,
}
local KINDS = {
	[P.ModelRush] = K.Hit, [P.HallEndFigure] = K.Hit, [P.YellowFace] = K.Hit, [P.ToiletGirl] = K.Hit,
	[P.SuitMan] = K.Hit, [P.CctvPerson] = K.Hit, [P.CeilingLegs] = K.Hit,
	[P.PeopleTree] = K.Creep, [P.PhantomDoor] = K.Creep, [P.BoySeated] = K.Creep, [P.BoyBang] = K.Creep,
	[P.ScienceBlackout] = K.Dark, [P.ToiletBlackout] = K.Dark,
}
local OWN = { -- 그 조우 전용 점프스케어 소리
	[P.CeilingLegs] = "stinger.corpse", [P.YellowFace] = "stinger.yellowface", [P.ToiletGirl] = "stinger.toiletgirl",
}
local TIER_KEY = { [T.Weak] = "stinger.weak", [T.Mid] = "stinger.mid", [T.Strong] = "stinger.strong" }

local play2D = function() return false end
local startle = function() end
local strongUsed = false

function EncounterImpact.Init(play, onStartle)
	play2D = play
	startle = onStartle or startle
end

function EncounterImpact.TierOf(id)
	return TIERS[id] or T.None -- 발소리·목소리·창 두드림 — 그 소리 자체가 놀람
end

function EncounterImpact.KindOf(id)
	return KINDS[id] or K.Sound
end

function EncounterImpact.OwnStinger(id)
	return OWN[id]
end

-- 마주치는 순간에 Hit(노란 얼굴·창밖 남자 — SeenStinger) · 덮치는 순간에 Hit(모형 급습).
function EncounterImpact.HitsWhenSeen(id)
	return id == P.YellowFace or id == P.SuitMan
end

function EncounterImpact.HitsOnArrival(id)
	return id == P.ModelRush
end

-- 강은 밤당 한 번. 실제로 낼 키(없으면 nil).
function EncounterImpact.TierKey(tier)
	if tier == T.Strong then
		if strongUsed then
			tier = T.Mid
		else
			strongUsed = true
		end
	end
	return TIER_KEY[tier]
end

function EncounterImpact.PlayTier(tier, volumeScale)
	local key = EncounterImpact.TierKey(tier)
	return key ~= nil and play2D(key, volumeScale or 1)
end

-- 덮치기 점프스케어 — 전용 소리가 있으면 그것, 없으면 세기별 스팅어.
function EncounterImpact.Hit(id)
	local own = OWN[id]
	if not (own and play2D(own, 1)) then
		EncounterImpact.PlayTier(EncounterImpact.TierOf(id), 1)
	end
	startle()
end

-- 대면 — 갈래별 스팅어.
function EncounterImpact.Confront(id)
	local kind = EncounterImpact.KindOf(id)
	if kind == K.Hit then
		if not (EncounterImpact.HitsWhenSeen(id) or EncounterImpact.HitsOnArrival(id)) then
			EncounterImpact.Hit(id)
		end
	elseif kind == K.Creep then
		EncounterImpact.PlayTier(EncounterImpact.TierOf(id), 0.85)
	elseif kind == K.Dark then
		EncounterImpact.PlayTier(EncounterImpact.TierOf(id), 0.8)
		startle()
	end
end

-- 새 밤·재시작: 강 스팅어를 다시 쓸 수 있다.
function EncounterImpact.ResetNight()
	strongUsed = false
end

return EncounterImpact
