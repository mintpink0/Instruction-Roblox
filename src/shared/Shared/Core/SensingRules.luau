-- 판정 공통 정의(유니티 SensingRules). 센서가 숫자를 각자 들고 있지 않게 여기 한 곳에 둔다.
-- float 연산은 F32로 맞춘다. 점은 Vector3(X·Y·Z)로 받는다.
local CoreData = require(script.Parent.CoreData)
local F32 = require(script.Parent.F32)

local F = F32.r
local SR = {}
for k, v in CoreData.Sensing do SR[k] = F(v) end

local EPS_SQ = F(1e-6)
local DEG = F(57.29578)

function SR.GazeViewportY(tabletRaised)
	return if tabletRaised then SR.TabletGazeViewportY else SR.NormalGazeViewportY
end

local function sqrMag(x, y, z)
	return F(F(F(x * x) + F(y * y)) + F(z * z))
end

local function angle(f, tx, ty, tz)
	local fx, fy, fz = f.X, f.Y, f.Z
	local num = F(math.sqrt(F(sqrMag(fx, fy, fz) * sqrMag(tx, ty, tz))))
	if num < 1e-15 then return 0 end
	local dot = F(F(F(fx * tx) + F(fy * ty)) + F(fz * tz))
	local c = math.clamp(F(dot / num), -1, 1)
	return F(F(math.acos(c)) * DEG)
end

-- 두 방향의 각도(도, 유니티 Vector3.Angle).
function SR.Angle(a, b)
	return angle(a, b.X, b.Y, b.Z)
end

function SR.InCone(origin, forward, point, halfAngle)
	local tx, ty, tz = F(point.X - origin.X), F(point.Y - origin.Y), F(point.Z - origin.Z)
	if sqrMag(tx, ty, tz) < EPS_SQ then return true end
	return angle(forward, tx, ty, tz) <= halfAngle
end

function SR.InBeam(lightPos, lightForward, point, range)
	range = range or SR.BeamRange
	local tx, ty, tz = F(point.X - lightPos.X), F(point.Y - lightPos.Y), F(point.Z - lightPos.Z)
	return sqrMag(tx, ty, tz) <= F(range * range) and SR.InCone(lightPos, lightForward, point, SR.BeamConeDegrees)
end

function SR.HorizontalDistance(a, b)
	local dx, dz = F(a.X - b.X), F(a.Z - b.Z)
	return F(math.sqrt(F(F(dx * dx) + F(dz * dz))))
end

function SR.IsStill(anchor, now)
	return SR.HorizontalDistance(anchor, now) <= SR.StillRadius
end

return table.freeze(SR)
