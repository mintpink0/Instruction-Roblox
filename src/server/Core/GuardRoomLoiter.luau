-- 경비실 체류 시간과 단계만 판단하는 순수 로직(유니티 GuardRoomLoiter, 104차). 수치는 CoreData.Encounter.Camp(DT 390090~390097).
-- · 세는 때(counting)이고 경비실 안이며 면제(exempt)가 아닐 때만 시간이 오른다. 면제는 한 번 머무는 동안 한도가 있다.
-- · 문에서 떨어진 밖에 이어서 OutsideSettleSeconds초 있어야 나간 것. 나가도 시간은 멈출 뿐 0이 되지 않는다.
-- · 0이 되는 것은 다른 공간에 들어갔을 때(NoteOtherSpace)·지시를 끝냈을 때(NoteDutyDone). 정전까지 간 뒤 MemorySeconds초 안이면 얼굴 단계부터.
-- · 정전 뒤 CaptureGraceSeconds초 더 남으면 붙잡힘을 한 번 알린다(CaptureFromDay일차부터).
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local CoreData = require(Shared.CoreData)
local F32 = require(Shared.F32)

local C = CoreData.Encounter.Camp
local F = F32.r

local GuardRoomLoiter = {}
GuardRoomLoiter.__index = GuardRoomLoiter
GuardRoomLoiter.Stage = table.freeze({ None = 0, Flicker = 1, CctvFace = 2, Blackout = 3 })
local Stage = GuardRoomLoiter.Stage

function GuardRoomLoiter.new()
	local self = setmetatable({}, GuardRoomLoiter)
	self:Reset()
	return self
end

-- 밤 시작·재시작 — 모두 처음으로.
function GuardRoomLoiter:Reset()
	self.Seconds = 0
	self._outside = 0
	self._left = false
	self._since = 0
	self._peakAt = -1
	self._captureDue = false
	self._captured = false
	self._counting = false
	self._exemptUsed = 0
end

function GuardRoomLoiter.StageAt(seconds)
	if seconds >= C.BlackoutSeconds then return Stage.Blackout end
	if seconds >= C.FaceSeconds then return Stage.CctvFace end
	if seconds >= C.FlickerSeconds then return Stage.Flicker end
	return Stage.None
end

-- 지금 연출할 단계 — 세는 중이고 나가지 않았을 때만.
function GuardRoomLoiter:CurrentStage()
	if not self._counting or self._left then return Stage.None end
	return GuardRoomLoiter.StageAt(self.Seconds)
end

function GuardRoomLoiter:ExemptLeft() return math.max(0, C.ExemptBudgetSeconds - self._exemptUsed) end

-- inside 경비실 안 · farOutside 문에서 떨어진 밖 · counting 셀 수 있는 때 · exempt 경비실에서 할 일을 하는 중.
function GuardRoomLoiter:Tick(dt, inside, farOutside, counting, exempt, day)
	dt = F(math.max(0, dt))
	self._since = F(self._since + dt)
	self._counting = counting
	if inside then
		self._outside = 0
		self._left = false
	elseif farOutside then
		self._outside = F(self._outside + dt)
		if self._outside >= C.OutsideSettleSeconds then self._left = true end
	else
		self._outside = 0 -- 문턱 띠로 돌아오면 「떨어진 밖」은 처음부터
	end

	if not counting or not inside then return end
	if exempt and self._exemptUsed < C.ExemptBudgetSeconds then
		self._exemptUsed = F(self._exemptUsed + dt)
		return
	end

	self.Seconds = F(self.Seconds + dt)
	if self.Seconds >= C.BlackoutSeconds then self._peakAt = self._since end -- 정전 중이면 기억을 늘린다
	if not self._captured and day >= C.CaptureFromDay and self.Seconds >= C.BlackoutSeconds + C.CaptureGraceSeconds then
		self._captured = true
		self._captureDue = true
	end
end

local function restart(self)
	local remember = self._peakAt >= 0 and self._since - self._peakAt <= C.MemorySeconds
	self.Seconds = if remember then C.FaceSeconds else 0
	if not remember then self._peakAt = -1 end
	self._captured = false
	self._captureDue = false
	self._exemptUsed = 0
end

function GuardRoomLoiter:NoteOtherSpace() restart(self) end
function GuardRoomLoiter:NoteDutyDone() restart(self) end

-- 붙잡을 때가 되었으면 true를 한 번 돌려준다.
function GuardRoomLoiter:ConsumeCapture()
	if not self._captureDue then return false end
	self._captureDue = false
	return true
end

-- 붙잡지 못했다(다른 연출 중) — 다음 판단으로 미룬다.
function GuardRoomLoiter:DeferCapture() self._captured = false end

return GuardRoomLoiter
