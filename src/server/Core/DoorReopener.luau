-- 플레이어가 [E]로 닫은 문이 잠시 뒤 저절로 다시 열리는 때를 정한다(플레이어 한 명분). 정본: 유니티 DoorReopener.cs. 시간·거리는 MapData.DoorReopen.
-- 문은 무엇이든 키로 쓴다. 문 상태는 look(door)이 알려 준다: { Closed = 닫혀 있고 잠기지 않음, Distance = 수평 거리 m(모르면 nil), Seen = function() → 화면에 보임 }.
local DoorReopener = {}
DoorReopener.__index = DoorReopener

-- between(min, max) = 그 사이의 무작위 수
function DoorReopener.new(rules, between)
	return setmetatable({ _rules = rules, _between = between, _pending = {} }, DoorReopener)
end

-- 다시 열리는 문인지: 유니티 경로의 끝 이름이 Door로 시작(서랍·사물함·책장·화장실 칸은 아니다).
function DoorReopener.IsRoomDoor(unityPath)
	return string.find(string.match(unityPath or "", "([^/]*)$"), "^Door") ~= nil
end

function DoorReopener:Closed(door, now)
	self._pending[door] = { since = now, at = now + self._between(self._rules.MinDelay, self._rules.MaxDelay) }
end

function DoorReopener:Clear()
	self._pending = {}
end

function DoorReopener:Count()
	local n = 0
	for _ in self._pending do n += 1 end
	return n
end

-- 지금 열 문들. 밤이 아니거나 붙잡힌 동안은 부르지 않는다(기다림).
function DoorReopener:Tick(now, look)
	local opening = {}
	for door, p in self._pending do
		local s = look(door)
		if not s.Closed or now - p.since > self._rules.GiveUpSeconds then
			self._pending[door] = nil
			continue
		end
		if now < p.at or (s.Distance and s.Distance < self._rules.MinDistance) or s.Seen() then continue end
		self._pending[door] = nil
		table.insert(opening, door)
	end
	return opening
end

return DoorReopener
