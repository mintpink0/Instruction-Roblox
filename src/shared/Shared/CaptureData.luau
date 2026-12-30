-- 생성 파일. 손으로 고치지 않는다. 만드는 곳: 유니티 저장소 Builds/RobloxTest/tools/capture_payload.py(정본 CaptureDirector.cs).
return table.freeze({
	RiseSeconds = 2.5,
	RiseRepeatSeconds = 1.2,
	ShakeDegrees = 2.2,
	FadeSeconds = 0.6,
	CardMinSeconds = 1.5,
	CardAutoSeconds = 8,
	SilenceSeconds = 0.5,
	Canvas = Vector2.new(1920, 1080),
	DayText = "일차 · ",
	SignCheckpoint = "마지막 서명: ",
	SignNone = "마지막 서명: 없음 → 00:00",
	Hint = "아무 키나 눌러 계속",
	Texts = {
		Title = {Size = 56, At = Vector2.new(0.5, 0.22), Color = Color3.new(0.82, 0.82, 0.78)},
		Sources = {Size = 30, At = Vector2.new(0.5, 0.64), Color = Color3.new(0.78, 0.78, 0.74)},
		Sign = {Size = 28, At = Vector2.new(0.5, 0.8), Color = Color3.new(0.6, 0.62, 0.6)},
		Hint = {Size = 22, At = Vector2.new(0.5, 0.92), Color = Color3.new(0.45, 0.47, 0.47)},
	},
	Logo = {Offset = Vector2.new(0, -61), Size = Vector2.new(729, 253)},
})
