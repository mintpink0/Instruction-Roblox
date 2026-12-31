-- 과학실 인체 모형의 자리 진행. 정본: 유니티 ModelProgress.cs.
-- 자리 0 북서 구석 → 1 테이프 안 → 2 동쪽 문 안쪽 구석 → 3 복도 끝(날짜 사슬 HallFigure가 맡아 ScienceModel은 쓰지 않는다).
local ModelProgress = {}

ModelProgress.HallSpot = 3

-- 그 밤의 시작 자리와 최대 자리. layout = 배치 구간(0~4).
function ModelProgress.Spots(day, layout, rushTonight)
	local byDay = if day <= 1 then 0 elseif day == 2 then 1 else 2
	local start = math.max(byDay, math.min(layout, 2))
	local max
	if rushTonight or layout >= 3 then
		max = ModelProgress.HallSpot
	elseif day <= 1 then
		max = start
	else
		max = math.min(start + 1, 2)
	end
	return start, math.max(max, start)
end

-- 과학실을 나갈 때 옮길 자리: 최대 전이면 한 칸 앞, 최대면 범위의 다른 자리 하나(roll로 고른다).
function ModelProgress.NextSpot(spot, start, max, roll)
	if max <= start then
		return spot
	end
	if spot < max then
		return math.max(start, spot + 1)
	end
	local pick = start + math.abs(roll) % (max - start)
	if pick >= spot then
		pick += 1
	end
	return math.min(pick, max)
end

return ModelProgress
