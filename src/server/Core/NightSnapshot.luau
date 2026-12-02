local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 재시작이 돌아가는 지점(유니티 NightSnapshot). 밤 시작과 02:16 체크포인트에서 찍는다.
-- 축 번호·감각 축 슬롯은 유니티처럼 0부터 읽는다(Value(axis), Reached(slot)). ReachedCopy는 1부터 청각·조도·배치.
-- 부품(ISnapshotable): {SnapshotKey = 문자열, CaptureState = function(self), RestoreState = function(self, state)}.
local NightSnapshot = {}
NightSnapshot.__index = NightSnapshot

function NightSnapshot.Take(day, startMinute, isCheckpoint, axes, bands, ledger, parts)
	assert(axes, "axes")
	assert(bands, "bands")
	local s = setmetatable({
		Day = day,
		StartMinute = startMinute,
		IsCheckpoint = isCheckpoint,
		Warnings = 0,
		PendingPunishments = 0,
		PunishmentsTaken = 0,
		_values = table.create(4, 0),
		_reached = table.create(3, 0),
		_parts = {},
	}, NightSnapshot)

	for i = 0, 3 do s._values[i + 1] = axes:GetValue(i) end
	local reached = bands:ReachedCopy()
	for i = 1, math.min(#reached, 3) do s._reached[i] = reached[i] end

	if ledger then
		s.Warnings = ledger.Count
		s.PendingPunishments = ledger.PendingPunishments
		s.PunishmentsTaken = ledger.TotalTaken
	end
	if parts then
		for _, part in parts do
			s._parts[part.SnapshotKey] = {part:CaptureState()} -- 상자에 담아 nil 상태도 「있음」으로 둔다
		end
	end
	return s
end

function NightSnapshot:Value(axis) return self._values[axis + 1] or 0 end
function NightSnapshot:Reached(slot) return self._reached[slot + 1] or 0 end
function NightSnapshot:ReachedCopy() return table.clone(self._reached) end
function NightSnapshot:HasPart(key) return key ~= nil and self._parts[key] ~= nil end

-- 실어 둔 부품 상태를 되돌린다. 스냅샷에 없는 부품은 건드리지 않고, 한 부품이 실패해도 나머지는 계속한다.
function NightSnapshot:RestoreParts(parts)
	if not parts then return end
	for _, part in parts do
		local box = self._parts[part.SnapshotKey]
		if box then
			local ok, err = pcall(part.RestoreState, part, box[1])
			if not ok then warn("[NightSnapshot] " .. tostring(err)) end
		end
	end
end

return NightSnapshot
