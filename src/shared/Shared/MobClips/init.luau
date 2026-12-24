-- 생성 파일(유니티 Builds/RobloxTest/tools/mob_clips_payload.py ← nightduty_rbx_clips.cs). 손으로 고치지 않는다.
-- 대역 이름 → 클립 모듈 이름(이 모듈의 자식). NaturalSpeed = 걷기 클립이 제 속도일 때의 이동 속도(m/s), Thuds = 머리가 닿는 순간(초).
return {
	["mob.duck"] = { Loop = "mob_duck_loop", Walk = "mob_duck_walk", NaturalSpeed = 1.527515 },
	["mob.windowman"] = { Loop = "mob_duck_loop", Walk = "mob_duck_walk", NaturalSpeed = 1.527515 },
	["mob.boy"] = { Bang = "mob_boy_bang", Thuds = {.233333,.6,.933334,1.133334,1.533333,1.866666} },
	["mob.boy.stand"] = { Loop = "mob_boy_stand_loop", Walk = "mob_boy_stand_walk", NaturalSpeed = 1.035058 },
	["mob.girl"] = { Loop = "mob_girl_loop", NaturalSpeed = .279028 },
	["mob.girl.stand"] = { Loop = "mob_girl_stand_loop", Walk = "mob_girl_stand_walk", NaturalSpeed = .941823 },
	["mob.blackman.glimpse"] = { Walk = "mob_blackman_glimpse_walk", NaturalSpeed = .936868 },
	["mob.tree"] = { Loop = "mob_tree_loop" },
}
