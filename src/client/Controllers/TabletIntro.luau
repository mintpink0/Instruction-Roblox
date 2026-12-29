--[[
	TabletIntro — 1일차 태블릿 안내(내 화면). 정본: TabletIntroCallout.cs.
	밤이 열리면 태블릿을 확대해 든 채 시작하고, 확대되면 화면 판 오른쪽에 점·선·문구를 띄운다. 내리면 사라진다.
	언제 시작하고 끝나는지는 서버(TabletIntroHold)가 NightHud "night"의 intro(안내 번호)로 알린다. 그동안 밤 시계는 서버가 붙든다.
	여기서 먼저 내리면 그 번호의 안내는 바로 끝난다. 안내 중에는 ClientState.TabletIntro가 켜져 책상 손전등 안내를 가린다.
	TabletController가 매 프레임 Step을 부른다. 길이는 1920×1080 화면의 픽셀(TabletData.Intro)이다.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientState = require(ReplicatedStorage.Shared.ClientState)
local TabletData = require(ReplicatedStorage.Shared.TabletData)

local I = TabletData.Intro
local WHITE = Color3.new(1, 1, 1)
local TEXT_SCALE = TabletData.Layout.Body.FullWidth / TabletData.Layout.Body.Em / 0.626 -- 유니티 글자 크기 → BuilderSans TextSize(한글 폭 기준)

local TabletIntro = {}

local stage = "Done" -- Waiting(확대를 기다림) · Zooming · Showing · Done
local serial = nil -- 마지막으로 시작한 안내 번호
local gui, group, scale

local function text(value, size, bold, alpha, x, y)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.new(0, x, 0.5, y)
	label.Size = UDim2.fromOffset(600, size * 1.4)
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSans)
	label.TextSize = size * TEXT_SCALE
	label.TextColor3 = WHITE
	label.TextTransparency = 1 - alpha
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = value
	label.Parent = group
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "TabletIntro"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 21
	group = Instance.new("CanvasGroup")
	group.Name = "Callout"
	group.AnchorPoint = Vector2.new(0, 0.5)
	group.Size = UDim2.fromOffset(I.DotSize * 1.5 + I.LineLength + I.TextGap + 600, 240)
	group.BackgroundTransparency = 1
	group.GroupTransparency = 1
	scale = Instance.new("UIScale")
	scale.Parent = group

	-- 점의 가운데는 왼쪽에서 DotSize만큼 안쪽(CanvasGroup이 밖을 자르므로)
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(0, I.DotSize, 0.5, 0)
	local ring = I.DotSize * 3.5 / 32 -- RingSprite: 32칸 중 고리 3.5칸
	dot.Size = UDim2.fromOffset(I.DotSize - ring * 2, I.DotSize - ring * 2)
	dot.BackgroundColor3 = Color3.new(0.08, 0.08, 0.08)
	dot.BackgroundTransparency = 0.15
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = dot
	local stroke = Instance.new("UIStroke")
	stroke.Color = WHITE
	stroke.Thickness = ring
	stroke.Parent = dot
	dot.Parent = group

	local line = Instance.new("Frame")
	line.Name = "Line"
	line.AnchorPoint = Vector2.new(0, 0.5)
	line.Position = UDim2.new(0, I.DotSize * 1.5, 0.5, 0)
	line.Size = UDim2.fromOffset(I.LineLength, I.LineThickness)
	line.BackgroundColor3 = WHITE
	line.BorderSizePixel = 0
	line.Parent = group

	local x = I.DotSize * 1.5 + I.LineLength + I.TextGap
	text(I.Title, I.TitleSize, true, 1, x, 0)
	for i, value in I.Lines do
		text(value, I.LineSize, false, 0.85, x + 1, I.TitleSize * 0.5 + 8 + I.LineSize * 0.5 + (i - 1) * I.LineStep)
	end
	group.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function fade(target, seconds, dt)
	if not group then return end
	local step = dt / seconds
	group.GroupTransparency += math.clamp((1 - target) - group.GroupTransparency, -step, step)
	group.Visible = group.GroupTransparency < 0.999
end

-- 점을 화면 판 오른쪽 끝, 위에서 HeightFromTop 높이에 둔다.
local function place(plate)
	local camera = workspace.CurrentCamera
	local right, top, bottom = -math.huge, math.huge, -math.huge
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			local p = camera:WorldToViewportPoint((plate.CFrame * CFrame.new(plate.Size.X * sx, plate.Size.Y * sy, 0)).Position)
			right, top, bottom = math.max(right, p.X), math.min(top, p.Y), math.max(bottom, p.Y)
		end
	end
	local view = camera.ViewportSize
	scale.Scale = math.sqrt(view.X / 1920 * view.Y / 1080) -- CanvasScaler의 matchWidthOrHeight 0.5
	group.Position = UDim2.fromOffset(right + (I.DotGap - I.DotSize) * scale.Scale, top + (bottom - top) * I.HeightFromTop)
end

local function dismiss()
	stage = "Done"
	ClientState.Set("TabletIntro", false)
end

-- zoomWanted: 확대하려는 중(목표), zoomBlend: 확대 진행도 0~1, press: 확대 ↔ 든 상태.
function TabletIntro.Step(dt, night, shown, zoomWanted, zoomBlend, plate, press)
	if night.intro and night.intro ~= serial then
		serial = night.intro
		stage = "Waiting"
		ClientState.Set("TabletIntro", true)
	elseif stage ~= "Done" and night.intro ~= serial then
		dismiss() -- 서버가 끝냈다(시간 초과, 붙잡힘, 다른 날)
	end

	if stage == "Waiting" then
		if not shown then return end
		if zoomWanted then stage = "Zooming" else press() end
	elseif stage == "Zooming" then
		if not zoomWanted then
			dismiss() -- 확대가 끝나기 전에 내렸다
		elseif zoomBlend > 0.5 then
			if not gui then build() end
			stage = "Showing"
		end
	elseif stage == "Showing" and not zoomWanted then
		dismiss()
	end

	if stage == "Showing" then
		place(plate)
		fade(1, I.FadeIn, dt)
	else
		fade(0, I.FadeOut, dt)
	end
end

return TabletIntro
