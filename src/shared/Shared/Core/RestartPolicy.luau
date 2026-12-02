-- 붙잡힌 뒤 그 밤을 다시 하는 규칙(유니티 RestartPolicy). k = 그 밤 몇 번째 재시작인지.
local CoreData = require(script.Parent.CoreData)
local Deltas = require(script.Parent.Deltas)

local R = CoreData.Restart
local RestartPolicy = {
	ReliefFloor = R.ReliefFloor,
	AbsenceAfterRestarts = R.AbsenceAfterRestarts,
	AbsenceNextNightCap = R.AbsenceNextNightCap,
	CalmFrom = R.CalmFrom,
	SwapRuleFrom = R.SwapRuleFrom,
	VoluntaryLeaveFrom = R.VoluntaryLeaveFrom,
}

-- 감각 축 시작값 = max(min(스냅샷, 40), 스냅샷 − 10×k). 신뢰에는 쓰지 않는다.
function RestartPolicy.RestoredValue(snapshotValue, k)
	if k <= 0 then return snapshotValue end
	local floor = math.min(snapshotValue, R.ReliefFloor)
	return math.max(floor, snapshotValue - Deltas.RestartRelief * k)
end

function RestartPolicy.IsAbsence(restartsSoFar) return restartsSoFar >= R.AbsenceAfterRestarts end
function RestartPolicy.AbsenceValue(current) return math.min(current, R.AbsenceNextNightCap) end
function RestartPolicy.SlotCAllowed(restarts) return restarts < R.CalmFrom end
function RestartPolicy.HalveFakeForewarnings(restarts) return restarts >= R.CalmFrom end
function RestartPolicy.SwapCapturedRule(restarts) return restarts >= R.SwapRuleFrom end
function RestartPolicy.CanLeaveVoluntarily(restarts) return restarts >= R.VoluntaryLeaveFrom end

return table.freeze(RestartPolicy)
