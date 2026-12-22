local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 역설·변조 편성기(유니티 Paradox/ParadoxPlanner.cs — ParadoxPlan·ParadoxPlanner). 회차 하나에 하나.
-- 판정은 바꾸지 않는다 — 판정은 언제나 수칙서 원본이다. 바뀌는 것은 태블릿 문자와 태블릿에 보이는 글뿐이다.
-- 난수는 NetRandom(.NET 호환)이고 호출 순서까지 유니티와 같아, 같은 시드면 같은 편성이 나온다.
-- 회피 불가 역설(PlanUnavoidable)은 덱 편성 전에 골라 쌍의 수칙을 강제 편성하고, 그 수칙에는 역설·변조·검은 줄을 걸지 않는다.
-- Roblox는 한국어만이라 Loc(ShownTamper)은 옮기지 않았다.
local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local NetCompat = require(Shared.NetCompat)
local ProgramCatalog = require(Shared.ProgramCatalog)
local ParadoxCatalog = require(Shared.ParadoxCatalog)
local EncounterScripts = require(Shared.EncounterScripts)
local ProgramDirector = require(script.Parent.ProgramDirector)
local UnavoidableCatalog = require(script.Parent.UnavoidableCatalog)

local P = CoreData.Paradox
local Space = Vocabulary.SpaceId
local Cctv, EyesOnly = ParadoxCatalog.SafeReadPattern.Cctv, ParadoxCatalog.SafeReadPattern.EyesOnly
local EmptyRoomRule = "110030" -- K2(그날 빈 방 채널)

-- ── ParadoxPlan(하룻밤 편성 — 밤 시작에 확정되고 재시작해도 바뀌지 않는다) ──
local ParadoxPlan = {}
ParadoxPlan.__index = ParadoxPlan

function ParadoxPlan.new(trustBand, ambiguous, firstOfRun, willSend, tampered, tamperText, blacked, blackedText, report, unavoidable, emptyRoomChannel)
	return setmetatable({
		TrustBand = trustBand,
		Ambiguous = ambiguous, -- 모호 역설이 겨누는 수칙
		AmbiguousEntry = ParadoxCatalog.Find(ambiguous),
		FirstOfRun = firstOfRun, -- 회차의 첫 역설(반드시 보낸다)
		WillSend = ambiguous ~= nil and willSend, -- 실제로 보낼지(밤 시작에 굴린다)
		Tampered = tampered, TamperText = tamperText, -- 변조된 수칙 · 태블릿에 보이는 글
		Blacked = blacked, BlackedText = blackedText, -- 검게 지운 수칙(신뢰 구간 4) · 그 글
		Report = report or "",
		Unavoidable = unavoidable, -- 그날 회피 불가 역설(X4)
		EmptyRoomChannel = emptyRoomChannel or -1, -- 그날의 빈 방 채널(0~4, K2). 모르면 -1
	}, ParadoxPlan)
end

-- 그 수칙이 태블릿에 다르게 보이면 그 글, 아니면 nil.
function ParadoxPlan:DisplayTextOf(ruleId)
	if ruleId == nil then return nil end
	if ruleId == self.Tampered then return self.TamperText end
	if ruleId == self.Blacked then return self.BlackedText end
	return nil
end

ParadoxPlan.None = ParadoxPlan.new(0, nil, false, false, nil, nil, nil, nil, "역설 없음")

