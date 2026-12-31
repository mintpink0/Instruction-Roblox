-- 역설 문자가 가리키는 「점검」 미끼가 어디에 달려 있고 지금 켜져 있는지(플레이어별). 정본: 유니티 ParadoxLure(Armed·Attach) · RuleTargetsInstaller.MarkLures · ToiletFlushCue.
-- 그 수칙의 역설 문자가 온 뒤, 그 수칙을 아직 어기지 않았을 때만 켜진다. 읽기만 한다 — 판정·점검판에 아무것도 보내지 않는다.
-- L1 책장은 밤마다 하나, T1 변기는 물이 내려갈 때마다 가까운 변기에 물이 다 내려갈 때까지.
local LureData = require(game:GetService("ReplicatedStorage").Shared.LureData)

local ParadoxLures = {}
ParadoxLures.__index = ParadoxLures

function ParadoxLures.new(run)
	return setmetatable({ _run = run, _lures = {}, _serial = 0 }, ParadoxLures)
end

-- 그 소품에 미끼를 단다. 이미 달려 있으면 새것으로 바꾼다(누른 진행도 처음부터). untilTime이 없으면 꺼지지 않는다.
function ParadoxLures:_attach(spot, ruleId, untilTime)
	self._serial += 1
	self._lures[spot] = { key = self._serial, rule = ruleId, untilTime = untilTime }
end

-- 새 밤(유니티의 근무 씬 다시 열기). 재시작에서는 부르지 않는다.
function ParadoxLures:NewNight()
	self._lures = {}
	self:_attach(LureData.Shelf, LureData.ShelfRule, nil)
end

-- 물 내림 단서: feet에서 가장 가까운 변기에 단다. skip(변기) = 핏물로 바뀐 변기. 반환: 그 변기 자료(없으면 nil).
function ParadoxLures:Flush(feet, seconds, now, skip)
	local best, bestD = nil, math.huge
	for _, t in LureData.Toilets do
		local d = (t.Pivot - feet).Magnitude
		if d < bestD and not skip(t) then best, bestD = t, d end
	end
	if best then self:_attach(best, LureData.FlushRule, now + seconds) end
	return best
end

function ParadoxLures:_armed(lure, now)
	local run = self._run
	if not run:IsNightActive() or run:IsCaptured() then return false end
	if lure.untilTime and now > lure.untilTime then return false end
	if not run:ParadoxSentFor(lure.rule) then return false end
	local judge = run.Final and run.Final:Judge(lure.rule)
	return judge == nil or not judge.Violated
end

-- 지금 켜져 있는 미끼 {key, mesh, at}. 수칙 ID는 넣지 않는다.
function ParadoxLures:View(now)
	local list = {}
	for spot, lure in self._lures do
		if self:_armed(lure, now) then table.insert(list, { key = lure.key, mesh = spot.Mesh, at = spot.At }) end
	end
	table.sort(list, function(a, b) return a.key < b.key end)
	return list
end

return ParadoxLures
