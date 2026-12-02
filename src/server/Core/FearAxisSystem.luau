local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 4축 누적 값의 유일한 소유자(유니티 FearAxisSystem). 값 0~100, 감쇠·상시 증가 없음.
-- 감각 축(청각·조도·배치)이 100에 닿으면 종료 잠금 + 붙잡힘 한 번. 신뢰는 100에서 멈출 뿐 잠그지 않는다.
-- 축 번호는 유니티와 같다(0~3). 내부 배열은 1부터라 [축 + 1].
local Signal = require(Shared.Signal)
local Bands = require(Shared.Bands)
local Vocabulary = require(Shared.Vocabulary)

local A = Vocabulary.FearAxis
local AXIS_COUNT = 4
local Max, Min = Bands.Max, Bands.Min

local FearAxisSystem = {}
FearAxisSystem.__index = FearAxisSystem
FearAxisSystem.AxisCount = AXIS_COUNT

function FearAxisSystem.IsTerminal(axis)
	return axis == A.Auditory or axis == A.Illuminance or axis == A.Layout
end

local function defaultCause()
	return {Axis = 0, SourceId = "", Space = 0}
end

function FearAxisSystem.new(bus)
	return setmetatable({
		_bus = bus,
		_values = {0, 0, 0, 0},
		_frameDepth = 0,
		_overflow = {-1, -1, -1, -1},
		_overflowSource = {"", "", "", ""},
		_overflowSpace = {0, 0, 0, 0},
		IsLocked = false,
		Cause = defaultCause(),
		SoftCap = nil,   -- nil이면 상한 없음
		HardCap = nil,
		ValueChanged = Signal.new(),  -- (axis, before, after)
		Raised = Signal.new(),        -- (axis, amount, sourceId)
		Terminated = Signal.new(),    -- (cause)
	}, FearAxisSystem)
end

function FearAxisSystem:GetValue(axis)
	return self._values[axis + 1] or 0
end

function FearAxisSystem:GetBand(axis)
	return Bands.OfAxis(axis, self:GetValue(axis))
end

function FearAxisSystem:BeginFrame()
	if self._frameDepth == 0 then
		for i = 1, AXIS_COUNT do
			self._overflow[i] = -1
			self._overflowSource[i] = ""
			self._overflowSpace[i] = 0
		end
	end
	self._frameDepth += 1
end

local ORDER = {A.Auditory, A.Illuminance, A.Layout}

function FearAxisSystem:_lock(cause)
	self.IsLocked = true
	self.Cause = cause
	self.Terminated:Fire(cause)
	self._bus:RaiseCapturedOrCritical(cause.Axis)
end

-- 한 프레임 묶음을 닫는다. 그 사이 100에 닿은 감각 축이 있으면 초과량이 가장 큰 축 하나로 잠근다(동점은 청각 > 조도 > 배치).
function FearAxisSystem:EndFrame()
	if self._frameDepth <= 0 then return false end
	self._frameDepth -= 1
	if self._frameDepth > 0 or self.IsLocked then return false end

	local best = -1
	for _, axis in ORDER do
		local i = axis + 1
		if self._overflow[i] >= 0 and (best < 0 or self._overflow[i] > self._overflow[best + 1]) then
			best = axis
		end
	end
	if best < 0 then return false end

	self:_lock({Axis = best, SourceId = self._overflowSource[best + 1], Space = self._overflowSpace[best + 1]})
	return true
end

-- 델타를 적용한다. 실제로 값이 바뀌었으면 true.
function FearAxisSystem:Apply(axis, delta, sourceId, space)
	if self.IsLocked then return false end
	if axis < 0 or axis >= AXIS_COUNT then
		warn("[FearAxisSystem] 알 수 없는 축: " .. tostring(axis))
		return false
	end
	if delta <= 0 then
		if delta < 0 then warn("[FearAxisSystem] 음수 델타는 Apply로 받지 않는다. Lower를 쓴다: " .. tostring(sourceId) .. " " .. delta) end
		return false
	end

	local i = axis + 1
	local before = self._values[i]
	local raw = before + delta
	local after = math.min(Max, raw)
	local capAt = self.SoftCap
	if self.HardCap ~= nil then
		capAt = if capAt ~= nil then math.min(capAt, self.HardCap) else self.HardCap
	end
	local terminal = FearAxisSystem.IsTerminal(axis)
	local capped = capAt ~= nil and terminal
	if capped then
		local cap = math.min(Max - 1, capAt)
		after = if before >= cap then before else math.min(after, cap)
	end

	local reachedEnd = not capped and raw >= Max and terminal

	-- 묶음 중에는 초과량을 기록만 한다(이미 100이어도 더 넘긴 양을 센다).
	if reachedEnd and self._frameDepth > 0 then
		local over = raw - Max
		if over > self._overflow[i] then
			self._overflow[i] = over
			self._overflowSource[i] = sourceId or ""
			self._overflowSpace[i] = space
		end
	end

	if after == before then return false end
	self._values[i] = after

	-- 잠금과 원인을 이벤트보다 먼저 확정한다(구독자가 Apply를 다시 불러도 최초 원인이 덮이지 않게).
	local lockNow = reachedEnd and self._frameDepth == 0
	if lockNow then
		self.IsLocked = true
		self.Cause = {Axis = axis, SourceId = sourceId or "", Space = space}
	end

	self.ValueChanged:Fire(axis, before, after)
	self.Raised:Fire(axis, after - before, sourceId)

	if lockNow then
		self.Terminated:Fire(self.Cause)
		self._bus:RaiseCapturedOrCritical(axis)
	end
	return true
end

-- 생존 수치를 뺀다(정확한 보고). 신뢰는 줄지 않는다. 잠금 중엔 무시. 0 밑으로 내려가지 않는다.
function FearAxisSystem:Lower(axis, amount, sourceId)
	if self.IsLocked or not FearAxisSystem.IsTerminal(axis) or amount <= 0 then return false end
	local i = axis + 1
	local before = self._values[i]
	local after = math.max(Min, before - amount)
	if after == before then return false end
	self._values[i] = after
	self.ValueChanged:Fire(axis, before, after)
	return true
end

-- 값을 통째로 되돌린다(밤 재시작·결근·저장 복원). 잠금을 풀고 이벤트는 보내지 않는다. 100인 감각 축이 있으면 다시 잠근다.
function FearAxisSystem:Restore(auditory, illuminance, layout, trust)
	local v = self._values
	v[A.Auditory + 1] = math.clamp(auditory, Min, Max)
	v[A.Illuminance + 1] = math.clamp(illuminance, Min, Max)
	v[A.Layout + 1] = math.clamp(layout, Min, Max)
	v[A.Trust + 1] = math.clamp(trust, Min, Max)
	self.IsLocked = false
	self.Cause = defaultCause()
	self._frameDepth = 0

	for axis = 0, AXIS_COUNT - 1 do
		if v[axis + 1] >= Max and FearAxisSystem.IsTerminal(axis) then
			self.IsLocked = true
			self.Cause = {Axis = axis, SourceId = "복원", Space = 0}
			break
		end
	end
end

return FearAxisSystem
