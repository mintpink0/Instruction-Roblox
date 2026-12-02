-- 델타 상수(유니티 Deltas). 값은 CoreData에서 온다.
local CoreData = require(script.Parent.CoreData)
return table.freeze(table.clone(CoreData.Deltas))
