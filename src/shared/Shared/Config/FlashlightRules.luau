--[[
	FlashlightRules — 손전등 빛·입력. 정본(유니티): FlashlightRelay.cs, 씬 Camera/Flashlight_ON_FirstPerson/Light.
	유니티: Spot, 세기 1.5, 거리 20 m, 바깥 76°, 색 #FFF0D0, 부드러운 그림자.
	Roblox SpotLight Range 최대 60 stud(=16.8 m)라 20 m는 못 맞추고 60 + 밝기로 보정한다.
]]

return {
	ToggleKey = Enum.UserInputType.MouseButton1, -- 좌클릭(유니티 동일). 11/17의 F 임시 결정은 P2-4에서 되돌림

	Brightness = 2.2,
	Range = 60,
	Angle = 76,
	Color = Color3.fromRGB(255, 240, 208),
	Shadows = true,

	-- 카메라 기준 위치(stud): 오른쪽 아래 약간 앞
	Offset = Vector3.new(0.35, -0.3, -0.2),

	StartsOn = false,
}
