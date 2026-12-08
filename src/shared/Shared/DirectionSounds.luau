-- 연출 소리 표(유니티 DirectionSoundTableSO). 키 = 「<조우·수칙 ID>.<단계>」(예: 120002.confront · 110002.cue · fake.locker.rattle).
-- 아직 올린 소리가 없다 — 올리면 [키] = {Id = "rbxassetid://…", Volume = 1}로 채운다. 코드에 에셋 ID를 직접 쓰지 않는다.
-- 유니티 표의 옛 코드 키(E.BoySeated.confront · H2.cue)는 올릴 때 ID 키로 바꿔 넣는다(C3.cue·C4.cue는 코드가 그 이름을 그대로 부른다).
local entries = {}

local DirectionSounds = {}

-- 정확한 이름이 없으면 「*.<단계>」 공통, 그것도 없으면 nil.
function DirectionSounds.Find(name)
	local e = entries[name]
	if e then
		return e
	end
	local stage = string.match(name, "%.[^%.]*$")
	return stage and entries["*" .. stage] or nil
end

-- 정확한 이름만(공통 키로 물러나지 않음 — 유니티 FindExact).
function DirectionSounds.FindExact(name)
	return entries[name]
end

return table.freeze(DirectionSounds)
