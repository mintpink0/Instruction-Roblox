# 일회용: 자국 고리를 유니티 Footprint 식으로 셈한다
import io
f = "src/client/Controllers/MovedProps.luau"
s = io.open(f, encoding="utf-8", newline="").read()
crlf = "\r\n" in s
s = s.replace("\r\n", "\n")
def r(a, b):
    global s
    assert s.count(a) == 1, a
    s = s.replace(a, b)
i = s.index("-- 유니티 Footprint 그림"); j = s.index("local MARK_PIXELS_PER_STUD")
s = s[:i] + """-- 유니티 Footprint 그림(가장자리가 번지고 테두리가 짙은 네모)을 겹치지 않는 고리로 흉내 낸다. 얼룩은 평균값으로만 넣는다.
local MARK_FROM, MARK_STEP, MARK_MOTTLE = 0.56, 0.04, 0.875
local function markAlpha(d) -- d = 가운데 0 → 가장자리 1
	return math.clamp(math.clamp((0.92 - d) / 0.12, 0, 1) * 0.6 + math.exp(-((d - 0.8) / 0.07) ^ 2) * 0.55, 0, 1) * MARK_MOTTLE
end
""" + s[j:]
r("	local inner = 0\n	for _, ring in MARK_RINGS do\n", "	for i = 0, math.round((1 - MARK_FROM) / MARK_STEP) do\n		local inner = MARK_FROM + (i - 1) * MARK_STEP -- 0번은 안쪽을 채우는 네모, 나머지는 고리\n")
r("		local clear = 1 - ring[2] * mark.Alpha\n		if inner == 0 then\n			f.Size = UDim2.fromScale(ring[1], ring[1])\n", "		local clear = 1 - markAlpha(if i == 0 then 0 else inner + MARK_STEP / 2) * mark.Alpha\n		if i == 0 then\n			f.Size = UDim2.fromScale(MARK_FROM, MARK_FROM)\n")
r("(ring[1] - inner) * math.min", "MARK_STEP * math.min")
r("		f.Parent = gui\n		inner = ring[1]\n", "		f.Parent = gui\n")
io.open(f, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)
print("ok")
