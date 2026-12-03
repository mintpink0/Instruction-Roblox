local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 하룻밤 점검 편성과 이상 배정기(유니티 InspectionPlan.cs: InspectionAssignment · InspectionPlan · InspectionQuota · AnomalyAssigner).
-- 편성은 밤 시작에 확정되고 재시작해도 바뀌지 않는다. 난수는 NetRandom(.NET 호환)이라 같은 시드면 유니티와 같은 편성이 나온다.
-- 배정기 LastReport(편성 설명 문자열)는 디버그용이라 옮기지 않았다.
local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local InspectionCatalog = require(Shared.InspectionCatalog)
local NetCompat = require(Shared.NetCompat)

local D = CoreData.Inspection
local Space, Wing, Band = Vocabulary.SpaceId, Vocabulary.Wing, Vocabulary.Band
local Catalog = InspectionCatalog

-- ── 편성의 한 줄 ─────────────────────────────────────────
local Assignment = {}
Assignment.__index = Assignment

-- 항목, 이상인지, 이상의 강도(정상이면 Band0), 호출 2(02:16)에 열리는지.
function Assignment.new(item, isAnomaly, intensity, isLate)
	assert(item, "item")
	return setmetatable({
		Item = item,
		Id = item.Id,
		IsAnomaly = isAnomaly,
		Intensity = if isAnomaly then intensity else Band.Band0,
		IsLate = isLate,
	}, Assignment)
end

-- ── 편성 ─────────────────────────────────────────────────
local Plan = {}
Plan.__index = Plan

function Plan.new(day, assignments, lateSpace, call1ItemId)
	local list, spaces, seen = {}, {}, {}
	if assignments then
		for _, a in assignments do
			table.insert(list, a)
			if not seen[a.Item.Space] then
				seen[a.Item.Space] = true
				table.insert(spaces, a.Item.Space)
			end
		end
	end
	return setmetatable({
		Day = day,
		LateSpace = lateSpace,
		Call1ItemId = call1ItemId or "",
		Assignments = list,
		Spaces = spaces,
		Count = #list,
	}, Plan)
end

function Plan.Empty(day)
	return Plan.new(day, nil, Space.None, "")
end

function Plan:AnomalyCount()
	local n = 0
	for _, a in self.Assignments do
		if a.IsAnomaly then n += 1 end
	end
	return n
end

function Plan:Find(itemId)
	for _, a in self.Assignments do
		if a.Item.Id == itemId then return a end
	end
	return nil
end

-- ── 일차별 점검 수 ───────────────────────────────────────
local Quota = {
	MaxSpaces = D.MaxSpaces,
	LateItemsMax = D.LateItemsMax,
	CctvRecheckDay = D.CctvRecheckDay,
	Day1LateSpace = Space[D.Day1LateSpace],
}

