local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 놀람 예산과 디렉터 강도 단계(유니티 SurpriseBudget · DirectorMoods). 시간은 디렉터의 실제 초.
local CoreData = require(Shared.CoreData)
local F32 = require(Shared.F32)
local RestartPolicy = require(Shared.RestartPolicy)
local Vocabulary = require(Shared.Vocabulary)

local E = CoreData.Encounter
local F = F32.r
local Mood = Vocabulary.DirectorMood

local GapAfter3, GapAfter4 = F(E.Budget.GapAfter3), F(E.Budget.GapAfter4)

local SurpriseBudget = {
	QuietMin = F(E.Budget.QuietMin),
	QuietMax = F(E.Budget.QuietMax),
}
SurpriseBudget.__index = SurpriseBudget

local function byDay(list, day) return list[math.clamp(day, 1, #list)] end

function SurpriseBudget.new(day)
	return setmetatable({
		_day = math.max(1, day),
		_used3 = 0, _used4 = 0, _used5 = 0,
		_last3 = -math.huge, _last4 = -math.huge,
		QuietUntil = -math.huge,
	}, SurpriseBudget)
end

function SurpriseBudget:Cap3() return byDay(E.Cap3ByDay, self._day) end
function SurpriseBudget:Cap4() return byDay(E.Cap4ByDay, self._day) end
function SurpriseBudget:Cap5(isCross) return byDay(if isCross then E.Cap5CrossByDay else E.Cap5ByDay, self._day) end

function SurpriseBudget:Usage()
	return ("3↑ %d/%d · 4↑ %d/%d · 5 %d"):format(self._used3, self:Cap3(), self._used4, self:Cap4(), self._used5)
end

-- 지금(now) 그 강도의 조우를 시작할 수 있는지. 반환: 가부, 사유.
function SurpriseBudget:CanStart(intensity, isCross, now)
	if now < self.QuietUntil then
		return false, ("조우 뒤 휴지 %d초"):format(math.floor(F(self.QuietUntil - now) + 0.5))
	end
	if intensity >= 5 and self._used5 >= self:Cap5(isCross) then return false, "강도 5 상한" end
	if intensity >= 4 then
		if self._used4 >= self:Cap4() then return false, "강도 4↑ 상한" end
		if F(now - self._last4) < GapAfter4 then return false, "강도 4↑ 간격" end
	end
	if intensity >= 3 then
		if self._used3 >= self:Cap3() then return false, "강도 3↑ 상한" end
		if F(now - self._last3) < GapAfter3 or F(now - self._last4) < GapAfter4 then return false, "강도 3↑ 간격" end
	end
	return true, ""
end

-- 조우가 대면을 시작했다.
function SurpriseBudget:Commit(intensity, now)
	if intensity >= 3 then
		self._used3 += 1
		self._last3 = now
	end
	if intensity >= 4 then
		self._used4 += 1
		self._last4 = now
	end
	if intensity >= 5 then self._used5 += 1 end
end

-- 조우가 끝났다 — 휴지를 건다.
function SurpriseBudget:EndEncounter(now, quietSeconds)
	self.QuietUntil = math.max(self.QuietUntil, F(now + quietSeconds))
end

-- ── 강도 단계 ───────────────────────────────────────────
local Moods = {}

function Moods.Of(highestSensory, restarts)
	if highestSensory >= E.MoodDangerFrom or restarts >= RestartPolicy.CalmFrom then return Mood.Danger end
	return if highestSensory >= E.MoodNormalFrom then Mood.Normal else Mood.Easy
end

function Moods.WindowScale(m) return F(E.Moods[m + 1].Window) end
function Moods.ForeshadowScale(m) return F(E.Moods[m + 1].Foreshadow) end
function Moods.FalseScale(m) return F(E.Moods[m + 1].False) end
function Moods.ExtraFakes(m) return E.Moods[m + 1].ExtraFakes end

SurpriseBudget.Moods = table.freeze(Moods)

return table.freeze(SurpriseBudget)
