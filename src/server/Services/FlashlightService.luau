--[[
	FlashlightService — 플레이어별 손전등 켜짐 상태(서버 기록). 캐릭터 속성 FlashlightOn.
	배터리 소모(다음 단계)가 이 값을 기준으로 다룬다. 서버가 강제로 끌 때는 ForceOff.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage.Shared.Remotes.FlashlightState

local FlashlightService = {}

local changed = Instance.new("BindableEvent")
FlashlightService.Changed = changed.Event -- (player, on)

-- 켜기 허용 여부(서버 가드). 배터리가 붙으면 BatteryService.Start가 덮어쓴다(빈 배터리·교체 중 거부).
FlashlightService.CanTurnOn = function(player)
	return true
end

local last = {}

function FlashlightService.IsOn(player)
	local c = player.Character
	return c ~= nil and c:GetAttribute("FlashlightOn") == true
end

function FlashlightService.Set(player, on)
	local c = player.Character
	if not c or c:GetAttribute("FlashlightOn") == on then
		return
	end
	if on and not FlashlightService.CanTurnOn(player) then
		return
	end
	c:SetAttribute("FlashlightOn", on)
	changed:Fire(player, on)
end

function FlashlightService.Start()
	remote.OnServerEvent:Connect(function(player, on)
		if type(on) ~= "boolean" then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < 0.05 then
			return
		end
		last[player] = now
		FlashlightService.Set(player, on)
	end)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return FlashlightService
