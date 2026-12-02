local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 생존 수치 → 공간별 연출 구간(유니티 BandResolver). BandChanged를 보내는 곳은 여기 하나다.
-- 연출 구간 = max(도달 구간, 일차 하한)이고 밤 안에서는 내려가지 않는다(래칫). 예외는 RestoreReached 하나.
local CoreData = require(Shared.CoreData)
local Bands = require(Shared.Bands)
local Vocabulary = require(Shared.Vocabulary)

local BR = CoreData.BandResolver
local WORLD = #BR.WorldAxes -- 3
local NightRiseBoost = BR.NightRiseBoost

local patrol, isPatrol = {}, {}
for _, n in BR.PatrolSpaces do
	local s = Vocabulary.SpaceId[n]
	table.insert(patrol, s)
	isPatrol[s] = true
end
local slotOf = {}
for i, n in BR.WorldAxes do slotOf[Vocabulary.FearAxis[n]] = i end -- 축 → 1~3

local BandResolver = {WorldAxisCount = WORLD, NightRiseBoost = NightRiseBoost}
BandResolver.__index = BandResolver

function BandResolver.new(reader, bus)
	local self = setmetatable({
		_reader = reader,
		_bus = bus,
		_peak = table.create(WORLD, 0),
		_nightBase = table.create(WORLD, 0),
		_nightPeak = table.create(WORLD, 0),
		_dayFloor = 0,
		_shown = {},
	}, BandResolver)

	for a = 1, WORLD do
		local v = reader:GetValue(a - 1)
		self._peak[a], self._nightBase[a], self._nightPeak[a] = v, v, v
	end
	for _, space in patrol do
		self._shown[space] = table.create(WORLD, 0)
		for a = 1, WORLD do self._shown[space][a] = self:Target(a - 1) end
	end

	-- 연출 구간으로 읽는 창구. GetValue는 생존 수치 그대로, GetBand는 연출 구간(Target).
	self.Shown = {
		GetValue = function(_, axis) return reader:GetValue(axis) end,
		GetBand = function(_, axis) return self:Target(axis) end,
	}
	return self
end

function BandResolver:DayFloorBand() return self._dayFloor end

function BandResolver:Peak(axis)
	local a = slotOf[axis]
	return if a then self._peak[a] else self._reader:GetValue(axis)
end

function BandResolver:RoseTonight(axis)
	local a = slotOf[axis]
	return a ~= nil and self._nightPeak[a] - self._nightBase[a] >= NightRiseBoost
end

-- 감각 축 도달값의 복사본(청각·조도·배치 순, 1부터).
function BandResolver:ReachedCopy() return table.clone(self._peak) end

-- 축의 연출 구간 = max(도달 구간, 일차 하한). 이번 밤에 크게 올랐으면 하한보다 한 구간 위(연출만).
function BandResolver:Target(axis)
	local a = slotOf[axis]
	if not a then return Bands.OfAxis(axis, self._reader:GetValue(axis)) end
	local target = Bands.Higher(Bands.Of(self._peak[a]), self._dayFloor)
	if self._nightPeak[a] - self._nightBase[a] >= NightRiseBoost then
		target = Bands.Higher(target, math.min(Bands.Count - 1, self._dayFloor + 1))
	end
	return target
end

function BandResolver:GetShown(space, axis)
	local a = slotOf[axis]
	if not a or not isPatrol[space] then return self:Target(axis) end
	return self._shown[space][a]
end

function BandResolver:_update(space, a)
	local axis = a - 1
	local from = self._shown[space][a]
	local to = Bands.Higher(from, self:Target(axis)) -- 래칫
	if to ~= from then
		self._shown[space][a] = to
		self._bus.BandChanged:Fire(space, axis, from, to)
	end
	self._bus.BandProgress:Fire(space, axis, Bands.Progress(self._peak[a], to))
end

-- 그날의 일차 하한을 건다. 덱을 짜기 전에 부른다. 하한이 내려가도 이미 올라간 연출 구간은 내려가지 않는다.
function BandResolver:SetDayFloor(floor)
	self._dayFloor = floor
	for _, space in patrol do
		for a = 1, WORLD do self:_update(space, a) end
	end
end

-- 밤(또는 재시작한 시도)을 시작한다: 「밤 안 상승」 기준을 지금 값으로 다시 잡는다. SetDayFloor 뒤에 부른다.
function BandResolver:BeginNight()
	for a = 1, WORLD do
		local v = self._reader:GetValue(a - 1)
		self._nightBase[a], self._nightPeak[a] = v, v
	end
	for _, space in patrol do
		for a = 1, WORLD do
			local from = self._shown[space][a]
			local to = self:Target(a - 1)
			if to ~= from then
				self._shown[space][a] = to
				self._bus.BandChanged:Fire(space, a - 1, from, to)
			end
		end
	end
end

-- 도달값을 스냅샷으로 되돌리고 모든 공간의 연출 구간을 다시 계산한다(붙잡힌 뒤 재시작 전용). reached: 1부터 청각·조도·배치.
function BandResolver:RestoreReached(reached)
	for a = 1, WORLD do
		local current = self._reader:GetValue(a - 1)
		local restored = if reached and reached[a] ~= nil then reached[a] else current
		self._peak[a] = math.max(restored, current)
		self._nightBase[a], self._nightPeak[a] = current, current
	end
	for _, space in patrol do
		for a = 1, WORLD do
			local from = self._shown[space][a]
			local to = self:Target(a - 1)
			self._shown[space][a] = to
			if to ~= from then self._bus.BandChanged:Fire(space, a - 1, from, to) end
			self._bus.BandProgress:Fire(space, a - 1, Bands.Progress(self._peak[a], to))
		end
	end
end

-- 축 값이 바뀌었을 때(FearAxisSystem.ValueChanged에 연결). 도달값을 올리고 모든 순찰 공간을 갱신한다.
function BandResolver:OnValueChanged(axis)
	local a = slotOf[axis]
	if not a then return end
	local value = self._reader:GetValue(axis)
	if value > self._peak[a] then self._peak[a] = value end
	if value > self._nightPeak[a] then self._nightPeak[a] = value end
	for _, space in patrol do self:_update(space, a) end
end

-- 모든 공간·축의 현재 구간을 from == to로 다시 방송한다(씬 로드·복원 직후 기준값 송출).
function BandResolver:BroadcastAll()
	for _, space in patrol do
		for a = 1, WORLD do
			local band = self._shown[space][a]
			self._bus.BandChanged:Fire(space, a - 1, band, band)
			self._bus.BandProgress:Fire(space, a - 1, Bands.Progress(self._peak[a], band))
		end
	end
end

BandResolver.PatrolSpaces = patrol
BandResolver.WorldAxes = table.freeze({0, 1, 2})

return BandResolver
