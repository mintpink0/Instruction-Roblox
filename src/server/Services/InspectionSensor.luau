--[[
	InspectionSensor — 점검 보고 센서(서버 권한). 정본: InspectionSensor.cs. 거리·응시를 재서 InspectionFocus(Core)에 넘기고,
	보고 포커스를 클라이언트에 알리며, 클라이언트의 보고 요청을 받아 포커스와 맞으면 NightRun에 넘긴다.
	- 샘플: SensorService.Sampled(응시 신호 직후, 유니티 PlayerSensors.Sampled와 같은 자리)에서 한 번.
	- 거리: 발밑(유니티 m)에서 대상 기준점까지 수평 거리. 기준점은 점검 표식 상자의 위치(유니티 AnchorPosition의 근사 — 변경기록에 적음).
	- 0.5초 길게 누르기(Z 정상 / X 이상)는 클라이언트가 잰다. 서버는 «포커스가 있고 항목이 열려 있는가»만 권위를 갖는다.
	- 누르기 시작("hold")을 NightRun에 알리고, 보고 도중 시체가 떨어지는 동안은 보고를 멈춘다("interrupt").
	Remotes(Shared.Remotes): InspectionFocus(서버→클라, "focus"/"result"/"interrupt"), InspectionReport(클라→서버, anomaly:boolean 또는 "hold")
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Core = Shared.Core
local UnityFrame = require(Shared.UnityFrame)
local F32 = require(Core.F32)
local SensingRules = require(Core.SensingRules)
local Vocabulary = require(Core.Vocabulary)
local InspectionCatalog = require(Core.InspectionCatalog)
local InspectionFocus = require(ServerScriptService.Core.InspectionFocus)
local SensorService = require(script.Parent.SensorService)
local NightService = require(script.Parent.NightService)

local STEP = F32.r(0.1) -- 샘플 간격(유니티 float 0.1)
local State = Vocabulary.InspectionState

local InspectionSensor = {}

local focusRemote = Shared.Remotes:WaitForChild("InspectionFocus")
local reportRemote = Shared.Remotes:WaitForChild("InspectionReport")

local entries = {} -- player -> { run, focus }
local lastRequest = {} -- player -> os.clock()

local function payloadOf(run, id)
	if id == "" then return nil end
	local item = InspectionCatalog.Find(id)
	if not item then return nil end
	local state = run.Board:StateOf(id)
	return {
		id = id,
		name = item.Name,
		ok = InspectionCatalog.ReportWord(id, false),
		bad = InspectionCatalog.ReportWord(id, true),
		reported = state ~= State.Pending,
		anomaly = state == State.ReportedAnomaly,
	}
end

local function entryOf(player)
	local run = NightService.RunOf(player)
	if not run then return nil end
	local e = entries[player]
	if e and e.run == run then return e end
	local focus = InspectionFocus.new()
	e = { run = run, focus = focus }
	entries[player] = e
	run.Bus.InspectionPlanned:Connect(function() focus:Reset() end)
	focus.FocusChanged:Connect(function(id)
		focusRemote:FireClient(player, "focus", payloadOf(run, id))
	end)
	return e
end

local function onSampled(player, _, gazeId, _, feetU)
	local e = entryOf(player)
	if not e then return end
	e.focus:Sample(e.run, function(targetId)
		local point = SensorService.PointOf(targetId, player)
		if not point then return nil end
		return SensingRules.HorizontalDistance(feetU, UnityFrame.PointToUnity(point))
	end, gazeId, STEP)
	local cut = e.run:ReportInterrupted()
	if cut ~= (e.cut == true) then
		e.cut = cut
		focusRemote:FireClient(player, "interrupt", cut)
	end
end

local function onReport(player, anomaly)
	if anomaly == "hold" then
		local e = entryOf(player)
		if e then e.focus:NoteHold(e.run) end
		return
	end
	if type(anomaly) ~= "boolean" then return end
	local now = os.clock()
	if now - (lastRequest[player] or 0) < 0.2 then return end -- 연타 방지
	lastRequest[player] = now
	local e = entryOf(player)
	if not e or e.run:ReportInterrupted() then return end
	local report = e.focus:TryReport(e.run, anomaly)
	focusRemote:FireClient(player, "result", {
		accepted = report.Accepted,
		id = report.ItemId,
		anomaly = anomaly,
		outcome = tostring(Vocabulary.ReportOutcomeName[report.Outcome]),
		reason = tostring(Vocabulary.ReportRejectionName[report.Rejection]),
	})
end

-- 지금 보고 포커스인 항목(없으면 ""). 연출이 가짜 놀람을 미룰 때 본다.
function InspectionSensor.FocusOf(player)
	local e = entries[player]
	return e and e.focus.Focus or ""
end

function InspectionSensor.Start()
	SensorService.Sampled:Connect(onSampled)
	reportRemote.OnServerEvent:Connect(onReport)
	Players.PlayerRemoving:Connect(function(p)
		entries[p] = nil
		lastRequest[p] = nil
	end)
end

return InspectionSensor
