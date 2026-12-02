-- DevLight: 맵 점검용 균일 조명. On()으로 켜고 Off()로 원래 값 복원. (게임 분위기 설정은 건드리지 않고 원본을 속성으로 보관)
local Lighting = game:GetService("Lighting")
local PROPS = { "Ambient", "OutdoorAmbient", "Brightness", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "GlobalShadows" }
local BRIGHT = {
	Ambient = Color3.fromRGB(225, 225, 225),
	OutdoorAmbient = Color3.fromRGB(225, 225, 225),
	Brightness = 0,
	ExposureCompensation = 0,
	EnvironmentDiffuseScale = 0,   -- 하늘 환경광(가려지는 빛) 끄고 주변광만 → 어디서나 균일
	EnvironmentSpecularScale = 0,
	GlobalShadows = false,
}
local M = {}
function M.IsOn() return Lighting:GetAttribute("DevLight_On") == true end
function M.On()
	if M.IsOn() then return "이미 켜짐" end
	for _, p in PROPS do Lighting:SetAttribute("DevLight_orig_" .. p, Lighting[p]) end
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") then c:SetAttribute("DevLight_origDensity", c.Density); c.Density = 0
		elseif c:IsA("PostEffect") or c:IsA("SunRaysEffect") then c:SetAttribute("DevLight_origEnabled", c.Enabled); c.Enabled = false end
	end
	for p, v in BRIGHT do Lighting[p] = v end
	Lighting:SetAttribute("DevLight_On", true)
	return "켜짐"
end
function M.Off()
	if not M.IsOn() then return "이미 꺼짐" end
	for _, p in PROPS do
		local v = Lighting:GetAttribute("DevLight_orig_" .. p)
		if v ~= nil then Lighting[p] = v; Lighting:SetAttribute("DevLight_orig_" .. p, nil) end
	end
	for _, c in Lighting:GetChildren() do
		if c:IsA("Atmosphere") and c:GetAttribute("DevLight_origDensity") ~= nil then c.Density = c:GetAttribute("DevLight_origDensity"); c:SetAttribute("DevLight_origDensity", nil)
		elseif c:GetAttribute("DevLight_origEnabled") ~= nil then c.Enabled = c:GetAttribute("DevLight_origEnabled"); c:SetAttribute("DevLight_origEnabled", nil) end
	end
	Lighting:SetAttribute("DevLight_On", nil)
	return "꺼짐(원래 값 복원)"
end
return M
