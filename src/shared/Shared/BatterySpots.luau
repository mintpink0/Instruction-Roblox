--[[
	BatterySpots — 배터리가 놓이는 칸의 자리(stud). 서버(BatteryStashService)의 검증과 클라이언트(BatteryStashController)의 겉모습이 같은 값을 쓴다.
	정본: BatteryStash.cs. 칸 목록·무게·자리는 MapData.BatteryCaches(유니티 BatteryStash.Collect·Place 덤프) — Open이 아닌 칸은 Openables의 문 모델과 UnityPath로 잇는다.
]]

local MapData = require(script.Parent.MapData)

local M = 1 / 0.28
local CLASSROOM_TABLE = "교탁(서랍) 1-3/TeacherTable" -- 유니티가 근무 중에 세우는 교탁. 맵에서는 DutyDrawer 속성이 붙은 모델
local BODIES = { "_Locker_", "Bookcase", "BookShelving", "LibraryTable", "TeacherTable" } -- 칸의 몸통 메시 이름
local BODY_REACH = 0.1

local BatterySpots = {}

BatterySpots.Reach = 2.1 * M -- 눈에서 배터리까지(BatteryStash.Reach)

local byId, models = {}, {}
for _, cache in MapData.BatteryCaches do byId[cache.Id] = cache end

-- 칸 정보(MapData). 없는 ID면 nil.
function BatterySpots.Cache(id) return byId[id] end

-- 칸의 문 모델. 열린 선반이거나 스트리밍 전이면 nil.
function BatterySpots.Model(id)
	local known = models[id]
	if known and known:IsDescendantOf(workspace) then return known end
	models[id] = nil
	local map = workspace:FindFirstChild("RobloxTest_Map")
	local openables = map and map:FindFirstChild("Openables")
	if not openables or byId[id].Open then return nil end
	local classroom = string.find(id, CLASSROOM_TABLE, 1, true) ~= nil
	for _, model in openables:GetChildren() do
		if model:GetAttribute("Kind") == "Storage" and (if classroom then model:GetAttribute("DutyDrawer") else model:GetAttribute("UnityPath") == id) then
			models[id] = model
			return model
		end
	end
	return nil
end

function BatterySpots.IsOpen(id)
	if byId[id].Open then return true end
	local model = BatterySpots.Model(id)
	return model ~= nil and model:GetAttribute("IsOpen") == true
end

-- 지금 배터리 자리. Y축이 배터리 꼭지 쪽이다. 서랍은 서랍째 따라 나온다(사물함·수납장은 몸통에 있어 그대로).
function BatterySpots.CFrameOf(id)
	local cache = byId[id]
	local side = Vector3.yAxis:Cross(cache.Axis).Unit
	local closed = CFrame.fromMatrix(cache.Position, side, cache.Axis)
	local model = BatterySpots.Model(id)
	if model then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part:GetAttribute("Motion") == "Slide" then
				return part.CFrame * part:GetAttribute("ClosedCFrame"):Inverse() * closed
			end
		end
	end
	return closed
end

-- 칸 자기 몸(문 모델·몸통 메시). 시선 검사에서 뺀다 — 메시 충돌이 덩어리라 열린 칸 속도 막힌다.
function BatterySpots.OwnBody(id)
	local own = { BatterySpots.Model(id) }
	for _, part in workspace:GetPartBoundsInRadius(byId[id].Position, BODY_REACH) do
		for _, name in BODIES do
			if string.find(part.Name, name, 1, true) then
				table.insert(own, part)
				break
			end
		end
	end
	return own
end

return table.freeze(BatterySpots)
