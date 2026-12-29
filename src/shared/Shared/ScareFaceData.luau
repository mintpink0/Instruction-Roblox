-- 생성 파일(유니티 Builds/RobloxTest/tools/nightduty_rbx_scareface.cs). 손으로 고치지 않는다.
-- 놀람 얼굴(ScareFace.Measure, m): Center = 얼굴 가운데(머리 뼈 기준, 유니티 뼈 축) · Front = 가운데에서 앞면까지 · Height = 목 위 머리 높이. Fill = ScareFace.Fill.
return table.freeze({
	Fill = 0.98,
	Faces = table.freeze({
		["mob.boy.stand"] = table.freeze({ Center = table.freeze({ -0.00493, 0.11944, 0.00896 }), Front = 0.11095, Height = 0.2743 }),
		["mob.girl.stand"] = table.freeze({ Center = table.freeze({ 0.00073, 0.08033, -0.0085 }), Front = 0.11718, Height = 0.30718 }),
	}),
})
