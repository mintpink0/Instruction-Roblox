-- H-4 쓰레기통을 걷어찰 방향과 빠르기. 정본: 유니티 TrashCanKick.OpenDirection · Kick. 길이는 m, 방향은 수평 단위 벡터. 판정과 무관하다.
local KickAim = {}

KickAim.MaxFree = 7

-- 15°마다 트인 거리(freeOf(방향))를 재어 「트인 거리 + 1.5 × 플레이어 반대쪽 정도」가 가장 큰 쪽. 플레이어 몸을 지나가는 방향은 뺀다.
function KickAim.Direction(away, toPlayer, freeOf)
	local playerDist = toPlayer.Magnitude
	local pDir = if playerDist > 0.01 then toPlayer / playerDist else -away
	local best, bestScore, bestFree = away, -math.huge, 0
	for a = 0, 345, 15 do
		local d = Vector3.new(math.sin(math.rad(a)), 0, math.cos(math.rad(a)))
		local free = math.min(KickAim.MaxFree, freeOf(d))
		local score = math.min(free, 6) + 1.5 * d:Dot(away)
		if d:Dot(pDir) > 0.92 and playerDist < free + 0.5 then score -= 4 end
		if score > bestScore then best, bestScore, bestFree = d, score, free end
	end
	return best, bestFree
end

function KickAim.Speed(free, kickSpeed) return math.clamp(free * 1.5, 4, kickSpeed) end

return KickAim