local function dayIndex(day, list)
	return math.max(1, math.min(#list, day))
end

function Quota.Items(day) return D.ItemsByDay[dayIndex(day, D.ItemsByDay)] end
function Quota.Anomalies(day) return D.AnomaliesByDay[dayIndex(day, D.AnomaliesByDay)] end

-- ── 이상 배정기 ──────────────────────────────────────────
local ATTEMPTS = 40
local DAY1_SPACES = {Space.Corridor, Space.Classroom, Space.ScienceRoom, Space.SecurityRoom}

local AnomalyAssigner = {}
AnomalyAssigner.__index = AnomalyAssigner

-- rng: NetCompat.NetRandom. 비우면 시계로 시드를 잡는다(테스트는 시드를 고정한 난수를 넘긴다).
function AnomalyAssigner.new(rng)
	return setmetatable({
		_rng = rng or NetCompat.NetRandom.new(Random.new():NextInteger(1, 2147483646)),
		_seen = {},         -- 점검한 적 있는 공간(집합)
		_used = {},         -- 항목 ID → 점검표에 나온 횟수
		_anomalyUsed = {},  -- 항목 ID → 이상으로 나온 횟수
		_spaceUsed = {},    -- 공간 → 점검한 횟수
	}, AnomalyAssigner)
end

function AnomalyAssigner:Reset()
	table.clear(self._seen)
	table.clear(self._used)
	table.clear(self._anomalyUsed)
	table.clear(self._spaceUsed)
end

function AnomalyAssigner:MarkSeen(spaces)
	if not spaces then return end
	for _, s in spaces do
		self._seen[Vocabulary.Canonical(s)] = true
	end
end

-- 점검한 적 있는 공간(순서 없음).
function AnomalyAssigner:SeenSpaces()
	local list = {}
	for s in self._seen do table.insert(list, s) end
	return list
end

function AnomalyAssigner:TimesUsed(id)
	return self._used[id] or 0
end

-- ── 작은 도구 ────────────────────────────────────────────
local function used(counts, id) return counts[id] or 0 end
local function count(counts, id) counts[id] = used(counts, id) + 1 end

local function removeValue(list, value)
	local i = table.find(list, value)
	if i then table.remove(list, i) end
end

local function containsId(list, id)
	for _, a in list do
		if a.Id == id then return true end
	end
	return false
end

local function hasSpace(list, space)
	for _, a in list do
		if a.Item.Space == space then return true end
	end
	return false
end

-- 그 공간의 동(좌·우)에 이미 항목이 있는지. 가운데(복도)는 늘 참.
local function wingCovered(list, space)
	local wing = Vocabulary.WingOf(space)
	if wing ~= Wing.Left and wing ~= Wing.Right then return true end
	for _, a in list do
		if Vocabulary.WingOf(a.Item.Space) == wing then return true end
	end
	return false
end

local function usedSpaces(list, picked)
	local out = {}
	for _, s in picked do
		if hasSpace(list, s) then table.insert(out, s) end
	end
	return out
end

-- 그 횟수 표에서 가장 적게 나온 항목들만(목록이 1개 이하면 그대로).
local function leastUsed(list, counts)
	if #list <= 1 then return list end
	local min = math.huge
	for _, item in list do min = math.min(min, used(counts, item.Id)) end
	local fresh = {}
	for _, item in list do
		if used(counts, item.Id) == min then table.insert(fresh, item) end
	end
	return fresh
end

local function intensityOf(shown, axis)
	local band = shown:GetBand(axis)
	return if band < Band.Band1 then Band.Band1 else band
end

local function weightOf(shown, axis)
	return math.max(1, shown:GetBand(axis))
end

function AnomalyAssigner:_pick(list)
	return list[self._rng:Next(#list) + 1]
end

function AnomalyAssigner:_pickFresh(list)
	return self:_pick(leastUsed(list, self._used))
end

function AnomalyAssigner:_pickWeighted(items, shown)
	local sum = 0
	for _, item in items do sum += weightOf(shown, item.Axis) end
	local roll = self._rng:Next(sum)
	for _, item in items do
		roll -= weightOf(shown, item.Axis)
		if roll < 0 then return item end
	end
	return items[#items]
end

function AnomalyAssigner:_pickCall1(list, exclude, alsoExclude)
	local ids = {}
	for _, a in list do
		if not a.IsLate and a.Id ~= exclude and a.Id ~= alsoExclude then table.insert(ids, a.Id) end
	end
	return if #ids > 0 then self:_pick(ids) else ""
end

local function spaceUsedCount(self, s) return self._spaceUsed[s] or 0 end

-- 66차: 공간 점수 = 안 나온 항목 수 × 100 − 돈 횟수(경비실은 K-1을 빼고 센다).
function AnomalyAssigner:_spaceScore(s)
	local unused = 0
	for _, item in Catalog.InSpace(s) do
		if item.Id ~= Catalog.FirstInspection and used(self._used, item.Id) == 0 then unused += 1 end
	end
	return unused * 100 - spaceUsedCount(self, s)
end

function AnomalyAssigner:_freshSpaces(list)
	if #list <= 1 then return list end
	local best = -math.huge
	for _, s in list do best = math.max(best, self:_spaceScore(s)) end
	local fresh = {}
	for _, s in list do
		if self:_spaceScore(s) == best then table.insert(fresh, s) end
	end
	return fresh
end

-- 좌·우 동 하나씩 + 나머지를 무작위로(경비실 포함 MaxSpaces곳).
function AnomalyAssigner:_pickSpaces()
	local left, right = {}, {}
	local all = table.clone(Vocabulary.FinalSpaces)
	for _, s in all do
		local wing = Vocabulary.WingOf(s)
		if wing == Wing.Left then table.insert(left, s) elseif wing == Wing.Right then table.insert(right, s) end
	end

	local chosen = {}
	table.insert(chosen, self:_pick(self:_freshSpaces(left)))
	table.insert(chosen, self:_pick(self:_freshSpaces(right)))

	local rest = {}
	for _, s in all do
		if not table.find(chosen, s) then table.insert(rest, s) end
	end
	while #chosen < Quota.MaxSpaces and #rest > 0 do
		local s = self:_pick(self:_freshSpaces(rest))
		removeValue(rest, s)
		table.insert(chosen, s)
	end

	local function indexOf(s) return table.find(Vocabulary.FinalSpaces, s) or 0 end
	NetCompat.SortSmall(chosen, function(a, b) return indexOf(a) - indexOf(b) end)
	return chosen
end

-- 이상을 둘 수 있는 항목: 점검한 적 있는 공간 + 그 축의 연출 구간 1 이상.
function AnomalyAssigner:_anomalyCandidates(spaces, shown)
	local list = {}
	for _, s in spaces do
		if self._seen[s] then
			for _, item in Catalog.InSpace(s) do
				if shown:GetBand(item.Axis) >= Band.Band1 then table.insert(list, item) end
			end
		end
	end
	return list
end

function AnomalyAssigner:_pickLateSpace(spaces)
	local left, any = {}, {}
	for _, s in spaces do
		if s ~= Space.SecurityRoom then
			table.insert(any, s)
			if Vocabulary.WingOf(s) == Wing.Left then table.insert(left, s) end
		end
	end
	if #left > 0 then return self:_pick(left) end
	return if #any > 0 then self:_pick(any) else Space.None
end

-- ── 1일차(튜토리얼 고정) ─────────────────────────────────
function AnomalyAssigner:_buildTutorial(shown)
	local list = {}
	local late1 = Quota.Day1LateSpace
	local first = Catalog.Find(Catalog.FirstInspection)
	local move = Catalog.Find(Catalog.TutorialMove)
	local light = Catalog.Find(Catalog.TutorialLight)
	local opening = Catalog.Find(Catalog.TutorialOpening)

	if opening then table.insert(list, Assignment.new(opening, false, Band.Band0, false)) end
	table.insert(list, Assignment.new(first, false, Band.Band0, false))
	table.insert(list, Assignment.new(move, true, intensityOf(shown, move.Axis), move.Space == late1))
	table.insert(list, Assignment.new(light, true, intensityOf(shown, light.Axis), light.Space == late1))

	local hall = self:_pickFresh(Catalog.InSpace(Space.Corridor))
	table.insert(list, Assignment.new(hall, false, Band.Band0, hall.Space == late1))

	local rest = {}
	for _, s in {Space.Corridor, Space.Classroom, Space.ScienceRoom} do
		for _, item in Catalog.InSpace(s) do
			if not containsId(list, item.Id) then table.insert(rest, item) end
		end
	end
	for i = #rest, 1, -1 do
		if rest[i].Space == late1 then table.remove(rest, i) end -- 늦은 항목은 하나만
	end
	if #list < Quota.Items(1) then
		local extra = self:_pickFresh(rest)
		table.insert(list, Assignment.new(extra, false, Band.Band0, false))
	end

	local call1 = self:_pickCall1(list, Catalog.FirstInspection, Catalog.TutorialOpening)
	return Plan.new(1, list, late1, call1)
end

-- ── 2일차부터 ────────────────────────────────────────────
function AnomalyAssigner:_buildRegular(day, shown)
	local total = Quota.Items(day)
	local wanted = Quota.Anomalies(day)

	local spaces, eligible, recheck
	for _ = 1, ATTEMPTS do
		spaces = self:_pickSpaces()
		eligible = self:_anomalyCandidates(spaces, shown)
		-- 103차: 4일차 경비실은 K-1을 정상 항목으로 먼저 둔다(이상 후보에서는 뺀다).
		recheck = if day == Quota.CctvRecheckDay and table.find(spaces, Space.SecurityRoom) then Catalog.Find(Catalog.FirstInspection) else nil
		if recheck then
			for i = #eligible, 1, -1 do
				if eligible[i].Id == recheck.Id then table.remove(eligible, i) end
			end
		end
		if #eligible >= wanted then break end
	end

	local anomalies = math.min(wanted, #eligible)
	local list = {}
	if recheck then table.insert(list, Assignment.new(recheck, false, Band.Band0, false)) end

	-- 1) 이상 — 연출 구간 가중치로 뽑는다.
	for _ = 1, anomalies do
		local item = self:_pickWeighted(leastUsed(leastUsed(eligible, self._used), self._anomalyUsed), shown)
		removeValue(eligible, item)
		table.insert(list, Assignment.new(item, true, intensityOf(shown, item.Axis), false))
	end

	-- 2) 고른 공간마다 적어도 한 항목. 하루 항목 수를 넘기면 그 공간은 뺀다(좌·우 동이 비면 넘겨서라도 둔다).
	local order = table.clone(spaces)
	while #order > 0 do
		NetCompat.SortSmall(order, function(x, y)
			return (if wingCovered(list, x) then 1 else 0) - (if wingCovered(list, y) then 1 else 0)
		end)
		local nextSpace = table.remove(order, 1)
		if hasSpace(list, nextSpace) then continue end
		if #list >= total and wingCovered(list, nextSpace) then continue end
		local item = self:_pickFresh(Catalog.InSpace(nextSpace))
		table.insert(list, Assignment.new(item, false, Band.Band0, false))
	end

	spaces = usedSpaces(list, spaces)

	-- 3) 나머지는 고른 공간의 남은 항목에서 정상으로.
	local rest = {}
	for _, s in spaces do
		for _, item in Catalog.InSpace(s) do
			if not containsId(list, item.Id) then table.insert(rest, item) end
		end
	end
	while #list < total and #rest > 0 do
		local item = self:_pickFresh(rest)
		removeValue(rest, item)
		table.insert(list, Assignment.new(item, false, Band.Band0, false))
	end

	-- 4) 그날 마지막 점검 공간(호출 2) — 경비실 제외, 좌측 동 우선. 늦은 공간은 LateItemsMax항목까지.
	local late = self:_pickLateSpace(spaces)
	local final, lateCount = {}, 0
	for _, a in list do
		local isLate = a.Item.Space == late and lateCount < Quota.LateItemsMax
		if isLate then lateCount += 1 end
		table.insert(final, Assignment.new(a.Item, a.IsAnomaly, a.Intensity, isLate))
	end

	local call1 = self:_pickCall1(final, nil, nil)
	return Plan.new(day, final, late, call1)
end

-- 그날 편성을 만든다. shown은 연출 구간을 돌려주는 읽기 창구(BandResolver.Shown: shown:GetBand(axis)).
function AnomalyAssigner:Build(day, shown)
	assert(shown, "shown")
	day = math.max(1, day)

	-- 2일차 이후인데 기록이 없으면(디버그로 중간 일차부터 시작 등) 1일차 공간은 본 것으로 친다.
	if day > 1 and next(self._seen) == nil then
		self:MarkSeen(DAY1_SPACES)
	end

	local plan = if day == 1 then self:_buildTutorial(shown) else self:_buildRegular(day, shown)
	for _, s in plan.Spaces do
		self._seen[s] = true
		self._spaceUsed[s] = spaceUsedCount(self, s) + 1
	end

	-- 65차: 회차 동안 나온 횟수를 센다. 1일차 맨 앞 경비실 화분(K-3)은 튜토리얼 자리라 세지 않는다.
	for _, a in plan.Assignments do
		if not (day == 1 and a.Id == Catalog.TutorialOpening) then
			count(self._used, a.Id)
			if a.IsAnomaly then count(self._anomalyUsed, a.Id) end
		end
	end
	return plan
end

return table.freeze({
	Assignment = Assignment,
	Plan = Plan,
	Quota = Quota,
	AnomalyAssigner = AnomalyAssigner,
})
