-- 일차별 연출 구간 하한(유니티 DayFloor). 생존 수치는 올리지 않고 연출 구간에만 건다.
local CoreData = require(script.Parent.CoreData)
local D = CoreData.DayFloor
local DayFloor = {LastDay = D.LastDay}

function DayFloor.Of(day)
	if day < 1 then return 0 end
	return D.ByDay[math.min(day, D.LastDay)]
end

return table.freeze(DayFloor)
