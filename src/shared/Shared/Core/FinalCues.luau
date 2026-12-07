-- 새 수칙 판정기의 단서·기준점 계약(유니티 FinalCues, FinalJudges.cs 9~75줄). 연출·씬이 지키는 이름이다.
-- 단서는 JudgeSignal.Cue(...)로 시작하고 같은 ID의 JudgeSignal.CueEnd(...)로 끝난다. 기준점은 JudgeTarget ID다.
-- Core 순수 모듈 — 월드를 참조하지 않는다.
return table.freeze({
	-- 복도
	H1Object = "rule.H1.object",
	Footsteps = "cue.footsteps",
	Follow = "cue.follow", -- 104차: 따라오는 발소리 — 단서(조우 창)와 뒤돌아봄 한 번마다 보내는 단서
	FollowTurn = "cue.follow.turn",
	Voice = "cue.voice",
	-- 교실
	Chalk = "cue.chalk",
	Legs = "cue.legs",
	LegsTarget = "rule.C2.legs",
	BoyTarget = "rule.C2.boy",
	BoySeated = "cue.boy.seated",
	Bell = "cue.bell",
	BellStart = "cue.bell.start", -- 103차: 교실에 들어가면 곧 울리는 수업 종 — 울리는 동안(단서 길이) 제자리
	RedLight = "cue.redlight",
	PhantomDoor = "cue.phantomdoor",
	PhantomDoorZone = "classroom.phantomdoor",
	-- 과학실
	S1Center = "rule.S1.center",
	Glass = "cue.glass",
	ModelTarget = "rule.S3.model",
	HallFigureTarget = "rule.S5.figure",
	TapeZone = "science.tape",
	ScienceBlackout = "cue.blackout.science",
	ScienceDarkZone = "science.dark",
	HallEnd = "cue.hallend",
	-- 화장실
	Flush = "cue.flush",
	StallOccupied = "cue.stall.occupied",
	ToiletBlackout = "cue.blackout.toilet",
	GirlStall = "cue.girl.stall",
	GirlTarget = "rule.T4.girl",
	StallLit = "cue.stall.lit",
	MirrorTarget = "rule.T7.mirror",
	-- 도서관
	L1Shelf = "rule.L1.shelf",
	Pages = "cue.pages",
	YellowFace = "cue.yellowface",
	FaceTarget = "rule.L3.face",
	L4Box = "rule.L4.box",
	WindowKnock = "cue.windowknock",
	ManTarget = "rule.L5.man",
	WindowFaceTarget = "encounter.window.face", -- 85차: 수칙 판정이 아니라 「2초 응시하면 달아남」에만 쓴다
	-- 경비실
	CctvPerson = "cue.cctvperson",
	EmptyRoom = "cue.emptyroom",
	PhoneRing = "cue.phone.ring", -- 79차 K5: 경비실 전화가 울린다(끝 = 벨이 그침 또는 받음)
})
