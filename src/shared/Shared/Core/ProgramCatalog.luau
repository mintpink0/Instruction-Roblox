-- 근무수칙 37장 + 조우 16개의 편성용 정의(유니티 ProgramCatalog.cs). 값은 CoreData.Program(유니티 덤프)에서 만든다.
-- 판정 조건은 여기 없다(편성용 데이터만). Core 순수 모듈 — 월드를 참조하지 않는다.
local CoreData = require(script.Parent.CoreData)
local Vocabulary = require(script.Parent.Vocabulary)

local P = CoreData.Program
local Space, Axis = Vocabulary.SpaceId, Vocabulary.FearAxis

local ProgramCatalog = {
	-- 조우 ID
	BoySeated = "120001", BoyBang = "120002", ToiletGirl = "120003", Footsteps = "120004", FollowSteps = "120016",
	CallingVoice = "120005", YellowFace = "120006", HallEndFigure = "120007", ModelRush = "120008",
	ScienceBlackout = "120009", ToiletBlackout = "120010", PeopleTree = "120011", CeilingLegs = "120012",
	PhantomDoor = "120013", SuitMan = "120014", CctvPerson = "120015",
	-- 수칙 ID
	FirstParadoxRule = "110006", FinaleRule = "110032", FinaleBlankRule = "110036", ReverseReportRule = "110019",
	CampRule = "110031", CommonRule = "110034", TabletRule = "110035", CctvRule = "110029", ScienceRule = "110011",
	ReverseReportPerRun = P.ReverseReportPerRun,
	FlashlightPerDay = P.FlashlightPerDay,
}

local rules, ruleList, ruleIndex = {}, {}, {}
for _, r in P.Rules do
	local def = table.freeze({
		Id = r.Id,
		Space = Space[r.Space],
		Axis = Axis[r.Axis],
		HasAxis = r.HasAxis,
		UsesFlashlight = r.Flash,
		BoundEncounter = r.Bound,
		IsStandalone = r.Bound == "",
		HasVariant = r.Variant,
	})
	table.insert(ruleList, def)
	ruleIndex[def.Id] = def
end
rules = ruleList

local encList, encIndex = {}, {}
for _, e in P.Encounters do
	local req = {}
	for _, q in e.Requires do table.insert(req, {Axis = Axis[q[1]], Band = q[2]}) end
	local def = table.freeze({
		Id = e.Id, Axis = Axis[e.Axis], Space = Space[e.Space],
		ResponseRule = e.Response, SecondRule = e.Second, Intensity = e.Intensity,
		Mob = e.Mob, IsCross = e.Cross, Requires = req,
	})
	table.insert(encList, def)
	encIndex[def.Id] = def
end

local retired = {}
for _, id in P.Retired do retired[id] = true end

ProgramCatalog.AllRules = table.freeze(rules)
ProgramCatalog.AllEncounters = table.freeze(encList)
ProgramCatalog.Day1Pool = table.freeze(table.clone(P.Day1Pool))
ProgramCatalog.SecurityPool = table.freeze(table.clone(P.SecurityPool))
ProgramCatalog.RuleSpaces = table.freeze({Space.Corridor, Space.Classroom, Space.ScienceRoom, Space.Toilet, Space.Library})

function ProgramCatalog.Rule(id) return ruleIndex[id] end
function ProgramCatalog.Encounter(id) return encIndex[id] end
function ProgramCatalog.IsRetired(ruleId) return ruleId ~= nil and retired[ruleId] == true end

-- 대응 수칙이 폐기된 조우는 편성하지 않는다. 대응 수칙이 없는 조우(시체 낙하)는 해당하지 않는다.
function ProgramCatalog.IsEncounterRetired(encounterId)
	local e = encIndex[encounterId]
	return e ~= nil and e.ResponseRule ~= "" and retired[e.ResponseRule] == true
end

-- 그 공간의 수칙(카탈로그 순).
function ProgramCatalog.RulesIn(space)
	local s = Vocabulary.Canonical(space)
	local list = {}
	for _, r in rules do
		if r.Space == s then table.insert(list, r) end
	end
	return list
end

-- 연출 구간이 조우의 발동 조건을 만족하는지(shown:GetBand(axis)).
function ProgramCatalog.Satisfied(encounter, shown)
	for _, q in encounter.Requires do
		if shown:GetBand(q.Axis) < q.Band then return false end
	end
	return true
end

return table.freeze(ProgramCatalog)
