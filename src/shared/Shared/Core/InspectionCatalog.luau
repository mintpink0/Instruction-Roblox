-- 점검 항목 27개의 정본 표(유니티 InspectionCatalog). 값은 전부 CoreData.Inspection(유니티 덤프)에서 온다.
-- 폐기 항목(Retired)은 All·Find에는 남지만 InSpace가 거른다 — 배정·지시·태블릿에 나오지 않는다.
local CoreData = require(script.Parent.CoreData)
local Vocabulary = require(script.Parent.Vocabulary)

local D = CoreData.Inspection
local PREFIX = D.TargetPrefix
local LADDER = "135009" -- 「있는지 확인」 항목(C-3 사다리): 있음/없음

local retired = {}
for _, id in D.Retired do retired[id] = true end

local all, byId, itemOfTarget = {}, {}, {}
for _, row in D.Items do
	local item = table.freeze({
		Id = row.Id,
		Name = row.Name,
		Space = Vocabulary.SpaceId[row.Space],
		Axis = Vocabulary.FearAxis[row.Axis],
		Template = Vocabulary.AnomalyTemplate[row.Template],
		TabletLine = row.Line,
		TargetId = row.Target,
	})
	table.insert(all, item)
	byId[item.Id] = item
	itemOfTarget[item.TargetId] = item.Id
end
table.freeze(all)

local Catalog = {
	All = all,
	TargetPrefix = PREFIX,
	TutorialLight = D.TutorialLight,
	TutorialMove = D.TutorialMove,
	FirstInspection = D.FirstInspection,
	TutorialOpening = D.TutorialOpening,
	ReverseReportItem = D.ReverseReportItem,
	Retired = D.Retired,
}

function Catalog.IsRetired(id)
	return id ~= nil and retired[id] == true
end

function Catalog.Find(id)
	return if id ~= nil then byId[id] else nil
end

-- 보고 키의 이름: 사다리(135009)는 있음/없음, 나머지는 정상/이상. 판정은 그대로다(없음 = 이상).
function Catalog.ReportWord(itemId, anomaly)
	if itemId == LADDER then return if anomaly then "없음" else "있음" end
	return if anomaly then "이상" else "정상"
end

function Catalog.TargetOf(itemId)
	local item = Catalog.Find(itemId)
	return if item then item.TargetId else PREFIX .. (itemId or "")
end

-- 표식 문자열 → 항목 키. 모르는 표식은 접두어를 뗀 나머지.
function Catalog.ItemOfTarget(target)
	if target == nil or target == "" then return target end
	local id = itemOfTarget[target]
	if id then return id end
	if string.sub(target, 1, #PREFIX) == PREFIX then return string.sub(target, #PREFIX + 1) end
	return target
end

-- 씬 대상 ID(inspect.H-1)나 항목 ID로 찾는다. 없으면 nil.
function Catalog.FindByTarget(targetOrId)
	if targetOrId == nil or targetOrId == "" then return nil end
	if string.sub(targetOrId, 1, #PREFIX) == PREFIX then
		return Catalog.Find(Catalog.ItemOfTarget(targetOrId))
	end
	return Catalog.Find(targetOrId)
end

-- 그 공간의 항목들(카탈로그 순). 폐기 항목은 뺀다. 매번 새 목록을 돌려준다.
function Catalog.InSpace(space)
	local canonical = Vocabulary.Canonical(space)
	local list = {}
	for _, item in all do
		if item.Space == canonical and not retired[item.Id] then
			table.insert(list, item)
		end
	end
	return list
end

return table.freeze(Catalog)
