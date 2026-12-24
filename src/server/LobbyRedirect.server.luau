--[[
	LobbyRedirect — 게임(야간 근무)은 체험의 시작 플레이스라 접속하면 여기로 들어온다.
	팀 전용 예약 서버가 아니면 로비로 보낸다. 로비에서 출발한 팀은 예약 서버(PrivateServerId 있음)라 그대로 남는다.
	Studio에서는 동작하지 않는다(텔레포트 불가).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local LOBBY_PLACE_ID = 85140916320333
local RETRY_SECONDS = 5
local MAX_TRIES = 3

if RunService:IsStudio() or game.PrivateServerId ~= "" then
	return
end

local tries = {}

local function send(player)
	tries[player] = (tries[player] or 0) + 1
	if tries[player] > MAX_TRIES then
		player:Kick("로비로 이동하지 못했어요. 다시 접속해 주세요.")
		return
	end
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, LOBBY_PLACE_ID, { player })
	if not ok then
		warn("[LobbyRedirect] 이동 실패:", player.Name, err)
		task.delay(RETRY_SECONDS, function()
			if player.Parent == Players then
				send(player)
			end
		end)
	end
end

TeleportService.TeleportInitFailed:Connect(function(player, _, message)
	warn("[LobbyRedirect] TeleportInitFailed:", player.Name, message)
	task.delay(RETRY_SECONDS, function()
		if player.Parent == Players then
			send(player)
		end
	end)
end)
Players.PlayerRemoving:Connect(function(player)
	tries[player] = nil
end)
Players.PlayerAdded:Connect(send)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(send, player)
end
