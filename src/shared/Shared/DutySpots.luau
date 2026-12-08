--[[
	DutySpots — 근무 지시 물건의 자리(stud). 서버(DutyService)의 거리 검증과 클라이언트(DutyController)의 겉모습이 같은 값을 쓴다.
	정본: DutyCards.cs(카드 자리·서랍 열림 하한) · DutyPickupItem.cs · DutyLogBook.cs · ShiftEndPhone.cs. 씬 좌표는 MapData.Duty(유니티 덤프).
]]

local MapData = require(script.Parent.MapData)

local M = 1 / 0.28
local DRAWER_OPEN_MIN = 0.12 * M -- 이만큼 열려야 서랍 속 카드를 집는다
local FRONT_INSET = 0.08 * M

local DutySpots = {}

DutySpots.Reach = table.freeze({
	Pickup = 2.1 * M, -- 책·카드·열쇠함
	Sign = 1.6 * M, -- 근무일지
	Phone = 1.8 * M,
})

-- 1-3 교탁 서랍 모델(Openables에 DutyDrawer 속성)과 움직이는 파트. 스트리밍 전이면 nil.
function DutySpots.ClassroomDrawer()
	local map = workspace:FindFirstChild("RobloxTest_Map")
	local openables = map and map:FindFirstChild("Openables")
	if not openables then return nil end
	for _, model in openables:GetChildren() do
		if model:GetAttribute("DutyDrawer") then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part:GetAttribute("ClosedCFrame") then
					return model, part
				end
			end
		end
	end
	return nil
end

function DutySpots.DrawerIsOpen(part)
	return (part.Position - part:GetAttribute("ClosedCFrame").Position).Magnitude >= DRAWER_OPEN_MIN
end

-- 서랍 안 앞쪽 바닥의 카드 CFrame(서랍을 따라 움직인다).
function DutySpots.ClassroomCard(part)
	local out = part:GetAttribute("Move").Unit
	local size = part.Size
	local half = (math.abs(out:Dot(part.CFrame.RightVector)) * size.X
		+ math.abs(out:Dot(part.CFrame.UpVector)) * size.Y
		+ math.abs(out:Dot(part.CFrame.LookVector)) * size.Z) / 2
	local spot = part.Position + out * math.max(0, half - FRONT_INSET)
	local y = part.Position.Y - size.Y / 2 + 0.012 * M + MapData.Duty.CardSize.Y / 2 + 0.002 * M
	return CFrame.new(spot.X, y, spot.Z) * part.CFrame.Rotation * CFrame.Angles(0, math.rad(12), 0)
end

return table.freeze(DutySpots)
