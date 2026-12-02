-- 유니티 float(32비트)를 흉내 낸다. 판정 경계 값이 float 반올림에 걸리는 곳에서만 쓴다.
local F32 = {}
function F32.r(x)
	return (string.unpack("<f", string.pack("<f", x)))
end
return F32
