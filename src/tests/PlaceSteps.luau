--[[
	PlaceSteps — Rojo가 옮겨 주지 않는 플레이스 변경(리모트·속성·폴더)을 코드로 적어 둔 목록.
	복사본에서 만든 인스턴스를 메인에도 똑같이 만들기 위한 것이다. 절차와 장부: docs/복사본_메인_이관.md

	실행(편집 모드, execute_luau 또는 명령 모음):
		return require(game.ServerStorage.DevTools.PlaceSteps).status()  -- 보기만 한다
		return require(game.ServerStorage.DevTools.PlaceSteps).apply()   -- 빠진 것만 만든다. 저장은 하지 않는다
	규칙:
	- 플레이스에 인스턴스를 더하거나 속성을 바꾸면 손으로 끝내지 말고 여기 단계를 더한 뒤 apply()로 만든다.
	- 단계는 여러 번 돌려도 결과가 같아야 한다. 지우는 단계는 넣지 않는다.
	- 코드로 다시 만들 수 없는 것(메시 가구 등)은 장부에 「복사해 붙여넣기」로 적는다.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local M = {}

-- 이름 → 클래스. src의 WaitForChild가 기다리는 것 전부.
local REMOTES = {
	{ "InteractRequest", "RemoteEvent" }, { "FlashlightState", "RemoteEvent" }, { "BatterySwap", "RemoteEvent" },
	{ "Notice", "RemoteEvent" }, { "CameraSample", "UnreliableRemoteEvent" }, { "DevCommand", "RemoteEvent" },
	{ "InspectionFocus", "RemoteEvent" }, { "InspectionReport", "RemoteEvent" }, { "InspectionOrders", "RemoteEvent" },
	{ "NightHud", "RemoteEvent" }, { "DutyAction", "RemoteEvent" }, { "Direction", "RemoteEvent" },
	{ "ContractSigned", "RemoteEvent" }, { "ClockInCancel", "RemoteEvent" }, { "ClockInComplete", "RemoteEvent" },
}

-- parent 아래에 이름·클래스가 맞는 인스턴스가 있는지. 이름은 같은데 클래스가 다르면 만들지 않고 알린다.
local function child(parent, name, class, make)
	local c = parent:FindFirstChild(name)
	if c then return if c.ClassName == class then nil else name .. "의 클래스가 " .. c.ClassName .. " (기대 " .. class .. ") — 직접 확인" end
	if make then
		c = Instance.new(class)
		c.Name = name
		c.Parent = parent
	end
	return name .. " 없음"
end

-- 단계마다 run(make): 빠진 것의 목록을 돌려준다. make가 참이면 만들기도 한다.
M.Steps = {
	{
		Id = "remotes", Why = "src의 서비스·컨트롤러가 WaitForChild로 기다린다",
		Run = function(make)
			local out = {}
			local shared = ReplicatedStorage:FindFirstChild("Shared")
			if not shared then return { "ReplicatedStorage.Shared 없음 — Rojo부터 연결" } end
			local e = child(shared, "Remotes", "Folder", make)
			if e then table.insert(out, e) end
			local folder = shared:FindFirstChild("Remotes")
			if folder then
				for _, r in REMOTES do
					e = child(folder, r[1], r[2], make)
					if e then table.insert(out, e) end
				end
			end
			return out
		end,
	},
	{
		Id = "clockin", Why = "출근 현황(ContractService·ContractController)",
		Run = function(make)
			local shared = ReplicatedStorage:FindFirstChild("Shared")
			if not shared then return { "ReplicatedStorage.Shared 없음 — Rojo부터 연결" } end
			local out = {}
			local e = child(shared, "ClockInState", "Configuration", make)
			if e then table.insert(out, e) end
			local c = shared:FindFirstChild("ClockInState")
			for _, a in { "Ready", "Total" } do
				if c and c:GetAttribute(a) == nil then
					table.insert(out, "ClockInState." .. a .. " 없음")
					if make then c:SetAttribute(a, 0) end
				end
			end
			return out
		end,
	},
	{
		Id = "interactable.enabled", Why = "Interactable의 Enabled가 비면 rbx_check가 실패한다(동작은 true와 같다)",
		Run = function(make)
			local out = {}
			for _, inst in CollectionService:GetTagged("Interactable") do
				if inst:GetAttribute("Enabled") == nil then
					table.insert(out, inst:GetFullName() .. ".Enabled 없음")
					if make then inst:SetAttribute("Enabled", true) end
				end
			end
			return out
		end,
	},
	{
		Id = "lightblockers", Why = "벽 메시가 손전등 빛을 못 막아 면 뒤에 얇은 판을 둔다(night/notes/L1.md)",
		Run = function(make)
			return require(script.Parent.LightBlockers).run(make)
		end,
	},
}

local function report(make)
	assert(not RunService:IsRunning(), "편집 모드에서만 돌린다")
	local lines, n = {}, 0
	for _, s in M.Steps do
		local miss = s.Run(make)
		n += #miss
		table.insert(lines, (if #miss == 0 then "[됨] " else if make then "[만듦] " else "[빠짐] ") .. s.Id .. (if #miss == 0 then "" else " — " .. table.concat(miss, ", ")))
	end
	-- 만든 뒤에는 다시 재서 정말 비었는지 본다.
	if make and n > 0 then
		local left = 0
		for _, s in M.Steps do left += #s.Run(false) end
		table.insert(lines, "다시 확인: 빠진 것 " .. left .. "개")
	end
	return "PlaceSteps placeId " .. game.PlaceId .. " · 빠진 것 " .. n .. "개\n" .. table.concat(lines, "\n")
end

function M.status() return report(false) end
function M.apply() return report(true) end

return M
