--[[
	BodyService — 몸 계기(BodyMeter.cs)의 서버 쪽. 플레이어마다 생존 수치를 재서 층과 경계 신호만 그 플레이어에게 보낸다(수치는 보내지 않는다).
	Remotes.Direction으로 "body"{hear, light, layout}(층이 바뀔 때) · "bodySignal"{axis}(그 밤 처음 70·85를 넘을 때). 받는 쪽: 클라이언트 BodyMeter.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BodyWatch = require(ServerScriptService.Core.BodyWatch)
local NightService = require(script.Parent.NightService)

local STEP = 0.1 -- 재는 간격(초) — 유니티는 매 프레임

local BodyService = {}

function BodyService.Start()
	local remote = ReplicatedStorage.Shared.Remotes:WaitForChild("Direction")
	local states = {} -- player -> { run, watch, sent = 보낸 층 }

	NightService.RunCreated:Connect(function(player, run)
		local st = { run = run, watch = BodyWatch.new(), sent = "0,0,0" }
		states[player] = st
		run.Bus.NightRestarted:Connect(function(result)
			st.watch:OnRestarted(result.Axis, os.clock())
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < STEP then
			return
		end
		acc = 0
		for player, st in states do
			local run = st.run
			local tiers, signals = st.watch:Sample(function(axis)
				return run.Axes:GetValue(axis)
			end, run:IsNightActive() and not run:IsCaptured(), run.Board and run.Board.Plan, os.clock())
			local key = table.concat(tiers, ",")
			if key ~= st.sent then
				st.sent = key
				remote:FireClient(player, "body", { hear = tiers[1], light = tiers[2], layout = tiers[3] })
			end
			for _, axis in signals do
				remote:FireClient(player, "bodySignal", { axis = axis })
			end
		end
	end)
end

return BodyService
