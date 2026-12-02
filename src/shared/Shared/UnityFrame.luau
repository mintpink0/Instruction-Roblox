--[[
	UnityFrame — Roblox 월드(stud, 배치 좌표) ↔ 유니티 월드(미터) 변환. 이 변환은 여기 한 곳에만 둔다.
	센서가 Core 신호를 만들 때만 부른다. Core·골든 테스트는 미터 기준 그대로.

	정본(포팅 계획 §0, 변경기록 좌표): 유니티 (x,y,z) m → 내보내기 (−x, y, z)/0.28 stud → 배치 = 내보내기 + (77, 0, −103).
	검증(2026-12-03): 유니티 ShiftEndPhone (31.292, 2.110, 47.475) m ↔ MapData (−34.757, 7.536, 66.554) stud. 오프셋 필요.

	방향: x만 뒤집는 거울이라 방향 벡터는 (−x, y, z). 유니티 yaw(eulerAngles.y)는 +Z가 0°, +X가 90°.
	  Roblox look (0,0,1)=유니티 북쪽 0° · (−1,0,0)=동쪽 90° · (0,0,−1)=남쪽 180° · (1,0,0)=서쪽 270°.
	glTF 가져오기의 Y축 180° 회전은 메시 조각 배치에만 쓰였고 월드 방향 벡터와는 무관하다.
]]

local OFFSET_X, OFFSET_Z = 77, -103
local M_PER_STUD = 0.28

local UnityFrame = {}
UnityFrame.MetersPerStud = M_PER_STUD

function UnityFrame.ToMeters(studs)
	return studs * M_PER_STUD
end

function UnityFrame.ToStuds(meters)
	return meters / M_PER_STUD
end

-- Roblox 월드 점(stud) → 유니티 월드 점(m)
function UnityFrame.PointToUnity(p)
	return Vector3.new(-(p.X - OFFSET_X) * M_PER_STUD, p.Y * M_PER_STUD, (p.Z - OFFSET_Z) * M_PER_STUD)
end

-- 유니티 월드 점(m) → Roblox 월드 점(stud)
function UnityFrame.PointToRoblox(v)
	return Vector3.new(OFFSET_X - v.X / M_PER_STUD, v.Y / M_PER_STUD, v.Z / M_PER_STUD + OFFSET_Z)
end

-- 방향 벡터(길이 보존). 거울이라 역도 같다.
function UnityFrame.DirToUnity(d)
	return Vector3.new(-d.X, d.Y, d.Z)
end

UnityFrame.DirToRoblox = UnityFrame.DirToUnity

-- Roblox 수평 방향 → 유니티 eulerAngles.y(도, 0 이상 360 미만)
function UnityFrame.YawDegrees(look)
	local y = math.deg(math.atan2(-look.X, look.Z))
	if y < 0 then
		y += 360
	end
	if y >= 360 then
		y -= 360
	end
	return y
end

-- 위 방향이 +인 올려다본 각도(도). 유니티 Mathf.Asin(forward.y)와 같다.
function UnityFrame.PitchDegrees(look)
	return math.deg(math.asin(math.clamp(look.Unit.Y, -1, 1)))
end

-- 두 방향 사이 각도(도). 유니티 Vector3.Angle과 같다.
function UnityFrame.AngleDegrees(a, b)
	local d = a.Magnitude * b.Magnitude
	if d < 1e-15 then
		return 0
	end
	return math.deg(math.acos(math.clamp(a:Dot(b) / d, -1, 1)))
end

return UnityFrame
