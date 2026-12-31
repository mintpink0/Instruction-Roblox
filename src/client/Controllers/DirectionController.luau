--[[
	DirectionController — 연출의 보이고 들리는 쪽(내 화면에만). 정본: DirectionStage.cs · SightProbe.cs · LightGroup.cs.
	서버(DirectionService)가 보낸 것을 연출 ID별로 만들고, "clear"에서 되돌린다. 여기서 만든 것은 workspace.DirectionLocal에만 둔다.
	대역을 알아보면(화면 안쪽 · 가림 없음 · 이어서) 서버에 "seen"을 보낸다.
	대면 소리에 strike가 붙어 오면 그 순간(대상을 똑바로 본 뒤) 화면 효과(ScreenFx)·점프스케어(EncounterImpact)를 낸다.
	걷기(DirectionWalker) · 걷는 소녀에게 다가가면 위반 놀람(ScareOnApproach → ViolationScare) · 모형 급습(MannequinRush).
	대역 = 올린 모델(StandInModel), 없으면 임시 상자(StandInShapes).
	임시: 소리 표가 비어 있으면 출력 창에 키를 찍는다 · 등이 없는 방의 소등은 안에 있는 동안 화면을 어둡게.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreData = require(Shared.Core.CoreData)
local ProgramCatalog = require(Shared.Core.ProgramCatalog)
local EncounterScripts = require(Shared.Core.EncounterScripts)
local UnityFrame = require(Shared.UnityFrame)
local StandInShapes = require(Shared.StandInShapes)
local DirectionSounds = require(Shared.DirectionSounds)
local StandInModel = require(script.Parent.StandInModel)
local FlashlightController = require(script.Parent.FlashlightController)
local CorpseScene = require(script.Parent.CorpseScene)
local FootstepScene = require(script.Parent.FootstepScene)
local ScreenFx = require(script.Parent.ScreenFx)
local EncounterImpact = require(script.Parent.EncounterImpact)
local ViolationScare = require(script.Parent.ViolationScare)
local MannequinRush = require(script.Parent.MannequinRush)
local LibraryDuck = require(script.Parent.LibraryDuck)
local BoyHeadBang = require(script.Parent.BoyHeadBang)
local ClipPlayer = require(script.Parent.ClipPlayer)
local DoorDuck = require(script.Parent.DoorDuck)
local ProceduralIdle = require(script.Parent.ProceduralIdle)
local DistantGlimpse = require(script.Parent.DistantGlimpse)
local HumanTree = require(script.Parent.HumanTree)
local HallFigure = require(script.Parent.HallFigure)
local GuardRoomCamp = require(script.Parent.GuardRoomCamp)
local BodyMeter = require(script.Parent.BodyMeter)
local CameraController = require(script.Parent.CameraController)
local RoomDarkness = require(script.Parent.RoomDarkness)

local Sight = CoreData.Encounter.Sight
local Stage = CoreData.Encounter.Stage
local S = UnityFrame.ToStuds
local DARKEN_BRIGHTNESS = -0.25 -- 임시: 등이 없는 방의 소등 표시
local CUE_BASE = Color3.new(0.08, 0.22, 0.11) -- C4 등 재질 바탕색(RedLightSpot.CueBase, 어두운 초록)

local player = Players.LocalPlayer
local remote

local DirectionController = {}

local folder
local staged = {} -- id -> { models = {}, undo = {} }
local probes = {} -- id -> { look = Vector3?, seen = 초 }
local gazeWaits = {} -- { id, held, fire }
local darkRooms = {} -- id -> { center, size }
local swaying = {} -- PointLight -> 기준 밝기(C4 초록 등이 숨 쉬듯 흔들림)
local walkers = {} -- model -> 걷기(DirectionWalker): { from, to, speed, t, length, vanish, arrived, destroyOnArrive, scare }
local clock = 0
local darken
local boyWaits = {} -- id -> { seat = 바닥 점, acc = 초 } 소년 자리가 화면에서 가려지기를 기다림(PresentBoyWhenHidden)
local boyExits = {} -- id -> true 교실을 나가려 함 — 놀람을 걸 때까지(BoyExitScare, 다른 놀람 중이면 다음 프레임)
local BOY_SEAT_PROBE_HEIGHTS = { 0.5, 1.0, 1.4 } -- DirectionStage.BoySeatProbeHeights(m)
local BOY_SEAT_NEAR_IGNORE = 0.8 -- 자리 앞 이만큼(m)의 책상·의자는 가림으로 치지 않는다
local BOY_WAIT_SEND = 0.2 -- 가려졌다고 서버에 알리는 간격(초) — 서버가 교실 안인지로 거른다
local BOY_FACE = "mob.boy.stand"

local function stage(id)
	local st = staged[id]
	if not st then
		st = { models = {}, undo = {} }
		staged[id] = st
	end
	return st
end

-- finish = 조우가 결과로 끝남(중단이 아님): 걷는 중인 대역은 끝점까지 마저 걷고 스스로 사라진다.
local function clear(id, finish)
	probes[id] = nil
	darkRooms[id] = nil
	boyWaits[id] = nil
	boyExits[id] = nil
	local st = staged[id]
	if not st then
		return
	end
	staged[id] = nil
	for _, m in (if st.borrowed then {} else st.models) do
		local w = walkers[m]
		if finish and w and not w.arrived and w.length > 0.01 then
			w.destroyOnArrive = true
		elseif CorpseScene.Owns(m) then
			CorpseScene.Release(m) -- 보이는 동안은 남는다
			if not finish then
				m:Destroy() -- 중단(붙잡힘·재시작·04:00)은 바로 지운다(DirectionStage 2143)
			end
		elseif finish and m:GetAttribute("UnseenDespawn") then
			CorpseScene.Linger(m, ViolationScare.Holds) -- 62차: 소년은 시야에서 벗어나야 사라진다
		else
			m:Destroy()
		end
	end
	for i = #st.undo, 1, -1 do
		st.undo[i]()
	end
end

local function clearAll()
	for id in table.clone(staged) do
		clear(id)
	end
	table.clear(probes)
	table.clear(gazeWaits)
	table.clear(darkRooms)
	table.clear(boyWaits)
	table.clear(boyExits)
	BoyHeadBang.Clear()
	-- 클립 재생은 여기서 지우지 않는다: 지운 대역은 ClipPlayer.Update가 빼고, 남아 있는 현관 나무는 다음 밤까지 계속 흔들린다.
	for m in walkers do
		m:Destroy()
	end
	table.clear(walkers)
	CorpseScene.Clear()
	MannequinRush.Clear()
	LibraryDuck.Clear()
	DistantGlimpse.Clear()
	HumanTree.Clear()
	HallFigure.Clear()
	GuardRoomCamp.Clear()
	ScreenFx.ClearAll()
	EncounterImpact.ResetNight()
end

-- ── 대역 ─────────────────────────────────────────────
local function hiddenPart(parent, position)
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(position)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

local function buildStandIn(standIn, cframe, scale)
	local shape = StandInShapes.Of(standIn)
	scale = scale or 1
	local model = Instance.new("Model")
	model.Name = standIn
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = shape.Size * scale / UnityFrame.MetersPerStud
	body.CFrame = cframe * CFrame.new(0, S(shape.CenterY * scale), 0)
	body.Color = shape.Color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CanCollide, body.CanQuery, body.CanTouch = false, false, false
	body.Parent = model
	model.PrimaryPart = body

	model.Parent = folder
	local origin = if standIn == EncounterScripts.CorpseStandIn
		then StandInModel.CorpseOrigin(standIn, scale)
		else CFrame.new(0, -S(shape.CenterY * scale), 0)
	if StandInModel.Attach(model, standIn, scale, origin) then
		ProceduralIdle.Attach(model, standIn) -- StandInFactory.Create
		return model
	end

	local tag = Instance.new("BillboardGui") -- 임시: 어떤 대역인지 알아보게
	tag.Size = UDim2.fromOffset(140, 18)
	tag.StudsOffsetWorldSpace = Vector3.new(0, body.Size.Y / 2 + 0.5, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(150, 150, 150)
	label.TextSize = 12
	label.Text = "[임시] " .. standIn
	label.Parent = tag
	tag.Parent = body
	return model
end

local function spawnStandIn(data)
	local model = buildStandIn(data.standIn, data.cframe, data.scale)
	if data.faceLight then
		-- 창밖 노란 얼굴(WindowFace.AddFaceLight): 얼굴 옆 위 앞에서 비추는 차가운 스포트 조명(그림자 없음). 유니티의 「이 모형만 비춤」 레이어는 없다.
		local body = model.PrimaryPart
		local face = body.Position + Vector3.new(0, body.Size.Y / 2 - S(0.22 * data.scale), 0)
		local cf = body.CFrame
		local host = hiddenPart(model, face + cf.RightVector * S(0.4) + Vector3.new(0, S(0.4), 0) + cf.LookVector * S(0.9))
		host.CFrame = CFrame.lookAt(host.Position, face)
		local light = Instance.new("SpotLight")
		light.Color = Color3.new(0.78, 0.85, 1)
		light.Brightness = 3
		light.Range = S(3)
		light.Angle = 45
		light.Shadows = false
		light.Parent = host
	end
	-- 62차: 소년·천장 구멍 시체(소년 머리 박기 C2 교차)는 시야에서 벗어나야 사라진다(DirectionStage 692·751).
	if data.standIn == "mob.boy" or data.standIn == EncounterScripts.CorpseStandIn then
		model:SetAttribute("UnseenDespawn", true)
	end
	if data.hold then
		ClipPlayer.Walk(model, data.standIn, 0) -- 걷는 자리: 대면 전까지 걷기 첫 자세로 서 있다(DirectionWalker.Hold)
	end
	if data.standIn == "mob.duck" or data.standIn == "mob.windowman" then
		DoorDuck.Attach(model) -- 문 여는 노란 얼굴(DirectionStage)·창밖 얼굴(WindowFace.Place)
	end
	if data.solid then
		-- 몸에 부딪히는 대역(과학실 모형, StandInFactory.Dress의 응시 상자)
		local box = hiddenPart(model, model.PrimaryPart.Position)
		box.Name = "Solid"
		box.Size = data.solid.Size
		box.CFrame = data.cframe * CFrame.new(data.solid.Center)
		box.CanCollide = true
	end
	table.insert(stage(data.id).models, model)
end

local function bodyOf(id)
	local st = staged[id]
	local model = st and st.models[1]
	return model and model.PrimaryPart
end

-- ── 보기 판정 ─────────────────────────────────────────
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

-- 카메라에서 그 점까지 가리는 것이 없는지. 대상 앞 GlassDepth m 안의 창·유리는 가림이 아니다.
local function unobstructed(from, to, glass)
	local ignore = { folder, player.Character }
	local vec = to - from
	for _ = 1, 8 do
		rayParams.FilterDescendantsInstances = ignore
		local r = workspace:Raycast(from, vec, rayParams)
		if not r then
			return true
		end
		local name = string.lower(r.Instance.Name .. " " .. r.Instance.Parent.Name)
		if not (glass and vec.Magnitude - r.Distance < S(Sight.GlassDepth) and (string.find(name, "window") or string.find(name, "glass"))) then
			return false
		end
		table.insert(ignore, r.Instance)
	end
	return false
end

local function pointVisible(camera, point)
	local v = camera:WorldToViewportPoint(point)
	if v.Z <= S(0.1) or v.Z > S(Sight.MaxDistance) then
		return false
	end
	local x, y, margin = v.X / camera.ViewportSize.X, v.Y / camera.ViewportSize.Y, Sight.ScreenMargin
	if x < margin or x > 1 - margin or y < margin or y > 1 - margin then
		return false
	end
	return unobstructed(camera.CFrame.Position, point, true)
end

local function recognized(camera, id, probe)
	if probe.look then
		local to = probe.look - camera.CFrame.Position
		return to.Magnitude <= S(Sight.MaxDistance) and UnityFrame.AngleDegrees(camera.CFrame.LookVector, to) <= Stage.DoorLookAngle
	end
	local body = bodyOf(id)
	if not body then
		return false
	end
	return pointVisible(camera, body.Position + Vector3.new(0, body.Size.Y / 2 * 0.65, 0)) or pointVisible(camera, body.Position)
end

-- 서 있는 대역이 지금 화면에 보이는지(SightProbe.VisibleNow). 피날레의 「봤다」도 이것으로 잰다.
function DirectionController.Recognized(id)
	return recognized(workspace.CurrentCamera, id, {})
end

-- 대상을 화면 가운데 GazeAngle° 안에서 가림 없이 보는가(몸 상자에서 시선에 가장 가까운 점을 가운데로 조금 당긴 곳).
local function gazed(camera, body)
	local eye, forward = camera.CFrame.Position, camera.CFrame.LookVector
	local along = math.max(S(0.1), (body.Position - eye):Dot(forward))
	local lp = body.CFrame:PointToObjectSpace(eye + forward * along)
	local h = body.Size / 2
	local closest = body.CFrame:PointToWorldSpace(Vector3.new(math.clamp(lp.X, -h.X, h.X), math.clamp(lp.Y, -h.Y, h.Y), math.clamp(lp.Z, -h.Z, h.Z)))
	local aim = closest:Lerp(body.Position, 0.25)
	return UnityFrame.AngleDegrees(forward, aim - eye) <= Stage.GazeAngle and unobstructed(eye, aim, false)
end

-- 소년 자리(바닥 점)가 화면에 보이지 않는가 — 높이 세 점이 모두 화면 밖(가장자리 10% 여유)이거나 벽에 가려짐(DirectionStage.BoySeatHidden).
local function boySeatHidden(camera, seat)
	local from = camera.CFrame.Position
	for _, h in BOY_SEAT_PROBE_HEIGHTS do
		local p = seat + Vector3.new(0, S(h), 0)
		local v, _ = camera:WorldToViewportPoint(p)
		local x, y = v.X / camera.ViewportSize.X, v.Y / camera.ViewportSize.Y
		if v.Z <= 0 or x < -0.1 or x > 1.1 or y < -0.1 or y > 1.1 then
			continue -- 화면 밖
		end
		local d = p - from
		local len = math.max(0, d.Magnitude - S(BOY_SEAT_NEAR_IGNORE))
		if len > 0 then
			rayParams.FilterDescendantsInstances = { folder, player.Character }
			if workspace:Raycast(from, d.Unit * len, rayParams) then
				continue -- 벽·문에 가려짐
			end
		end
		return false -- 보인다
	end
	return true
end

-- 머리 박는 소년을 바라보는가 — 시선 WatchDegrees° 안, WatchMeters m 안, 가리는 것 없음(BoyHeadBang.Watched).
local function boyWatched(camera, head)
	local eye = camera.CFrame.Position
	local to = head - eye
	if UnityFrame.ToMeters(to.Magnitude) > BoyHeadBang.WatchMeters or UnityFrame.AngleDegrees(camera.CFrame.LookVector, to) > BoyHeadBang.WatchDegrees then
		return false
	end
	return unobstructed(eye, head - to.Unit * S(0.3), false)
end

-- ── 조명 ─────────────────────────────────────────────
-- 그 공간 상자(천장 등까지 높이는 넉넉히)의 등. 손전등(CurrentCamera 아래)은 빼고.
local function lightsIn(center, size)
	local half = size / 2 + Vector3.new(S(0.25), S(2), S(0.25))
	local mid = center + Vector3.new(0, S(1), 0)
	local found = {}
	local camera = workspace.CurrentCamera
	for _, d in workspace:GetDescendants() do
		if d:IsA("Light") and not d:IsDescendantOf(camera) and not d:IsDescendantOf(folder) then
			local parent = d.Parent
			local at = parent:IsA("Attachment") and parent.WorldPosition or parent:IsA("BasePart") and parent.Position
			if at then
				local off = at - mid
				if math.abs(off.X) <= half.X and math.abs(off.Y) <= half.Y and math.abs(off.Z) <= half.Z then
					table.insert(found, d)
				end
			end
		end
	end
	return found
end

local function addLamp(id, position, range, color, brightness)
	local holder = hiddenPart(folder, position)
	local light = Instance.new("PointLight")
	light.Range = math.min(60, range)
	light.Color = color
	light.Brightness = brightness
	light.Parent = holder
	table.insert(stage(id).models, holder)
	return light
end

-- C4 등 자체(같은 폴더·같은 이름의 LOD 형제 포함)의 재질을 어두운 초록으로(RedLightSpot.TintLamp).
-- 임시: Roblox 등에는 발광 맵이 없다 — 유니티의 「발광 맵 없는 등」처럼 바탕색만 바꾸고 바로 아래 초록 점광이 비춘다.
local function tintLamp(id, lamp)
	local key = string.gsub(lamp.Name, "_LOD%d+$", "")
	local st = stage(id)
	for _, part in lamp.Parent:GetChildren() do
		if part:IsA("BasePart") and string.gsub(part.Name, "_LOD%d+$", "") == key and (part.Position - lamp.Position).Magnitude < S(1) then
			local target = part:FindFirstChildOfClass("SurfaceAppearance") or part
			local was = target.Color
			target.Color = CUE_BASE
			table.insert(st.undo, function()
				target.Color = was
			end)
		end
	end
end

local function blackout(data)
	local st = stage(data.id)
	for _, light in lightsIn(data.center, data.size) do
		local was = light.Enabled
		light.Enabled = false
		table.insert(st.undo, function()
			light.Enabled = was
		end)
	end
	darkRooms[data.id] = { center = data.center, size = data.size }
end

local function updateDarken(camera)
	local inside = false
	for _, room in darkRooms do
		local d, h = camera.CFrame.Position - room.center, room.size / 2
		if math.abs(d.X) <= h.X and math.abs(d.Y) <= h.Y and math.abs(d.Z) <= h.Z then
			inside = true
			break
		end
	end
	darken.Enabled = inside
end

-- ── 소리 ─────────────────────────────────────────────
local function playNow(data)
	local entry = DirectionSounds.Find(data.name)
	if not entry then
		print(("[소리] %s @%d,%d,%d%s (에셋 없음)"):format(data.name, data.position.X, data.position.Y, data.position.Z, data.far and " 멀리" or ""))
		return
	end
	local holder = hiddenPart(folder, data.position)
	local s = Instance.new("Sound")
	s.SoundId = entry.Id
	s.Volume = entry.Volume or 1
	s.Parent = holder
	s:Play()
	Debris:AddItem(holder, 20)
end

-- 점프스케어(2D). 소리 표에 없으면 false(EncounterImpact가 세기별 스팅어로 물러난다).
local function play2D(key, volumeScale)
	local entry = DirectionSounds.FindExact(key)
	if not entry then
		print(("[소리] %s 2D (에셋 없음)"):format(key))
		return false
	end
	local s = Instance.new("Sound")
	s.SoundId = entry.Id
	s.Volume = (entry.Volume or 1) * volumeScale
	s.Parent = folder
	s:Play()
	Debris:AddItem(s, 20)
	return true
end

-- 대면 순간(DirectionStage strike): 화면 톤 + 갈래별 점프스케어. 화면 톤은 조우가 끝나면 내린다.
local function strike(id)
	local key = ScreenFx.ForEncounter(id)
	if key and staged[id] then
		table.insert(staged[id].undo, function()
			ScreenFx.Release(key)
		end)
	end
	EncounterImpact.Confront(id)
end

local function soundNow(data)
	if data.strike then
		strike(data.strike)
	end
	playNow(data)
end

local function playSound(data)
	if data.gazeId and bodyOf(data.gazeId) then
		table.insert(gazeWaits, { id = data.gazeId, held = 0, data = data })
	else
		soundNow(data)
	end
end

-- ── 걷기(DirectionWalker) · 다가가면 놀람(ScareOnApproach) ─────
local function hurry(model, multiplier)
	local w = walkers[model]
	if w then
		w.speed *= multiplier
		ClipPlayer.Walk(model, model.Name, w.speed)
	end
end

local function startWalk(data)
	local model = bodyOf(data.id) and staged[data.id].models[1]
	if not model then
		return
	end
	local length = UnityFrame.ToMeters((Vector3.new(data.to.X, 0, data.to.Z) - Vector3.new(data.from.X, 0, data.from.Z)).Magnitude)
	local dir = Vector3.new(data.to.X - data.from.X, 0, data.to.Z - data.from.Z)
	local lift = model:GetPivot().Position.Y - data.from.Y
	walkers[model] = {
		from = data.from, to = data.to, speed = math.max(0.05, data.speed), t = 0, length = length, vanish = true,
		lift = lift, look = dir.Magnitude > 1e-3 and dir.Unit or model:GetPivot().LookVector, scare = data.scare, id = data.id,
	}
	ClipPlayer.Walk(model, model.Name, walkers[model].speed)
	DoorDuck.Leave(model)
end

local function updateWalkers(camera, dt)
	for model, w in walkers do
		if not model.Parent then
			walkers[model] = nil
			continue
		end
		if not w.arrived and w.length > 0.01 then
			w.t += dt * w.speed
			local k = math.clamp(w.t / w.length, 0, 1)
			model:PivotTo(CFrame.lookAlong(w.from:Lerp(w.to, k) + Vector3.new(0, w.lift, 0), w.look))
			if k >= 1 then
				w.arrived = true
				if w.vanish then
					StandInModel.Vanish(model)
					ClipPlayer.Stop(model)
				end
				if w.destroyOnArrive then
					walkers[model] = nil
					model:Destroy()
					continue
				end
			end
		end
		-- 80차 위반 놀람: 칸으로 걸어 들어가는 동안 Radius m(수평) 안으로 다가가면 한 번.
		local s = w.scare
		if s and not s.fired and not w.arrived and not ViolationScare.Busy then
			local eye = camera.CFrame.Position
			local feet = w.from:Lerp(w.to, math.clamp(w.t / w.length, 0, 1))
			if UnityFrame.ToMeters(Vector3.new(eye.X - feet.X, 0, eye.Z - feet.Z).Magnitude) <= s.radius then
				s.fired = true
				if not ViolationScare.Play(model, s.face, w.id, function()
					hurry(model, s.hurry) -- 소녀: 들어가려던 칸 안으로 빠르게
				end) then
					s.fired = false
				end
			end
		end
	end
end

-- 소년 위반 놀람: 덮친 뒤 쓰러진 동안 암전, 그사이 소년은 증발(DirectionStage.OnBoyWatchedToEnd · ViolationScare.BoyFlee).
local function boyScare(model)
	return ViolationScare.Play(model, BOY_FACE, ProgramCatalog.BoyBang, function()
		StandInModel.Vanish(model)
		BoyHeadBang.Stop(model)
		remote:FireServer("boyGone", ProgramCatalog.BoyBang) -- 서버도 판정 대상과 교실 나가기 덮침을 거둔다
	end, true)
end

local function flicker()
	if not FlashlightController.IsOn() then
		return
	end
	task.spawn(function()
		for i = 0, 2 do
			FlashlightController.SetCut(true)
			task.wait(0.07 + i * 0.03)
			FlashlightController.SetCut(false)
			task.wait(0.12)
		end
	end)
end

local function onFrame(dt)
	local camera = workspace.CurrentCamera
	for id, probe in probes do
		if recognized(camera, id, probe) then
			probe.seen += dt
			if probe.seen >= Sight.RecognizeSeconds then
				probe.seen = 0 -- 서버가 공간 조건으로 거를 수 있어 거둘 때까지 다시 잰다
				remote:FireServer("seen", id)
			end
		else
			probe.seen = math.max(0, probe.seen - dt * 2)
		end
	end
	for i = #gazeWaits, 1, -1 do
		local w = gazeWaits[i]
		local body = bodyOf(w.id)
		if not body then
			table.remove(gazeWaits, i) -- 그사이 연출이 끝났다
		else
			w.held = gazed(camera, body) and w.held + dt or 0
			if w.held >= Stage.GazeHold then
				table.remove(gazeWaits, i)
				soundNow(w.data)
			end
		end
	end
	clock += dt
	for light, base in swaying do
		light.Brightness = base * (0.82 + 0.18 * math.sin(clock * 1.7) + 0.06 * (math.noise(clock * 5, 0.3) + 0.5))
	end
	updateDarken(camera)
	CorpseScene.Update(camera, dt)
	FootstepScene.Update(camera, dt)
	updateWalkers(camera, dt)
	MannequinRush.Update(camera, dt)
	LibraryDuck.Update(camera, dt)
	DistantGlimpse.Update(camera, dt)
	HumanTree.Update(camera, dt)
	HallFigure.Update(camera, dt)
	ClipPlayer.Update(camera, dt) -- 자리를 옮긴 뒤에 자세를 놓는다
	GuardRoomCamp.Update(dt)
	BodyMeter.Update(dt)
	for id, w in boyWaits do
		w.acc += dt
		if w.acc >= BOY_WAIT_SEND and boySeatHidden(camera, w.seat) then
			w.acc = 0
			remote:FireServer("boyHidden", id)
		end
	end
	BoyHeadBang.Update(camera, dt, function(head)
		return boyWatched(camera, head)
	end, boyScare)
	for id in boyExits do
		local st = staged[id]
		local model = st and st.models[1]
		local bang = model and BoyHeadBang.Playing(model)
		if not model or (bang and bang.gone) then
			boyExits[id] = nil -- 이미 사라진 소년은 다시 덮치지 않는다
		elseif not ViolationScare.Busy and boyScare(model) then
			boyExits[id] = nil
			print("[소년] 교실을 나가려 함 — 덮침")
		end
	end
	local wobble = ScreenFx.Update(dt)
	CameraController.Offsets.ScreenFx = wobble ~= CFrame.identity and { Rotation = wobble } or nil
end

-- 도서관 노란 얼굴(LibraryDuck)에게 이 조우의 대역을 넘긴다. take면 조우에서 떼어 clear가 지우지 않게 한다.
local function duck(fn, take)
	return function(data)
		local st = staged[data.id]
		local model = st and st.models[1]
		if model then
			if take then
				table.remove(st.models, 1)
			end
			fn(model, data)
		end
	end
end

local handlers = {
	duckMove = duck(LibraryDuck.Move),
	duckPause = duck(LibraryDuck.Pause),
	duckFlee = duck(LibraryDuck.Flee, true),
	duckRun = LibraryDuck.Run,
	duckCatch = duck(LibraryDuck.Catch, true),
	spawn = spawnStandIn,
	move = function(data) -- 서 있는 대역을 단번에 옮긴다(과학실 모형)
		local st = staged[data.id]
		local model = st and st.models[1]
		if model then
			model:PivotTo(data.cframe * CFrame.new(0, S(StandInShapes.Of(model.Name).CenterY), 0))
		end
	end,
	borrow = function(data)
		-- 70차: 복도 끝에 선 자 = 밤 내내 서 있는 복도 끝 모형을 그대로 쓴다 — 이 조우의 clear는 모형을 지우지 않는다(DirectionStage 573·2127).
		-- 104차: 사람 나무 = 현관 나무(HumanTree)가 복도로 나온 것.
		local from = staged[data.from]
		local m = if data.from == HumanTree.ID then HumanTree.Model() else from and from.models[1]
		if m then
			staged[data.id] = { models = { m }, undo = {}, borrowed = true }
		end
	end,
	neck = function(data) -- 복도 끝 모형: 오래 바라봐 목이 꺾인다
		local st = staged[data.id]
		if st and st.models[1] then
			HallFigure.Turn(st.models[1], function(name, position)
				playNow({ name = name, position = position })
			end)
		end
	end,
	tree = HumanTree.Set,
	treeOut = HumanTree.Out,
	treeIdle = function() -- 붙잡혀 밤이 닫혔다
		HumanTree.Idle()
		CorpseScene.NightClosed()
	end,
	treeHome = HumanTree.Home,
	camp = GuardRoomCamp.Set,
	body = BodyMeter.Set,
	bodySignal = BodyMeter.Signal,
	jolt = function(data)
		BodyMeter.Jolt(data.degrees)
	end,
	corpseForeshadow = function(data)
		local floor, top = CorpseScene.Spot()
		if floor then
			playNow({ name = data.name, position = Vector3.new(floor.X, top, floor.Z) })
		end
	end,
	corpse = function(data)
		-- 전조 때 고른 자리를 다시 쓰지 않는다 — 떨어지는 지금의 시선으로 고른다.
		local model, floor = CorpseScene.Drop(data.id)
		if model then
			table.insert(stage(data.id).models, model)
			playSound({ name = data.name, position = floor, gazeId = data.id, strike = data.id })
		end
	end,
	probe = function(data)
		probes[data.id] = { look = data.look, seen = 0 }
	end,
	stopProbe = function(data)
		probes[data.id] = nil
	end,
	blackout = blackout,
	roomTint = function(data)
		local c = data.color
		table.insert(stage(data.id).undo, RoomDarkness.Tint(data.room, Color3.new(c[1], c[2], c[3]), data.scale))
	end,
	lamp = function(data)
		-- 색이 없으면 T5 불 켜진 칸(노란 등), 있으면 C4 초록 등
		local c = data.color
		local light = addLamp(data.id, data.position, data.range, c and Color3.new(c[1], c[2], c[3]) or Color3.new(1, 0.85, 0.6), data.brightness or 2)
		if data.tintPart and data.tintPart.Parent then
			tintLamp(data.id, data.tintPart)
		end
		if data.sway then
			swaying[light] = light.Brightness
			table.insert(stage(data.id).undo, function()
				swaying[light] = nil
			end)
		end
	end,
	footstepRun = function(data)
		local cancel = FootstepScene.Run(data)
		if cancel then
			table.insert(stage(data.id).undo, cancel)
		else
			playNow({ name = data.name, position = data.from }) -- 소리 원본이 없으면 한 점 소리로
		end
	end,
	followSteps = function(data)
		local cancel = FootstepScene.Follow(function(cmd)
			remote:FireServer(cmd, data.id)
		end)
		table.insert(stage(data.id).undo, cancel)
	end,
	sound = playSound,
	flicker = flicker,
	glimpse = function(data)
		DistantGlimpse.Play(data.day)
	end,
	walk = startWalk,
	rush = function(data)
		-- 대면 = 지켜보다 달려오기 시작. 몸을 뚫는 순간 점프스케어 + 뒤로 나자빠졌다 일어남 · 스치면 쌩 소리.
		local st = staged[data.id]
		local model = st and st.models[1]
		if not model then
			return
		end
		MannequinRush.Begin(data.id, model, data.at, function(through)
			if through then
				EncounterImpact.Hit(data.id)
				BodyMeter.Jolt(3) -- 몸을 뚫는 순간(DirectionStage 708)
				ViolationScare.Knockdown(data.id, true)
			elseif model.Parent then
				playNow({ name = data.id .. ".release", position = model:GetPivot().Position })
			end
		end, true)
	end,
	boyWait = function(data)
		boyWaits[data.id] = { seat = data.seat, acc = 0 }
	end,
	bang = function(data)
		boyWaits[data.id] = nil
		local st = staged[data.id]
		for _, model in st and st.models or {} do
			BoyHeadBang.Play(model, data.untilGone)
		end
	end,
	boyExit = function(data)
		boyExits[data.id] = true
	end,
	clear = function(data)
		clear(data.id, data.finish)
	end,
	clearAll = clearAll,
}

function DirectionController.Start()
	folder = Instance.new("Folder")
	folder.Name = "DirectionLocal"
	folder.Parent = workspace
	CorpseScene.Init(folder, buildStandIn, playNow)
	FootstepScene.Init(folder)
	local function playAt(name, position)
		playNow({ name = name, position = position })
	end
	ScreenFx.Init(Lighting)
	BodyMeter.Init(folder, play2D)
	EncounterImpact.Init(play2D, BodyMeter.Startle)
	ViolationScare.Init(buildStandIn, playAt)
	MannequinRush.Init(folder, playAt)
	DistantGlimpse.Init(folder, buildStandIn)
	HumanTree.Init(folder, buildStandIn, function(id, data)
		remote:FireServer("treePlaced", id, data)
	end, function()
		remote:FireServer("treeStare")
	end, playAt)
	GuardRoomCamp.Init(folder, lightsIn, playNow, function(room)
		darkRooms["guardroom.camp"] = room and { center = room.center, size = room.size } or nil
	end)
	BoyHeadBang.Init(playAt)
	darken = Instance.new("ColorCorrectionEffect")
	darken.Name = "DirectionDarken"
	darken.Brightness = DARKEN_BRIGHTNESS
	darken.Enabled = false
	darken.Parent = Lighting
	remote = Shared:WaitForChild("Remotes"):WaitForChild("Direction")
	remote.OnClientEvent:Connect(function(cmd, data)
		local handler = handlers[cmd]
		if handler then
			handler(data)
		end
	end)
	RunService.RenderStepped:Connect(onFrame)
end

return DirectionController
