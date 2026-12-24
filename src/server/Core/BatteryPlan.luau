local Shared = game:GetService("ReplicatedStorage").Shared
-- 그 밤 배터리가 놓이는 칸(유니티 BatteryPlan). 밤 시작에 빈 채로 만들고, 칸을 모아 Fill로 한 번 채운다.
--  · 잠긴 사물함 중 UnlockedLockers개를 풀어 후보에 넣는다.
--  · 공간을 몫대로 먼저 고르고 그 안에서 칸 무게대로 뽑는다. 전날 놓였던 칸은 피한다(모자라면 쓴다).
--  · 1일차는 Starter 칸 하나를 먼저 확정한다.
--  · 스냅샷에는 주운 칸만 싣는다(놓인 자리는 재시작해도 같다).
-- 유니티의 합계는 float, 굴림은 double이라 F32.r의 자리도 그대로 따른다(BatteryTests 골든). 밤과 잇는 것은 NightRunBattery, 칸·줍기는 BatteryStashService.
local BatteryRules = require(Shared.Config.BatteryRules)
local F32 = require(Shared.Core.F32)

local BatteryPlan = {}
BatteryPlan.__index = BatteryPlan
BatteryPlan.Key = "battery.plan"

-- 칸 하나. id는 밤마다 같아야 한다. space는 SpaceId 번호(모르면 0 = None).
function BatteryPlan.Cache(id, weight, isLocker, starter, space)
	return table.freeze({
		Id = id or "",
		Weight = F32.r(if weight > 0 then weight else 0.01),
		IsLocker = isLocker == true,
		Starter = starter == true,
		Space = space or 0,
	})
end

-- avoid: 전날 놓였던 칸 ID 목록(없으면 nil). rng: NetCompat.NetRandom.
function BatteryPlan.new(day, avoid, rng)
	assert(rng, "rng")
	local avoidSet = {}
	for _, id in avoid or {} do avoidSet[id] = true end
	return setmetatable({
		SnapshotKey = BatteryPlan.Key,
		Filled = false,
		Placed = {}, -- 주웠어도 남는다
		Unlocked = {},
		_day = day,
		_rng = rng,
		_avoid = avoidSet,
		_taken = {},
		_perSpace = {},
	}, BatteryPlan)
end

local function filter(list, keep)
	local out = {}
	for _, c in list do
		if keep(c) then table.insert(out, c) end
	end
	return out
end

-- 아직 줍지 않은 배터리 수.
function BatteryPlan:Remaining()
	local n = #self.Placed
	for _ in self._taken do n -= 1 end
	return n
end

function BatteryPlan:Holds(id)
	return id ~= nil and table.find(self.Placed, id) ~= nil and not self._taken[id]
end

-- 그 칸의 배터리를 집는다. 없으면 false.
function BatteryPlan:Take(id)
	if not self:Holds(id) then return false end
	self._taken[id] = true
	return true
end

-- 한 번만 채운다(두 번째부터는 무시).
function BatteryPlan:Fill(caches)
	if self.Filled then return end
	self.Filled = true
	if caches == nil or #caches == 0 then return end

	local pool, lockers = {}, {}
	for _, c in caches do
		if c.Id ~= "" then table.insert(if c.IsLocker then lockers else pool, c) end
	end

	for _ = 1, BatteryRules.UnlockedLockers do
		if #lockers == 0 then break end
		local c = table.remove(lockers, self._rng:Next(#lockers) + 1)
		table.insert(self.Unlocked, c.Id)
		table.insert(pool, c)
	end

	local want = math.min(BatteryRules.PlacedOn(self._day), #pool)
	if self._day <= 1 and want > 0 then
		local starters = filter(pool, function(c) return c.Starter end)
		if #starters > 0 then self:_pickFrom(starters, pool) end
	end

	while #self.Placed < want and #pool > 0 do
		local fresh = filter(pool, function(c) return not self._avoid[c.Id] end)
		local from = if #fresh > 0 then fresh else pool
		local space = self:_spread(from)
		self:_pickFrom(if #space > 0 then space else from, pool)
	end
end

-- 공간 하나를 몫대로 골라 그 공간의 후보만 돌려준다(고를 공간이 없으면 빈 목록 — 그때는 공간 없이 뽑는다).
function BatteryPlan:_spread(from)
	local share, order = {}, {}
	for _, c in from do
		local s = c.Space
		if share[s] == nil then
			local had = self._perSpace[s] or 0
			share[s] = if had >= BatteryRules.MaxPerSpace(s) then 0
				else F32.r(BatteryRules.SpaceShare(s, self._day) * F32.r(BatteryRules.RepeatShare ^ had))
			table.insert(order, s)
		end
	end

	local total = 0
	for _, s in order do total = F32.r(total + share[s]) end
	if total <= 0 then return {} end
	local roll = self._rng:NextDouble() * total
	local chosen = 0
	for _, s in order do
		if share[s] > 0 then chosen = s end -- 반올림으로 끝까지 가면 마지막 몫 있는 공간
	end
	for _, s in order do
		roll -= share[s]
		if share[s] > 0 and roll <= 0 then
			chosen = s
			break
		end
	end
	return filter(from, function(c) return c.Space == chosen end)
end

function BatteryPlan:_pickFrom(from, pool)
	local total = 0
	for _, c in from do total = F32.r(total + c.Weight) end
	local roll = self._rng:NextDouble() * total
	local chosen = from[#from]
	for _, c in from do
		roll -= c.Weight
		if roll <= 0 then
			chosen = c
			break
		end
	end
	table.insert(self.Placed, chosen.Id)
	table.remove(pool, table.find(pool, chosen))
	self._perSpace[chosen.Space] = (self._perSpace[chosen.Space] or 0) + 1
end

function BatteryPlan:CaptureState() return table.clone(self._taken) end

function BatteryPlan:RestoreState(state)
	if state == nil then return end
	self._taken = table.clone(state)
end

local function short(id) return string.match(id, "[^/]*$") end

-- 로그용 한 줄(유니티 ToString).
function BatteryPlan:Report()
	local s = `{self._day}일차 배터리 {#self.Placed}개(남은 {self:Remaining()})`
	for i, id in self.Placed do s ..= (if i == 1 then " — " else " · ") .. short(id) end
	for i, id in self.Unlocked do s ..= (if i == 1 then " / 푼 사물함 " else " · ") .. short(id) end
	return s
end

return BatteryPlan
