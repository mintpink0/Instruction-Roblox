--[[
	DevService — 개발자 모드(DevMode) 서버 쪽. 최소판(P2-4). 이후 모든 단계의 테스트 도구다.
	명령(Remotes.DevCommand, 클라이언트 DevController 패널): 구역·대상 순간이동, 문 전부 열기/닫기(source = Direction), 센서 켜기, 센서 로그.
	허용: Studio에서 실행 중이거나 ALLOWED_USER_IDS에 있는 플레이어만. 그 밖의 요청은 무시한다.

	순간이동은 전체 Reset이 아니라 SensorService.NoteTeleport만 부른다: 마지막 발 위치만 비워 가짜 Running(true)가 나가지 않게 하고,
	공간·구역 변화는 센서가 다음 샘플에서 그대로 신호로 낸다.
	대상 앞 자리는 «센서가 그 대상을 응시로 잡는 자리»를 찾는다(ProbeGaze가 대상 ID를 돌려주는 곳). 위치만 있는 대상(Point)은 시선이 안 막힌 곳.
	축 가감·시계 이동·조우 강제는 해당 시스템이 생기는 단계에서 추가한다.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MapData = require(Shared.MapData)
local PlayerRules = require(Shared.Config.PlayerRules)
local Vocabulary = require(Shared.Core.Vocabulary)
local Src = Vocabulary.ActionSource
local JudgeSignal = require(Shared.Core.JudgeSignal)
local DoorService = require(script.Parent.DoorService)
local SensorService = require(script.Parent.SensorService)
local NightService = require(script.Parent.NightService)

local ALLOWED_USER_IDS = { [7158639061] = true }
local RING_DISTANCES = { 7, 5, 9, 3.5 } -- 대상에서 떨어질 거리(stud) 후보. 앞쪽부터 시도
local RING_STEPS = 12
local FLOOR_SEARCH = 40
local STAND_BOX = Vector3.new(2, 5, 2)

local DevService = {}

local remote = Shared.Remotes:WaitForChild("DevCommand")
local logOn = false
local faceSeq = {} -- player -> FaceLook Z 값(같은 방향을 다시 줄 때 속성이 바뀌어야 한다)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

local function allowed(player)
	return RunService:IsStudio() or ALLOWED_USER_IDS[player.UserId] == true
end

local function say(player, text)
	remote:FireClient(player, "msg", text)
end

local function pushState(player)
	remote:FireClient(player, "state", SensorService.IsActive(player), logOn)
end

local function bodyParts(player)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then
		return c, root, hum
	end
	return nil
end

-- (x, z) 아래 바닥 높이. 충돌 없는 파트(판정 상자 등)는 건너뛴다.
local function floorBelow(character, x, fromY, z)
	local ignore = { character }
	for _ = 1, 8 do
		rayParams.FilterDescendantsInstances = ignore
		local r = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -FLOOR_SEARCH, 0), rayParams)
		if not r then
			return nil
		end
		if r.Instance.CanCollide then
			return r.Position.Y
		end
		table.insert(ignore, r.Instance)
	end
	return nil
end

local function roomForBody(character, x, floorY, z)
	overlapParams.FilterDescendantsInstances = { character }
	for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.new(x, floorY + 3, z), STAND_BOX, overlapParams)) do
		if p.CanCollide then
			return false
		end
	end
	return true
end

local function clearLine(character, from, to)
	local ignore = { character }
	for _ = 1, 8 do
		rayParams.FilterDescendantsInstances = ignore
		local r = workspace:Raycast(from, to - from, rayParams)
		if not r or (r.Position - to).Magnitude <= 1.5 then
			return true
		end
		if r.Instance.CanCollide then
			return false
		end
		table.insert(ignore, r.Instance)
	end
	return false
end

