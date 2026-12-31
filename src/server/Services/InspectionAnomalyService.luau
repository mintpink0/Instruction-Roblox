--[[
	InspectionAnomalyService — 점검 이상의 눈에 보이는 모습(서버). 정본: InspectionAnomalies.cs. 판정과 무관하다(판정은 보고가 한다).
	- 점검 편성(run.Board.Plan)이 바뀌면 지난 연출을 모두 거두고 이상인 항목의 연출을 세운다. 재시작은 편성을 바꾸지 않으므로 그대로 둔다.
	- 늦게 열리는 공간의 항목은 점검이 열린 뒤, 플레이어가 멀리서 안 볼 때 세운다(LiveTamper).
	- 소품은 그 플레이어의 화면에서만 옮긴다: NightHud "props"로 옮길 소품과 자리의 전체 목록을 보낸다(항목 ID·이상 여부는 보내지 않는다).
	- 점검 기준점은 소품을 따라간다: 그 플레이어 전용 판정 상자를 옮긴 자리에 세우고, 원래 상자와 소품은 그 플레이어의 센서에서 뺀다.
	  예외: K-2(의자 둘 중 하나만 돌고, 둘을 함께 감싼 기준점은 그대로) · S-4(제자리에서 돎) · C-3(사다리만 사라지고 기준점이 남아 [없음]으로 보고한다).
	- [빛] 이상은 소품을 그대로 두고 약한 빛만 켠다: NightHud "glows"로 빛의 전체 목록을 보낸다. L-2는 블라인드도 말아 올리고, S-5는 유리도 붉게 빛난다.
	- [켬] 물(H-2 · T-1)은 NightHud "waters"로 보낸다. T-1은 정상이어도 역보고(T4) 지시가 나가면 핏물·머리카락이 쌓인다.
	- [켬] H-4 쓰레기통은 이상이어도 그대로 있다가, 복도에서 다가가 보면 걷어차인다(TrashCanKick). 그 전에는 클라에 아무것도 보내지 않는다.
	지금 있는 연출: [옮김] S-1 · C-1 · L-1 · C-4 · T-5 · L-5 · K-3 · C-5 · K-2 · S-6 · H-6 · C-3 · S-4, [빛] H-1 · C-2 · S-2 · T-3 · L-2 · S-5, [켬] H-2 · T-1 · H-4. 나머지 항목은 night/notes/PT3.md의 표.
	외부 API: Start, Summary(player), HasWaterAt(player, at), DebugApply(player, itemId, band), DebugClear(player)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local UnityFrame = require(Shared.UnityFrame)
local InspectionCatalog = require(Shared.Core.InspectionCatalog)
local SensingRules = require(Shared.Core.SensingRules)
local Space = require(Shared.Core.Vocabulary).SpaceId
local AnomalyData = require(ServerScriptService.Core.AnomalyData)
local AnomalyPlaces = require(ServerScriptService.Core.AnomalyPlaces)
local AnomalyLights = require(ServerScriptService.Core.AnomalyLights)
local AnomalyWaters = require(ServerScriptService.Core.AnomalyWaters)
local SensorService = require(script.Parent.SensorService)
local NightService = require(script.Parent.NightService)
local TrashCanKick = require(script.Parent.TrashCanKick)

local PROP_SEARCH_STUDS = 1.5 -- 점검 상자 가운데(자료에 PropAt이 있으면 그 자리)에서 이 안에 있는 같은 이름의 메시가 그 소품
local SAME_PROP_STUDS = 0.3 -- 유니티 소품 하나가 메시 여러 개로 나뉜 것(C-4 시계): 가운데가 이 안이면 함께 옮긴다

local KICK = AnomalyData.Kick
local REVERSE_BAND = 2 -- 역보고 변기의 구간(유니티 InspectionAnomalies.Update의 Band2)

local InspectionAnomalyService = {}

local hudRemote = Shared.Remotes:WaitForChild("NightHud")
local entries = {} -- player -> { run, plan, places, looks = {항목 ID -> look}, pending = {편성 줄} }
local props = {} -- 항목 ID -> { part, judge, parts = 함께 옮길 메시(part 포함. S-5는 빛나는 유리들), chairs = K-2의 의자마다 parts }
local random = Random.new()
local waterKey = 0

local function nearestMesh(map, mesh, at)
	local best, bestD = nil, PROP_SEARCH_STUDS
	for _, p in map:GetDescendants() do -- 공간 조회는 CanQuery가 꺼진 메시(화장실 거울)를 못 찾는다
		if p:IsA("MeshPart") and string.find(p.Name, mesh, 1, true) then
			local dist = (p.Position - at).Magnitude
			if dist < bestD then best, bestD = p, dist end
		end
	end
	return best
end

local function samePropMeshes(map, mesh, part)
	local parts = { part }
	for _, p in map:GetDescendants() do
		if p ~= part and p:IsA("MeshPart") and string.find(p.Name, mesh, 1, true) and (p.Position - part.Position).Magnitude < SAME_PROP_STUDS then
			table.insert(parts, p)
		end
	end
	return parts
end

local function findProps()
	local map = workspace:WaitForChild("RobloxTest_Map")
	local wanted = table.clone(AnomalyData.Items)
	for id, d in AnomalyData.Lights do wanted[id] = d end
	for id, d in AnomalyData.Waters do wanted[id] = d end
	wanted[KICK.Id] = KICK
	for id, d in wanted do
		local judge = map.JudgeTargets:FindFirstChild("JT_" .. InspectionCatalog.Find(id).TargetId)
		local chairs = {}
		for i, chair in d.Chairs or {} do
			local p = judge and nearestMesh(map, d.Mesh, chair.PropAt)
			if p then chairs[i] = samePropMeshes(map, d.Mesh, p) end
		end
		local best
		if d.Chairs then
			best = #chairs == #d.Chairs and chairs[1][1]
		else
			best = judge and nearestMesh(map, d.Mesh, d.PropAt or judge.Position)
		end
		if best then
			local parts = if AnomalyData.Items[id] then samePropMeshes(map, d.Mesh, best) else {}
			for _, at in d.Glass or {} do table.insert(parts, (nearestMesh(map, d.Mesh, at))) end
			props[id] = { part = best, judge = judge, parts = parts, chairs = d.Chairs and chairs }
		else
			warn("[InspectionAnomalyService] 맵에 " .. id .. " 소품이 없어 이상을 세우지 못합니다.")
		end
	end
end

local function push(player, e)
	local list, glows, waters = {}, {}, {}
	for id, look in e.looks do
		for _, part in look.moved or {} do
			table.insert(list, { folder = part.Parent.Name, name = part.Name, at = part.Position, to = look.move * part.CFrame, rope = if part == look.moved[1] then look.rope else nil, spin = look.spin })
		end
		for i, part in look.hide or {} do -- to가 없으면 클라가 숨기기만 한다
			table.insert(list, { folder = part.Parent.Name, name = part.Name, at = part.Position, mark = if i == 1 then look.mark else nil })
		end
		if look.to then
			local part = props[id].part
			table.insert(list, { folder = part.Parent.Name, name = part.Name, at = part.Position, to = look.to, size = look.size, follow = look.follow, offset = look.offset, ghost = look.ghost, sound = look.sound })
			look.sound = nil -- 소리는 한 번만
		end
		if look.glow then table.insert(glows, look.glow) end
		if look.water then table.insert(waters, look.water) end
	end
	hudRemote:FireClient(player, "props", list)
	hudRemote:FireClient(player, "glows", glows)
	hudRemote:FireClient(player, "waters", waters)
end

local function remove(player, e, id)
	local look = e.looks[id]
	if not look then return end
	e.looks[id] = nil
	if look.kicked then look.kicked.Destroy() end
	for _, part in look.hide or {} do SensorService.SetHidden(player, part, false) end
	if not look.box then return end -- [빛]·물은 소품과 점검 기준점이 제자리다
	SensorService.RemoveRuntimeTarget(look.box)
	for _, part in look.moved or { props[id].part } do SensorService.SetHidden(player, part, false) end
	SensorService.SetHidden(player, props[id].judge, false)
end

local function buildLight(player, e, id, band)
	local look = AnomalyLights.Look(id, band, random:NextNumber(0, 100))
	local part = props[id].part
	remove(player, e, id)
	local made = { band = band, glow = look.glow }
	if look.glow.glass then
		look.glow.glass.parts = {}
		for _, p in props[id].parts do table.insert(look.glow.glass.parts, { folder = p.Parent.Name, name = p.Name, at = p.Position }) end
	end
	if look.rolled then
		made.to = CFrame.new(look.rolled.At) * part.CFrame.Rotation
		made.size = Vector3.new(part.Size.X, look.rolled.Height, part.Size.Z)
	end
	e.looks[id] = made
	return true
end

local function buildWater(player, e, id, band)
	remove(player, e, id)
	waterKey += 1
	e.looks[id] = { band = band, water = AnomalyWaters.Look(id, band, waterKey) }
	return true
end

-- 걸어만 둔다. 걷어차는 것은 tickKick.
local function armKick(player, e, band)
	remove(player, e, KICK.Id)
	e.looks[KICK.Id] = { band = band, seen = 0 }
	return true
end

local function build(player, e, id, band)
	local prop = props[id]
	if prop and id == KICK.Id then return armKick(player, e, band) end
	if prop and AnomalyWaters.Has(id) then return buildWater(player, e, id, band) end
	if prop and AnomalyLights.Has(id) then return buildLight(player, e, id, band) end
	local place = prop and e.places:Pick(id, e.run.Day, band)
	if not place then return false end
	remove(player, e, id)
	local look = { band = band, move = place.Move, moved = if place.Chair then prop.chairs[place.Chair] else prop.parts, rope = place.Rope, spin = place.Spin }
	if place.Mark then
		look.moved, look.hide, look.mark = nil, prop.parts, place.Mark
	elseif AnomalyData.Items[id].HideTwin then
		look.moved, look.hide = { prop.parts[1] }, { table.unpack(prop.parts, 2) }
	end
	e.looks[id] = look
	for _, part in look.hide or {} do SensorService.SetHidden(player, part, true) end
	if place.Chair or place.Spin or place.Mark then return true end -- 기준점이 제자리
	local judge = prop.judge
	local cf = place.Move * judge.CFrame
	look.box = SensorService.AddRuntimeTarget(player, judge:GetAttribute("JudgeId"), "Box", cf.Position, judge.Size)
	look.box.CFrame = cf
	for _, part in look.moved do SensorService.SetHidden(player, part, true) end
	SensorService.SetHidden(player, judge, true)
	return true
end

local function clear(player, e)
	e.pending = {}
	for id in table.clone(e.looks) do remove(player, e, id) end
end

local function onPlan(player, e, plan)
	local had = next(e.looks) ~= nil
	e.plan = plan
	clear(player, e)
	for _, row in plan.Assignments do
		if not row.IsAnomaly or not props[row.Id] then continue end
		if AnomalyData.LiveTamper and row.IsLate then
			table.insert(e.pending, row)
		else
			build(player, e, row.Id, row.Intensity)
		end
	end
	if had or next(e.looks) ~= nil then push(player, e) end
end

-- 역보고(T4): 목격 뒤 지시가 나가면 그 변기에 핏물·머리카락이 쌓여 있다(정답은 [정상]).
local function tickReverse(player, e)
	local id, board = InspectionCatalog.ReverseReportItem, e.run.Board
	if e.looks[id] or not (board:IsReverse(id) and board:IsIssued(id)) then return end
	if build(player, e, id, REVERSE_BAND) then push(player, e) end
end

local function kick(player, e, look)
	local prop = props[KICK.Id]
	local judge, home = prop.judge, prop.part.CFrame
	local box = SensorService.AddRuntimeTarget(player, judge:GetAttribute("JudgeId"), "Box", judge.Position, judge.Size)
	local judgeOffset = home:ToObjectSpace(judge.CFrame)
	box.CFrame = judge.CFrame
	SensorService.SetHidden(player, prop.part, true)
	SensorService.SetHidden(player, judge, true)
	look.box, look.to, look.ghost, look.sound = box, home, true, KICK.Sound
	look.kicked = TrashCanKick.Launch(player, prop.part, function(cf)
		box.CFrame = cf * judgeOffset
	end, function(cf)
		look.kicked, look.follow, look.offset = nil, nil, nil
		look.to = cf
		push(player, e)
	end)
	look.follow, look.offset = look.kicked.name, look.kicked.offset
	push(player, e)
end

-- 이상인 쓰레기통: 복도에서 정해진 거리 안에 이어서 보이면 걷어차인다(TrashCanKick.Update).
local function tickKick(player, e, dt, feetU)
	local look = e.looks[KICK.Id]
	if not look or look.box then return end
	local run, prop = e.run, props[KICK.Id]
	local seen = run:IsNightActive() and not run:IsCaptured() and run:CurrentSpace() == Space.Corridor
		and SensingRules.HorizontalDistance(feetU, UnityFrame.PointToUnity(KICK.Pivot)) <= KICK.TriggerDistance
		and SensorService.Sees(player, prop.part, prop.judge)
	look.seen = if seen then look.seen + dt else 0
	if look.seen >= KICK.SeeSeconds then kick(player, e, look) end
end

-- 기다리는 이상: 점검이 열렸고, 멀리 떨어져 있고, 소품이 화면에 안 보이면 세운다.
local function tickTamper(player, e, feetU)
	for i = #e.pending, 1, -1 do
		local row = e.pending[i]
		local prop = props[row.Id]
		if not prop or not e.run.Board:IsIssued(row.Id) then continue end
		if SensingRules.HorizontalDistance(feetU, UnityFrame.PointToUnity(prop.judge.Position)) < AnomalyData.TamperMinDistance then continue end
		if SensorService.Sees(player, prop.part, prop.judge) then continue end
		table.remove(e.pending, i)
		if build(player, e, row.Id, row.Intensity) then push(player, e) end
	end
end

-- 지금 세워 둔 이상과 기다리는 이상(「135012[2] · 대기 135007」).
function InspectionAnomalyService.Summary(player)
	local e = entries[player]
	if not e then return "" end
	local out = {}
	for id, look in e.looks do table.insert(out, ("%s[%d]"):format(id, look.band)) end
	for _, row in e.pending do table.insert(out, "대기 " .. row.Id) end
	return table.concat(out, " · ")
end

-- 그 자리의 소품에 이상의 물([켬] H-2·T-1)이 지금 서 있는지.
function InspectionAnomalyService.HasWaterAt(player, at)
	local e = entries[player]
	for id, look in e and e.looks or {} do
		if look.water and (props[id].part.Position - at).Magnitude <= PROP_SEARCH_STUDS then return true end
	end
	return false
end

-- 개발용: 그 항목의 이상을 지금 세운다(이미 있으면 다시).
function InspectionAnomalyService.DebugApply(player, itemId, band)
	local e = entries[player]
	if not e or not build(player, e, itemId, math.max(1, band)) then return false end
	push(player, e)
	return true
end

function InspectionAnomalyService.DebugClear(player)
	local e = entries[player]
	if not e then return end
	clear(player, e)
	push(player, e)
end

function InspectionAnomalyService.Start()
	findProps()
	NightService.RunCreated:Connect(function(player, run)
		entries[player] = {
			run = run,
			plan = run.Board.Plan,
			places = AnomalyPlaces.new(function(n) return random:NextInteger(0, n - 1) end),
			looks = {},
			pending = {},
		}
	end)
	RunService.Heartbeat:Connect(function()
		for player, e in entries do
			if e.run.Board.Plan ~= e.plan then onPlan(player, e, e.run.Board.Plan) end
			tickReverse(player, e)
		end
	end)
	SensorService.Sampled:Connect(function(player, dt, _, _, feetU)
		local e = entries[player]
		if not e then return end
		if #e.pending > 0 then tickTamper(player, e, feetU) end
		tickKick(player, e, dt, feetU)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local e = entries[player]
		if e then
			clear(player, e)
			entries[player] = nil
		end
	end)
end

return InspectionAnomalyService