-- ── ParadoxPlanner ──
local ParadoxPlanner = {
	ParadoxPlan = ParadoxPlan, -- 편성 클래스(.new·.None). `Plan`은 아래 편성 메서드 이름이라 쓰지 않는다
	SendPercentAnomaly = P.SendAnomaly, -- DT 390073 그 공간에 오늘 이상 있음 → 역설 발송 확률
	SendPercentClear = P.SendClear, -- DT 390074 이상 없음 → 발송 확률
	TamperMinBand = P.TamperMinBand, -- DT 390075 미세 변조 개방 구간
	CollapseMinBand = P.CollapseMinBand, -- DT 390076 붕괴형 변조 구간
	UnseenTamperMinBand = P.CollapseMinBand, -- 이 구간부터 처음 보는 수칙도 변조 후보
	TamperLateDay = P.TamperLateDay, -- DT 390077 이 날부터 구간 1도 미세 변조
	CommonRunRule = P.CommonRunRule, -- G1(복도에서 뛰지 마십시오)
	CctvPersonRule = P.CctvPersonRule, -- K1 — 덱에 있으면 그날 「CCTV로」 역설을 고르지 않는다
	UnavoidableFakeMinBand = P.UnavoidableFakeMinBand, -- DT 390079 가짜 회피 불가 최소 구간
	UnavoidableRealMinBand = P.UnavoidableRealMinBand, -- DT 390080 진짜 회피 불가 최소 구간
	-- Roblox 전용 스위치(사용자 결정 2026-12-22): Roblox에 CCTV가 없어 풀 수 없는 역설(「CCTV로」 패턴·빈 방 채널 K2)과
	-- 회피 불가 쌍(K1xK-1·K2xK-1 — CCTV 사람·빈 방 채널 단서, CCTV 전 채널 점검)을 추첨 후보에서만 뺀다.
	-- 코드는 유니티 그대로 두고, true면 유니티와 같다(테스트는 둘 다 본다).
	CctvAvailable = false,
}
ParadoxPlanner.__index = ParadoxPlanner

-- rng: NetCompat.NetRandom. 비우면 시계로 시드를 잡는다(테스트는 시드를 고정한 난수를 넘긴다).
function ParadoxPlanner.new(rng)
	return setmetatable({
		_rng = rng or NetCompat.NetRandom.new(Random.new():NextInteger(1, 2147483646)),
		Seen = {}, -- 이전 밤들에 태블릿에서 원본을 본 수칙(변조 후보) — 집합
		_tamperedInRun = {}, -- 회차에 이미 변조한 수칙
		_unavoidableInRun = {}, -- 회차에 이미 건(문자를 보낸) 회피 불가 쌍 ID(같은 쌍은 한 번)
		SentInRun = false, -- 회차에서 역설 문자를 한 번이라도 보냈는지
		UnavoidableInRun = false, -- 회차에서 회피 불가 역설이 한 번이라도 걸렸는지(회차의 첫 회피 불가는 반드시 가짜)
	}, ParadoxPlanner)
end

-- Roblox 전용: CCTV가 있어야 풀리는 회피 불가 쌍인지(단서가 CCTV 사람·빈 방 채널이거나 남길 점검이 CCTV 전 채널).
function ParadoxPlanner.UnavoidableNeedsCctv(def)
	return def:Has(ParadoxPlanner.CctvPersonRule) or def:Has(EmptyRoomRule)
end

-- 회피 불가 역설이 실제로 걸렸다(문자를 보냈다). 걸린 쌍은 회차에 다시 고르지 않는다. def가 nil이면 쌍 기록만 하지 않는다.
function ParadoxPlanner:MarkUnavoidable(def)
	self.UnavoidableInRun = true
	if def ~= nil then self._unavoidableInRun[def.Id] = true end
end

-- 그날 회피 불가 역설을 고른다(덱 편성 전 — 쌍의 수칙을 강제 편성한다). 신뢰 구간 3이면 가짜, 4면 진짜(회차의 첫 회피 불가면 가짜).
-- 그날 점검 편성으로 걸 수 없는 쌍은 뺀다. 없으면 nil.
-- canForce(ruleId): 그날 그 수칙을 강제 편성할 수 있는지(nil이면 묻지 않음). allow(def): 쌍 자체를 더 거르는 조건(nil이면 묻지 않음).
function ParadoxPlanner:PlanUnavoidable(day, trustBand, inspections, canForce, allow)
	if trustBand < ParadoxPlanner.UnavoidableFakeMinBand then return nil end
	local real = trustBand >= ParadoxPlanner.UnavoidableRealMinBand and self.UnavoidableInRun
	local pool = {}
	for _, d in UnavoidableCatalog.All do
		if self._unavoidableInRun[d.Id] then continue end -- 같은 쌍은 회차에 한 번
		if canForce ~= nil then
			local ok = true
			for _, id in d.Rules do
				if not canForce(id) then ok = false break end
			end
			if not ok then continue end
		end
		if allow ~= nil and not allow(d) then continue end
		if not ParadoxPlanner.CctvAvailable and ParadoxPlanner.UnavoidableNeedsCctv(d) then continue end -- Roblox: CCTV 없음
		if d.Real == real and UnavoidableCatalog.Feasible(d, day, inspections) then table.insert(pool, d) end
	end
	return if #pool == 0 then nil else pool[self._rng:Next(#pool) + 1]
