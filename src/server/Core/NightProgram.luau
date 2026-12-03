local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 그날 밤의 편성(유니티 NightProgram · SlotEncounter). 덱(수칙 순서) + 조우 슬롯 + 겹침 조우 + 고정 편성의 순서·창.
-- 편성 설명 문자열(Report)은 디버그용이라 옮기지 않았다.
local CoreData = require(Shared.CoreData)
local RestartPolicy = require(Shared.RestartPolicy)

local EncounterSlot = table.freeze({A = 0, B = 1, C = 2, D = 3, E = 4, F = 5})

local NightProgram = {EncounterSlot = EncounterSlot}
NightProgram.__index = NightProgram

-- 조우 슬롯 한 칸.
function NightProgram.SlotEncounter(slot, encounter, reserved)
	return {Slot = slot, Encounter = encounter, Reserved = reserved}
end

-- n개 조우의 창(A·B·C). DT 표(1~4개)에 없는 수는 옛 규칙. 반환은 0부터의 슬롯 번호 목록(1부터 인덱싱).
function NightProgram.SplitWindows(n)
	if n <= 0 then return {} end
	local row = CoreData.Program.Windows[n]
	if row then return table.clone(row) end
	local list = {}
	local c = if n >= 6 then 2 else 1
	local rest = n - c
	local a = (rest + 1) // 2
	for _ = 1, a do table.insert(list, EncounterSlot.A) end
	for _ = 1, rest - a do table.insert(list, EncounterSlot.B) end
	for _ = 1, c do table.insert(list, EncounterSlot.C) end
	return list
end

function NightProgram.new(day, slots, deck, extras, sequence, windows, standing)
	return setmetatable({
		Day = day,
		Slots = slots and table.clone(slots) or {},
		Deck = deck and table.clone(deck) or {},
		Extras = extras and table.clone(extras) or {},
		Sequence = sequence and table.clone(sequence) or {},
		Windows = windows and table.clone(windows) or {},
		Standing = standing and table.clone(standing) or {},
	}, NightProgram)
end

function NightProgram.Empty(day) return NightProgram.new(day) end

function NightProgram:WithDeck(deck)
	return NightProgram.new(self.Day, self.Slots, deck, self.Extras, self.Sequence, self.Windows, self.Standing)
end

function NightProgram:Sequential() return #self.Sequence > 0 end

function NightProgram:WindowOf(encounterId)
	local at = table.find(self.Sequence, encounterId)
	return if at and at <= #self.Windows then self.Windows[at] else EncounterSlot.A
end

function NightProgram:Has(ruleId)
	for _, r in self.Deck do
		if r.Id == ruleId then return true end
	end
	return false
end

function NightProgram:IsStanding(encounterId)
	return encounterId ~= nil and table.find(self.Standing, encounterId) ~= nil
end

function NightProgram:HasEncounter(encounterId)
	for _, s in self.Slots do
		if s.Encounter.Id == encounterId then return true end
	end
	for _, e in self.Extras do
		if e.Id == encounterId then return true end
	end
	return false
end

function NightProgram:At(slot)
	for _, s in self.Slots do
		if s.Slot == slot then return s end
	end
	return nil
end

-- C 창은 재시작이 잦으면 닫힌다.
function NightProgram.SlotActive(slot, restarts)
	return slot ~= EncounterSlot.C or RestartPolicy.SlotCAllowed(restarts)
end

return table.freeze(NightProgram)