-- center 둘레 링에서 설 수 있는 첫 자리. accept(eye)가 있으면 그 조건도 맞아야 한다. 반환: 루트 위치, 눈 위치
local function findSpot(character, root, hum, center, distances, fromY, accept)
	for _, d in ipairs(distances) do
		local steps = d == 0 and 1 or RING_STEPS
		for i = 0, steps - 1 do
			local a = i / steps * math.pi * 2
			local x, z = center.X + math.cos(a) * d, center.Z + math.sin(a) * d
			local fy = floorBelow(character, x, fromY, z)
			if fy and roomForBody(character, x, fy, z) then
				local eye = Vector3.new(x, fy + PlayerRules.EyeHeight, z)
				if not accept or accept(eye) then
					return Vector3.new(x, fy + root.Size.Y / 2 + hum.HipHeight + 0.05, z), eye
				end
			end
		end
	end
	return nil
end

local function moveTo(player, character, root, pos, lookTarget, eye)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.new(pos)
	if lookTarget then
		local d = lookTarget - eye
		local yaw = math.deg(math.atan2(-d.X, -d.Z)) -- CameraController: yaw 0 = −Z, −90 = +X
		local pitch = math.deg(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)))
		faceSeq[player] = (faceSeq[player] or 0) + 1
		character:SetAttribute("FaceLook", Vector3.new(yaw, pitch, faceSeq[player]))
	end
	SensorService.NoteTeleport(player)
end

local function findTarget(id)
	for _, inst in ipairs(CollectionService:GetTagged("JudgeTarget")) do
		if inst:GetAttribute("JudgeId") == id then
			return inst
		end
	end
	return nil
end

local function gotoZone(player, index)
	local z = MapData.Zones[index]
	local character, root, hum = bodyParts(player)
	if not (z and not z.OutOfScope and character) then
		return say(player, "구역으로 갈 수 없음(없는 구역이거나 캐릭터 없음)")
	end
	local b = z.Box
	local fromY = b.Center.Y - b.Size.Y / 2 + 6
	local pos, eye = findSpot(character, root, hum, b.Center, { 0, 4, 8, 12 }, fromY, nil)
	if not pos then
		return say(player, "구역 안에 설 자리를 못 찾음 — 이동하지 않음")
	end
	moveTo(player, character, root, pos, nil, eye)
	say(player, "구역 " .. z.Space)
end

local function gotoAnchor(player, id)
	local character, root, hum = bodyParts(player)
	local anchor
	for _, a in ipairs(MapData.StageAnchors) do
		if a.Id == id then
			anchor = a
		end
	end
	if not (anchor and character) then
		return say(player, "앵커로 갈 수 없음")
	end
	local pos, eye = findSpot(character, root, hum, anchor.Position, { 0, 3, 6 }, anchor.Position.Y + 6, nil)
	if not pos then
		return say(player, "앵커 둘레에 설 자리를 못 찾음 — 이동하지 않음")
	end
	moveTo(player, character, root, pos, nil, eye)
	say(player, "앵커 " .. id)
end

local function gotoTarget(player, id)
	local character, root, hum = bodyParts(player)
	local inst = findTarget(id)
	if not (inst and character) then
		return say(player, "대상으로 갈 수 없음(없는 대상이거나 캐릭터 없음)")
	end
	local isDoor = inst:IsA("Model")
	local point = isDoor and SensorService.CenterOf({ kind = "Door", inst = inst }) or inst.Position
	if not point then
		return say(player, "대상 위치를 알 수 없음: " .. id)
	end
	local isPoint = not isDoor and inst:GetAttribute("JudgeKind") == "Point"
	local function accept(eye)
		local dir = point - eye
		if dir.Magnitude < 0.01 then
			return false
		end
		if isPoint then
			return clearLine(character, eye, point) -- 위치만 있는 대상: 시선이 안 막히면 된다
		end
		return SensorService.ProbeGaze(character, eye, dir.Unit, Vector3.yAxis, 70, false) == id
	end
	local pos, eye = findSpot(character, root, hum, point, RING_DISTANCES, point.Y + 3, accept)
	if not pos then
		return say(player, "응시가 잡히는 자리를 못 찾음 — 이동하지 않음: " .. id)
	end
	moveTo(player, character, root, pos, point, eye)
	say(player, "대상 앞: " .. id)
end

