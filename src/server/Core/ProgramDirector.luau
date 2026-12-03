local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 하룻밤 편성기(유니티 NightProgram.cs의 ProgramDirector). 고정 날짜 편성(DT 390001) 경로만 옮겼다:
--   1일차 = BuildDay1(조우 없이 수칙 덱), 2일차부터 = BuildFixed(날짜표의 조우 + 채움 + 축 보정 + 줄이기), 마지막에 WithCampRule.
-- 옛 무작위 편성(BuildRegular)·날짜 사슬·예약은 FixedSchedule이 꺼진 옛 경로라 옮기지 않았다(켜면 오류).
-- 난수는 NetRandom(.NET 호환)이고 호출 순서까지 유니티와 같아, 같은 시드면 같은 편성이 나온다. Report(편성 설명)·Note는 옮기지 않았다.
local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local NetCompat = require(Shared.NetCompat)
local Catalog = require(Shared.ProgramCatalog)
local NightProgram = require(script.Parent.NightProgram)

local P = CoreData.Program
local Space, Axis = Vocabulary.SpaceId, Vocabulary.FearAxis
local EncounterSlot = NightProgram.EncounterSlot
local Sensory = {Axis.Auditory, Axis.Illuminance, Axis.Layout}

local ProgramDirector = {
	Day1Pool = Catalog.Day1Pool,
	SecurityPool = Catalog.SecurityPool,
	FixedSchedule = P.FixedSchedule,
	CorpseDayFrom = 2, CorpseDayTo = 2,
	CctvDayFrom = 3, CctvDayTo = 4,
	LateBlackoutFrom = 4, LateBlackoutTo = 5,
	DefaultRushDay = 5, DefaultFaceDay = 4, FaceTo = 5, WindowFaceFrom = 3, WindowFaceTo = 3,
	LateSlotCDay = 4, LateSlotCMax = 74, SlotLetters = 3, ClimaxFromDay = 4, LightIntensity = 2,
}
ProgramDirector.__index = ProgramDirector

