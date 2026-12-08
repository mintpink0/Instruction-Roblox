-- 근무 지시 정의(유니티 DutyCatalog). 문구·수치는 전부 CoreData.Duty(유니티 덤프)에서 온다.
-- 유니티에서 폐기한 지시 종류(CCTV 훑기·유도등·비품 확인)는 옮기지 않았다.
local CoreData = require(script.Parent.CoreData)
local NightClock = require(script.Parent.NightClock)
local F32 = require(script.Parent.F32)

local F = F32.r
local D = CoreData.Duty

local all, byId = {}, {}
for _, row in D.Items do
	local days = {}
	for _, day in row.Days do days[day] = true end
	local def = table.freeze({
		Id = row.Id, Kind = row.Kind, Space = row.Space, Axis = row.Axis,
		Order = row.Order, Done = row.Done, Missed = row.Missed, Seconds = row.Seconds, Target = row.Target,
		Days = table.freeze(days),
	})
	table.insert(all, def)
	byId[def.Id] = def
end
table.freeze(all)

local timed = {}
for _, id in D.TimedDuties do timed[id] = true end

local Catalog = {All = all, D = D, TimeLimitsEnabled = D.TimeLimitsEnabled}

function Catalog.Find(id) return byId[id] end
function Catalog.OnDay(def, day) return def.Days[day] == true end
function Catalog.DailyCap(day) return D.DailyCapByDay[math.clamp(day, 1, #D.DailyCapByDay)] end
function Catalog.GapFor(day) return D.GapByDay[math.clamp(day, 1, #D.GapByDay)] end

function Catalog.IsTimed(def)
	return def ~= nil and (def.Kind == "LogSign" or timed[def.Id] == true)
end

-- 실제로 거는 제한(초). 제한을 껐으면 다시 건 두 지시(전화·비상구)만.
function Catalog.EffectiveSeconds(def)
	if def == nil then return 0 end
	if Catalog.TimeLimitsEnabled then return def.Seconds end
	return if timed[def.Id] then def.Seconds else 0
end

function Catalog.TrustFor(def)
	if def == nil then return 0 end
	return if Catalog.IsTimed(def) then D.TrustTimed else D.TrustPlain
end

function Catalog.Clock(minute)
	local m = math.max(0, minute)
	return string.format("%02d:%02d", m // 60, m % 60)
end

function Catalog.DeadlineText(issuedMinute, seconds, day)
	local due = F(issuedMinute + F(F(seconds * NightClock.GameSecondsPerRealSecondFor(day)) / 60))
	return Catalog.Clock(math.ceil(F(due - F(0.0001)))) .. "까지"
end

-- 지시 문자 본문. 제한을 끈 기본에서는 근무일지(호출 2까지)와 비상구 신호만 마감 줄이 붙는다.
function Catalog.MessageText(def, day, issuedMinute)
	if def == nil then return "" end
	local text = def.Order
	if issuedMinute < 0 or Catalog.TimeLimitsEnabled then return text end
	if def.Kind == "LogSign" then return text .. "\n" .. Catalog.Clock(NightClock.Call2) .. "까지" end
	if def.Id == "130008" then return text .. "\n" .. Catalog.DeadlineText(issuedMinute, Catalog.EffectiveSeconds(def), day) end
	return text
end

function Catalog.DoneText(def, minute)
	if def == nil then return "" end
	return if minute >= 0 then def.Done .. " " .. Catalog.Clock(minute) else def.Done
end

function Catalog.MissedText(def)
	return if def then def.Missed else ""
end

return table.freeze(Catalog)
