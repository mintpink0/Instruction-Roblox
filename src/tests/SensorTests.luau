--[[
	SensorTests — UnityFrame(좌표·yaw 환산)와 SensorService의 정적 판정(공간·문 중심)을 유니티 실측값으로 고정한다.
	실행: require(game.ServerStorage.DevTools.SensorTests).run() → { pass, fail, lines }
	유니티 실측값(2026-12-03, PlayScene): ShiftEndPhone (31.292, 2.110, 47.475) m, 대상 콜라이더 bounds 중심(아래 DOOR_CENTERS·BOX_CENTERS).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local UnityFrame = require(ReplicatedStorage.Shared.UnityFrame)
local MapData = require(ReplicatedStorage.Shared.MapData)
local Space = require(ReplicatedStorage.Shared.Core.Vocabulary).SpaceId
local SensorService = require(ServerScriptService.Services.SensorService)
local SensingRules = require(ReplicatedStorage.Shared.Core.SensingRules)
local BatteryRules = require(ReplicatedStorage.Shared.Config.BatteryRules)

-- 문: 유니티 판정 콜라이더 bounds 중심(m)
local DOOR_CENTERS = {
	["corridor.door.11"] = Vector3.new(49.41, 1.80, 49.03),
	["science.door"] = Vector3.new(53.68, 1.80, 41.07),
	["toilet.stall.inner"] = Vector3.new(5.23, 2.64, 33.70),
	["corridor.door.auto"] = Vector3.new(44.00, 2.59, 44.05),
	["toilet.door"] = Vector3.new(-2.18, 2.59, 33.99),
	["corridor.door.back"] = Vector3.new(30.06, 2.59, 38.00),
	["toilet.stall.outer"] = Vector3.new(3.23, 2.64, 33.70),
}
-- 상자: 유니티 BoxCollider 중심(m)
local BOX_CENTERS = {
	["inspect.T-2"] = Vector3.new(3.86, 2.64, 34.18),
	["inspect.C-3"] = Vector3.new(52.74, 1.73, 33.16),
	["inspect.K-1"] = Vector3.new(32.86, 2.33, 47.56),
	["inspect.L-1"] = Vector3.new(9.82, 1.94, 43.76),
}

local M = {}

function M.run()
	local DOOR_CENTERS, BOX_CENTERS = table.clone(DOOR_CENTERS), table.clone(BOX_CENTERS) -- 다시 실행해도 같은 결과가 나오게 사본으로 쓴다
	local pass, fail, lines = 0, 0, {}
	local function check(ok, name, detail)
		if ok then
			pass += 1
		else
			fail += 1
			table.insert(lines, "실패: " .. name .. (detail and (" — " .. detail) or ""))
		end
	end
	local function near(a, b, tol)
		return (a - b).Magnitude <= tol
	end

	-- 1. 왽복 변환 (유니티 → Roblox → 유니티, Roblox → 유니티 → Roblox)
	local unityPts = { Vector3.new(0, 0, 0), Vector3.new(31.292, 2.11, 47.475), Vector3.new(-12.5, 1.5, 99.9), Vector3.new(70, 4.3, -3.2) }
	for i, u in ipairs(unityPts) do
		local back = UnityFrame.PointToUnity(UnityFrame.PointToRoblox(u))
		check(near(back, u, 1e-4), "유니티→Roblox→유니티 #" .. i, tostring(back)) -- Vector3는 float32라 1e-6 내외 오차가 난다
	end
	local robloxPts = { Vector3.new(0, 0, 0), Vector3.new(-34.757, 7.5357, 66.5536), Vector3.new(120.5, 9.1, -80.25) }
	for i, r in ipairs(robloxPts) do
		local back = UnityFrame.PointToRoblox(UnityFrame.PointToUnity(r))
		check(near(back, r, 1e-4), "Roblox→유니티→Roblox #" .. i, tostring(back))
	end

	-- 2. 오프셋 출처: 유니티 실측 ShiftEndPhone이 MapData와 일치(오프셋 (77,0,-103)이 있어야 맞는다)
	local phone = UnityFrame.PointToRoblox(Vector3.new(31.292, 2.11, 47.475))
	check(near(phone, MapData.ShiftEndPhone, 0.01), "ShiftEndPhone 오프셋 대조", tostring(phone) .. " vs " .. tostring(MapData.ShiftEndPhone))

	-- 2b. 사다리 방 기본 빛(DirectionService.Start): 하나만, 유니티 자리(52.3, 5.0, 33.9). 서버 시작이 중간에 멈추면 여기서 걸린다.
	local lamps = {}
	for _, c in workspace:GetChildren() do
		if c.Name == "사다리 방 기본 빛" then
			table.insert(lamps, c)
		end
	end
	check(#lamps == 1, "사다리 방 빛 하나", tostring(#lamps))
	check(lamps[1] and near(UnityFrame.PointToUnity(lamps[1].Position), Vector3.new(52.3, 5, 33.9), 0.01), "사다리 방 빛 자리")

	-- 2c. 무대 자리마다 방향(Look)이 있어야 대역이 플레이어가 아니라 씬이 정한 쪽을 본다(DirectionService.spawnStandIn)
	local noLook = {}
	for _, a in MapData.StageAnchors do
		if typeof(a.Look) ~= "Vector3" or math.abs(a.Look.Magnitude - 1) > 0.001 then
			table.insert(noLook, a.Id)
		end
	end
	check(#MapData.StageAnchors > 0 and #noLook == 0, "무대 자리 방향", table.concat(noLook, ", "))

	-- 3. yaw 부호: Roblox 방향 → 유니티 동서남북(북=+Z 0°, 동=+X 90°)
	local function yawIs(look, want, name)
		local got = UnityFrame.YawDegrees(look)
		local d = math.abs((got - want + 180) % 360 - 180)
		check(d < 1e-3, "yaw " .. name, string.format("got %.6f want %.6f", got, want)) -- CFrame.Angles는 float32 회전이라 1e-5도 정도 오차
	end
	yawIs(Vector3.new(0, 0, 1), 0, "Roblox +Z = 북 0°")
	yawIs(Vector3.new(-1, 0, 0), 90, "Roblox −X = 동 90°")
	yawIs(Vector3.new(0, 0, -1), 180, "Roblox −Z = 남 180°")
	yawIs(Vector3.new(1, 0, 0), 270, "Roblox +X = 서 270°")
	yawIs(Vector3.new(-1, 0, 1).Unit, 45, "북동 45°")
	-- CameraController 시점 yaw(실제 캡터 루트 회전): yaw 0 = −Z, −90 = +X, 90 = −X
	yawIs(CFrame.Angles(0, math.rad(0), 0).LookVector, 180, "카메라 yaw 0°(−Z) = 남")
	yawIs(CFrame.Angles(0, math.rad(-90), 0).LookVector, 270, "카메라 yaw −90°(+X) = 서")
	yawIs(CFrame.Angles(0, math.rad(90), 0).LookVector, 90, "카메라 yaw 90°(−X) = 동")
	yawIs(CFrame.Angles(0, math.rad(180), 0).LookVector, 0, "카메라 yaw 180°(+Z) = 북")
	-- 사인/코사인 공식(FinalRuleBook.Forward)이 원래 방향을 돌려주는지: Forward(yaw) = (sin, 0, cos) = DirToUnity(look)
	for _, look in ipairs({ Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0.6, 0, -0.8), Vector3.new(-0.28, 0, 0.96) }) do
		local r = math.rad(UnityFrame.YawDegrees(look))
		local fwd = Vector3.new(math.sin(r), 0, math.cos(r))
		check(near(fwd, UnityFrame.DirToUnity(look), 1e-9), "Forward(yaw) = DirToUnity(look)", tostring(look))
	end
	-- 고개 각도: 위 +
	check(math.abs(UnityFrame.PitchDegrees(Vector3.new(0, 1, 0)) - 90) < 1e-6 and math.abs(UnityFrame.PitchDegrees(Vector3.new(0, -1, 0)) + 90) < 1e-6
		and math.abs(UnityFrame.PitchDegrees(Vector3.new(0, 0, 1))) < 1e-6, "pitch 위 +")

	-- 4. 공간 판정(SpaceZones.SpaceAt): 시작 자리는 경비실, 스코프 밖 상자는 None, 방 밖 건물 안은 복도, 밖은 None
	check(SensorService.SpaceAt(MapData.PlayerStart.Position) == Space.SecurityRoom, "PlayerStart = 경비실")
	local oos
	for _, z in ipairs(MapData.Zones) do
		if z.OutOfScope then
			oos = z
		end
	end
	check(oos ~= nil and SensorService.SpaceAt(oos.Box.Center) == Space.None, "스코프 밖 상자 = None")
	local bc, bs = MapData.Building.Center, MapData.Building.Size
	local foundCorridor = false
	for x = bc.X - bs.X / 2, bc.X + bs.X / 2, 4 do
		for z = bc.Z - bs.Z / 2, bc.Z + bs.Z / 2, 4 do
			if SensorService.SpaceAt(Vector3.new(x, bc.Y, z)) == Space.Corridor then
				foundCorridor = true
			end
		end
	end
	check(foundCorridor, "방 밖 건물 안 = 복도")
	check(SensorService.SpaceAt(bc + Vector3.new(bs.X, 0, 0)) == Space.None, "건물 밖 = None")
	-- Bounds.Contains는 경계 포함
	local z6 = MapData.Zones[6]
	check(SensorService.SpaceAt(z6.Box.Center + z6.Box.Size / 2) == Space.SecurityRoom, "상자 경계는 안쪽(유니티 Bounds.Contains)")

	-- 5. 응시 기준점: 문 중심과 상자 중심이 유니티 콜라이더 bounds 중심과 가깝다(문 0.5 m, 상자 0.05 m)
	local map = workspace:FindFirstChild("RobloxTest_Map")
	if map then
		for _, m in ipairs(map.Openables:GetChildren()) do
			local id = m:GetAttribute("JudgeId")
			if id and DOOR_CENTERS[id] then
				local c = SensorService.CenterOf({ kind = "Door", inst = m })
				local d = c and (UnityFrame.PointToUnity(c) - DOOR_CENTERS[id]).Magnitude or math.huge
				check(d <= 0.5, "문 중심 " .. id, string.format("어긋남 %.3f m", d))
				DOOR_CENTERS[id] = nil
			end
		end
		for id in pairs(DOOR_CENTERS) do
			check(false, "문 모델 없음: " .. id)
		end
		for _, p in ipairs(map.JudgeTargets:GetChildren()) do
			local id = p:GetAttribute("JudgeId")
			if id and BOX_CENTERS[id] then
				local d = (UnityFrame.PointToUnity(SensorService.CenterOf({ kind = "Box", inst = p })) - BOX_CENTERS[id]).Magnitude
				check(d <= 0.05, "상자 중심 " .. id, string.format("어긋남 %.3f m", d))
				BOX_CENTERS[id] = nil
			end
		end
		for id in pairs(BOX_CENTERS) do
			check(false, "상자 파트 없음: " .. id)
		end
		-- 기준점만 있는 대상(L1·L4·S1·S3): 여기가 nil이면 그 수칙이 판정되지 않는다
		for _, p in ipairs(map.JudgeTargets:GetChildren()) do
			if p:GetAttribute("JudgeKind") == "Point" then
				check(SensorService.CenterOf({ kind = "Point", inst = p }) == p.Position, "기준점 " .. p:GetAttribute("JudgeId"))
			end
		end
	else
		check(false, "RobloxTest_Map 없음")
	end

	-- 배터리 비춤 사거리(유니티 BatteryTests:63·:84·:182 대응, m 단위)
	local full, low = BatteryRules.BeamRange(0.11), BatteryRules.BeamRange(0.09)
	check(full == SensingRules.BeamRange, "배터리 0.11 → 기본 사거리")
	check(low == BatteryRules.BeamRange(0) and low < full, "배터리 0.09 → 위험 구간 사거리", tostring(low))
	check(BatteryRules.BeamRange(BatteryRules.LowBelow) == full, "배터리 경계(LowBelow) → 기본 사거리(엄격한 <)")
	check(BatteryRules.BeamRange(nil) == full, "배터리 상태 없음 → 기본 사거리")
	local o, fwd, p7 = Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(0, 0, 7)
	check(SensingRules.InBeam(o, fwd, p7, full), "7 m 지점: 기본 사거리 안")
	check(not SensingRules.InBeam(o, fwd, p7, low), "7 m 지점: 위험 구간 사거리 밖(m 단위)")

	-- R 교체 거부(BatteryRules.SwapRefusal: 교체 중 → 조용히, 소등 → 문구, 0.9 이상 → 문구, 예비 없음 → 조용히)
	local R = BatteryRules
	check(R.SwapRefusal(0.5, 1, true, false) == false, "R: 교체 중이면 조용히 거부")
	check(R.SwapRefusal(0.5, 0, false, false) == false, "R: 예비 없으면 조용히 거부")
	check(R.SwapRefusal(0.5, 1, false, true) == R.Text.Blackout, "R: 소등 중 거부 문구")
	check(R.SwapRefusal(0.95, 1, false, true) == R.Text.Blackout, "R: 소등이 0.9 이상보다 먼저")
	check(R.SwapRefusal(R.SwapBlockCharge, 1, false, false) == "배터리가 아직 충분합니다 (90%)", "R: 0.9 이상이면 거부(경계 포함)")
	check(R.SwapRefusal(0.89, 1, false, false) == nil, "R: 0.89·예비 1 → 교체 가능")

	-- 소등(BatteryService.BlackoutStart/End): 실제 플레이어 속성으로 확인하고 되돌린다(Play 서버에 플레이어가 있을 때만).
	-- 테스트의 require는 Start 안 된 별도 모듈 사본이라 CanTurnOn(Start가 덮어씀)은 보지 않고 BlackoutDark 속성으로 확인한다.
	local player = game:GetService("Players"):GetPlayers()[1]
	if player then
		local BatteryService = require(ServerScriptService.Services.BatteryService)
		local FlashlightService = require(ServerScriptService.Services.FlashlightService)
		local keep = {}
		for _, a in { "BatterySpare", "BatterySwapping", "BatterySwapBlocked", "BlackoutDark" } do
			keep[a] = player:GetAttribute(a)
		end
		local wasOn = FlashlightService.IsOn(player)
		player:SetAttribute("BatterySwapping", true)
		player:SetAttribute("BatterySpare", 0)
		BatteryService.BlackoutStart(player, 60)
		check(player:GetAttribute("BlackoutDark") == true, "소등: 켜기 막힘(BlackoutDark)")
		check(player:GetAttribute("BatterySwapBlocked") == true, "소등: R 막힘")
		check(not FlashlightService.IsOn(player), "소등: 손전등 꺼짐")
		check(player:GetAttribute("BatterySwapping") == false and player:GetAttribute("BatterySpare") == 0, "소등: 갈던 중이면 취소·예비 그대로")
		BatteryService.BlackoutStart(player, 60) -- 겹친 소등
		BatteryService.BlackoutEnd(player)
		check(player:GetAttribute("BatterySwapBlocked") == true, "소등 겹침: 하나 끝나도 R 막힘 유지")
		BatteryService.BlackoutEnd(player)
		check(player:GetAttribute("BatterySwapBlocked") == false and player:GetAttribute("BlackoutDark") == false, "소등 겹침: 둘 다 끝나면 풀림")
		BatteryService.BlackoutEnd(player) -- 0 아래로 내려가지 않음
		BatteryService.BlackoutStart(player, 60)
		check(player:GetAttribute("BatterySwapBlocked") == true, "소등: 끝을 더 불러도 다음 소등은 정상")
		BatteryService.BlackoutEnd(player)
		-- 갈던 중 취소(새 밤·붙잡힘·재시작): 예비는 다 갈았을 때 쓰므로 그대로다
		player:SetAttribute("BatterySwapping", true)
		player:SetAttribute("BatterySpare", 1)
		BatteryService.CancelSwap(player)
		check(player:GetAttribute("BatterySwapping") == false and player:GetAttribute("BatterySpare") == 1, "교체 취소: 예비 그대로")
		for a, v in keep do
			player:SetAttribute(a, v)
		end
		if wasOn then
			FlashlightService.Set(player, true)
		end
	end

	-- 막힌 문은 닫힌 자세 · 교탁 서랍은 몸통과 이어짐(DoorService.register)
	local ajar, unlinked, drawers = {}, {}, 0
	for _, model in game:GetService("CollectionService"):GetTagged("Openable") do
		for _, p in model:GetDescendants() do
			local closed = p:IsA("BasePart") and p:GetAttribute("ClosedCFrame")
			if not closed then continue end
			if model:GetAttribute("Kind") == "Sealed" and (not near(p.Position, closed.Position, 0.01) or p.CFrame.LookVector:Dot(closed.LookVector) < 0.9999) then
				table.insert(ajar, model.Name)
			end
			if string.find(p.Name, "TeacherTable_Drawer", 1, true) then
				drawers += 1
				local body = model:FindFirstChild("AimBody")
				local back = body and body.Value and body.Value:FindFirstChild("InteractTarget")
				if not back or back.Value ~= model then table.insert(unlinked, model.Name) end
			end
		end
	end
	check(#ajar == 0, "막힌 문은 닫힌 채 시작", table.concat(ajar, ", "))
	check(drawers > 0 and #unlinked == 0, "교탁 몸통과 서랍 연결", table.concat(unlinked, ", "))

	table.insert(lines, 1, string.format("SensorTests: 통과 %d / 실패 %d", pass, fail))
	return { pass = pass, fail = fail, lines = lines }
end

return M
