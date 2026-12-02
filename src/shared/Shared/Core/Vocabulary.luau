-- 열거형 어휘. 값은 CoreData(유니티 덤프)에서 만든다. 번호는 유니티와 같다(0부터).
local CoreData = require(script.Parent.CoreData)
local V = {}
for enumName, entries in CoreData.Enums do
	local byName, byValue = {}, {}
	for _, e in entries do
		byName[e[1]] = e[2]
		byValue[e[2]] = e[1]
	end
	V[enumName] = table.freeze(byName)
	V[enumName .. "Name"] = table.freeze(byValue)
end

local wingOf, canonOf = {}, {}
for _, row in CoreData.Spaces.Wing do
	local s = V.SpaceId[row[1]]
	wingOf[s] = V.Wing[row[2]]
	canonOf[s] = V.SpaceId[row[3]]
end

local final = {}
for _, n in CoreData.Spaces.Final do
	table.insert(final, V.SpaceId[n])
end
V.FinalSpaces = table.freeze(final)

function V.WingOf(space)
	return wingOf[space] or V.Wing.Center
end

function V.Canonical(space)
	return canonOf[space] or space
end

return table.freeze(V)
