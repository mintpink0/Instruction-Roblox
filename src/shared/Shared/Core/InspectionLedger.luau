-- 결과창의 점검 한 줄 판정(유니티 InspectionLedger). 편성 순서대로 항목마다 하나. 수치(축 델타)는 싣지 않는다.
local Vocabulary = require(script.Parent.Vocabulary)

local O, M = Vocabulary.ReportOutcome, Vocabulary.LedgerMark

local Ledger = {}

-- 판정 → 결과창 표시.
function Ledger.MarkOf(outcome)
	if outcome == O.CorrectAnomaly or outcome == O.CorrectNormal or outcome == O.ReverseKept then
		return M.Correct
	elseif outcome == O.Missed then
		return M.Missed
	elseif outcome == O.FalseReport or outcome == O.ReverseViolated then
		return M.FalseReport
	end
	return M.Unfinished
end

local LABELS = {[M.Correct] = "정확", [M.FalseReport] = "오보", [M.Missed] = "놓침"}

function Ledger.Label(mark)
	return LABELS[mark] or "미완료"
end

-- plan.Assignments 순서대로 {Item, Mark}. outcomes: 항목 ID → 받아들여진 마지막 보고의 판정(없으면 미완료).
function Ledger.Build(plan, outcomes)
	local list = {}
	if plan == nil then return list end
	for _, a in plan.Assignments do
		local o = if outcomes then outcomes[a.Id] else nil
		local mark = if o ~= nil and o ~= O.Rejected then Ledger.MarkOf(o) else M.Unfinished
		table.insert(list, {Item = a.Item, Mark = mark})
	end
	return list
end

return table.freeze(Ledger)
