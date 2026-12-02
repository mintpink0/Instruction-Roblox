-- 밤 시계 표(유니티 NightClock). 시각은 근무 시작부터의 게임 분. float 연산은 F32로 맞춘다.
local CoreData = require(script.Parent.CoreData)
local F32 = require(script.Parent.F32)
local Vocabulary = require(script.Parent.Vocabulary)

local C = CoreData.NightClock
local F = F32.r
local Phase = Vocabulary.NightPhase

local NightClock = {
	RealSecondsPerNight = F(C.RealSecondsPerNight),
	NightMinutes = C.NightMinutes,
	JudgingStart = C.JudgingStart,
	Call1 = C.Call1,
	RelaxStart = C.RelaxStart,
	Call2 = C.Call2,
	SlotCStart = C.SlotCStart,
	JudgingEnd = C.JudgingEnd,
	ShiftEnd = C.ShiftEnd,
	HourMarks = C.HourMarks,
}

local function gameSeconds(realSecondsPerNight)
	return F(F(C.NightMinutes * 60) / realSecondsPerNight)
end

NightClock.GameSecondsPerRealSecond = gameSeconds(NightClock.RealSecondsPerNight)

function NightClock.RealSecondsPerNightFor(day)
	if day <= 1 then return 900 end
	if day == 2 then return 750 end
	return NightClock.RealSecondsPerNight
end

function NightClock.GameSecondsPerRealSecondFor(day)
	return gameSeconds(NightClock.RealSecondsPerNightFor(day))
end

function NightClock.Clock(minute)
	local m = math.max(0, math.floor(minute))
	return string.format("%02d:%02d", m // 60, m % 60)
end

function NightClock.PhaseAt(minute)
	if minute < C.JudgingStart then return Phase.Arrival end
	if minute < C.Call1 then return Phase.LowTension end
	if minute < C.RelaxStart then return Phase.SlotA end
	if minute < C.Call2 then return Phase.Relax end
	if minute < C.SlotCStart then return Phase.SlotB end
	if minute < C.JudgingEnd then return Phase.SlotC end
	if minute < C.ShiftEnd then return Phase.Wrap end
	return Phase.Ended
end

function NightClock.IsJudging(minute)
	local p = NightClock.PhaseAt(minute)
	return p == Phase.LowTension or p == Phase.SlotA or p == Phase.SlotB or p == Phase.SlotC
end

function NightClock.CanStartEncounter(minute)
	local p = NightClock.PhaseAt(minute)
	return p == Phase.SlotA or p == Phase.SlotB or p == Phase.SlotC
end

function NightClock.CanSignCheckpoint(minute)
	return NightClock.PhaseAt(minute) == Phase.Relax
end

-- day를 주면 그날 배속, 안 주면 3일차부터의 배속.
function NightClock.RealSecondsAt(minute, day)
	local gs = if day then NightClock.GameSecondsPerRealSecondFor(day) else NightClock.GameSecondsPerRealSecond
	return F(F(minute * 60) / gs)
end

function NightClock.MinuteAtRealSeconds(realSeconds, day)
	local gs = if day then NightClock.GameSecondsPerRealSecondFor(day) else NightClock.GameSecondsPerRealSecond
	return F(F(realSeconds * gs) / 60)
end

return table.freeze(NightClock)
