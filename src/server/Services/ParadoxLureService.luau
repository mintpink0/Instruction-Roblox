--[[
	ParadoxLureService — 역설 문자의 「점검」 미끼(서버). 정본: ParadoxLure.cs. 켜지는 조건은 Core/ParadoxLures.
	켜진 미끼가 바뀔 때만 그 플레이어에게 NightHud "lures"로 전체 목록 {key, mesh, at}을 보낸다. 누르기와 글은 클라(LureController)가 하고 서버는 받지 않는다.
	외부 API: Start, Flush(player, feet, seconds) → 물이 내려간 변기에서 소리가 날 자리(없으면 nil)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local LureData = require(Shared.LureData)
local UnityFrame = require(Shared.UnityFrame)
local ParadoxLures = require(ServerScriptService.Core.ParadoxLures)
local NightService = require(script.Parent.NightService)
local InspectionAnomalyService = require(script.Parent.InspectionAnomalyService)

local ParadoxLureService = {}

local hudRemote = Shared.Remotes:WaitForChild("NightHud")
local entries = {} -- player -> { lures, sent = 마지막에 보낸 key 목록 }

function ParadoxLureService.Flush(player, feet, seconds)
	local e = entries[player]
	local toilet = e and e.lures:Flush(feet, seconds, os.clock(), function(t)
		return InspectionAnomalyService.HasWaterAt(player, t.At) -- 핏물로 바뀐 변기는 빼고(ToiletBowls.Nearest)
	end)
	return toilet and toilet.Pivot + Vector3.yAxis * UnityFrame.ToStuds(LureData.FlushSoundUp)
end

function ParadoxLureService.Start()
	NightService.RunCreated:Connect(function(player, run)
		local lures = ParadoxLures.new(run)
		entries[player] = { lures = lures, sent = "" }
		run.Bus.InspectionPlanned:Connect(function() lures:NewNight() end)
	end)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for player, e in entries do
			local list, keys = e.lures:View(now), {}
			for i, l in list do keys[i] = l.key end
			local sent = table.concat(keys, " ")
			if sent == e.sent then continue end
			e.sent = sent
			hudRemote:FireClient(player, "lures", list)
		end
	end)
	Players.PlayerRemoving:Connect(function(player) entries[player] = nil end)
end

return ParadoxLureService
