-- 생성 파일. 손으로 고치지 않는다. 만드는 곳: 유니티 저장소 Builds/RobloxTest/tools/nightduty_rbx_lure.cs(정본 ParadoxLure.cs · ToiletFlushCue.cs · RuleTargetsInstaller.cs).
-- 역설 문자가 가리키는 「점검」 미끼. At = 소품 메시의 가운데(stud), Pivot = 변기의 기준점(stud), 거리는 m.
return table.freeze({
	HoldSeconds = 2.5,
	Reach = 2,
	AimRadius = 0.08,
	DoneSeconds = 1.5,
	HoldText = "[E 길게] 점검",
	HoldingText = "점검 중… ",
	DoneText = "점검했습니다.",
	FlushRule = "110016",
	FlushFallbackSeconds = 8,
	FlushSoundUp = 0.4,
	ShelfRule = "110022",
	Shelf = { Mesh = "BookShelvingDouble", At = Vector3.new(40.7718, 9.20628, 84.21093) },
	Toilets = {
		{ Mesh = "ToiletC", At = Vector3.new(69.10001, 6.84241, 23.43396), Pivot = Vector3.new(69.1, 5.35714, 24.67857) },
		{ Mesh = "ToiletA", At = Vector3.new(65.52857, 6.98204, 23.43396), Pivot = Vector3.new(65.52857, 5.35714, 24.67857) },
		{ Mesh = "ToiletA", At = Vector3.new(61.95715, 6.98204, 23.43396), Pivot = Vector3.new(61.95714, 5.35714, 24.67857) },
		{ Mesh = "ToiletC", At = Vector3.new(58.38572, 6.84241, 23.43396), Pivot = Vector3.new(58.38572, 5.35714, 24.67857) },
	},
})
