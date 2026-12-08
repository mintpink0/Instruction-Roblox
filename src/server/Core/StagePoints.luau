-- 고정 연출 자리(유니티 StagePoints). 자리는 유니티 m 좌표. 맵 지형이라 플레이어와 무관하게 한 벌이다.
-- 구동기(NightService)가 씬 자리를 적고, 긴장 디렉터는 대본의 StageAnchor가 등록돼 있으면 플레이어 기준 자리 대신 쓴다.
-- 등록이 없으면 플레이어 기준 자리로 돌아간다.
local points = {}

local StagePoints = {}

function StagePoints.Set(id, point)
	if id == nil or id == "" then return end
	points[id] = point
end

function StagePoints.Remove(id)
	if id == nil or id == "" then return end
	points[id] = nil
end

-- 그 ID의 자리(없으면 nil).
function StagePoints.TryGet(id)
	if id == nil or id == "" then return nil end
	return points[id]
end

function StagePoints.Clear()
	table.clear(points)
end

return table.freeze(StagePoints)
