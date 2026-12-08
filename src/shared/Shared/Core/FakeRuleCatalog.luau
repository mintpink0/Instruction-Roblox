-- 가짜 수칙(유니티 FakeRuleCatalog). 판정·축이 없는 표시 전용 줄. 문구·줄 수는 CoreData.Fake(유니티 덤프).
-- 유니티의 정적 RunOffset·SlotOffset은 플레이어마다 다르므로 인자로 받는다. k와 돌려주는 자리는 유니티처럼 0부터.
local CoreData = require(script.Parent.CoreData)

local D = CoreData.Fake
local Catalog = {Lines = D.Lines}

function Catalog.CountFor(day)
	local n = D.CountByDay[day]
	if n == nil or #D.Lines == 0 then return 0 end
	return math.min(n, #D.Lines)
end

local function indexFor(day, k, runOffset)
	if k < 0 or k >= Catalog.CountFor(day) then return nil end
	return (runOffset % #D.Lines + (day - D.FirstDay) * D.PerDay + k) % #D.Lines + 1
end

function Catalog.ForDay(day, k, runOffset)
	local i = indexFor(day, k, runOffset)
	return i and D.Lines[i] or nil
end

function Catalog.IdForDay(day, k, runOffset)
	local i = indexFor(day, k, runOffset)
	return i and D.Ids[i] or nil
end

-- 태블릿 목록에서 k번째 가짜 줄을 끼울 자리(0 = 맨 앞).
function Catalog.SlotFor(day, cardCount, k, slotOffset)
	if cardCount <= 1 then return 0 end
	local off = slotOffset % 997
	if k <= 0 then return (day * 3 + 1 + off) % cardCount end
	local prev = Catalog.SlotFor(day, cardCount - 1, k - 1, slotOffset)
	local step = 2 + off % math.max(1, cardCount - 3)
	return (prev + step) % cardCount
end

return table.freeze(Catalog)
