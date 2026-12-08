local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local StarterGui = game:GetService("StarterGui")

local EXPECT = {
	Offset = Vector3.new(77, 0, -103),
	Spawn = Vector3.new(-23, 5.46, 45.5),
	DoorwayWalls = 49,
	Openables = 59, -- 59번째 = 1-3 교탁 서랍(근무 지시 W17)
	Kinds = { Storage = 33, Openable = 7, Sealed = 19 },
	Motions = { Hinge = 75, Slide = 9 },
	ClosedTolerance = 0.05,
	FallY = -50,
	MaxExamples = 5,
	YieldEvery = 1500,
}

local MODEL_ATTRS = { "UnityPath", "Kind", "KeyEnabled", "OpenedAtStart", "OpenTime", "CloseTime" }
local INTERACT_ATTRS = { "InteractKind", "Prompt", "Range", "Enabled" }

return function()
	local out, nFail, nWarn = {}, 0, 0
	local function fail(m) nFail += 1; table.insert(out, "[실패] " .. m) end
	local function warn_(m) nWarn += 1; table.insert(out, "[경고] " .. m) end
	local function pass(m) table.insert(out, "[통과] " .. m) end
	local function few(t)
		local s = {}
		for i = 1, math.min(#t, EXPECT.MaxExamples) do s[i] = t[i] end
		local extra = #t > EXPECT.MaxExamples and (" 외 " .. (#t - EXPECT.MaxExamples) .. "개") or ""
		return table.concat(s, ", ") .. extra
	end
	local function report(list, label, isFail)
		if #list > 0 then
			local m = label .. " " .. #list .. "개: " .. few(list)
			if isFail then fail(m) else warn_(m) end
			return false
		end
		return true
	end
	local function v3(v) return string.format("(%d, %d, %d)", math.floor(v.X + 0.5), math.floor(v.Y + 0.5), math.floor(v.Z + 0.5)) end

	local map = workspace:FindFirstChild("RobloxTest_Map")
	if not map then
		fail("workspace.RobloxTest_Map 없음 — 맵 검사 생략")
	else
		local off = map:GetAttribute("OffsetFromExportCoords")
		if typeof(off) ~= "Vector3" or (off - EXPECT.Offset).Magnitude > 0.01 then
			fail("OffsetFromExportCoords = " .. tostring(off) .. " (기대 " .. v3(EXPECT.Offset) .. ")")
		else
			pass("좌표 기준 " .. v3(off))
		end

		local backupIds = {}
		local backup = ServerStorage:FindFirstChild("RobloxTest_fix2_replaced_backup")
		if backup then
			for _, d in backup:GetDescendants() do
				if d:IsA("MeshPart") and d.MeshId ~= "" then backupIds[d.MeshId] = true end
			end
		end

		local openables = map:FindFirstChild("Openables")
		local nParts, i = 0, 0
		local unanchored, fallen, oldBook = {}, {}, {}
		local doorwayCount, doorwayBad = 0, {}
		local motionCount = { Hinge = 0, Slide = 0 }
		local motionBad, notClosed, noCollide, outside = {}, {}, {}, {}

		for _, d in map:GetDescendants() do
			i += 1
			if i % EXPECT.YieldEvery == 0 then task.wait() end
			if not d:IsA("BasePart") then continue end
			nParts += 1
			if not d.Anchored then table.insert(unanchored, d.Name) end
			if d.Position.Y < EXPECT.FallY then table.insert(fallen, d.Name) end

			if d:IsA("MeshPart") then
				if backupIds[d.MeshId] then table.insert(oldBook, d.Name) end
				if string.find(d.Name, "Doorway", 1, true) then
					doorwayCount += 1
					if d.CollisionFidelity ~= Enum.CollisionFidelity.PreciseConvexDecomposition then
						table.insert(doorwayBad, d.Name)
					end
				end
			end

			local motion = d:GetAttribute("Motion")
			if motion ~= nil then
				motionCount[motion] = (motionCount[motion] or 0) + 1
				local cc = d:GetAttribute("ClosedCFrame")
				local okAttrs = typeof(cc) == "CFrame" and d:GetAttribute("OrigParent") ~= nil
				if motion == "Hinge" then
					okAttrs = okAttrs and d:GetAttribute("Pivot") ~= nil and d:GetAttribute("Axis") ~= nil
						and typeof(d:GetAttribute("Angle")) == "number"
				elseif motion == "Slide" then
					okAttrs = okAttrs and d:GetAttribute("Move") ~= nil
				else
					okAttrs = false
				end
				if not okAttrs then table.insert(motionBad, d.Name) end
				if typeof(cc) == "CFrame" and (d.Position - cc.Position).Magnitude > EXPECT.ClosedTolerance then
					table.insert(notClosed, d.Name)
				end
				if not d.CanCollide then table.insert(noCollide, d.Name) end
				if not (openables and d:IsDescendantOf(openables)) then table.insert(outside, d.Name) end
			end
		end

		pass("맵 파트 " .. nParts .. "개 순회")
		if report(unanchored, "Anchored 꺼진 파트", true) then pass("모든 파트 Anchored") end
		report(fallen, "Y < " .. EXPECT.FallY .. " 파트", true)
		if backup then
			if report(oldBook, "감량된 옛 책 메시(백업과 같은 MeshId) 사용", true) then pass("옛 책 메시 없음") end
		else
			warn_("ServerStorage.RobloxTest_fix2_replaced_backup 없음 — 책 메시 검사 생략")
		end

		if doorwayCount ~= EXPECT.DoorwayWalls then
			warn_("Doorway 벽 " .. doorwayCount .. "개 (기대 " .. EXPECT.DoorwayWalls .. ", 새로 들여왔으면 EXPECT 갱신)")
		end
		if report(doorwayBad, "Doorway 벽 CollisionFidelity ≠ PreciseConvexDecomposition", true) then
			pass("Doorway 벽 " .. doorwayCount .. "개 충돌 설정 정상")
		end

		for k, n in EXPECT.Motions do
			if motionCount[k] ~= n then fail("Motion=" .. k .. " " .. tostring(motionCount[k]) .. "개 (기대 " .. n .. ")") end
		end
		for k, n in motionCount do
			if EXPECT.Motions[k] == nil then fail("알 수 없는 Motion 값 '" .. tostring(k) .. "' " .. n .. "개") end
		end
		local okMotion = report(motionBad, "움직이는 조각 속성 누락", true)
		okMotion = report(notClosed, "닫힘 위치(ClosedCFrame)와 어긋난 조각", false) and okMotion
		okMotion = report(noCollide, "CanCollide 꺼진 움직이는 조각", true) and okMotion
		okMotion = report(outside, "Openables 밖에 있는 움직이는 조각", true) and okMotion
		if okMotion then pass("움직이는 조각 Hinge " .. motionCount.Hinge .. " / Slide " .. motionCount.Slide) end

		if not openables then
			fail("RobloxTest_Map.Openables 없음")
		else
			local nModel, kindCount = 0, {}
			local noTag, attrBad, empty = {}, {}, {}
			for _, m in openables:GetChildren() do
				if not m:IsA("Model") then continue end
				nModel += 1
				if not CollectionService:HasTag(m, "Openable") then table.insert(noTag, m.Name) end
				for _, a in MODEL_ATTRS do
					if m:GetAttribute(a) == nil then table.insert(attrBad, m.Name .. "." .. a); break end
				end
				local k = m:GetAttribute("Kind")
				if k ~= nil then kindCount[k] = (kindCount[k] or 0) + 1 end
				local hasPiece = false
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") and d:GetAttribute("Motion") ~= nil then hasPiece = true; break end
				end
				if not hasPiece then table.insert(empty, m.Name) end
			end
			if nModel ~= EXPECT.Openables then fail("Openables Model " .. nModel .. "개 (기대 " .. EXPECT.Openables .. ")") end
			for k, n in EXPECT.Kinds do
				if kindCount[k] ~= n then fail("Kind=" .. k .. " " .. tostring(kindCount[k]) .. "개 (기대 " .. n .. ")") end
			end
			local okOpen = report(noTag, "Openable 태그 없는 모델", true)
			okOpen = report(attrBad, "속성 누락 모델", true) and okOpen
			okOpen = report(empty, "움직이는 조각이 없는 모델", true) and okOpen
			if okOpen and nModel == EXPECT.Openables then pass("Openables " .. nModel .. "개 정상") end
		end

		local doors = map:FindFirstChild("Doors")
		if doors and #doors:GetChildren() > 0 then
			warn_("RobloxTest_Map.Doors가 비어 있지 않음 (" .. #doors:GetChildren() .. "개) — 문은 Openables로 옮겼어야 함")
		end
	end

	local spawn
	for _, d in workspace:GetDescendants() do
		if d:IsA("SpawnLocation") then spawn = d; break end
	end
	if not spawn then
		fail("SpawnLocation 없음")
	elseif (spawn.Position - EXPECT.Spawn).Magnitude > 1 then
		warn_("SpawnLocation 위치 " .. v3(spawn.Position) .. " (기대 " .. v3(EXPECT.Spawn) .. ")")
	else
		pass("SpawnLocation 위치 정상")
	end

	local interactBad, nInteract = {}, 0
	for _, inst in CollectionService:GetTagged("Interactable") do
		nInteract += 1
		for _, a in INTERACT_ATTRS do
			if inst:GetAttribute(a) == nil then table.insert(interactBad, inst.Name .. "." .. a); break end
		end
	end
	if report(interactBad, "Interactable 속성 누락", true) then pass("Interactable " .. nInteract .. "개 정상") end

	local missing = {}
	local function need(parent, path, name, suffix)
		if not parent then table.insert(missing, path); return nil end
		local c = parent:FindFirstChild(name) or (suffix and parent:FindFirstChild(name .. suffix))
		if not c then table.insert(missing, path .. "." .. name .. (suffix and ("[" .. suffix .. "]") or "")) end
		return c
	end
	local shared = need(ReplicatedStorage, "ReplicatedStorage", "Shared")
	for _, n in { "Config", "Remotes", "ClientState", "UnityFrame" } do need(shared, "Shared", n) end
	need(shared and shared:FindFirstChild("Remotes"), "Shared.Remotes", "CameraSample")
	need(shared and shared:FindFirstChild("Remotes"), "Shared.Remotes", "DevCommand")
	need(shared and shared:FindFirstChild("Remotes"), "Shared.Remotes", "InspectionFocus")
	need(shared and shared:FindFirstChild("Remotes"), "Shared.Remotes", "InspectionReport")
	need(shared and shared:FindFirstChild("Remotes"), "Shared.Remotes", "InspectionOrders") -- 없으면 NightService가 WaitForChild에서 멈춘다
	need(shared and shared:FindFirstChild("Remotes"), "Shared.Remotes", "Direction") -- 없으면 DirectionService·Controller가 멈춘다
	for _, n in { "DirectionRuntime", "DirectionLocal" } do -- 연출이 런타임에만 만드는 폴더: 플레이스에 남으면 안 된다
		if not game:GetService("RunService"):IsRunning() and workspace:FindFirstChild(n) then table.insert(missing, "남은 연출 폴더 workspace." .. n) end
	end
	need(ServerScriptService, "ServerScriptService", "Main")
	local services = need(ServerScriptService, "ServerScriptService", "Services")
	for _, n in { "Character", "Interaction", "Door", "Flashlight", "Battery", "Sensor", "Night", "InspectionSensor", "Duty", "Direction", "Dev" } do need(services, "Services", n, "Service") end
	local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	need(sps, "StarterPlayerScripts", "ClientMain")
	local controllers = need(sps, "StarterPlayerScripts", "Controllers")
	for _, n in { "Camera", "Movement", "Interaction", "Flashlight", "Battery", "Sensor", "Inspection", "Duty", "Direction", "Dev" } do need(controllers, "Controllers", n, "Controller") end
	need(StarterGui, "StarterGui", "HUD")
	need(ServerStorage, "ServerStorage", "RobloxTest_Templates_fix2")
	if report(missing, "구조 누락", true) then pass("시스템 구조 정상") end

	-- P1 Core: 구조(Shared.Core 14 · ServerScriptService.Core 6 · DevTools 2)와 유니티 골든 테스트
	table.clear(missing)
	local coreShared = shared and shared:FindFirstChild("Core")
	local coreServer = ServerScriptService:FindFirstChild("Core")
	local devTools = ServerStorage:FindFirstChild("DevTools")
	for _, n in { "CoreData", "F32", "Signal", "Vocabulary", "Deltas", "Bands", "DayFloor", "NightClock", "BodyRules", "DaySummary", "RestartPolicy", "SensingRules", "ReportReadiness", "JudgeSignal" } do
		need(coreShared, "Shared.Core", n)
	end
	for _, n in { "EventBus", "FearAxisSystem", "BandResolver", "WarningLedger", "NightSnapshot", "NightClockTracker" } do
		need(coreServer, "ServerScriptService.Core", n)
	end
	for _, n in { "CoreGolden", "CoreTests" } do need(devTools, "ServerStorage.DevTools", n) end
	if report(missing, "Core 구조 누락", true) then
		pass("Core 모듈 20개 + 테스트 2개 정상")
		local okReq, T = pcall(require, devTools.CoreTests)
		if not okReq then
			fail("CoreTests 로드 실패: " .. tostring(T))
		else
			local okRun, r = pcall(T.run)
			if not okRun then
				fail("CoreTests 실행 오류: " .. tostring(r))
			elseif r.fail > 0 then
				fail("CoreTests " .. r.fail .. "건 실패 (통과 " .. r.pass .. "): " .. tostring(r.lines[2]))
			else
				pass("CoreTests " .. r.pass .. "건 통과 (유니티 골든 일치)")
			end
		end
	end

	-- P2 센서: UnityFrame 좌표·yaw 환산, 공간 판정, 응시 기준점(유니티 실측값)
	do
		local st = devTools and devTools:FindFirstChild("SensorTests")
		if not st then
			fail("DevTools.SensorTests 없음")
		else
			local c = st:Clone()
			c.Parent = devTools
			local okReq, T = pcall(require, c)
			local okRun, r = false, nil
			if okReq then okRun, r = pcall(T.run) end
			c:Destroy()
			if not okReq then
				fail("SensorTests 로드 실패: " .. tostring(T))
			elseif not okRun then
				fail("SensorTests 실행 오류: " .. tostring(r))
			elseif r.fail > 0 then
				fail("SensorTests " .. r.fail .. "건 실패 (통과 " .. r.pass .. "): " .. tostring(r.lines[2]))
			else
				pass("SensorTests " .. r.pass .. "건 통과 (UnityFrame·공간·응시 기준점)")
			end
		end
	end

	-- P2 판정 대상: MapData(유니티 PlayScene 덤프)와 맵의 JudgeTarget 파트·문 모델이 일치하는지
	do
		local md = shared and shared:FindFirstChild("MapData")
		local folder = workspace:FindFirstChild("RobloxTest_Map") and workspace.RobloxTest_Map:FindFirstChild("JudgeTargets")
		if not md or not folder then
			fail("P2 대상 구조 누락: Shared.MapData 또는 RobloxTest_Map.JudgeTargets")
		else
			local okM, data = pcall(require, md:Clone()) -- 복제: Edit 모드 require 캐시가 옛 MapData를 보여 주는 것을 막는다
			if not okM then
				fail("MapData 로드 실패: " .. tostring(data))
			else
				local want = { Box = 0, Point = 0, Openable = 0 }
				local wantIds = {}
				for _, t in ipairs(data.Targets) do
					if want[t.Kind] then want[t.Kind] += 1; wantIds[t.Ids[1]] = t.Kind end
				end
				local gotIds, bad = {}, 0
				for _, p in ipairs(folder:GetChildren()) do
					local id = p:GetAttribute("JudgeId")
					if not id or not game:GetService("CollectionService"):HasTag(p, "JudgeTarget") then bad += 1 else gotIds[id] = p:GetAttribute("JudgeKind") end
				end
				local nOpen = 0
				for _, m in ipairs(workspace.RobloxTest_Map.Openables:GetChildren()) do
					local id = m:GetAttribute("JudgeId")
					if id then gotIds[id] = "Openable"; nOpen += 1 end
				end
				local diff = {}
				for id, k in pairs(wantIds) do if gotIds[id] ~= k then table.insert(diff, id) end end
				for id in pairs(gotIds) do if not wantIds[id] then table.insert(diff, "+" .. id) end end
				if bad > 0 then fail("JudgeTargets에 JudgeId·태그 없는 파트 " .. bad .. "개") end
				if #diff > 0 then
					fail("판정 대상이 MapData와 다름: " .. table.concat(diff, ", "))
				elseif #folder:GetChildren() ~= want.Box + want.Point then
					fail("JudgeTargets 파트 수 " .. #folder:GetChildren() .. " (기대 " .. (want.Box + want.Point) .. ")")
				else
					pass(string.format("P2 판정 대상 %d개 정상 (파트 %d · 문 모델 %d)", want.Box + want.Point + want.Openable, want.Box + want.Point, nOpen))
				end
			end
		end
	end

	-- P3-1 점검 계층: 구조 + InspectionTests(유니티 골든) + 씬의 점검 표식(카탈로그 대상 중 없는 것은 경고)
	do
		table.clear(missing)
		for _, n in { "NetCompat", "InspectionCatalog", "InspectionLedger" } do need(coreShared, "Shared.Core", n) end
		for _, n in { "InspectionPlan", "InspectionBoard", "InspectionDispatcher", "InspectionFocus", "NightRun" } do need(coreServer, "ServerScriptService.Core", n) end
		need(devTools, "ServerStorage.DevTools", "InspectionTests")
		if report(missing, "P3 점검 구조 누락", true) then
			local c = devTools.InspectionTests:Clone() -- require 캐시를 피해 현재 소스로 돌린다
			c.Parent = devTools
			local okReq, T = pcall(require, c)
			local okRun, r = false, nil
			if okReq then okRun, r = pcall(T.run) end
			c:Destroy()
			if not okReq then
				fail("InspectionTests 로드 실패: " .. tostring(T))
			elseif not okRun then
				fail("InspectionTests 실행 오류: " .. tostring(r))
			elseif r.fail > 0 then
				fail("InspectionTests " .. r.fail .. "건 실패 (통과 " .. r.pass .. "): " .. tostring(r.lines[2]))
			else
				pass("InspectionTests " .. r.pass .. "건 통과 (점검판·배정기·카탈로그·순차 지시기 유니티 골든)")
			end

			local okC, Catalog = pcall(require, coreShared.InspectionCatalog)
			if okC then
				local CS = game:GetService("CollectionService")
				local have = {}
				for _, inst in CS:GetTagged("JudgeTarget") do
					local id = inst:GetAttribute("JudgeId")
					if type(id) == "string" then have[id] = true end
				end
				local absent = {}
				for _, item in Catalog.All do
					if not Catalog.IsRetired(item.Id) and not have[item.TargetId] then table.insert(absent, item.TargetId) end
				end
				if #absent > 0 then warn_("점검 표식이 씬에 없는 항목 " .. #absent .. "개: " .. few(absent) .. " — 유니티는 이 중 H-4를 뺀 항목을 근무 중 RuntimeInspectTargets가 세운다(포팅 중: targets 덤프의 runtimeTargets → MapData). 미포팅 항목은 보고 센서가 잡지 못한다") else pass("점검 표식이 카탈로그와 일치") end
			end
		end
	end

	-- P3-2 편성: 구조 + ProgramTests(유니티 편성 골든 40시드 × 5일)
	do
		table.clear(missing)
		need(coreShared, "Shared.Core", "ProgramCatalog")
		for _, n in { "NightProgram", "ProgramDirector" } do need(coreServer, "ServerScriptService.Core", n) end
		need(devTools, "ServerStorage.DevTools", "ProgramTests")
		if report(missing, "P3 편성 구조 누락", true) then
			local c = devTools.ProgramTests:Clone() -- require 캐시를 피해 현재 소스로 돌린다
			c.Parent = devTools
			local okReq, T = pcall(require, c)
			local okRun, r = false, nil
			if okReq then okRun, r = pcall(T.run) end
			c:Destroy()
			local okCD, cd = pcall(require, coreShared.CoreData)
			if not okReq and okCD and cd.Program == nil and string.find(coreShared.CoreData.Source, "Program = {", 1, true) then
				-- Studio 편집 모드의 require 캐시는 소스가 바뀌어도 옛 CoreData를 붙든다(Studio를 다시 열기 전까지). 플레이 모드(서버)에서 ProgramTests.run()으로 확인한다.
				warn_("ProgramTests를 편집 모드에서 못 돌림 — CoreData require 캐시가 낡음. Play 서버에서 require(ServerStorage.DevTools.ProgramTests).run() 실행(또는 Studio 재시작 후 rbx_check)")
			elseif not okReq then
				fail("ProgramTests 로드 실패: " .. tostring(T))
			elseif not okRun then
				fail("ProgramTests 실행 오류: " .. tostring(r))
			elseif r.fail > 0 then
				fail("ProgramTests " .. r.fail .. "건 실패 (통과 " .. r.pass .. "): " .. tostring(r.lines[2]))
			else
				pass("ProgramTests " .. r.pass .. "건 통과 (편성 고정 날짜표·덱 채움·줄이기 유니티 골든)")
			end
		end
	end

	-- P3-3a 수칙 판정기: 구조 + FinalRuleTests + 기준점 존재(없으면 그 수칙은 영영 발동 못 한다 → 경고)
	do
		table.clear(missing)
		for _, n in { "FinalCues", "FinalJudges", "SampleStreak" } do need(coreShared, "Shared.Core", n) end
		need(coreServer, "ServerScriptService.Core", "FinalRuleBook")
		need(devTools, "ServerStorage.DevTools", "FinalRuleTests")
		if report(missing, "P3-3a 수칙 판정 구조 누락", true) then
			local c = devTools.FinalRuleTests:Clone()
			c.Parent = devTools
			local okReq, T = pcall(require, c)
			local okRun, r = false, nil
			if okReq then okRun, r = pcall(T.run) end
			c:Destroy()
			local okCD, cd = pcall(require, coreShared.CoreData)
			if not okReq and okCD and (cd.Program == nil or cd.Program.Judge == nil) then
				warn_("FinalRuleTests를 편집 모드에서 못 돌림 — CoreData require 캐시가 낡음. Play 서버에서 require(ServerStorage.DevTools.FinalRuleTests).run() 실행(또는 Studio 재시작 후 rbx_check)")
			elseif not okReq then
				fail("FinalRuleTests 로드 실패: " .. tostring(T))
			elseif not okRun then
				fail("FinalRuleTests 실행 오류: " .. tostring(r))
			elseif r.fail > 0 then
				fail("FinalRuleTests " .. r.fail .. "건 실패 (통과 " .. r.pass .. "): " .. tostring(r.lines[2]))
			else
				pass("FinalRuleTests " .. r.pass .. "건 통과 (수칙 판정기 유니티 골든)")
			end
			local okM, md = pcall(require, shared.MapData:Clone())
			local okCu, Cues = pcall(require, coreShared.FinalCues)
			if okM and okCu then
				local have = {}
				for _, e in md.Targets or {} do
					for _, id in e.Ids or {} do have[id] = true end
				end
				for _, e in md.Boxes or {} do if e.Id then have[e.Id] = true end end
				local absent = {}
				for _, id in { Cues.H1Object, Cues.S1Center, Cues.ModelTarget, Cues.LegsTarget, Cues.BoyTarget, Cues.HallFigureTarget } do
					if id and string.sub(id, 1, 5) == "rule." and not have[id] then table.insert(absent, id) end
				end
				if #absent > 0 then warn_("수칙 기준점이 MapData에 없음: " .. few(absent) .. " — 그 기준점이 필요한 수칙(예: H1)은 발동하지 않는다") end
			end
		end
	end

	-- P3-3b 근무 지시: 구조 + DutyTests + 씬 쪽(지시 구역·물건 자리·1-3 서랍 교탁·클라이언트 잔재)
	do
		table.clear(missing)
		for _, n in { "DutyCatalog", "FakeRuleCatalog" } do need(coreShared, "Shared.Core", n) end
		for _, n in { "DutyDispatcher", "NightRunDuties" } do need(coreServer, "ServerScriptService.Core", n) end
		need(devTools, "ServerStorage.DevTools", "DutyTests")
		need(shared, "Shared", "DutySpots")
		for _, n in { "NightHud", "DutyAction" } do need(shared and shared:FindFirstChild("Remotes"), "Shared.Remotes", n) end
		if report(missing, "P3-3b 근무 지시 구조 누락", true) then
			local c = devTools.DutyTests:Clone()
			c.Parent = devTools
			local okReq, T = pcall(require, c)
			local okRun, r = false, nil
			if okReq then okRun, r = pcall(T.run) end
			c:Destroy()
			local okCD, cd = pcall(require, coreShared.CoreData)
			if (not okReq or not okRun) and okCD and cd.Duty == nil then
				warn_("DutyTests를 편집 모드에서 못 돌림 — CoreData require 캐시가 낡음. Play 서버에서 require(ServerStorage.DevTools.DutyTests).run() 실행(또는 Studio 재시작 후 rbx_check)")
			elseif not okReq then
				fail("DutyTests 로드 실패: " .. tostring(T))
			elseif not okRun then
				fail("DutyTests 실행 오류: " .. tostring(r))
			elseif r.fail > 0 then
				fail("DutyTests " .. r.fail .. "건 실패 (통과 " .. r.pass .. "): " .. tostring(r.lines[2]))
			else
				pass("DutyTests " .. r.pass .. "건 통과 (근무 지시·가짜 수칙 유니티 골든, NightRun 연결)")
			end

			local okM, md = pcall(require, shared.MapData:Clone())
			local zones = {}
			for _, z in okM and md.SignalZones or {} do
				if string.sub(z.Id, 1, 5) == "duty." then table.insert(zones, z.Id) end
			end
			local drawers = 0
			local openables = workspace:FindFirstChild("RobloxTest_Map") and workspace.RobloxTest_Map:FindFirstChild("Openables")
			for _, m in openables and openables:GetChildren() or {} do
				if m:GetAttribute("DutyDrawer") then drawers += 1 end
			end
			if not okM or md.Duty == nil or #zones ~= 6 then
				fail("MapData 근무 지시 자리 누락 (Duty 표 " .. tostring(okM and md.Duty ~= nil) .. " · 구역 " .. #zones .. "/6)")
			elseif drawers ~= 1 then
				fail("DutyDrawer 모델 " .. drawers .. "개 (기대 1 — W17 카드가 든 1-3 교탁 서랍)")
			elseif workspace:FindFirstChild("DutyObjects") and not game:GetService("RunService"):IsRunning() then
				fail("workspace.DutyObjects가 편집 모드에 남아 있음 — 클라이언트 전용 물건 잔재")
			else
				pass("근무 지시 구역 6 · 물건 자리 · 1-3 서랍 정상")
			end
		end
	end

	-- P3-3b 조우 시점 로직: 구조 + TensionTests
	do
		table.clear(missing)
		need(coreShared, "Shared.Core", "EncounterScripts")
		for _, n in { "TensionDirector", "TensionPacer", "SurpriseBudget", "StagePoints", "NightRunDirection" } do need(coreServer, "ServerScriptService.Core", n) end
		need(devTools, "ServerStorage.DevTools", "TensionTests")
		if report(missing, "P3-3b 조우 시점 구조 누락", true) then
			local c = devTools.TensionTests:Clone()
			c.Parent = devTools
			local okReq, T = pcall(require, c)
			local okRun, r = false, nil
			if okReq then okRun, r = pcall(T.run) end
			c:Destroy()
			local okCD, cd = pcall(require, coreShared.CoreData)
			if (not okReq or not okRun) and okCD and cd.Encounter == nil then
				warn_("TensionTests를 편집 모드에서 못 돌림 — CoreData require 캐시가 낡음. Play 서버에서 require(ServerStorage.DevTools.TensionTests).run() 실행(또는 Studio 재시작 후 rbx_check)")
			elseif not okReq then
				fail("TensionTests 로드 실패: " .. tostring(T))
			elseif not okRun then
				fail("TensionTests 실행 오류: " .. tostring(r))
			elseif r.fail > 0 then
				fail("TensionTests " .. r.fail .. "건 실패 (통과 " .. r.pass .. "): " .. tostring(r.lines[2]))
			else
				pass("TensionTests " .. r.pass .. "건 통과 (긴장 디렉터 유니티 골든, NightRun 연결)")
			end
		end
	end

	table.insert(out, 1, string.format("rbx_check: 실패 %d / 경고 %d", nFail, nWarn))
	local text = table.concat(out, "\n")
	print(text)
	return text
end
