local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 회피 불가 역설 표(유니티 Paradox/UnavoidableCatalog.cs — UnavoidableKind·UnavoidableDef·UnavoidableCatalog).
-- 표는 덤프(CoreData.Paradox.Unavoidable)에서 온다: Rule_Table 함정 칸 7쌍 + 표에 칸이 없는 두 쌍(S5xH3·H4xT1)도 유니티 코드 값을 그대로 뽑았다.
-- Roblox는 한국어만이라 ShownMessage(Loc)는 옮기지 않았다 — Message가 곧 보이는 글이다.
local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local ProgramCatalog = require(Shared.ProgramCatalog)
local ParadoxCatalog = require(Shared.ParadoxCatalog)
local DayFloor = require(Shared.DayFloor)
local ProgramDirector = require(script.Parent.ProgramDirector)
local FinaleWatch = require(script.Parent.FinaleWatch)

local U = CoreData.Paradox.Unavoidable
local Space = Vocabulary.SpaceId

-- 거는 방법(유니티 UnavoidableKind).
local Kind = table.freeze({
	CrossCue = "CrossCue", -- 두 수칙의 방아쇠를 한자리에 겹친다(S5 × H3)
	ExitBeforeInspection = "ExitBeforeInspection", -- 「나가라」 신호를 점검이 끝나기 전에(S2·L2·T1). 진짜에서 나가면 당일 재입실 불가
	CueOnPendingItem = "CueOnPendingItem", -- 점검 항목이 남은 채 그 수칙의 단서(T2×T-1 · K1·K2×K-1 · C2×C-3)
	ChainOnExit = "ChainOnExit", -- 단서로 그 공간을 나서는 순간 등 뒤에 둘째 조우(H4×T1)
})

-- ── UnavoidableDef(회피 불가 역설 한 쌍) ──
local Def = {}
Def.__index = Def

local function newDef(e)
	return setmetatable({
		Id = e.Id, -- 쌍 ID(「S2xScience」) — 표시·로그용
		Real = e.Real, -- 진짜인지(빠져나갈 길이 없다)
		Kind = Kind[e.Kind],
		Rules = table.freeze(table.clone(e.Rules)), -- 강제 편성할 수칙
		Cue = e.Cue, -- 상황을 거는 단서
		Space = Space[e.Space], -- 점검이 남아야 하는 공간. 없으면 None
		Item = if e.Item ~= "" then e.Item else nil, -- 남아 있어야 하는 점검 항목. 없으면 nil
		ChainEncounter = if e.Chain ~= "" then e.Chain else nil, -- 둘째로 거는 조우
		GateRule = if e.Gate ~= "" then e.Gate else nil, -- 그날 「점검이 남았을 때만」 울릴 수칙 단서
		Message = e.Message, -- 태블릿 문자(기획서 그대로)
	}, Def)
end

-- 쌍의 수칙인지.
function Def:Has(ruleId)
	return ruleId ~= nil and table.find(self.Rules, ruleId) ~= nil
end

function Def:__tostring()
	return (if self.Real then "진짜 " else "가짜 ") .. self.Id
end

-- ── UnavoidableCatalog ──
local all = {}
for _, e in U.Entries do
	table.insert(all, table.freeze(newDef(e)))
end
table.freeze(all)

local UnavoidableCatalog = {
	Kind = Kind,
	NoReentry = U.NoReentry, -- 재입실 금지를 알리는 문장(진짜 「나가라」 쌍의 문자 끝)
	All = all, -- 표 전체
	-- 유니티 ProgramDirector.FixedSchedule을 여기서 읽는다. 기본은 게임 값(DT 390001).
	-- 테스트만 false로 바꾼다 — 유니티 EditMode 시험은 LegacyScheduleFixture가 같은 값을 거짓으로 돌린 채 돈다(ProgramDirector는 얼려 있어 바꿀 수 없음).
	FixedSchedule = ProgramDirector.FixedSchedule,
}

-- ID로 찾는다. 없으면 nil.
function UnavoidableCatalog.Find(id)
	for _, d in all do
		if d.Id == id then return d end
	end
	return nil
end

local function countIn(plan, space)
	if plan == nil then return 0 end
	local n = 0
	for _, a in plan.Assignments do
		if Vocabulary.Canonical(a.Item.Space) == space then n += 1 end
	end
	return n
end

-- 그날 점검 편성으로 걸 수 있는지 — 남아야 할 항목이 배정됐는가(「나가라」 쌍은 그 공간에 점검이 하나라도, 항목 쌍은 그 항목).
-- 경비실 수칙(K1·K2)은 2일차부터, 5일차는 경비실이 K4라 걸지 않는다. inspections: InspectionPlan(nil이면 점검 없음).
function UnavoidableCatalog.Feasible(def, day, inspections)
	if def == nil then return false end
	-- C2는 소년(머리 박기)을 부른다 — 고정 편성은 소년 날(첫 역설 날)만.
	if day ~= ParadoxCatalog.FirstParadoxDay and def:Has(ProgramCatalog.FirstParadoxRule) then return false end
	-- 고정 편성에서는 둘째 조우를 끌어오는 쌍(S5×H3·H4×T1)을 걸지 않는다(붙들어 둔 조우가 날짜표 순서를 막는다).
	if UnavoidableCatalog.FixedSchedule and def.ChainEncounter ~= nil then return false end
	-- 사슬 조우는 그날 그 조우가 원래 나올 수 있을 때만(그날 하한).
	if def.ChainEncounter ~= nil then
		local chain = ProgramCatalog.Encounter(def.ChainEncounter)
		if chain ~= nil then
			local floor = DayFloor.Of(day)
			for _, q in chain.Requires do
				if q.Band > floor then return false end
			end
		end
	end

	for _, id in def.Rules do
		local r = ProgramCatalog.Rule(id)
		if r == nil then return false end
		if Vocabulary.Canonical(r.Space) == Space.SecurityRoom and (day < 2 or day >= FinaleWatch.Day) then return false end
	end

	if def.Kind == Kind.ExitBeforeInspection then
		return countIn(inspections, def.Space) > 0
	elseif def.Kind == Kind.CueOnPendingItem then
		return inspections ~= nil and inspections:Find(def.Item) ~= nil
	end
	return day >= 2
end

-- 강제 편성 뒤 실제로 걸렸는지 — 쌍의 수칙이 모두 덱에 있고, 둘째 조우가 편성됐는가.
function UnavoidableCatalog.Placed(def, program)
	if def == nil or program == nil then return false end
	for _, id in def.Rules do
		if not program:Has(id) then return false end
	end
	return def.ChainEncounter == nil or program:HasEncounter(def.ChainEncounter)
end

return UnavoidableCatalog
