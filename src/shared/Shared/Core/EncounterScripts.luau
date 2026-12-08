-- 조우 대본 · 수칙 단서 대본(유니티 EncounterScripts · RuleTriggers · StageAnchors). 값은 CoreData(유니티 덤프)에서 만든다.
-- 대본 필드 이름은 유니티와 같다. 설계 메모(Note)는 옮기지 않았다.
local CoreData = require(script.Parent.CoreData)
local F32 = require(script.Parent.F32)
local Vocabulary = require(script.Parent.Vocabulary)

local E = CoreData.Encounter
local F = F32.r
local Trigger = Vocabulary.EncounterTrigger

local function copy(row)
	local c = {}
	for k, v in row do
		c[k] = if type(v) == "number" then F(v) else v
	end
	return c
end

local scripts, byId = {}, {}
local corpse = E.ScriptSet.CorpseStandIn
for _, row in E.Scripts do
	local s = copy(row)
	s.IsPresence = s.Window < 0 -- 슬롯 끝까지 머무는 존재형
	-- 몹 대역이 서는 조우(존재형·시체·CCTV·응시 방아쇠 제외) — 대역을 세우고 플레이어가 본 뒤 대면한다.
	s.NeedsSight = s.StandIn ~= "" and not s.IsPresence and s.StandIn ~= corpse
		and s.Trigger ~= Trigger.ViewingCctv and s.Trigger ~= Trigger.GazeTarget
	table.freeze(s)
	table.insert(scripts, s)
	byId[s.Id] = s
end

local triggers, byRule = {}, {}
for _, row in E.RuleTriggers do
	local s = table.freeze(copy(row))
	table.insert(triggers, s)
	byRule[s.RuleId] = s
end

local EncounterScripts = {
	All = table.freeze(scripts),
	RuleTriggers = table.freeze(triggers),
	CorpseStandIn = corpse,
	CctvChannels = E.TriggerSet.CctvChannels,
	-- 씬 고정 연출 자리 ID 중 코드 자리(모형 급습) — 씬에 놓지 않고 연출 쪽이 등록한다.
	RushHallAnchor = "stage.rush.hall",
}

function EncounterScripts.Find(encounterId) return encounterId and byId[encounterId] or nil end
function EncounterScripts.FindRuleTrigger(ruleId) return ruleId and byRule[ruleId] or nil end

return table.freeze(EncounterScripts)
