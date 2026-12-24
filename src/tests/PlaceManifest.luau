--[[
	PlaceManifest — Rojo 밖(맵·리스폰 방·HUD·조명·템플릿)의 지문. 복사본과 메인이 어디서 다른지 찾는 데 쓴다.
	실행(편집 모드): return require(game.ServerStorage.DevTools.PlaceManifest).read()
	한 줄 = 묶음 경로 | 인스턴스 수 | 지문. 두 플레이스의 결과를 diff하면 다른 묶음만 남는다.
	더 좁히려면 .read("Workspace.RespawnRoom")처럼 묶음 경로를 준다(자식마다 한 줄).
	지문은 이름·클래스·속성·태그·아래 PROPS를 더한 값이라 순서와 상관없다. 소수는 0.01까지만 본다. 스크립트는 뺀다(Rojo 몫).
]]
local CollectionService = game:GetService("CollectionService")

local PROPS = {
	"Size", "CFrame", "Color", "Material", "Transparency", "Reflectance", "Anchored", "CanCollide", "CanQuery", "CanTouch", "CastShadow",
	"MeshId", "TextureID", "CollisionFidelity", "Shape", "Enabled", "Brightness", "Range", "Angle", "Face", "Texture", "Value",
	"Position", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "Text", "TextColor3", "TextSize", "Font", "Image", "Visible", "ZIndex",
	"ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap",
}
-- 자식이 많아 한 단계 더 나눠 적는 묶음
local SPLIT = { RobloxTest_Map = true }
local YIELD_EVERY = 1000

local M = {}
local known = {} -- 클래스 → 읽을 수 있는 속성 이름

local function num(n) return string.format("%.2f", if math.abs(n) < 0.005 then 0 else n) end

local function text(v)
	local t = typeof(v)
	if t == "number" then return num(v) end
	if t == "Vector3" then return num(v.X) .. "," .. num(v.Y) .. "," .. num(v.Z) end
	if t == "CFrame" then
		local s = {}
		for i, n in { v:GetComponents() } do s[i] = num(n) end
		return table.concat(s, ",")
	end
	if t == "Color3" then return v:ToHex() end
	return tostring(v)
end

local function propsOf(inst)
	local list = known[inst.ClassName]
	if list then return list end
	list = {}
	-- 빈 인스턴스로 잰다: 이름이 "Texture"인 자식이 있으면 속성처럼 읽혀 버린다.
	local ok, blank = pcall(Instance.new, inst.ClassName)
	local probe = if ok then blank else inst
	for _, p in PROPS do
		if pcall(function() return (probe :: any)[p] end) then table.insert(list, p) end
	end
	if ok then blank:Destroy() end
	known[inst.ClassName] = list
	return list
end

local function hash(s)
	local h = 5381
	for i = 1, #s do h = (h * 33 + string.byte(s, i)) % 4294967296 end
	return h
end

local function print1(inst)
	local s = { inst.Name, inst.ClassName }
	for _, p in propsOf(inst) do
		local v = (inst :: any)[p]
		if typeof(v) ~= "Instance" then table.insert(s, p .. "=" .. text(v)) end
	end
	local attrs = {}
	for k, v in inst:GetAttributes() do table.insert(attrs, "@" .. k .. "=" .. text(v)) end
	table.sort(attrs)
	local tags = CollectionService:GetTags(inst)
	table.sort(tags)
	return hash(table.concat(s, "|") .. "|" .. table.concat(attrs, "|") .. "|#" .. table.concat(tags, ","))
end

local seen = 0
local function line(root)
	local n, sum = 0, 0
	local function add(inst)
		if inst:IsA("LuaSourceContainer") or inst:IsA("Camera") or inst:IsA("Terrain") then return end
		n += 1
		seen += 1
		sum = (sum + print1(inst)) % 4294967296
		if seen % YIELD_EVERY == 0 then task.wait() end
	end
	add(root)
	for _, d in root:GetDescendants() do add(d) end
	return if n == 0 then nil else string.format("%s | %d | %08x", root:GetFullName(), n, sum)
end

function M.read(path)
	local lines = {}
	local function children(parent)
		for _, c in parent:GetChildren() do
			if SPLIT[c.Name] and not path then children(c) else table.insert(lines, line(c)) end
		end
	end
	if path then
		local at = game
		for _, name in string.split(path, ".") do
			at = at:FindFirstChild(name) or error("없음: " .. path)
		end
		children(at)
	else
		for _, s in { "Workspace", "ReplicatedStorage", "ServerStorage", "StarterGui", "Lighting", "SoundService" } do children(game:GetService(s)) end
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

return M
