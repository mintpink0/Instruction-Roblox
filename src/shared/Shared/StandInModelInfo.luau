-- 자동 생성(tools/mob_model_info.py ← export/mob__manifest.json·GLB). 손으로 고치지 않는다.
-- Alias = 대역 이름 → ReplicatedStorage.StandInModels의 모델 이름. Center·Size = 프리팹 원점 기준 상자(stud, 앞 = -Z).
return table.freeze({
	Alias = table.freeze({
		["mob.blackman"] = "mob.blackman",
		["mob.blackman.glimpse"] = "mob.blackman",
		["mob.boy"] = "mob.boy",
		["mob.boy.stand"] = "mob.boy.stand",
		["mob.corpse"] = "mob.legs",
		["mob.duck"] = "mob.duck",
		["mob.dummy"] = "mob.dummy",
		["mob.dummy.stand"] = "mob.dummy.stand",
		["mob.finale"] = "mob.blackman",
		["mob.girl"] = "mob.girl",
		["mob.girl.stand"] = "mob.girl",
		["mob.legs"] = "mob.legs",
		["mob.tree"] = "mob.tree",
		["mob.windowman"] = "mob.duck",
	}),
	Box = table.freeze({
		["mob.blackman"] = { Center = Vector3.new(0, 2.981, -0.168), Size = Vector3.new(1.78, 5.963, 1.188) },
		["mob.boy"] = { Center = Vector3.new(0.011, 2.271, -0.717), Size = Vector3.new(1.542, 3.711, 2.356) },
		["mob.boy.stand"] = { Center = Vector3.new(0.02, 2.411, -0.046), Size = Vector3.new(1.651, 4.821, 1.014) },
		["mob.duck"] = { Center = Vector3.new(0.017, 3.304, -0.049), Size = Vector3.new(2.499, 6.607, 1.111) },
		["mob.dummy"] = { Center = Vector3.new(0.244, 2.195, -1.173), Size = Vector3.new(3.175, 4.389, 2.993) },
		["mob.dummy.stand"] = { Center = Vector3.new(0.023, 3.137, -0.17), Size = Vector3.new(2.269, 6.274, 1.454) },
		["mob.girl"] = { Center = Vector3.new(0.018, 2.321, -0.035), Size = Vector3.new(2.229, 4.643, 1.108) },
		["mob.legs"] = { Center = Vector3.new(-0.007, -0.504, -0.04), Size = Vector3.new(1.573, 5.894, 1.002) },
		["mob.tree"] = { Center = Vector3.new(0, 5, 0), Size = Vector3.new(6.312, 10, 4.042) },
	}),
})
