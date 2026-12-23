--[[
	RoomDarkness — 불 꺼진 교실(내 화면). 정본: RoomDarkness.cs(DarkRooms·LateUpdate) · LightGroup.Tint.
	교실 두 곳(1-1·1-3)의 맵 천장 등을 늘 꺼 두고, C4로 그 방이 물든 동안만 물든 색으로 켠다.
	매 프레임 맞추므로 소등·깜빡임이 같은 등을 되켜도 다시 꺼지고, 스트리밍으로 늦게 들어온 등도 꺼진다.
	옮기지 않은 것: 구운 빛 배수(Roblox는 구운 빛이 없다) · 등 표면 발광 끄기(Roblox 등에는 발광 맵이 없다) · 소등 방 밝기(BlackoutRooms).
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapData = require(Shared.MapData)
local UnityFrame = require(Shared.UnityFrame)

local S = UnityFrame.ToStuds
local DARK_ROOMS = { Classroom_1_1 = true, Classroom_1_3 = true }

local RoomDarkness = {}

local tracked = {} -- Light -> { room, color, brightness }(맵에 저장된 값)
local tints = {} -- 방 이름 -> { color, scale }

-- 그 점이 어느 불 꺼진 방의 등 자리인지. 천장 등은 상자 위에 있어 높이는 넉넉히(CollectLamps).
function RoomDarkness.RoomAt(position)
	for _, z in MapData.Zones do
		if DARK_ROOMS[z.Space] and not z.OutOfScope then
			local d = position - z.Box.Center - Vector3.new(0, S(1), 0)
			local h = z.Box.Size / 2 + Vector3.new(S(0.25), S(2), S(0.25))
			if math.abs(d.X) <= h.X and math.abs(d.Y) <= h.Y and math.abs(d.Z) <= h.Z then
				return z.Space
			end
		end
	end
	return nil
end

function RoomDarkness.Track(light)
	if tracked[light] or not light:IsA("Light") then
		return
	end
	local holder = light.Parent
	local at = holder:IsA("Attachment") and holder.WorldPosition or holder:IsA("BasePart") and holder.Position
	local room = at and RoomDarkness.RoomAt(at)
	if room then
		tracked[light] = { room = room, color = light.Color, brightness = light.Brightness }
	end
end

-- 그 방 등을 물들여 켠다. 돌려주는 함수를 부르면 되돌린다.
function RoomDarkness.Tint(room, color, scale)
	local tint = { color = color, scale = scale }
	tints[room] = tint
	return function()
		if tints[room] == tint then
			tints[room] = nil
		end
	end
end

function RoomDarkness.Step()
	for light, base in tracked do
		local tint = tints[base.room]
		light.Color = tint and tint.color or base.color
		light.Brightness = base.brightness * (tint and tint.scale or 1)
		light.Enabled = tint ~= nil
	end
end

function RoomDarkness.Start()
	local map = workspace:WaitForChild("RobloxTest_Map")
	map.DescendantAdded:Connect(RoomDarkness.Track)
	for _, d in map:GetDescendants() do
		RoomDarkness.Track(d)
	end
	RunService.RenderStepped:Connect(RoomDarkness.Step)
end

return RoomDarkness
