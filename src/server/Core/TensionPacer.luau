local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 긴장 조절기(유니티 TensionPacer): 빠른 긴장도(Intensity) + 느린 압력(Pressure) → 축적·절정·해소·휴식.
-- 무엇을 내지 않을지만 정한다. 시각은 Tick의 누적 실제 초. float 연산은 F32로 맞춘다.
local CoreData = require(Shared.CoreData)
local F32 = require(Shared.F32)
local NightClock = require(Shared.NightClock)
local Vocabulary = require(Shared.Vocabulary)

local E = CoreData.Encounter
local F = F32.r
local State, Impulse, Phase = Vocabulary.PacerState, Vocabulary.PacerImpulse, Vocabulary.NightPhase

local P = {}
for k, v in E.Pacer do P[k] = F(v) end

local TensionPacer = {}
TensionPacer.__index = TensionPacer

local function byDay(list, day) return list[math.clamp(day, 1, #list)] end

function TensionPacer.FakeCap(day) return byDay(E.FakeCapByDay, day) end
function TensionPacer.RelaxMin(day) return F(byDay(E.RelaxMinByDay, day)) end
function TensionPacer.OrderQuiet(day) return F(byDay(E.OrderQuietByDay, day)) end

-- 사건 하나의 긴장도 몫. strength는 조우 강도(1~5).
function TensionPacer.AmountOf(kind, strength)
	if kind == Impulse.Confront then return F(E.ConfrontByStrength[math.clamp(strength, 1, 5)]) end
	return F(E.Impulse[kind + 1] or 0)
end

function TensionPacer.new(day)
	local self = setmetatable({_day = math.max(1, day), Now = 0, Floor = 0}, TensionPacer)
	self:Reset()
	return self
end

-- 재시작 — 긴장·압력·상태를 비운다(시각은 이어진다).
function TensionPacer:Reset()
	self.Intensity = 0
	self.Pressure = 0
	self.State = State.Quiet
	self._stateSince = self.Now
	self._lastImpulse = -math.huge
	self._lastOrder = -math.huge
	self._forcedRelaxUntil = -math.huge
	self._calendarRelax = false
end

function TensionPacer:InState() return F(self.Now - self._stateSince) end
function TensionPacer:SinceOrder() return F(self.Now - self._lastOrder) end

-- 뜨거운가 — 점검 지시를 미룬다.
function TensionPacer:IsHot()
	return self.State == State.Peak or self.State == State.Fade or self.Intensity >= P.HotAt
end

-- 잔잔한가 — 짧은 연속 지시를 허락한다.
function TensionPacer:IsCalm()
	local s = self.State
	return (s == State.BuildUp or s == State.Quiet or s == State.Relax) and self.Intensity < P.FadeTo
end

function TensionPacer:Impulse(kind, strength)
	self.Intensity = math.min(100, F(self.Intensity + TensionPacer.AmountOf(kind, strength or 0)))
	self._lastImpulse = self.Now
	if kind == Impulse.Order then self._lastOrder = self.Now end
end

function TensionPacer:_enter(nextState)
	if self.State == nextState then return end
	self.State = nextState
	self._stateSince = self.Now
end

function TensionPacer:_step(minute)
	if minute >= 0 and minute < NightClock.JudgingStart then return self:_enter(State.Quiet) end
	if minute >= NightClock.JudgingEnd then return self:_enter(State.AmbientOnly) end
	if minute >= 0 and NightClock.PhaseAt(minute) == Phase.Relax then
		self._calendarRelax = true
		return self:_enter(State.Relax)
	end
	if self._calendarRelax then
		-- 이완 구간이 끝났다(02:16) — 휴식의 최소 시간은 이미 채웠다.
		self._calendarRelax = false
		self:_enter(State.BuildUp)
	end
	if self.Pressure >= P.PressureLimit and self.State ~= State.Relax then
		self._forcedRelaxUntil = F(self.Now + P.ForcedRelaxSeconds)
		self.Pressure = P.PressureAfterRelax
		return self:_enter(State.Relax)
	end

	local s = self.State
	if s == State.Quiet or s == State.AmbientOnly then
		self:_enter(State.BuildUp)
		if self.Intensity >= P.PeakAt then self:_enter(State.Peak) end
	elseif s == State.BuildUp then
		if self.Intensity >= P.PeakAt then self:_enter(State.Peak) end
	elseif s == State.Peak then
		if self.Intensity < P.PeakAt then self:_enter(State.Fade) end
	elseif s == State.Fade then
		if self.Intensity >= P.PeakAt then
			self:_enter(State.Peak)
		elseif self.Intensity < P.FadeTo then
			self:_enter(State.Relax)
		end
	elseif s == State.Relax then
		local rested = self:InState() >= TensionPacer.RelaxMin(self._day) and self.Intensity < P.RelaxUntil and self.Now >= self._forcedRelaxUntil
		if rested or self:InState() >= math.max(P.RelaxMax, F(self._forcedRelaxUntil - self._stateSince)) then self:_enter(State.BuildUp) end
	end
end

-- minute = 밤 시계(모르면 음수 — 판정 구간으로 본다), dt = 실제 초.
function TensionPacer:Tick(minute, dt, inGuardRoom, highestSensory)
	if dt < 0 then dt = 0 end
	self.Now = F(self.Now + dt)

	self.Floor = math.max(0, math.min(P.FloorMax, F((highestSensory - 30) * 0.5)))
	if F(self.Now - self._lastImpulse) > P.Grace then
		self.Intensity = F(self.Intensity - F(F(P.Decay * (if inGuardRoom then P.GuardRoomDecayScale else 1)) * dt))
	end
	if self.Intensity < self.Floor then self.Intensity = self.Floor end
	if self.Intensity > 100 then self.Intensity = 100 end

	self.Pressure = F(self.Pressure + F((if self.Intensity > P.PressureFrom then P.PressureRise else -P.PressureFall) * dt))
	if self.Pressure < 0 then self.Pressure = 0 end
	if self.Pressure > 100 then self.Pressure = 100 end

	self:_step(minute)
end

-- 가짜 놀람을 지금 낼 수 있는가(일차 상한·1일차 조건은 디렉터가 본다). 반환: 가부, 이유.
function TensionPacer:AllowsFake()
	if self.State ~= State.BuildUp then return false, "조절기 " .. Vocabulary.PacerStateName[self.State] end
	if self.Intensity >= P.FakeRoomBelow then return false, "긴장도 " .. math.floor(self.Intensity) end
	if self:SinceOrder() < TensionPacer.OrderQuiet(self._day) then return false, "점검 지시 직후" end
	return true, ""
end

function TensionPacer:Describe()
	return ("%s I%d P%d%s"):format(Vocabulary.PacerStateName[self.State], math.floor(self.Intensity), math.floor(self.Pressure),
		if self.Floor > 0 then " 바닥" .. math.floor(self.Floor) else "")
end

return table.freeze(TensionPacer)
