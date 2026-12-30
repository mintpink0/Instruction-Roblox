from pathlib import Path
p=Path("src/client/Controllers/ResultController.luau")
t=p.read_text(encoding="utf-8")
def r(a,b):
    global t
    assert t.count(a)==1,a
    t=t.replace(a,b)
r('''-- TMP의 자동 크기: 칸에 들어갈 때까지 줄인다.
local function autoSize(label, min, max)
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize, limit.MaxTextSize = min, max
	limit.Parent = label
end
''','''-- 글자 크기 한계는 UIScale을 따르지 않고 화면 픽셀로 먹어서(Play에서 확인) 배율을 곱해 둔다.
local function applyLimit(limit)
	limit.MaxTextSize = math.max(1, math.round(limit:GetAttribute("Max") * scale.Scale))
	limit.MinTextSize = math.clamp(math.round(limit:GetAttribute("Min") * scale.Scale), 1, limit.MaxTextSize)
end

-- TMP의 자동 크기: 칸에 들어갈 때까지 줄인다.
local function autoSize(label, min, max)
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit:SetAttribute("Min", min)
	limit:SetAttribute("Max", max)
	applyLimit(limit)
	limit.Parent = label
end
''')
r('''	canvas.Size = UDim2.fromScale(1 / k, 1 / k)
''','''	canvas.Size = UDim2.fromScale(1 / k, 1 / k)
	for _, d in doc:GetDescendants() do
		if d:IsA("UITextSizeConstraint") then applyLimit(d) end
	end
''')
p.write_text(t,encoding="utf-8",newline="\n")
