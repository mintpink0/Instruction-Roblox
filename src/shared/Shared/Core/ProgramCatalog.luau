-- 근무수칙 37장 + 조우 16개의 편성용 정의(유니티 ProgramCatalog.cs). 값은 CoreData.Program(유니티 덤프)에서 만든다.
-- 판정 조건은 여기 없다(편성용 데이터만). Core 순수 모듈 — 월드를 참조하지 않는다.
local CoreData = require(script.Parent.CoreData)
local Vocabulary = require(script.Parent.Vocabulary)
local F32 = require(script.Parent.F32)
local NightClock = require(script.Parent.NightClock)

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
		Text = r.Text, -- 태블릿 수칙 본문
		Space = Space[r.Space],
		Axis = Axis[r.Axis],
		HasAxis = r.HasAxis,
		UsesFlashlight = r.Flash,
		IsThreat = r.Threat, -- 위협 수칙(어기면 +20만, 지키면 신뢰 +3만) — P3-3a
		IsWaitType = r.Wait, -- 대기형 수칙(1일차 채움에서 빠진다)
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

-- DT Rule_Table 판정 수치(유니티 DesignData.Judge). 칸 이름: Judge_Time·Judge_Time2·Judge_Dist·Judge_Dist2·Judge_Angle·Judge_Angle2·Judge_Angle3·Judge_Count.
-- 행이 없거나 값이 비면 오류(빈칸이 0으로 조용히 읽히지 않게). 값은 float32.
function ProgramCatalog.Judge(id, column)
	local row = P.Judge[tostring(id)]
	local v = row and row[column]
	if v == nil then error(("DT Rule %s 「%s」 값이 없음 또는 비어 있음"):format(tostring(id), column), 2) end
	return F32.r(v)
end

-- 판정 수치(정수로 반올림 — Mathf.RoundToInt: 반올림 중간값은 짝수 쪽).
function ProgramCatalog.JudgeInt(id, column)
	local v = ProgramCatalog.Judge(id, column)
	local f = math.floor(v)
	local d = v - f
	if d < 0.5 then return f end
	if d > 0.5 then return f + 1 end
	return if f % 2 == 0 then f else f + 1
end

-- C6 판정 시간(실제 초): 문구의 게임 24분을 그날 배속으로 바꾼다(1일차 90 · 2일차 75 · 그 뒤 60초). 유니티 ClassroomDwellRealSecondsFor.
-- 코드 상수: ClassroomDwellGameMinutes = 24 (ProgramCatalog.cs 211줄).
ProgramCatalog.ClassroomDwellGameMinutes = 24
function ProgramCatalog.ClassroomDwellRealSecondsFor(day)
	return F32.r(F32.r(ProgramCatalog.ClassroomDwellGameMinutes * 60) / NightClock.GameSecondsPerRealSecondFor(day))
end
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