function ProgramDirector.RulesFor(day)
	return P.RulesFor[math.max(1, math.min(#P.RulesFor, day))]
end

function ProgramDirector.HasTabletRule(day) return day >= 2 and day % 2 == 0 end

function ProgramDirector.EncounterCap(day) return if day >= ProgramDirector.LateSlotCDay then 4 else 3 end

function ProgramDirector.MergedInto(encounterId)
	return if encounterId == Catalog.BoySeated then Catalog.BoyBang else encounterId
end

function ProgramDirector.IsChained(encounterId)
	return encounterId == Catalog.HallEndFigure or encounterId == Catalog.ModelRush
		or encounterId == Catalog.SuitMan or encounterId == Catalog.YellowFace
end

function ProgramDirector.FixedStanding(day)
	return table.clone(P.StandingByDay[day] or {})
end

function ProgramDirector.ClimaxOf(day)
	local id = P.ClimaxByDay[day]
	return if id and id ~= "" then id else nil
end

-- ── 작은 도구 ────────────────────────────────────────────
local function findIndex(list, pred)
	for i, v in list do
		if pred(v) then return i end
	end
	return nil
end

local function findLastIndex(list, pred)
	for i = #list, 1, -1 do
		if pred(list[i]) then return i end
	end
	return nil
end

local function countWhere(list, pred)
	local n = 0
	for _, v in list do
		if pred(v) then n += 1 end
	end
	return n
end

local function removeFirst(list, value)
	local i = table.find(list, value)
	if i then table.remove(list, i) end
	return i ~= nil
end

local function planHas(plan, itemId)
	return plan ~= nil and plan:Find(itemId) ~= nil
end

local function countIn(plan, space)
	if not plan then return 0 end
	local n = 0
	for _, a in plan.Assignments do
		if a.Item.Space == space then n += 1 end
	end
	return n
end

local function isSecurity(space) return Vocabulary.Canonical(space) == Space.SecurityRoom end

local function lastOfAxis(deck, r)
	return r.HasAxis and r.Axis ~= Axis.Trust and countWhere(deck, function(x) return x.HasAxis and x.Axis == r.Axis end) <= 1
end

-- ── 초안 ─────────────────────────────────────────────────
local function newDraft()
	return {Spaces = {}, Locked = {}, Slots = {}}
end

local function inSpace(d, space)
	local list = d.Spaces[space]
	if not list then
		list = {}
		d.Spaces[space] = list
	end
	return list
end

local function draftHas(d, id)
	for _, list in d.Spaces do
		for _, r in list do
			if r.Id == id then return true end
		end
	end
	return false
end

local function flashlights(d)
	local n = 0
	for _, list in d.Spaces do
		for _, r in list do
			if r.UsesFlashlight then n += 1 end
		end
	end
	return n
end

local function countAxis(d, axis)
	local n = 0
	for _, list in d.Spaces do
		for _, r in list do
			if r.HasAxis and r.Axis == axis then n += 1 end
		end
	end
	return n
end

local function place(d, r, locked)
	if not r then return end
	table.insert(inSpace(d, r.Space), r)
	if locked then d.Locked[r.Id] = true end
end

local function rulesOf(e)
	local list = {}
	if e.ResponseRule ~= "" then
		local r = Catalog.Rule(e.ResponseRule)
		if r then table.insert(list, r) end
	end
	if e.SecondRule ~= "" then
		local r = Catalog.Rule(e.SecondRule)
		if r then table.insert(list, r) end
	end
	return list
end

function ProgramDirector.HighestShown(shown)
	local best = Sensory[1]
	for i = 2, #Sensory do
		if shown:GetBand(Sensory[i]) > shown:GetBand(best) then best = Sensory[i] end
	end
	return best
end

function ProgramDirector.LowestShown(shown)
	local best = Sensory[#Sensory]
	for i = #Sensory - 1, 1, -1 do
		local a = Sensory[i]
		local ba, bb = shown:GetBand(a), shown:GetBand(best)
		if ba < bb or (ba == bb and shown:GetValue(a) < shown:GetValue(best)) then best = a end
	end
	return best
end

-- ── 생성 ─────────────────────────────────────────────────
-- rng: NetCompat.NetRandom. 호출 순서(유니티 생성자): 시체 낙하 날 → 복도 끝·얼굴 날 → CCTV 날 → 소등 날.
function ProgramDirector.new(rng)
	assert(ProgramDirector.FixedSchedule, "ProgramDirector: 고정 편성(DT 390001)만 옮겼다")
	local self = setmetatable({
		_rng = rng or NetCompat.NetRandom.new(Random.new():NextInteger(1, 2147483646)),
		_seen = {}, _reserved = {}, _reverseAssigned = 0,
		_lastDeck = {}, _runRules = {},
		_planForFill = nil, _buildDay = 0,
	}, ProgramDirector)
	self:_rollDays()
	return self
end

function ProgramDirector:_rollDays()
	local rng = self._rng
	self._corpseDay = ProgramDirector.CorpseDayFrom + rng:Next(ProgramDirector.CorpseDayTo - ProgramDirector.CorpseDayFrom + 1)
	self._rushDay = ProgramDirector.DefaultRushDay
	self._hallDay = ProgramDirector.DefaultRushDay - 1
	local roll = rng:Next(4)
	self._windowDay = math.min(ProgramDirector.WindowFaceTo, ProgramDirector.WindowFaceFrom + bit32.band(roll, 1))
	self._faceDay = ProgramDirector.DefaultFaceDay + bit32.rshift(roll, 1)
	self._cctvDay = ProgramDirector.CctvDayFrom + rng:Next(ProgramDirector.CctvDayTo - ProgramDirector.CctvDayFrom + 1)
	self._earlyBlackout = Catalog.ScienceBlackout
	self._lateBlackoutDay = ProgramDirector.LateBlackoutFrom + rng:Next(ProgramDirector.LateBlackoutTo - ProgramDirector.LateBlackoutFrom + 1)
end

function ProgramDirector:Reset()
	table.clear(self._seen)
	table.clear(self._reserved)
	self._reverseAssigned = 0
	table.clear(self._lastDeck)
	table.clear(self._runRules)
	self:_rollDays()
end

function ProgramDirector:CorpseDay() return self._corpseDay end
function ProgramDirector:CctvDay() return self._cctvDay end
function ProgramDirector:RushDay() return self._rushDay end
function ProgramDirector:HallFigureDay() return self._hallDay end
function ProgramDirector:FaceDay() return self._faceDay end
function ProgramDirector:WindowFaceDay() return self._windowDay end
function ProgramDirector:EarlyBlackout() return self._earlyBlackout end
function ProgramDirector:LateBlackout()
	return if self._earlyBlackout == Catalog.ScienceBlackout then Catalog.ToiletBlackout else Catalog.ScienceBlackout
end
function ProgramDirector:LateBlackoutDay() return self._lateBlackoutDay end
function ProgramDirector:IsWindowFaceDay(day) return day == self._windowDay end
function ProgramDirector:IsFaceDay(day) return day == self._faceDay end

function ProgramDirector:SetBlackouts(early, lateDay)
	self._earlyBlackout = if early == Catalog.ToiletBlackout then Catalog.ToiletBlackout else Catalog.ScienceBlackout
	self._lateBlackoutDay = math.max(ProgramDirector.LateBlackoutFrom, math.min(ProgramDirector.LateBlackoutTo, lateDay))
end

-- 지금까지 본 조우(집합)와 지난 밤·회차 덱은 읽기만 한다.
function ProgramDirector:SeenEncounters()
	local list = {}
	for id in self._seen do table.insert(list, id) end
	table.sort(list)
	return list
end

function ProgramDirector:ReverseReportAssigned() return self._reverseAssigned end

-- 고정 편성은 날짜표뿐 — 위반으로 다음 날 조우가 더해지지 않는다.
function ProgramDirector:Reserve(_encounterId) end

-- 그날 본 묶음 + 클라이맥스 조우(표 순서). 2일차 과학실 소등 자리는 이른 소등.
function ProgramDirector:FixedEncounters(day)
	local list = {}
	for _, id in P.FixedByDay[day] or {} do
		table.insert(list, if id == Catalog.ScienceBlackout then self._earlyBlackout else id)
	end
	return list
end

function ProgramDirector:FixedOn(encounterId, day)
	local id = ProgramDirector.MergedInto(encounterId)
	return table.find(self:FixedEncounters(day), id) ~= nil
		or (id == Catalog.ModelRush and table.find(ProgramDirector.FixedStanding(day), id) ~= nil)
end

-- 회피 불가 쌍의 강제 수칙을 그날 편성에 넣을 수 있는지(묶인 수칙은 그날 조우가 있을 때만).
function ProgramDirector:CanForce(ruleId, day)
	local r = Catalog.Rule(ruleId)
	if not r then return false end
	if isSecurity(r.Space) then
		local cctvDay = self:FixedOn(Catalog.CctvPerson, day)
		if r.BoundEncounter == Catalog.CctvPerson then return cctvDay end
		return not cctvDay
	end
	if not r.IsStandalone and r.BoundEncounter ~= "" then return self:FixedOn(r.BoundEncounter, day) end
	return true
end

-- ── 난수 뽑기 ────────────────────────────────────────────
function ProgramDirector:_weighted(c, w)
	if #c == 0 then return nil end
	local sum = 0
	for _, x in w do sum += x end
	local roll = self._rng:Next(sum)
	for i, r in c do
		roll -= w[i]
		if roll < 0 then return r end
	end
	return c[#c]
end

function ProgramDirector:_recencyWeight(r)
	if self._lastDeck[r.Id] then return P.WeightLast end
	if self._buildDay >= P.TamperLateDay and self._runRules[r.Id] and r.HasVariant then return P.WeightVariant end
	return P.WeightNew
end

function ProgramDirector:_pickFiller(d, space, highest, onlyAxis)
	local candidates, weights = {}, {}
	local flash = flashlights(d)
	for _, r in Catalog.RulesIn(space) do
		if not r.IsStandalone or not r.HasAxis then continue end
		if Catalog.IsRetired(r.Id) then continue end
		if r.UsesFlashlight and flash >= Catalog.FlashlightPerDay then continue end
		if r.Id == "110013" and planHas(self._planForFill, "135012") then continue end -- 모형을 비추지 말라는 날에 모형 점검은 없다
		if onlyAxis ~= nil and r.Axis ~= onlyAxis then continue end
		table.insert(candidates, r)
		table.insert(weights, (if r.Axis == highest then P.WeightHighest else 1) * self:_recencyWeight(r))
	end
	return self:_weighted(candidates, weights)
end

function ProgramDirector:_pickSecurity(d)
	local min = math.huge
	for _, id in ProgramDirector.SecurityPool do
		local r = Catalog.Rule(id)
		if r and r.HasAxis then min = math.min(min, countAxis(d, r.Axis)) end
	end
	local c, w = {}, {}
	for _, id in ProgramDirector.SecurityPool do
		local r = Catalog.Rule(id)
		if not r then continue end
		table.insert(c, r)
		table.insert(w, (if r.HasAxis and countAxis(d, r.Axis) == min then 3 else 1) * (if self._lastDeck[r.Id] then 1 else 2))
	end
	return self:_weighted(c, w)
end

function ProgramDirector:_countAxisInDeck(d, axis)
	local n = countAxis(d, axis)
	local g1 = Catalog.Rule(Catalog.CommonRule)
	if g1 and g1.HasAxis and g1.Axis == axis then n += 1 end
	if ProgramDirector.HasTabletRule(self._buildDay) and not self._runRules[Catalog.TabletRule] then
		local g4 = Catalog.Rule(Catalog.TabletRule)
		if g4 and g4.HasAxis and g4.Axis == axis then n += 1 end
	end
	return n
end

-- ── 보정 ─────────────────────────────────────────────────
function ProgramDirector:_ensureCampRule(d)
	local camp = Catalog.Rule(Catalog.CampRule)
	if not camp then return end
	if not draftHas(d, Catalog.CampRule) then
		local guard = inSpace(d, Space.SecurityRoom)
		local free = findIndex(guard, function(r) return not d.Locked[r.Id] end)
		if free then table.remove(guard, free) end
		place(d, camp, true)
		return
	end
	d.Locked[Catalog.CampRule] = true
end

function ProgramDirector:_ensureLowestAxis(d, shown)
	local lowest = ProgramDirector.LowestShown(shown)
	for _, list in d.Spaces do
		for _, r in list do
			if r.HasAxis and r.Axis == lowest then return end
		end
	end
	local highest = ProgramDirector.HighestShown(shown)
	for _, space in Catalog.RuleSpaces do
		local here = inSpace(d, space)
		if #here ~= 1 or d.Locked[here[1].Id] then continue end
		local old = here[1]
		table.clear(here)
		local swap = self:_pickFiller(d, space, highest, lowest)
		if swap then
			table.insert(here, swap)
			return
		end
		table.insert(here, old)
	end
end

function ProgramDirector:_ensureEverySensoryAxis(d, shown)
	local highest = ProgramDirector.HighestShown(shown)
	for _, want in {Axis.Illuminance, Axis.Auditory, Axis.Layout} do
		if self:_countAxisInDeck(d, want) > 0 then continue end
		for _, space in Catalog.RuleSpaces do
			local here = inSpace(d, space)
			if #here ~= 1 or d.Locked[here[1].Id] then continue end
			local old = here[1]
			if old.HasAxis and old.Axis ~= Axis.Trust and self:_countAxisInDeck(d, old.Axis) <= 1 then continue end -- 다른 축의 마지막 한 장은 건드리지 않는다
			table.clear(here)
			local swap = self:_pickFiller(d, space, highest, want)
			if swap then
				table.insert(here, swap)
				break
			end
			table.insert(here, old)
		end
	end
end

-- 하루 장수(target)로 덱을 줄인다. 뺄 후보는 이번 회차에 이미 나온 수칙부터, 그중 무작위.
function ProgramDirector:_trimDeck(d, deck, lowest, target)
	local tablet = Catalog.TabletRule
	while #deck > target do
		local drop = nil
		for pass = 0, 1 do
			if drop ~= nil then break end
			local can = {}
			for i = #deck, 1, -1 do
				local r = deck[i]
				if d.Locked[r.Id] or r.Space == Space.SecurityRoom or r.Space == Space.None then continue end
				if r.HasAxis and r.Axis == lowest and countWhere(deck, function(x) return x.HasAxis and x.Axis == lowest end) <= 1 then continue end
				if r.HasAxis and r.Axis ~= Axis.Trust and countWhere(deck, function(x) return x.HasAxis and x.Axis == r.Axis end) <= 1 then continue end
				if pass == 0 and countIn(self._planForFill, r.Space) > 0 then continue end
				table.insert(can, r)
			end
			local seenBefore = {}
			for _, x in can do
				if self._runRules[x.Id] then table.insert(seenBefore, x) end
			end
			if #seenBefore > 0 then
				drop = seenBefore[self._rng:Next(#seenBefore) + 1]
			elseif #can > 0 then
				drop = can[self._rng:Next(#can) + 1]
			end
		end
		if drop == nil then
			local i = findIndex(deck, function(r) return r.Id == tablet and not d.Locked[r.Id] and not lastOfAxis(deck, r) end)
			drop = i and deck[i]
		end
		if drop == nil then
			local i = findIndex(deck, function(r) return r.Space == Space.SecurityRoom and not d.Locked[r.Id] and not lastOfAxis(deck, r) end)
			drop = i and deck[i]
		end
		if drop == nil then
			local i = findLastIndex(deck, function(r)
				return not d.Locked[r.Id] and r.Space ~= Space.SecurityRoom and r.Space ~= Space.None
					and not (r.HasAxis and r.Axis ~= Axis.Trust and countWhere(deck, function(x) return x.HasAxis and x.Axis == r.Axis end) <= 1)
			end)
			drop = i and deck[i]
		end
		if drop == nil then
			local i = findIndex(deck, function(r) return r.Id == tablet and not lastOfAxis(deck, r) end)
			drop = i and deck[i]
		end
		if drop == nil then
			local i = findIndex(deck, function(r) return r.Space == Space.SecurityRoom and not d.Locked[r.Id] end)
			drop = i and deck[i]
		end
		if drop == nil then
			local i = findIndex(deck, function(r) return r.Id == tablet end)
			drop = i and deck[i]
		end
		if drop == nil then
			local i = findLastIndex(deck, function(r) return not d.Locked[r.Id] and r.Space ~= Space.SecurityRoom and r.Space ~= Space.None end)
			drop = i and deck[i]
		end
		if drop == nil then break end
		removeFirst(deck, drop)
	end
end

-- ── 1일차 ────────────────────────────────────────────────
local function day1Fits(picked, r)
	if not r then return false end
	local sameSpace, flash = 0, 0
	for _, p in picked do
		if p.Space == r.Space then sameSpace += 1 end
		if p.UsesFlashlight then flash += 1 end
	end
	if sameSpace >= (if r.Space == Space.SecurityRoom then 1 else 2) then return false end
	return not (r.UsesFlashlight and flash >= Catalog.FlashlightPerDay)
end

function ProgramDirector:_buildDay1()
	local rng = self._rng
	local picked = {Catalog.Rule(Catalog.ScienceRule)}
	local pool = table.clone(ProgramDirector.Day1Pool)
	local camp1 = Catalog.Rule(Catalog.CampRule)
	if camp1 then
		table.insert(picked, camp1)
		for i = #pool, 1, -1 do
			local x = Catalog.Rule(pool[i])
			if x and isSecurity(x.Space) then table.remove(pool, i) end -- 경비실은 한 장
		end
	end
	local limit = ProgramDirector.RulesFor(1) - 1
	for _, need in {Axis.Illuminance, Axis.Auditory, Axis.Layout} do
		if #picked >= limit then break end
		local has = need == Axis.Auditory -- G1
		for _, p in picked do
			if p.HasAxis and p.Axis == need then has = true end
		end
		if has then continue end
		local withAxis = {}
		for _, id in pool do
			local x = Catalog.Rule(id)
			if x and x.HasAxis and x.Axis == need then table.insert(withAxis, id) end
		end
		if #withAxis == 0 then continue end
		local pickId = withAxis[rng:Next(#withAxis) + 1]
		removeFirst(pool, pickId)
		if day1Fits(picked, Catalog.Rule(pickId)) then table.insert(picked, Catalog.Rule(pickId)) end
	end
	while #picked < limit and #pool > 0 do
		local id = pool[rng:Next(#pool) + 1]
		removeFirst(pool, id)
		local r = Catalog.Rule(id)
		if r == nil or not day1Fits(picked, r) then continue end
		table.insert(picked, r)
	end
	local deck = {}
	for _, s in Catalog.RuleSpaces do
		for _, r in picked do
			if r.Space == s then table.insert(deck, r) end
		end
	end
	for _, r in picked do
		if r.Space == Space.SecurityRoom then table.insert(deck, r) end
	end
	table.insert(deck, Catalog.Rule(Catalog.CommonRule))
	return NightProgram.new(1, {}, deck)
end

-- ── 2일차부터(고정 편성) ─────────────────────────────────
function ProgramDirector:_shuffledOrder(day)
	local list = self:FixedEncounters(day)
	local climax = ProgramDirector.ClimaxOf(day)
	local hasClimax = climax ~= nil and removeFirst(list, climax)
	for i = #list - 1, 1, -1 do
		local j = self._rng:Next(i + 1)
		list[i + 1], list[j + 1] = list[j + 1], list[i + 1]
	end
	if hasClimax then table.insert(list, climax) end
	return list
end

function ProgramDirector:_buildFixed(day, request)
	local d = newDraft()
	local shown = request.Shown
	if day >= 5 then place(d, Catalog.Rule(Catalog.FinaleRule), true) end
	local order = self:_shuffledOrder(day)
	local extras = {}
	for _, id in order do
		local e = Catalog.Encounter(id)
		if not e then continue end
		if e.Id == Catalog.CeilingLegs then
			table.insert(extras, e) -- 수칙 없음 — 사다리 점검 중
			continue
		end
		if e.Id == Catalog.CctvPerson then
			local k1 = Catalog.Rule(Catalog.CctvRule)
			if k1 and not draftHas(d, k1.Id) then place(d, k1, true) end
			table.insert(extras, e)
			continue
		end
		for _, r in rulesOf(e) do
			if not draftHas(d, r.Id) then place(d, r, true) else d.Locked[r.Id] = true end
		end
		local slot = math.min(EncounterSlot.F, #d.Slots)
		table.insert(d.Slots, NightProgram.SlotEncounter(slot, e, false))
	end

	-- 밤새 서 있는 모형 급습(5일차)의 수칙도 둔다.
	local standing = ProgramDirector.FixedStanding(day)
	if table.find(standing, Catalog.ModelRush) then
		for _, r in rulesOf(Catalog.Encounter(Catalog.ModelRush)) do
			if not draftHas(d, r.Id) then place(d, r, true) else d.Locked[r.Id] = true end
		end
	end

	-- 강제 수칙(회피 불가 쌍) — 묶인 수칙은 그날 조우가 이미 들여놓았을 때만.
	for _, id in request.ForcedRules or {} do
		local r = Catalog.Rule(id)
		if not r then continue end
		if Catalog.IsRetired(r.Id) then continue end
		if draftHas(d, r.Id) then
			d.Locked[r.Id] = true
			continue
		end
		if not r.IsStandalone then continue end
		if isSecurity(r.Space) and #inSpace(d, Space.SecurityRoom) > 0 then continue end
		place(d, r, true)
	end

	-- 남은 공간 채움.
	local highest = ProgramDirector.HighestShown(shown)
	for _, space in Catalog.RuleSpaces do
		if #inSpace(d, space) > 0 then continue end
		local r = self:_pickFiller(d, space, highest, nil)
		if r then place(d, r, false) end
	end
	if #inSpace(d, Space.SecurityRoom) == 0 then place(d, self:_pickSecurity(d), false) end
	self:_ensureCampRule(d)
	self:_ensureLowestAxis(d, shown)
	self:_ensureEverySensoryAxis(d, shown)

	local deck = {}
	for _, space in Catalog.RuleSpaces do
		for _, r in inSpace(d, space) do table.insert(deck, r) end
	end
	for _, r in inSpace(d, Space.SecurityRoom) do table.insert(deck, r) end
	table.insert(deck, Catalog.Rule(Catalog.CommonRule))
	if ProgramDirector.HasTabletRule(day) and not self._runRules[Catalog.TabletRule] then
		table.insert(deck, Catalog.Rule(Catalog.TabletRule))
	end
	local target = ProgramDirector.RulesFor(day)
	self:_trimDeck(d, deck, ProgramDirector.LowestShown(shown), target)
	while #deck > target do
		-- 줄이기는 공통 수칙(G1)·축의 마지막 한 장을 남긴다 — 고정 편성은 조우 수칙이 우선이라 남은 채움·G1도 뺀다.
		local at = findLastIndex(deck, function(r) return not d.Locked[r.Id] and r.Id ~= Catalog.CommonRule end)
		if not at then at = findIndex(deck, function(r) return not d.Locked[r.Id] end) end
		if not at then break end
		table.remove(deck, at)
	end

	local sequence = {}
	for _, id in order do
		if Catalog.Encounter(id) then table.insert(sequence, id) end
	end
	local windows = NightProgram.SplitWindows(#sequence)
	return NightProgram.new(day, d.Slots, deck, extras, sequence, windows, standing)
end

-- ── 5·4일차 경비실 버티기 수칙(K3) 고정 ───────────────────
local function campVictim(program, deck)
	local function free(i)
		local r = deck[i]
		if r.Space == Space.None then return false end
		if r.Id == Catalog.ReverseReportRule or r.Id == Catalog.FinaleRule then return false end
		if r.BoundEncounter ~= "" and program:HasEncounter(r.BoundEncounter) then return false end
		return true
	end
	local function spare(i)
		local r = deck[i]
		if not r.HasAxis or r.Axis == Axis.Auditory then return true end
		return countWhere(deck, function(x) return x.HasAxis and x.Axis == r.Axis end) >= 2
	end
	for i = 1, #deck do
		if free(i) and isSecurity(deck[i].Space) and spare(i) then return i end
	end
	for i = 1, #deck do
		if free(i) and deck[i].HasAxis and deck[i].Axis == Axis.Auditory then return i end
	end
	for i = #deck, 1, -1 do
		if free(i) and spare(i) then return i end
	end
	for i = #deck, 1, -1 do
		if free(i) then return i end
	end
	return nil
end

function ProgramDirector.WithCampRule(program)
	if not program or program:Has(Catalog.CampRule) then return program end
	local camp = Catalog.Rule(Catalog.CampRule)
	if not camp then return program end
	local deck = table.clone(program.Deck)
	local victim = campVictim(program, deck)
	if not victim then return program end
	table.remove(deck, victim)
	local at = findIndex(deck, function(r) return r.Space == Space.None end) -- 공통 수칙(공간 없음) 앞
	if not at then at = #deck + 1 end
	table.insert(deck, at, camp)
	return program:WithDeck(deck)
end

-- request = {Day, Shown, Inspections(InspectionPlan), ForcedRules(수칙 ID 목록)}. Shown은 shown:GetBand(axis)·GetValue(axis).
function ProgramDirector:Build(request)
	assert(request and request.Shown, "request.Shown")
	local day = math.max(1, request.Day or 1)
	table.clear(self._reserved)
	self._planForFill = request.Inspections
	self._buildDay = day
	local program = if day == 1 then self:_buildDay1() else self:_buildFixed(day, request)
	program = ProgramDirector.WithCampRule(program)
	for _, s in program.Slots do self._seen[s.Encounter.Id] = true end
	for _, e in program.Extras do self._seen[e.Id] = true end
	if program:Has(Catalog.ReverseReportRule) then self._reverseAssigned += 1 end
	table.clear(self._lastDeck)
	for _, r in program.Deck do
		self._lastDeck[r.Id] = true
		self._runRules[r.Id] = true
	end
	return program
end

return table.freeze(ProgramDirector)