local function setAllDoors(player, open)
	local changed = 0
	for _, model in ipairs(CollectionService:GetTagged("Openable")) do
		local was = DoorService.IsOpen(model)
		if open then
			DoorService.Open(model, player, Src.Direction)
		else
			DoorService.Close(model, player, Src.Direction)
		end
		if DoorService.IsOpen(model) ~= was then
			changed += 1
		end
	end
	say(player, (open and "문 열기 " or "문 닫기 ") .. changed .. "개(Direction)")
end

-- 조우(긴장 디렉터) 명령: "force"(차례인 조우 강제) · "skip"(다음 단계) · "auto"(자동 연출 켬/끔) · 조우 ID(120…) · 수칙 ID(110…, 단서) · 가짜 놀람 ID(fake.…).
local function encounterCommand(player, arg)
	local run = NightService.RunOf(player)
	if not run or not run:IsNightActive() or not run.Tension then
		say(player, "진행 중인 밤 없음")
		return
	end
	local ok
	if arg == "skip" then
		ok = run:DebugSkipDirectionPhase()
	elseif arg == "auto" then
		run.DirectorAutoRun = not run.DirectorAutoRun
		say(player, run.DirectorAutoRun and "자동 연출 켜짐" or "자동 연출 꺼짐(새 조우·단서를 걸지 않음)")
		return
	elseif arg == "force" then
		local target = run.Tension:Head()
		for _, r in run.Tension:Runs() do
			if not target and r.State == Vocabulary.EncounterRunState.Waiting then target = r end
		end
		arg = target and target.Def.Id or "(대기 중인 조우 없음)"
		ok = target ~= nil and run:DebugForceEncounter(arg)
	elseif arg:sub(1, 5) == "fake." then
		ok = run:DebugForceFake(arg)
	elseif arg:sub(1, 3) == "110" then
		ok = run:DebugFireRuleCue(arg)
	else
		ok = run:DebugForceEncounter(arg)
	end
	say(player, (ok and "조우 명령: " or "조우 명령 실패: ") .. arg)
	print("[Dev] " .. NightService.Describe(player))
end

