local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 경고 장부(유니티 WarningLedger). 3번째 도장이 찍히면 처벌이 대기에 들어가고 도장은 비워진다.
local Signal = require(Shared.Signal)
local Deltas = require(Shared.Deltas)

local LIMIT = Deltas.WarningsForPunishment

local WarningLedger = {}
WarningLedger.__index = WarningLedger

function WarningLedger.new()
	return setmetatable({
		Count = 0,               -- 경고 도장 수(0~2)
		PendingPunishments = 0,  -- 아직 나오지 않은 처벌
		TotalTaken = 0,          -- 회차 동안 꺼내 쓴 처벌 누계(재시작해도 되돌리지 않는다)
		Changed = Signal.new(),  -- (count, pending)
	}, WarningLedger)
end

function WarningLedger:_raise()
	self.Changed:Fire(self.Count, self.PendingPunishments)
end

-- 경고를 더한다. 반환: 이번에 새로 대기에 들어간 처벌 수.
function WarningLedger:Add(amount)
	amount = amount or 1
	if amount <= 0 then return 0 end
	self.Count += amount
	local added = 0
	while self.Count >= LIMIT do
		self.Count -= LIMIT
		self.PendingPunishments += 1
		added += 1
	end
	self:_raise()
	return added
end

function WarningLedger:TryTakePunishment()
	if self.PendingPunishments <= 0 then return false end
	self.PendingPunishments -= 1
	self.TotalTaken += 1
	self:_raise()
	return true
end

function WarningLedger:Restore(count, pending)
	self.Count = math.max(0, math.min(LIMIT - 1, count))
	self.PendingPunishments = math.max(0, pending)
	self:_raise()
end

-- 재시작 복원. 스냅샷 뒤에 이미 꺼내 쓴 처벌은 대기에서 뺀다 — 같은 처벌을 두 번 보지 않는다.
function WarningLedger:RestoreFromSnapshot(snapshot)
	if not snapshot then return end
	local takenSince = math.max(0, self.TotalTaken - snapshot.PunishmentsTaken)
	self:Restore(snapshot.Warnings, snapshot.PendingPunishments - takenSince)
end

return WarningLedger
