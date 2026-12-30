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

	-- 몸 (유니티와 같은 크기. 11/17의 0.65배는 12/31에 되돌림)
	Height = m(1.95), -- 키 (≈7 stud)
	EyeHeight = m(1.70), -- 바닥에서 눈까지 (≈6.1 stud)
	BodyRadius = m(0.25), -- 충돌 원통 반지름 (씬 FPController 캡슐)
	MaxTorsoWidth = m(0.78), -- 보이는 몸통의 최대 폭 (≈2.8 stud, 기본 R15를 이 키로 키운 폭)
	StepHeight = m(0.3), -- 이 아래의 턱은 충돌 없이 넘는다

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
