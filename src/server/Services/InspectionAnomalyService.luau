--[[
	InspectionAnomalyService — 점검 이상의 눈에 보이는 모습(서버). 정본: InspectionAnomalies.cs. 판정과 무관하다(판정은 보고가 한다).
	- 점검 편성(run.Board.Plan)이 바뀌면 지난 연출을 모두 거두고 이상인 항목의 연출을 세운다. 재시작은 편성을 바꾸지 않으므로 그대로 둔다.
	- 늦게 열리는 공간의 항목은 점검이 열린 뒤, 플레이어가 멀리서 안 볼 때 세운다(LiveTamper).
	- 소품은 그 플레이어의 화면에서만 옮긴다: NightHud "props"로 옮길 소품과 자리의 전체 목록을 보낸다(항목 ID·이상 여부는 보내지 않는다).
	- 점검 기준점은 소품을 따라간다: 그 플레이어 전용 판정 상자를 옮긴 자리에 세우고, 원래 상자와 소품은 그 플레이어의 센서에서 뺀다.
	지금 있는 연출: [옮김] S-1 · C-1 · L-1. 나머지 항목은 night/notes/PT3.md의 표.
	외부 API: Start, Summary(player), DebugApply(player, itemId, band), DebugClear(player)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local UnityFrame = require(Shared.UnityFrame)
local InspectionCatalog = require(Shared.Core.InspectionCatalog)
local SensingRules = require(Shared.Core.SensingRules)
local AnomalyData = require(ServerScriptService.Core.AnomalyData)
local AnomalyPlaces = require(ServerScriptService.Core.AnomalyPlaces)
local SensorService = require(script.Parent.SensorService)
local NightService = require(script.Parent.NightService)

local PROP_SEARCH_STUDS = 1.5 -- 점검 상자 가운데에서 이 안에 있는 같은 이름의 메시가 그 소품

local InspectionAnomalyService = {}

local hudRemote = Shared.Remotes:WaitForChild("NightHud")
local entries = {} -- player -> { run, plan, places, looks = {항목 ID -> look}, pending = {편성 줄} }
local props = {} -- 항목 ID -> { part, judge }

local function findProps()
	local map = workspace:WaitForChild("RobloxTest_Map")
	for id, d in AnomalyData.Items do
		local judge = map.JudgeTargets:FindFirstChild("JT_" .. InspectionCatalog.Find(id).TargetId)
		local best, bestD = nil, PROP_SEARCH_STUDS
		if judge then
			for _, p in workspace:GetPartBoundsInRadius(judge.Position, PROP_SEARCH_STUDS) do
				local dist = (p.Position - judge.Position).Magnitude
				if p:IsA("MeshPart") and string.find(p.Name, d.Mesh, 1, true) and dist < bestD then
					best, bestD = p, dist
				end
			end
		end
		if best then
			props[id] = { part = best, judge = judge }
		else
			warn("[InspectionAnomalyService] 맵에 " .. id .. " 소품이 없어 이상을 세우지 못합니다.")
		end
	end
end

local function push(player, e)
	local list = {}
	for id, look in e.looks do
		local part = props[id].part
		table.insert(list, { folder = part.Parent.Name, name = part.Name, at = part.Position, to = look.to, rope = look.rope })
	end
	hudRemote:FireClient(player, "props", list)
end

local function remove(player, e, id)
	local look = e.looks[id]
	if not look then return end
	e.looks[id] = nil
	SensorService.RemoveRuntimeTarget(look.box)
	SensorService.SetHidden(player, props[id].part, false)
	SensorService.SetHidden(player, props[id].judge, false)
end

local function build(player, e, id, band)
	local prop = props[id]
	local place = prop and e.places:Pick(id, e.run.Day, band)
	if not place then return false end
	remove(player, e, id)
	local judge = prop.judge
	local cf = place.Move * judge.CFrame
	local box = SensorService.AddRuntimeTarget(player, judge:GetAttribute("JudgeId"), "Box", cf.Position, judge.Size)
	box.CFrame = cf
	SensorService.SetHidden(player, prop.part, true)
	SensorService.SetHidden(player, judge, true)
	e.looks[id] = { band = band, to = place.Move * prop.part.CFrame, rope = place.Rope, box = box }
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
		if not row.IsAnomaly or not AnomalyData.Items[row.Id] then continue end
		if AnomalyData.LiveTamper and row.IsLate then
			table.insert(e.pending, row)
		else
			build(player, e, row.Id, row.Intensity)
		end
	end
	if had or next(e.looks) ~= nil then push(player, e) end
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
	local random = Random.new()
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
		end
	end)
	SensorService.Sampled:Connect(function(player, _, _, _, feetU)
		local e = entries[player]
		if e and #e.pending > 0 then tickTamper(player, e, feetU) end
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