local function onCommand(player, cmd, arg)
	if type(cmd) ~= "string" then
		return
	end
	if not allowed(player) then
		if cmd == "sync" then
			say(player, "권한 없음 — Studio 또는 허용 목록 계정만")
		end
		return
	end
	if cmd == "sync" then
		pushState(player)
	elseif cmd == "zone" and type(arg) == "number" then
		gotoZone(player, arg)
	elseif cmd == "anchor" and type(arg) == "string" then
		gotoAnchor(player, arg)
	elseif cmd == "target" and type(arg) == "string" then
		gotoTarget(player, arg)
	elseif cmd == "doors" and type(arg) == "boolean" then
		setAllDoors(player, arg)
	elseif cmd == "sensor" then
		SensorService.SetActive(player, not SensorService.IsActive(player))
		pushState(player)
		say(player, SensorService.IsActive(player) and "센서 켜짐" or "센서 꺼짐")
	elseif cmd == "night" and type(arg) == "number" then
		local run = NightService.Begin(player, arg)
		pushState(player)
		say(player, ("%d일차 밤 시작 — 점검 %d개(이상 %d)"):format(run.Day, run.Board:Total(), run.Board.Plan:AnomalyCount()))
		print("[Dev] " .. NightService.Describe(player))
	elseif cmd == "order" then
		say(player, NightService.ForceOrder(player) and "점검 지시 발송" or "낼 지시 없음(밤이 없거나 순차 지시 아님)")
		print("[Dev] " .. NightService.Describe(player))
	elseif cmd == "duty" then
		say(player, NightService.ForceDuty(player) and "근무 지시 발송" or "낼 근무 지시 없음(밤이 없거나 진행 중인 지시가 있음)")
		print("[Dev] " .. NightService.Describe(player))
	elseif cmd == "paradox" and type(arg) == "string" then -- 오늘 모호 역설을 그 수칙(예 "110006")으로 바꿔 곧바로 문자(유니티 DebugSendParadox)
		local run = NightService.RunOf(player)
		say(player, run and run:DebugSendParadox(arg) and ("역설 문자 발송 — " .. arg) or "보낼 수 없음(밤 없음·덱에 없음·문구 없음)")
	elseif cmd == "saferead" then
		local run = NightService.RunOf(player)
		say(player, run and run:DebugSafeRead() and "안전한 읽기 완료" or "받은 역설 문자 없음")
	elseif cmd == "unavoidable" then -- 오늘 회피 불가 역설을 지금 건다(유니티 DebugStageUnavoidable)
		local run = NightService.RunOf(player)
		say(player, run and run:DebugStageUnavoidable() and ("회피 불가 역설 — " .. tostring(run.Unavoidable.Def)) or "걸 수 없음(밤 없음·편성 없음·이미 걸림)")
	elseif cmd == "desk" then -- 1일차 책상 물품을 놓는다(보통 밤에는 아직 놓지 않는다)
		local run = NightService.RunOf(player)
		say(player, run and run:DebugPlaceDesk() and "책상에 손전등·배터리를 놓음" or "놓을 수 없음(밤 없음·1일차 아님)")
	elseif cmd == "endnight" then
		say(player, NightService.End(player) and "밤 정산(04:00)" or "정산할 밤이 없음")
	elseif cmd == "restart" then
		local r = NightService.Restart(player)
		say(player, r and ("재시작 종류=%s 횟수=%s"):format(tostring(r.Kind), tostring(r.Restarts)) or "밤 없음")
	elseif cmd == "minute" and type(arg) == "number" then
		say(player, NightService.SetMinute(player, arg) and ("시계 → %d분"):format(arg) or "밤 없음")
	elseif cmd == "plan" then
		local text = NightService.Describe(player)
		print("[Dev] " .. text)
		say(player, (text:match("^[^\n]+")) or text)
	elseif (cmd == "cue" or cmd == "cueend") and type(arg) == "string" then
		local run = NightService.RunOf(player)
		if not run or not run:IsNightActive() then
			say(player, "진행 중인 밤 없음")
		else
			-- 연출 신호는 아직 어느 시스템도 만들지 않는다 → 개발자 모드가 대신 넣는다(P3-3a 검증용).
			run:Send(cmd == "cue" and JudgeSignal.Cue(arg, nil) or JudgeSignal.CueEnd(arg))
			say(player, ("%s %s"):format(cmd == "cue" and "연출 시작" or "연출 끝", arg))
		end
	elseif cmd == "axis" and type(arg) == "string" then
		-- 몸 계기 시험: 감각 축 하나를 25 올린다(붙잡히지 않게 99까지).
		local run, axis = NightService.RunOf(player), Vocabulary.FearAxis[arg]
		if not run or not run:IsNightActive() or run:IsCaptured() or not axis or axis == Vocabulary.FearAxis.Trust then
			say(player, "진행 중인 밤 없음")
		else
			local now = run.Axes:GetValue(axis)
			run.Axes:Apply(axis, math.min(25, 99 - now), "dev.axis", run:CurrentSpace())
			say(player, ("%s %d → %d"):format(arg, now, run.Axes:GetValue(axis)))
		end
	elseif cmd == "camp" and type(arg) == "number" then
		local run = NightService.RunOf(player)
		if not run or not run:IsNightActive() then
			say(player, "진행 중인 밤 없음")
		else
			run:DebugAddCampSeconds(math.clamp(arg, 0, 300))
			say(player, ("경비실 버티기 %.0f초 · 단계 %d · 세는 중 %s"):format(run:CampSeconds(), run:CampStage(), tostring(run:CampCounting())))
		end
	elseif cmd == "enc" and type(arg) == "string" then
		encounterCommand(player, arg)
	elseif cmd == "log" then
		logOn = not logOn
		SensorService.SetLog(logOn)
		pushState(player)
		say(player, logOn and "센서 로그 켜짐(서버 출력)" or "센서 로그 꺼짐")
	end
end

function DevService.Start()
	remote.OnServerEvent:Connect(onCommand)
	Players.PlayerRemoving:Connect(function(p)
		faceSeq[p] = nil
	end)
end

return DevService
