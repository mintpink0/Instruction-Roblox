--[[
	PlayerRules — 플레이어 몸·이동·시점 규칙.
	정본(유니티): PlayerBodyRules.cs, FPController.cs (씬 값 걷기 2 / 달리기 5 m/s).
	단위 환산: 1 stud = 0.28 m.
]]

local STUDS_PER_METER = 1 / 0.28
local function m(meters)
	return meters * STUDS_PER_METER
end

return {
	StudsPerMeter = STUDS_PER_METER,
	Meters = m,

	-- 몸 (11/17 플레이테스트: 유니티 키의 0.65배로 줄임)
	BodyScale = 0.65,
	Height = m(1.95) * 0.65, -- 키 (≈4.5 stud)
	EyeHeight = m(1.70) * 0.65, -- 바닥에서 눈까지 (≈3.9 stud)

	-- 이동
	WalkSpeed = m(2), -- ≈7.1 stud/s
	RunSpeed = m(5), -- ≈17.9 stud/s
	TabletZoomSpeed = m(0.5), -- 태블릿 확대 중 (≈1.8 stud/s)
	RunKey = Enum.KeyCode.LeftShift,

	-- 시점
	PitchMin = -85,
	PitchMax = 85,
	-- 유니티 감도(80×10×deltaTime)는 프레임 의존이라 그대로 옮기지 않는다.
	-- Roblox 마우스 델타(픽셀) 1당 회전 각도. 사용자 감도 설정이 이미 곱해져 들어온다.
	LookDegreesPerPixel = 0.3,
}
