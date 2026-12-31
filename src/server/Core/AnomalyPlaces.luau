-- 점검 이상 [옮김]이 옮겨 갈 자리. 정본: 유니티 InspectionAnomalies(S-1 회전 · PlantOddPlace · ChairOut · PoolIndex). 자리 자료는 AnomalyData(유니티 덤프).
-- 같은 날 같은 항목은 늘 같은 자리다(재시작도 같음). 판정과 무관하다.
local AnomalyData = require(script.Parent.AnomalyData)

local AnomalyPlaces = {}
AnomalyPlaces.__index = AnomalyPlaces

local Plant = { Desk = 0, Ceiling = 1, Wall = 2 }
AnomalyPlaces.Plant = Plant

-- random(n) = 0..n-1
function AnomalyPlaces.new(random)
	return setmetatable({ _random = random, _pool = {}, _plant = {} }, AnomalyPlaces)
end

function AnomalyPlaces:_index(day, key, count)
	local k = day .. "/" .. key
	if not self._pool[k] then self._pool[k] = self._random(count) end
	return self._pool[k]
end

-- 그날 화분 자리. 1일차는 가장 알아보기 쉬운 천장.
function AnomalyPlaces:PlantPlace(day)
	if not self._plant[day] then
		self._plant[day] = if day <= 1 then Plant.Ceiling else self._random(3)
	end
	return self._plant[day]
end

local function moveOf(pivot, to, turn)
	return CFrame.new(to) * CFrame.fromAxisAngle(turn.Axis.Unit, math.rad(turn.Degrees)) * CFrame.new(-pivot)
end

-- { Move = 원래 월드 자리에 왼쪽에서 곱할 CFrame, Rope = 끈(천장 화분만), Chair = 옮길 소품 번호(K-2만), Spin = 제자리에서 도는 { Pivot, Speed }(S-4만) }.
-- C-3은 { Mark = 소품이 사라진 바닥의 자국 }뿐이다. 옮김 연출이 없는 항목은 nil.
function AnomalyPlaces:Pick(itemId, day, band)
	local d = AnomalyData.Items[itemId]
	if not d then return nil end
	band = math.clamp(band, 1, 4)
	if d.Turn then
		return { Move = moveOf(d.Pivot, d.Turn[band].To, d.Turn[band]) }
	elseif d.Chairs then -- 둘 중 그날 하나(TurnOneChair)
		local i = self:_index(day, itemId .. ".chair", #d.Chairs) + 1
		local chair = d.Chairs[i]
		return { Move = moveOf(chair.Pivot, chair.Turn[band].To, chair.Turn[band]), Chair = i }
	elseif d.Place then -- 떨어짐·섬: 구간과 무관하게 한 자리
		return { Move = moveOf(d.Pivot, d.Place.To, d.Place) }
	elseif d.Falls then -- 쓰러짐: 트인 쪽 중 그날 하나(OpenSide)
		local fall = d.Falls[self:_index(day, itemId .. ".fall", #d.Falls) + 1]
		return { Move = moveOf(d.Pivot, fall.To, fall) }
	elseif d.Sides then -- 두 쪽 중 그날 하나, 각도는 구간대로(TiltOnWall · BenchOut)
		local turn = d.Sides[self:_index(day, itemId .. d.SideKey, #d.Sides) + 1][band]
		return { Move = moveOf(d.Pivot, turn.To, turn) }
	elseif d.Spin then
		return { Move = CFrame.identity, Spin = { Pivot = d.Pivot, Speed = d.Spin[band] } }
	elseif d.Mark then
		return { Mark = d.Mark }
	elseif d.Spots then
		local i = self:_index(day, itemId .. ".spot", #d.Spots + 1) -- 0 = 제자리에서 빠져나온 자리
		local spot = if i == 0 then d.Pulled[band] else d.Spots[i]
		return { Move = moveOf(d.Pivot, spot.To, spot) }
	end
	local place = self:PlantPlace(day)
	if place == Plant.Ceiling then
		return { Move = moveOf(d.Pivot, d.Ceiling.To, d.Ceiling), Rope = d.Rope }
	elseif place == Plant.Wall then
		return { Move = moveOf(d.Pivot, d.Wall.To, d.Wall) }
	end
	return { Move = moveOf(d.Pivot, d.Desks[self:_index(day, itemId .. ".desk", #d.Desks) + 1], d.DeskTurn[band]) }
end

return AnomalyPlaces
