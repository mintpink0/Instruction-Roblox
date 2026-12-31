-- 생성 파일(유니티 Builds/RobloxTest/tools/nightduty_rbx_anomaly.cs). 손으로 고치지 않는다.
-- 점검 이상 [옮김]의 자리(InspectionAnomalies). Pivot = 소품의 원래 기준점(stud), To = 옮긴 기준점, Axis·Degrees = 그 점 둘레의 회전. 구간 배열은 1~4.
return table.freeze({
	LiveTamper = true, -- DT 390009
	TamperMinDistance = 4, -- DT 390219(m)
	Items = {
		["135012"] = {
			Mesh = "Anatomical_Human_Torso", Pivot = Vector3.new(-115.2463, 10.79402, 49.52789),
			Turn = {
				{ To = Vector3.new(-115.2463, 10.79402, 49.52789), Axis = Vector3.new(0, 1, 0), Degrees = -19.99998 },
				{ To = Vector3.new(-115.2463, 10.79402, 49.52789), Axis = Vector3.new(0, 1, 0), Degrees = -45.00001 },
				{ To = Vector3.new(-115.2463, 10.79402, 49.52789), Axis = Vector3.new(0, 1, 0), Degrees = -100 },
				{ To = Vector3.new(-115.2463, 10.79402, 49.52789), Axis = Vector3.new(0, 1, 0), Degrees = -180 },
			},
		},
		["135007"] = {
			Mesh = "Plant02", Pivot = Vector3.new(-99.12858, 5.35714, 13.175),
			Ceiling = { To = Vector3.new(-88.39661, 16.99319, 19.48956), Axis = Vector3.new(-1, 0, 0), Degrees = -180 },
			Rope = { Center = Vector3.new(-88.214, 18.30041, 19.48956), Length = 2.61444, Diameter = 0.04286, Color = Color3.new(0.12, 0.1, 0.08) },
			Wall = { To = Vector3.new(-59.64285, 11.24597, 23.69927), Axis = Vector3.new(0, 0, -1), Degrees = -89.99999 },
			DeskTurn = { { Axis = Vector3.new(0, 1, 0), Degrees = -25 }, { Axis = Vector3.new(0, 1, 0), Degrees = -49.99999 }, { Axis = Vector3.new(0, 1, 0), Degrees = -75.00001 }, { Axis = Vector3.new(0, 1, 0), Degrees = -99.99999 }, },
			Desks = { -- 가까운 책상 3개를 뺀 나머지
				Vector3.new(-84.64454, 7.85714, 20.75917),
				Vector3.new(-87.85013, 7.85714, 26.57716),
				Vector3.new(-80.74419, 7.85714, 15.47993),
				Vector3.new(-84.56814, 7.85714, 26.62483),
				Vector3.new(-88.59946, 7.85714, 32.29128),
				Vector3.new(-76.77293, 7.85714, 15.36867),
				Vector3.new(-80.83343, 7.85714, 26.55318),
				Vector3.new(-76.62884, 7.85714, 20.4367),
				Vector3.new(-84.78417, 7.85714, 32.26683),
				Vector3.new(-73.23386, 7.85714, 15.3926),
				Vector3.new(-76.68732, 7.85714, 26.35179),
				Vector3.new(-80.68058, 7.85714, 32.4699),
				Vector3.new(-73.39729, 7.85714, 20.44928),
				Vector3.new(-73.05315, 7.85714, 26.37405),
				Vector3.new(-76.80473, 7.85714, 32.36121),
			},
		},
		["135022"] = {
			Mesh = "LibraryChair", Pivot = Vector3.new(41.91785, 5.225, 53.26786),
			Pulled = {
				{ To = Vector3.new(40.66785, 5.225, 53.26786), Axis = Vector3.new(0, 1, 0), Degrees = -175.0469 },
				{ To = Vector3.new(40.31071, 5.225, 53.26786), Axis = Vector3.new(0, 1, 0), Degrees = -174.8662 },
				{ To = Vector3.new(39.95356, 5.225, 53.26786), Axis = Vector3.new(0, 1, 0), Degrees = -174.6719 },
				{ To = Vector3.new(39.41785, 5.225, 53.26786), Axis = Vector3.new(0, 1, 0), Degrees = -174.3513 },
			},
			Spots = {
				{ To = Vector3.new(67, 5.35714, 42.71428), Axis = Vector3.new(0, -1.00001, 0), Degrees = -9.46219 },
				{ To = Vector3.new(67, 5.35714, 47), Axis = Vector3.new(0, -1, 0), Degrees = -22.61981 },
				{ To = Vector3.new(67, 5.35714, 51.28572), Axis = Vector3.new(0, -1, 0), Degrees = -33.69008 },
				{ To = Vector3.new(67, 5.35714, 55.57143), Axis = Vector3.new(0, -1, 0), Degrees = -42.51047 },
				{ To = Vector3.new(67, 5.35714, 59.85715), Axis = Vector3.new(0, -1, 0), Degrees = -49.39871 },
				{ To = Vector3.new(62.71429, 5.35714, 42.71428), Axis = Vector3.new(0, -1.00002, 0), Degrees = -7.59451 },
				{ To = Vector3.new(62.71429, 5.35714, 55.57143), Axis = Vector3.new(0, -1, 0), Degrees = -36.25384 },
				{ To = Vector3.new(62.71429, 5.35714, 59.85715), Axis = Vector3.new(0, -1, 0), Degrees = -43.02509 },
				{ To = Vector3.new(58.42857, 5.35714, 42.71428), Axis = Vector3.new(0, -1.00002, 0), Degrees = -6.34003 },
				{ To = Vector3.new(58.42857, 5.35714, 55.57143), Axis = Vector3.new(0, -1, 0), Degrees = -177.0643 },
				{ To = Vector3.new(58.42857, 5.35714, 59.85715), Axis = Vector3.new(0, -1, 0), Degrees = -168.4078 },
				{ To = Vector3.new(58.42857, 5.35714, 64.14287), Axis = Vector3.new(0, -1, 0), Degrees = -160.2531 },
				{ To = Vector3.new(54.14286, 5.35714, 42.71428), Axis = Vector3.new(0, -1, 0), Degrees = -173.0888 },
				{ To = Vector3.new(54.14286, 5.35714, 47), Axis = Vector3.new(0, -1, 0), Degrees = -180 },
				{ To = Vector3.new(54.14286, 5.35714, 51.28572), Axis = Vector3.new(0, 1, 0), Degrees = -173.0888 },
				{ To = Vector3.new(54.14286, 5.35714, 55.57143), Axis = Vector3.new(0, -1, 0), Degrees = -176.5318 },
				{ To = Vector3.new(54.14286, 5.35714, 59.85715), Axis = Vector3.new(0, -1, 0), Degrees = -166.373 },
				{ To = Vector3.new(54.14286, 5.35714, 64.14287), Axis = Vector3.new(0, -1, 0), Degrees = -157.0113 },
				{ To = Vector3.new(54.14286, 5.35714, 68.42858), Axis = Vector3.new(0, -1, 0), Degrees = -148.7816 },
				{ To = Vector3.new(54.14286, 5.35714, 77.00002), Axis = Vector3.new(0, -1, 0), Degrees = -164.878 },
				{ To = Vector3.new(49.85714, 5.35714, 47), Axis = Vector3.new(0, -1, 0), Degrees = -180 },
				{ To = Vector3.new(49.85714, 5.35714, 64.14287), Axis = Vector3.new(0, -1, 0), Degrees = -152.5924 },
				{ To = Vector3.new(45.57143, 5.35714, 64.14287), Axis = Vector3.new(0, -1, 0), Degrees = -146.3099 },
				{ To = Vector3.new(45.57143, 5.35714, 77.00002), Axis = Vector3.new(0, -1, 0), Degrees = -159.452 },
				{ To = Vector3.new(45.57143, 5.35714, 81.28574), Axis = Vector3.new(0, -1, 0), Degrees = -150.3866 },
				{ To = Vector3.new(41.28572, 5.35714, 42.71428), Axis = Vector3.new(0, -1, 0), Degrees = -165.0686 },
				{ To = Vector3.new(41.28572, 5.35714, 64.14287), Axis = Vector3.new(0, -1, 0), Degrees = -136.9749 },
				{ To = Vector3.new(41.28572, 5.35714, 68.42858), Axis = Vector3.new(0, -1, 0), Degrees = -126.8699 },
				{ To = Vector3.new(41.28572, 5.35714, 72.7143), Axis = Vector3.new(0, -1, 0), Degrees = -167.3305 },
				{ To = Vector3.new(41.28572, 5.35714, 77.00002), Axis = Vector3.new(0, -1, 0), Degrees = -155.071 },
				{ To = Vector3.new(37, 5.35714, 42.71428), Axis = Vector3.new(0, -1, 0), Degrees = -156.0376 },
				{ To = Vector3.new(37, 5.35714, 64.14287), Axis = Vector3.new(0, -1, 0), Degrees = -122.7352 },
				{ To = Vector3.new(37, 5.35714, 72.7143), Axis = Vector3.new(0, -1, 0), Degrees = -163.5223 },
				{ To = Vector3.new(37, 5.35714, 77.00002), Axis = Vector3.new(0, -1, 0), Degrees = -148.5509 },
				{ To = Vector3.new(32.71429, 5.35714, 42.71428), Axis = Vector3.new(0, -1, 0), Degrees = -126.87 },
				{ To = Vector3.new(32.71429, 5.35714, 47), Axis = Vector3.new(0, -1, 0), Degrees = -180 },
				{ To = Vector3.new(32.71429, 5.37138, 72.7143), Axis = Vector3.new(0, -1, 0), Degrees = -156.6207 },
				{ To = Vector3.new(32.71429, 5.35714, 77.00002), Axis = Vector3.new(0, -1, 0), Degrees = -138.2081 },
				{ To = Vector3.new(28.42858, 5.35714, 47), Axis = Vector3.new(0, 1, 0), Degrees = 0 },
				{ To = Vector3.new(28.42858, 5.35714, 55.57143), Axis = Vector3.new(0, -1, 0), Degrees = -33.69025 },
				{ To = Vector3.new(28.42858, 5.35714, 59.85715), Axis = Vector3.new(0, -1, 0), Degrees = -69.44402 },
				{ To = Vector3.new(28.42858, 5.35714, 64.14287), Axis = Vector3.new(0, 1, 0), Degrees = -137.6532 },
				{ To = Vector3.new(28.42858, 5.35714, 72.7143), Axis = Vector3.new(0, -1, 0), Degrees = -141.2404 },
				{ To = Vector3.new(28.42858, 5.35714, 77.00002), Axis = Vector3.new(0, -1, 0), Degrees = -121.0651 },
			},
		},
		["135010"] = { Mesh = "ClockC", Pivot = Vector3.new(-59.60714, 16.17143, 25.24682), Place = { To = Vector3.new(-61.40847, 5.60064, 25.24682), Axis = Vector3.new(0, 0, 1), Degrees = -90 } },
		["135021"] = { Mesh = "TowelB", Pivot = Vector3.new(70.82465, 13.65042, 23.83571), Place = { To = Vector3.new(70.82465, 5.81874, 22.93328), Axis = Vector3.new(-1, 0, 0), Degrees = -89.99999 } },
		["135024"] = { Mesh = "TrashCanSmall", Pivot = Vector3.new(38.10361, 5.7825, 58.81428), Place = { To = Vector3.new(38.58833, 5.25661, 58.32931), Axis = Vector3.new(-0.7073, 0, -0.70692), Degrees = -85.62263 } },
		["135027"] = { Mesh = "Plant01", Pivot = Vector3.new(-32.63572, 5.35714, 66.73572), Falls = { -- 트인 쪽마다 하나
			{ To = Vector3.new(-32.59001, 7.07442, 66.78143), Axis = Vector3.new(0.70711, 0, -0.70711), Degrees = -88 },
			{ To = Vector3.new(-32.63572, 6.7439, 66.66714), Axis = Vector3.new(1, 0, 0), Degrees = -88 },
		} },
		["135011"] = { Mesh = "TeacherChair", PropAt = Vector3.new(-65.38571, 7.0764, 25.91786), Pivot = Vector3.new(-65.38571, 7.0764, 25.91786), Turn = { { To = Vector3.new(-65.38571, 7.0764, 25.91786), Axis = Vector3.new(0, 1, 0), Degrees = -135 }, { To = Vector3.new(-65.38571, 7.0764, 25.91786), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, { To = Vector3.new(-65.38571, 7.0764, 25.91786), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, { To = Vector3.new(-65.38571, 7.0764, 25.91786), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, } },
		["135026"] = { Mesh = "Distressed_Metal_Folding_Chair", Chairs = { -- 그날 하나만 돈다. 점검 기준점은 그대로
			{ PropAt = Vector3.new(-48.00916, 6.38261, 58.22313), Pivot = Vector3.new(-48.00916, 6.38261, 58.22313), Turn = { { To = Vector3.new(-48.00916, 6.38261, 58.22313), Axis = Vector3.new(0, 1, 0), Degrees = -120 }, { To = Vector3.new(-48.00916, 6.38261, 58.22313), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, { To = Vector3.new(-48.00916, 6.38261, 58.22313), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, { To = Vector3.new(-48.00916, 6.38261, 58.22313), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, } },
			{ PropAt = Vector3.new(-45.89874, 6.38261, 58.22377), Pivot = Vector3.new(-45.89874, 6.38261, 58.22377), Turn = { { To = Vector3.new(-45.89874, 6.38261, 58.22377), Axis = Vector3.new(0, 1, 0), Degrees = -120 }, { To = Vector3.new(-45.89874, 6.38261, 58.22377), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, { To = Vector3.new(-45.89874, 6.38261, 58.22377), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, { To = Vector3.new(-45.89874, 6.38261, 58.22377), Axis = Vector3.new(0, 1, 0), Degrees = -180 }, } },
		} },
		["135017"] = { Mesh = "Map_Map", Pivot = Vector3.new(-81.98928, 11.00714, 40.83609), HideTwin = true, SideKey = ".sign", Sides = { -- 겹친 두 번째 지도는 숨긴다
			{ { To = Vector3.new(-81.9893, 11.00719, 40.83609), Axis = Vector3.new(0, 0, 1), Degrees = -35.00001 }, { To = Vector3.new(-81.98927, 11.00727, 40.83609), Axis = Vector3.new(0, 0, 1), Degrees = -89.99999 }, { To = Vector3.new(-81.98918, 11.00729, 40.83609), Axis = Vector3.new(0, 0, 1), Degrees = -150 }, { To = Vector3.new(-81.98914, 11.00726, 40.83609), Axis = Vector3.new(0, 0, 1), Degrees = -180 }, },
			{ { To = Vector3.new(-81.98923, 11.00711, 40.83609), Axis = Vector3.new(0, 0, -1), Degrees = -35.00001 }, { To = Vector3.new(-81.98916, 11.00714, 40.83609), Axis = Vector3.new(0, 0, -1), Degrees = -89.99999 }, { To = Vector3.new(-81.98911, 11.00722, 40.83609), Axis = Vector3.new(0, 0, -1), Degrees = -150 }, { To = Vector3.new(-81.98914, 11.00726, 40.83609), Axis = Vector3.new(0, 0, -1), Degrees = -180 }, },
		} },
		["135006"] = { Mesh = "Bench_Bench", Pivot = Vector3.new(39.30357, 5.35714, 17.74285), SideKey = ".end", Sides = {
			{ { To = Vector3.new(38.02544, 5.35714, 18.0262), Axis = Vector3.new(0, -1, 0), Degrees = -25 }, { To = Vector3.new(37.35958, 5.35714, 18.45041), Axis = Vector3.new(0, -1, 0), Degrees = -40 }, { To = Vector3.new(36.8262, 5.35714, 19.03249), Axis = Vector3.new(0, -1, 0), Degrees = -55.00001 }, { To = Vector3.new(36.46165, 5.35714, 19.73279), Axis = Vector3.new(0, -1, 0), Degrees = -70.00001 }, },
			{ { To = Vector3.new(38.02544, 5.35714, 17.4595), Axis = Vector3.new(0, 1, 0), Degrees = -25 }, { To = Vector3.new(37.35958, 5.35714, 17.03529), Axis = Vector3.new(0, 1, 0), Degrees = -40 }, { To = Vector3.new(36.8262, 5.35714, 16.45321), Axis = Vector3.new(0, 1, 0), Degrees = -55.00001 }, { To = Vector3.new(36.46165, 5.35714, 15.75292), Axis = Vector3.new(0, 1, 0), Degrees = -70.00001 }, },
		} },
		["135015"] = { Mesh = "Globe_Globe", Pivot = Vector3.new(-77.53513, 9.88595, 41.63929), Spin = { -25, -40, -65, -100, } }, -- 초당 각도(도)
		["135009"] = { Mesh = "LibraryLadder", Mark = { At = Vector3.new(-111.3536, 5.35714, 15.425), Face = Vector3.new(-0.31098, 0, 0.95042), Width = 1.3125, Length = 3.12971, Color = Color3.new(0.03, 0.026, 0.022), Alpha = 0.9 } }, -- 사라지고 바닥에 자국만 남는다
	},
	-- [빛] 이상. 길이는 stud, Intensity는 유니티 세기(구간 1~4), FlickerHz는 구간별 깜빡임(초당)
	HaloRing = false, -- DT 420606(후광 링. 꺼져 있어 옮기지 않았다)
	FlickerHz = { 1.5, 2.5, 4, 6, },
	Lights = {
		["135001"] = {
			Mesh = "FireExtinguisherHang", PropAt = Vector3.new(68.54206, 9.28923, 10.03952),
			Light = { At = Vector3.new(68.54206, 10.03238, 9.63253), Color = Color3.new(0.45, 1, 0.55), Range = 3.25, Intensity = { 0.012, 0.018, 0.0255, 0.036, } },
			Dots = { { At = Vector3.new(68.54206, 10.03238, 9.63253), Size = 0.1125, Color = Color3.new(0.45, 1, 0.55), Alpha = 0.55, Push = 0.10714 } },
		},
		["135008"] = {
			Mesh = "LampDesk", PropAt = Vector3.new(-67.55561, 8.86349, 27.37871),
			Light = { At = Vector3.new(-67.22141, 9.5127, 27.25274), Color = Color3.new(1, 0.78, 0.5), Range = 6.03571, Intensity = { 0.384, 0.576, 0.816, 1.152, } },
			Dots = { { At = Vector3.new(-67.22141, 9.5127, 27.25274), Size = 0.2, Color = Color3.new(1, 0.78, 0.5), Alpha = 0.55, Push = 0.10714 } },
		},
		["135013"] = {
			Mesh = "Vintage_Microscope", PropAt = Vector3.new(-80.74979, 8.73279, 47.76979),
			Light = { At = Vector3.new(-80.74979, 8.45351, 47.76979), Color = Color3.new(0.82, 0.9, 1), Range = 2.90179, Intensity = { 0.0528, 0.0792, 0.1122, 0.1584, } },
			Dots = { { At = Vector3.new(-80.74979, 8.45351, 47.76979), Size = 0.1, Color = Color3.new(0.82, 0.9, 1), Alpha = 0.55, Push = 0.10714 }, { At = Vector3.new(-80.74979, 9.35954, 47.76979), Size = 0.08929, Color = Color3.new(0.82, 0.9, 1), Alpha = 0.85, Push = 0.07143 } },
		},
		["135020"] = {
			Mesh = "Toilet_MirrorB", PropAt = Vector3.new(78.20715, 10.72143, 24.65003),
			Light = { At = Vector3.new(78.20715, 12.65, 23.50717), Color = Color3.new(0.86, 0.95, 1), Range = 6.03571, Intensity = { 0.072, 0.108, 0.153, 0.216, } },
			Tube = { At = Vector3.new(78.20715, 12.65, 24.40003), Face = Vector3.new(0, 0, -1), Width = 1.66964, Height = 0.17857, Color = Color3.new(0.86, 0.95, 1), Alpha = 0.6 },
		},
		["135023"] = {
			Mesh = "JalousieE", PropAt = Vector3.new(69.75445, 13.01139, 57.45356),
			Rolled = { At = Vector3.new(69.75445, 15.63859, 57.45356), Height = 0.5 },
			Moon = { From = Vector3.new(73.68302, 17.65425, 57.45356), To = Vector3.new(65.46873, 5.35714, 57.45356), Color = Color3.new(0.62, 0.72, 1), Angle = 62, Range = 25, Intensity = { 3.12, 4.68, 6.63, 9.36, } },
		},
		["135016"] = {
			Mesh = "Aged_Erlenmeyer_Flask", PropAt = Vector3.new(-115.0066, 7.71797, 46.28969),
			Light = { At = Vector3.new(-115.0066, 8.98452, 44.3429), Color = Color3.new(1, 0.16, 0.1), Range = 4.17857, Intensity = { 0.168, 0.252, 0.357, 0.504, } },
			Emission = { 0.88, 1.32, 1.87, 2.64, }, -- 유리 발광(빛 색에 곱함)
			Glass = {
				Vector3.new(-115.0066, 7.71797, 46.28969),
				Vector3.new(-115.0066, 8.65725, 46.28969),
				Vector3.new(-115.0066, 10.39905, 46.28969),
				Vector3.new(-115.0066, 10.31269, 45.38),
				Vector3.new(-115.0066, 7.71797, 42.26112),
				Vector3.new(-115.0066, 7.71797, 41.62899),
				Vector3.new(-115.0066, 10.36876, 42.26112),
			},
		},
	},
	-- [켬] 이상. 길이는 stud, 시간은 초. Size의 X는 소품 옆 방향, Z는 앞 방향
	Waters = {
		["135002"] = {
			Mesh = "DrinkingFountain", PropAt = Vector3.new(-85.9961, 8.88235, 55.58664), Face = Vector3.new(0, 0, 1),
			Water = Color3.new(0.1, 0.11, 0.12), Red = Color3.new(0.22642, 0, 0), Seconds = 5,
			Basin = { At = Vector3.new(-86.01072, 8.78214, 55.625), Size = Vector3.new(0.92857, 0, 0.78571), Fade = { 0, 3.75 } },
			PuddleFade = { 0.9375, 4.6875 },
			Puddles = {
				{ At = Vector3.new(-85.83215, 5.35714, 56.15), Size = Vector3.new(2.14286, 0, 2.14286) },
				{ At = Vector3.new(-85.83215, 5.35714, 57.57858), Size = Vector3.new(1.96429, 0, 5) },
				{ At = Vector3.new(-85.83215, 5.35714, 59.00714), Size = Vector3.new(4.28572, 0, 7.85714) },
				{ At = Vector3.new(-85.83215, 5.35714, 61.15001), Size = Vector3.new(8.57143, 0, 12.14286) },
			},
			Drip = { At = Vector3.new(-85.83215, 7.06071, 55.97857), Floor = 5.35714, Size = 0.09286, Gravity = 14.01429, Rate = 0.7, WaterUntil = 1.875, RedFrom = 1.625, RedRate = 4 },
			Stain = { At = Vector3.new(-86.47144, 19.64285, 56.58929), Size = Vector3.new(5.005, 0, 3.11071), Fade = { 2.625, 4.69 } },
			CeilingDrips = {
				{ At = Vector3.new(-87.50357, 19.42857, 56.51429), From = 2.625, Rate = 0.76071 },
				{ At = Vector3.new(-85.90358, 19.42857, 56.71429), From = 3.95, Rate = 0.76154 },
				{ At = Vector3.new(-85.43929, 19.42857, 56.46429), From = 3.18333, Rate = 0.7681 },
			},
			Zone = { At = Vector3.new(-86.01072, 8.35357, 58.07142), Size = Vector3.new(3.57143, 7.14286, 3.57143) },
			UnseenSeconds = 0.5, WatchDistance = 53.57143,
		},
		["135018"] = {
			Mesh = "ToiletA", PropAt = Vector3.new(61.95715, 6.98204, 23.43394), Face = Vector3.new(0, 0, -1),
			Surface = { At = Vector3.new(61.95919, 6.25, 23.12787), Size = Vector3.new(0.95305, 0, 1.22997), Color = Color3.new(0.36, 0.02, 0.015) },
			Hair = {
				{ At = Vector3.new(61.95715, 6.26071, 23.17858), Size = Vector3.new(0.89286, 0, 0.96429), Color = Color3.new(0.02, 0.02, 0.02) },
				{ At = Vector3.new(62.02858, 6.26786, 22.99999), Size = Vector3.new(0.64286, 0, 0.64286), Color = Color3.new(0.02, 0.02, 0.02) },
			},
			GushAt = Vector3.new(61.95715, 6.26071, 23.17858), GushRadius = 2.85714,
			Gush = {
				{ Count = 30, Life = { 0.6, 1.1 }, Speed = { 10, 15 }, Size = { 0.05357, 0.125 }, Gravity = 35.03572, Angle = 14, Dir = Vector3.new(0, 0.98481, -0.17365), Color = Color3.new(0.42353, 0.13333, 0.13333) },
				{ Count = 14, Life = { 0.9, 1.4 }, Speed = { 8.57143, 12.14286 }, Size = { 0.10714, 0.17857 }, Gravity = 35.03572, Angle = 22, Dir = Vector3.new(0, 0.98481, -0.17365), Color = Color3.new(0.42353, 0.13333, 0.13333) },
				{ Count = 24, Life = { 0.3, 0.5 }, Speed = { 3.57143, 7.14286 }, Size = { 0.05357, 0.10714 }, Gravity = 70.07143, Angle = 25, Dir = Vector3.new(0, 0.98481, -0.17365), Color = Color3.new(0.42353, 0.13333, 0.13333) },
			},
		},
	},
	Kick = {
		Id = "135004", Mesh = "TrashCanBig_A", PropAt = Vector3.new(28.05357, 6.28214, 42.13572), Pivot = Vector3.new(28.05357, 5.35714, 42.13572), Radius = 0.76391, Height = 1.85,
		TriggerDistance = 7, SeeSeconds = 0.25, KickSpeed = 7.5, LiftSpeed = 2.6, Sound = "inspect.H-4.kick", -- m, 초, m/s
	},
})