end

-- 그날 그 신뢰 구간에서 변조를 거는지.
function ParadoxPlanner.TamperOpen(day, band)
	return band >= ParadoxPlanner.TamperMinBand or (day >= ParadoxPlanner.TamperLateDay and band >= 1)
end

-- 겨누지도 변조하지도 않는 수칙 — T4·K4·G1·G3.
function ParadoxPlanner.Excluded(id)
	return id == ProgramCatalog.ReverseReportRule or id == ProgramCatalog.FinaleRule or id == ParadoxPlanner.CommonRunRule or id == ProgramCatalog.FinaleBlankRule
end

local function has(deck, id)
	for _, r in deck do
		if r.Id == id then return true end
	end
	return false
end

-- 역설 문자를 실제로 보냈다(편성이 아니라 발송 — 확률에서 떨어지면 다음 역설이 여전히 첫 역설이다).
function ParadoxPlanner:MarkSent()
	self.SentInRun = true
end

-- 그날의 빈 방 채널(0~4)을 고른다 — K2 단서·K2 역설의 「CAM0n」.
function ParadoxPlanner:PickEmptyRoomChannel()
	return self._rng:Next(EncounterScripts.CctvChannels)
end

-- 그날 편성. 끝나면 그날 덱을 「본 수칙」에 더한다(다음 밤부터 변조 후보).
-- deck: RuleDef 배열. spaceHasAnomaly(space): 그 공간에 오늘 이상이 배정됐는지(nil이면 모두 이상 없음).
-- unavoidable: 그날 회피 불가 역설(:Has(id) — 쌍의 수칙은 역설·변조·검은 줄을 걸지 않는다). emptyRoomChannel: 그날 빈 방 채널(K2).
function ParadoxPlanner:Plan(day, trustBand, deck, spaceHasAnomaly, unavoidable, emptyRoomChannel)
	emptyRoomChannel = emptyRoomChannel or -1
	if deck == nil or #deck == 0 then return ParadoxPlan.None end
	local band = trustBand
	local note = {`신뢰 구간 {band}: `}
	if unavoidable ~= nil then table.insert(note, `회피 불가 {unavoidable.Id} `) end
	local emptySpace = ParadoxCatalog.SpaceOfChannel(emptyRoomChannel)

	-- 1) 변조 — 모호 역설과 같은 수칙에 걸지 않으므로 먼저 고른다.
	local tampered, tamperText = nil, nil
	if ParadoxPlanner.TamperOpen(day, band) then
		local pool, weights = {}, {}
		for _, r in deck do
			local id = r.Id
			local e = ParadoxCatalog.Find(id)
			if e == nil or not e.HasVariant or ParadoxPlanner.Excluded(id) then continue end
			if not self.Seen[id] and band < ParadoxPlanner.UnseenTamperMinBand then continue end
			if unavoidable ~= nil and unavoidable:Has(id) then continue end
			if id == ProgramCatalog.FirstParadoxRule and day == ParadoxCatalog.FirstParadoxDay then continue end -- 첫 역설 날
			table.insert(pool, id)
			-- 회차에 이미 변조한 수칙은 거의 다시 고르지 않고, 위협·공통 수칙보다 평소 수칙을 앞세운다(DT 390081~390084).
			local def0 = ProgramCatalog.Rule(id)
			local w = if self._tamperedInRun[id] then P.WeightTamperedAgain else P.WeightTamperedNew
			local k = if def0 ~= nil and (def0.IsThreat or def0.Space == Space.None) then P.WeightThreat else P.WeightPlain
			table.insert(weights, w * k)
		end

		if #pool > 0 then
			local sum = 0
			for _, w in weights do sum += w end
			local roll = self._rng:Next(sum)
			tampered = pool[#pool]
			for i, id in pool do
				roll -= weights[i]
				if roll < 0 then
					tampered = id
					break
				end
			end

			self._tamperedInRun[tampered] = true
			local def = ProgramCatalog.Rule(tampered)
			local collapse = band >= ParadoxPlanner.CollapseMinBand
			tamperText = if collapse then ParadoxCatalog.Find(tampered).Variant else ParadoxCatalog.Subtle(if def ~= nil then def.Text else "")
			table.insert(note, `변조 {tampered}{if collapse then "(붕괴형) " else "(미세) "}`)
		else
			table.insert(note, if band >= ParadoxPlanner.UnseenTamperMinBand then "변조 후보 없음(변조본이 있는 수칙이 없음) " else "변조 후보 없음(이전 밤에 본 수칙 중 변조본이 있는 것이 없음) ")
		end
	end

	-- 2) 모호 역설.
	local ambiguous = nil
	local first = not self.SentInRun
	local dayTwoFirst = day == ParadoxCatalog.FirstParadoxDay and (first or ProgramDirector.FixedSchedule) and has(deck, ProgramCatalog.FirstParadoxRule)
	if dayTwoFirst then
		ambiguous = ProgramCatalog.FirstParadoxRule
	elseif band >= 1 then
		local pool = {}
		for _, r in deck do
			local id = r.Id
			local e = ParadoxCatalog.Find(id)
			if e == nil or not e.HasMessage or ParadoxPlanner.Excluded(id) or id == tampered then continue end
			if unavoidable ~= nil and unavoidable:Has(id) then continue end
			if e.Pattern == Cctv and emptySpace ~= Space.None and Vocabulary.Canonical(e.CctvSpace) == emptySpace then continue end -- 그날 빈 방 채널 공간
			if id == EmptyRoomRule and emptyRoomChannel < 0 then continue end
			if not ParadoxPlanner.CctvAvailable and (e.Pattern == Cctv or id == EmptyRoomRule) then continue end -- Roblox: CCTV 없음
			if first and e.Pattern ~= EyesOnly then continue end -- 회차의 첫 역설은 「눈으로만」
			if band >= 3 and e.Pattern == Cctv then continue end -- CCTV 고장
			if e.Pattern == Cctv and has(deck, ParadoxPlanner.CctvPersonRule) then continue end -- CCTV 사람 밤엔 「CCTV 화면을 확인」 지시와 겹친다
			table.insert(pool, id)
		end

		if #pool > 0 then ambiguous = pool[self._rng:Next(#pool) + 1] end
	end

	local willSend = false
	if ambiguous ~= nil then
		local space = ParadoxCatalog.SpaceOf(ambiguous, emptyRoomChannel)
		local anomaly = spaceHasAnomaly ~= nil and spaceHasAnomaly(space) == true
		local roll = self._rng:Next(100)
		willSend = first or roll < (if anomaly then ParadoxPlanner.SendPercentAnomaly else ParadoxPlanner.SendPercentClear)
		table.insert(note, `모호 역설 {ambiguous}{if first then "(회차 첫 역설) " else " "}{if willSend then "발송" else "보류"}({Vocabulary.SpaceIdName[space]}{if anomaly then " 이상 있음" else " 이상 없음"}{if first then "" else ", 굴림 " .. roll}) `)
	elseif band >= 1 or day == 2 then
		table.insert(note, "모호 역설 대상 없음 ")
	end

	-- 3) 검게 지운 줄(DT 390078 최소 구간).
	local blacked, blackedText = nil, nil
	if band >= P.BlackedMinBand then
		local pool = {}
		for _, r in deck do
			local id = r.Id
			if id == ambiguous or id == tampered or ParadoxPlanner.Excluded(id) then continue end
			if unavoidable ~= nil and unavoidable:Has(id) then continue end
			table.insert(pool, id)
		end

		if #pool > 0 then
			blacked = pool[self._rng:Next(#pool) + 1]
			local def = ProgramCatalog.Rule(blacked)
			blackedText = ParadoxCatalog.Blacked(if def ~= nil then def.Text else "")
			table.insert(note, `검은 줄 {blacked} `)
		end
	end

	for _, r in deck do self.Seen[r.Id] = true end
	if ambiguous == nil and tampered == nil and blacked == nil and unavoidable == nil then
		table.insert(note, "없음")
		return ParadoxPlan.new(trustBand, nil, false, false, nil, nil, nil, nil, table.concat(note), nil, emptyRoomChannel)
	end

	local report = string.match(table.concat(note), "^(.-)%s*$")
	return ParadoxPlan.new(trustBand, ambiguous, ambiguous ~= nil and first, willSend, tampered, tamperText, blacked, blackedText, report, unavoidable, emptyRoomChannel)
end

return ParadoxPlanner
