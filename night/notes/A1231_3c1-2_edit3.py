# 일회용: 자국 고리를 비율대로 줄어드는 띠 네 개로 그린다(획은 두께가 고르지 않은 네모에서 틈이 남)
import io
f = "src/client/Controllers/MovedProps.luau"
s = io.open(f, encoding="utf-8", newline="").read()
crlf = "\r\n" in s
s = s.replace("\r\n", "\n")
i = s.index("	for i = 0, math.round((1 - MARK_FROM)"); j = s.index("	gui.Parent = p\n	p.Parent = folder\n", i)
s = s[:i] + """	local function fill(x, y, w, h, d) -- 가운데 자리와 크기(전체에 대한 비율)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5 + x, 0.5 + y)
		f.Size = UDim2.fromScale(w, h)
		f.BackgroundColor3 = mark.Color
		f.BackgroundTransparency = 1 - markAlpha(d) * mark.Alpha
		f.BorderSizePixel = 0
		f.Parent = gui
	end
	fill(0, 0, MARK_FROM, MARK_FROM, 0)
	for i = 1, math.round((1 - MARK_FROM) / MARK_STEP) do
		local inner = MARK_FROM + (i - 1) * MARK_STEP
		local d, thick = inner + MARK_STEP / 2, MARK_STEP / 2
		for _, side in { -1, 1 } do
			fill(0, side * d / 2, inner + MARK_STEP, thick, d)
			fill(side * d / 2, 0, thick, inner, d)
		end
	end
""" + s[j:]
io.open(f, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)
print("ok")
