--[[
	FlashlightRules — 손전등 빛·입력. 정본(유니티): FlashlightRelay.cs, 씬 Camera/Flashlight_ON_FirstPerson/Light.
	유니티: Spot, 세기 1.5, 거리 20 m, 바깥 76°, 색 #FFF0D0, 부드러운 그림자.
	유니티 빛에는 쿠키가 있어 바깥 76° 가운데 실제로 밝은 원뿔은 약 50°다. Roblox에는 쿠키가 없어 각도를 좁혀 맞춘다.
	Roblox SpotLight Range 최대 60 stud(=16.8 m)라 20 m는 못 맞춘다.
]]

return {
	ToggleKey = Enum.UserInputType.MouseButton1, -- 좌클릭(유니티 동일). 11/17의 F 임시 결정은 P2-4에서 되돌림

	Brightness = 1.5,
	Range = 60,
	Angle = 56,
	Color = Color3.fromRGB(255, 240, 208),
	Shadows = true,

	-- 근접 보조등: Roblox SpotLight는 약 6 stud 안의 정면을 비추지 못한다(12/31 빈 공간에서 확인).
	-- 같은 방향의 짧은 빛을 뒤로 물려 가까운 면만 채운다. 뒤쪽 벽·몸에 막히지 않게 그림자는 끈다.
	NearBack = 10, -- 손전등 뒤로 물리는 거리
	NearReach = 12, -- 손전등 앞으로 닿는 거리
	NearBrightness = 1.5,

	-- 카메라 기준 위치(stud): 오른쪽 아래 약간 앞
	Offset = Vector3.new(0.35, -0.3, -0.2),

	StartsOn = false,
}
