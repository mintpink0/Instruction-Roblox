-- 임시 대역의 모양(유니티 StandInFactory의 프리팹 없는 대역 치수, m). 모델을 옮기면 클라이언트 모양만 바꾼다.
-- Size = 몸을 감싸는 상자 · CenterY = 발(천장 다리는 천장) 기준 상자 중심 · AimY = 판정 기준점 높이
-- Gaze = 몸 크기 응시 상자를 갖는 대역(StandInFactory.NeedsGazeCollider). 나머지는 기준점(AimY)만.
local function shape(w, h, d, centerY, gaze, color)
	return table.freeze({ Size = Vector3.new(w, h, d), CenterY = centerY, AimY = centerY + h / 2 - 0.15, Gaze = gaze, Color = color })
end

local DARK = Color3.fromRGB(38, 36, 36)
local YELLOW = Color3.fromRGB(191, 158, 31)

local function human(height, radius, gaze)
	return shape(radius * 2, height, radius * 2, height / 2, gaze, DARK)
end

local shapes = {
	["mob.boy"] = human(1.35, 0.18, true),
	["mob.girl"] = human(1.3, 0.17, true),
	["mob.dummy"] = human(1.7, 0.22, false),
	["mob.dummy.stand"] = human(1.7, 0.22, false),
	["mob.duck"] = shape(0.45, 0.5, 0.3, 1.55, false, YELLOW),
	["mob.windowman"] = shape(0.45, 0.5, 0.3, 1.55, true, YELLOW),
	["mob.tree"] = shape(0.9, 2.9, 0.9, 1.45, false, DARK),
	["mob.legs"] = shape(0.32, 1.2, 0.12, -0.6, true, DARK),
	["mob.corpse"] = shape(1.7, 0.35, 0.5, 0.175, false, DARK), -- 천장에서 떨어뜨린다(CorpseScene)
	["mob.boy.stand"] = human(1.35, 0.18, false), -- 교탁 옆에 선 사람(CorpseScene)
	["prop.phantomdoor"] = shape(1, 2.1, 0.08, 1.05, false, DARK),
}
local fallback = human(1.7, 0.22, false)

local StandInShapes = {}

function StandInShapes.Of(standIn)
	return shapes[standIn] or fallback
end

return table.freeze(StandInShapes)
