-- 연출 ③ 화면 효과·점프스케어·넘어짐 테스트(클라이언트 모듈의 순수 계산만). 정본: DirectionScreenFx.cs · EncounterImpact.cs · ViolationScare.EyesOpen.
-- 기대값은 유니티 식을 손으로 푼 값(smooth = x²(3−2x)).
-- 실행: require(game.ServerStorage.DevTools.DirectionFxTests).run()  → {pass, fail, lines}
local RS = game:GetService("ReplicatedStorage")
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Controllers
local P = require(RS.Shared.Core.ProgramCatalog)

local pass, fail, lines = 0, 0, {}
local function check(label, ok, detail)
	if ok then pass += 1 else
		fail += 1
		table.insert(lines, "FAIL " .. label .. (if detail then ": " .. detail else ""))
	end
end
local function near(label, got, exp)
	check(label, math.abs(got - exp) < 1e-4, `got={got} exp={exp}`)
end
local function eq(label, got, exp)
	check(label, got == exp, `got={tostring(got)} exp={tostring(exp)}`)
end

local function run()
	pass, fail, lines = 0, 0, {}
	local ScreenFx = require(Controllers.ScreenFx)
	local Impact = require(Controllers.EncounterImpact)
	local Scare = require(Controllers.ViolationScare)
	local K = ScreenFx.Kind

	-- 1. Push(0.8, 1.5초 오름, 유지, 1.5초 내림)
	ScreenFx.ClearAll()
	ScreenFx.Push("a", K.Suffocate, 0.8, 1.5, -1, 1.5)
	ScreenFx.Step(0.75)
	near("push 반 오름", ScreenFx.WeightOf(K.Suffocate), 0.4) -- 0.8 × smooth(0.5)
	ScreenFx.Step(1.25)
	near("push 유지", ScreenFx.WeightOf(K.Suffocate), 0.8)
	ScreenFx.Release("a") -- t=2.0에서 내림 시작
	ScreenFx.Step(0.375)
	near("release 1/4 내림", ScreenFx.WeightOf(K.Suffocate), 0.8 * (1 - 0.15625))
	ScreenFx.Step(1.2)
	eq("release 끝 → 0", ScreenFx.WeightOf(K.Suffocate), 0)

	-- 1b. 놀람 중이 아니면 Holds는 거짓(UnseenDespawn 83차)
	eq("Holds 놀람 아님", Scare.Holds(Instance.new("Model")), false)
	eq("Holds nil", Scare.Holds(nil), false)

	-- 2. 종류마다 가장 큰 세기
	ScreenFx.ClearAll()
	ScreenFx.Push("x", K.Wrongness, 0.6, 0, -1, 1)
	ScreenFx.Push("y", K.Wrongness, 0.3, 0, -1, 1)
	ScreenFx.Step(0.1)
	near("max 세기", ScreenFx.WeightOf(K.Wrongness), 0.6)

	-- 3. Flash 두 번: 0.2초 간격, 0.05 오름 + 0.05 내림
	ScreenFx.ClearAll()
	ScreenFx.Flash("f", K.Blackout, 2, 1)
	ScreenFx.Step(0.05)
	near("flash 1 꼭대기", ScreenFx.WeightOf(K.Blackout), 1)
	ScreenFx.Step(0.1)
	eq("flash 사이 0", ScreenFx.WeightOf(K.Blackout), 0)
	ScreenFx.Step(0.1) -- 둘째 t=0.05
	near("flash 2 꼭대기", ScreenFx.WeightOf(K.Blackout), 1)

	-- 4. 조우별 화면 톤
	ScreenFx.ClearAll()
	eq("fx 120008", ScreenFx.ForEncounter(P.ModelRush), "enc.120008")
	eq("fx 120009", ScreenFx.ForEncounter(P.ScienceBlackout), "enc.120009")
	eq("fx 120006", ScreenFx.ForEncounter(P.YellowFace), "enc.120006")
	eq("fx 120003 없음", ScreenFx.ForEncounter(P.ToiletGirl), nil)
	ScreenFx.Step(1)
	near("fx 노란 얼굴 울렁임", ScreenFx.WeightOf(K.Wobble), 0.4)
	ScreenFx.ClearAll()

	-- 5. 점프스케어 갈래·세기
	eq("tier 120008", Impact.TierOf(P.ModelRush), Impact.Tier.Strong)
	eq("tier 120003", Impact.TierOf(P.ToiletGirl), Impact.Tier.Mid)
	eq("tier 120002", Impact.TierOf(P.BoyBang), Impact.Tier.Weak)
	eq("tier 120004", Impact.TierOf(P.Footsteps), Impact.Tier.None)
	eq("kind 120012", Impact.KindOf(P.CeilingLegs), Impact.Kind.Hit)
	eq("kind 120013", Impact.KindOf(P.PhantomDoor), Impact.Kind.Creep)
	eq("kind 120010", Impact.KindOf(P.ToiletBlackout), Impact.Kind.Dark)
	eq("kind 120005", Impact.KindOf(P.CallingVoice), Impact.Kind.Sound)
	eq("own 120006", Impact.OwnStinger(P.YellowFace), "stinger.yellowface")
	eq("own 120008 없음", Impact.OwnStinger(P.ModelRush), nil)
	Impact.ResetNight()
	eq("강 첫 번", Impact.TierKey(Impact.Tier.Strong), "stinger.strong")
	eq("강 두 번째 → 중", Impact.TierKey(Impact.Tier.Strong), "stinger.mid")
	Impact.ResetNight()
	eq("새 밤 강", Impact.TierKey(Impact.Tier.Strong), "stinger.strong")
	Impact.ResetNight()

	-- 6. 눈 뜨기(검은 판 불투명도)
	near("eyes 0", Scare.EyesOpen(0), 1)
	near("eyes 0.3", Scare.EyesOpen(0.3), 0.35)
	near("eyes 0.45", Scare.EyesOpen(0.45), 0.85)
	near("eyes 1", Scare.EyesOpen(1), 0)

	-- 7. 소년 머리 박기(BoyHeadBang 옛 경로: 한 박기 0.81초, 내림 0.09 · 머묾 0.08 · 올림 0.42)
	local Bang = require(Controllers.BoyHeadBang)
	near("bang cycle", Bang.Cycle, 0.81)
	local a, i, hit = Bang.Angle(0, true, false)
	near("bang 0초", a, 8); eq("bang 0초 번호", i, 0); eq("bang 0초 아직 안 닿음", hit, false)
	near("bang 내림 절반", (Bang.Angle(0.045, true, false)), 18)
	a, i, hit = Bang.Angle(0.1, true, false)
	near("bang 닿음", a, 48); eq("bang 닿음 소리", hit, true)
	near("bang 올림 절반", (Bang.Angle(0.38, true, false)), 18)
	near("bang 쉼", (Bang.Angle(0.7, true, false)), 8)
	a, i = Bang.Angle(2.53, false, false)
	near("bang C2 세 번 뒤 엎드림", a, 40.8); eq("bang 엎드림 번호 없음", i, nil)
	a, i = Bang.Angle(2.53, true, false)
	near("bang untilGone 네 번째", a, 48); eq("bang untilGone 번호", i, 3)
	a, i = Bang.Angle(2.53, true, true)
	near("bang 놀람 뒤 엎드림", a, 40.8); eq("bang 놀람 뒤 번호 없음", i, nil)
	near("jolt 2m", Bang.JoltFor(2, 1), 0.715)
	near("jolt 10m", Bang.JoltFor(10, 1), 0.17875)
	near("jolt 13m 없음", Bang.JoltFor(13, 1), 0)
	near("jolt 최대 속도", Bang.JoltFor(2, 3.2), 1.3)

	-- 8. 원거리 힐끗(DistantGlimpse: 2일차 소년·소녀, 3일차부터 넷 · 떠날 때)
	local G = require(Controllers.DistantGlimpse)
	eq("glimpse 2일차 후보", #G.Pool(2), 2)
	eq("glimpse 3일차 후보", #G.Pool(3), 4)
	eq("glimpse 3일차 노란 얼굴", G.Pool(3)[3], "mob.duck")
	eq("glimpse 머묾", G.ShouldLeave(0.29, false, 1, 3, 15), false)
	eq("glimpse 똑바로 봄 0.3초", G.ShouldLeave(0.3, false, 1, 3, 15), true)
	eq("glimpse 수명", G.ShouldLeave(0, false, 3, 3, 15), true)
	eq("glimpse 8m 안", G.ShouldLeave(0, false, 1, 3, 7.9), true)
	eq("glimpse 8m 딱", G.ShouldLeave(0, false, 1, 3, 8), false)

	-- 8b. 원거리 힐끗이 숨을 자리(FindBlindSpot·HiddenFrom): 맵 밖 공중에 바닥과 벽을 세운다. 기준은 발 자리(몸 가운데가 아님)
	local M = 1 / 0.28
	local stage = Instance.new("Folder")
	stage.Name = "힐끗 시험"
	local function block(position, size)
		local part = Instance.new("Part")
		part.Anchored, part.Size, part.Position = true, size, position
		part.Parent = stage
	end
	local origin = Vector3.new(0, 600, 0) -- 바닥 윗면
	block(origin - Vector3.new(0, 0.5, 0), Vector3.new(200, 1, 200))
	local eye = origin + Vector3.new(0, 1.4 * M, 15 * M)
	stage.Parent = workspace
	check("glimpse 벽 없음 → 자리 없음", G.FindBlindSpot(origin, eye) == nil)
	eq("glimpse 벽 없음 → 보임", G.HiddenFrom(eye, origin), false)
	block(origin + Vector3.new(3 * M, 1.5 * M, 1 * M), Vector3.new(3 * M, 3 * M, 1)) -- 몹 옆 앞쪽 벽
	local spot = G.FindBlindSpot(origin, eye)
	check("glimpse 벽 뒤 자리 찾음", spot ~= nil)
	if spot then
		near("glimpse 자리는 바닥 높이", spot.Y, origin.Y)
		eq("glimpse 자리는 가려짐", G.HiddenFrom(eye, spot), true)
	end
	block(origin + Vector3.new(-6 * M, 0.7 * M, 1 * M), Vector3.new(3 * M, 1.4 * M, 1)) -- 몸은 가리고 머리는 보이는 낮은 벽
	eq("glimpse 낮은 벽 뒤는 보임", G.HiddenFrom(eye, origin + Vector3.new(-6 * M, 0, 0)), false)
	stage:Destroy()

	-- 9. 불 꺼진 교실(RoomDarkness): 두 교실 등만 끄고, 물든 동안만 켜고, 다른 코드가 되켜도 다시 끈다
	local Dark = require(Controllers.RoomDarkness)
	local function lampAt(x, y, z)
		local part = Instance.new("Part")
		part.Position = Vector3.new(x, y, z)
		local light = Instance.new("SpotLight")
		light.Brightness, light.Color = 1, Color3.new(1, 1, 1)
		light.Parent = part
		Dark.Track(light)
		return light
	end
	local c13, c11 = lampAt(-91, 19, 32), lampAt(-70, 19, 90)
	local science, corridor = lampAt(-95, 19, 46), lampAt(-95, 19, 60)
	Dark.Step()
	eq("dark 1-3 끔", c13.Enabled, false)
	eq("dark 1-1 끔", c11.Enabled, false)
	eq("dark 과학실 그대로", science.Enabled, true)
	eq("dark 복도 그대로", corridor.Enabled, true)
	local untint = Dark.Tint("Classroom_1_3", Color3.new(0, 1, 0), 0.5)
	Dark.Step()
	eq("dark 물든 1-3 켜짐", c13.Enabled, true)
	near("dark 물든 세기", c13.Brightness, 0.5)
	eq("dark 물든 색", c13.Color, Color3.new(0, 1, 0))
	eq("dark 물들지 않은 1-1 끔", c11.Enabled, false)
	local was = c13.Enabled -- 물든 동안 소등이 겹쳤다가 물듦이 먼저 끝나고 소등이 「끄기 전 상태」(켜짐)로 되돌림
	c13.Enabled = false
	untint()
	c13.Enabled = was
	Dark.Step()
	eq("dark 되켜도 끔", c13.Enabled, false)
	near("dark 세기 복원", c13.Brightness, 1)
	eq("dark 색 복원", c13.Color, Color3.new(1, 1, 1))
	for _, light in { c13, c11, science, corridor } do
		light.Parent:Destroy()
	end

	-- 10. 대역 모델 붙이기(StandInModel): 시험용 템플릿으로 자리·배율·숨김·시체 방향·없을 때를 본다. 끝나면 지운다.
	local Stand = require(Controllers.StandInModel)
	local Info = require(RS.Shared.StandInModelInfo)
	for name, shared in Info.Alias do
		eq("stand 상자 있음 " .. name, Info.Box[shared] ~= nil, true)
	end
	local function where(label, got, exp)
		check(label, (got - exp).Magnitude < 0.01, ("%s ~= %s"):format(tostring(got), tostring(exp)))
	end
	local function newStand(at, size)
		local model = Instance.new("Model")
		local body = Instance.new("Part")
		body.Name, body.Anchored, body.Size, body.CFrame = "Body", true, size, at
		body.CanCollide = false
		body.Parent = model
		model.PrimaryPart = body
		model.Parent = workspace
		return model, body
	end
	Stand.StoreName = "StandInModelsTest" -- 실제 모델이 있어도 건드리지 않는다
	local at = CFrame.new(0, 500, 0) * CFrame.Angles(0, 0.7, 0)
	local plain, plainBody = newStand(at, Vector3.new(2, 6, 2))
	eq("stand 모델 없으면 상자", Stand.Attach(plain, "mob.tree", 1, CFrame.new(0, -3, 0)), false)
	eq("stand 상자 그대로 보임", plainBody.Transparency, 0)
	eq("stand 상자에 붙은 것 없음", #plain:GetDescendants(), 1)
	plain:Destroy()

	local store = Instance.new("Folder")
	store.Name = Stand.StoreName
	local ok, err = pcall(function()
		local function template(name) -- 상자를 위·아래 두 파트로 나눠 원점과 다른 자리·방향에 둔다
			local box = Info.Box[name]
			local m = Instance.new("Model")
			m.Name = name
			local frame = CFrame.new(40, 20, -30) * CFrame.Angles(0, 1.1, 0)
			for i, y in { 0.25, -0.25 } do
				local p = Instance.new("Part")
				p.Name, p.Anchored = "시험" .. i, true
				p.Size = Vector3.new(box.Size.X, box.Size.Y / 2, box.Size.Z)
				p.CFrame = frame * CFrame.new(0, box.Size.Y * y, 0)
				p.Parent = m
			end
			m.Parent = store
			return box
		end
		local tree, legs = template("mob.tree"), template("mob.legs")
		store.Parent = RS

		local model, body = newStand(at, Vector3.new(3, 10, 3))
		eq("stand 붙음", Stand.Attach(model, "mob.tree", 1, CFrame.new(0, -5, 0)), true)
		local top, low = model.Visual["시험1"], model.Visual["시험2"]
		local function middle()
			return (top.Position + low.Position) / 2
		end
		eq("stand Body 안 보임", body.Transparency, 1)
		where("stand 자리", middle(), at * CFrame.new(0, -5, 0) * tree.Center)
		where("stand 방향", top.CFrame.LookVector, at.LookVector)
		where("stand 위쪽", top.CFrame.UpVector, Vector3.yAxis)
		eq("stand 충돌·질의 없음", top.CanCollide or top.CanQuery or top.CanTouch, false)

		local moved = CFrame.new(20, 510, 5) * CFrame.Angles(0.4, 2, 0)
		model:PivotTo(moved)
		where("stand PivotTo 따라옴", middle(), body.CFrame * CFrame.new(0, -5, 0) * tree.Center)
		body.CFrame = at -- 나무·시체는 Body를 바로 옮긴다
		where("stand Body.CFrame 따라옴", middle(), at * CFrame.new(0, -5, 0) * tree.Center)
		body.Size = Vector3.new(1.5, 5, 1.5)
		Stand.Fit(model, 0.5, CFrame.new(0, -2.5, 0))
		where("stand 절반 크기", top.Size, Vector3.new(tree.Size.X, tree.Size.Y / 2, tree.Size.Z) / 2)
		where("stand 절반 자리", middle(), at * CFrame.new(0, -2.5, 0) * (tree.Center / 2))
		where("stand 절반 때 Body 그대로", body.Position, at.Position)

		local hidden = {}
		Stand.SetHidden(model, true, hidden)
		eq("stand 숨김 위", top.LocalTransparencyModifier, 1)
		eq("stand 숨김 아래", low.LocalTransparencyModifier, 1)
		Stand.SetHidden(model, false, hidden)
		eq("stand 숨김 풀림", top.LocalTransparencyModifier + low.LocalTransparencyModifier, 0)
		eq("stand 숨김 풀려도 Body 안 보임", body.Transparency, 1)
		Stand.Vanish(model)
		eq("stand 사라짐", top.Transparency + low.Transparency, 2)
		model:Destroy()
		eq("stand 정리", top.Parent == nil and #workspace:GetPartBoundsInRadius(at.Position, 30) == 0, true)

		-- 시체 = mob.legs를 상자에 맞춰 눕힘: 발(모델 아래)이 상자 +X, 앞이 +Y
		local corpse, cbody = newStand(at, Vector3.new(6, 1.2, 1.8))
		eq("stand 시체는 mob.legs", Stand.Attach(corpse, "mob.corpse", 1, Stand.CorpseOrigin("mob.corpse", 1)), true)
		top, low = corpse.Visual["시험1"], corpse.Visual["시험2"]
		where("stand 시체 가운데", middle(), cbody.Position)
		where("stand 시체 발 쪽", -top.CFrame.UpVector, cbody.CFrame.RightVector)
		where("stand 시체 앞", top.CFrame.LookVector, cbody.CFrame.UpVector)
		eq("stand 시체 움직임의 중심", cbody.AssemblyRootPart, cbody)
		corpse:Destroy()

		-- 메시가 여러 개인 올린 모델의 짜임: 투명한 RootPart에 Motor6D로 매달린 메시. RootPart가 크기·자리를 틀지 않아야 한다.
		local rig = Instance.new("Model")
		rig.Name = "mob.girl"
		local girl = Info.Box["mob.girl"]
		local hub = Instance.new("Part")
		hub.Name, hub.Size, hub.Transparency, hub.Parent = "RootPart", Vector3.new(2, 2, 1), 1, rig
		for i, y in { 0.25, -0.25 } do
			local p = Instance.new("MeshPart")
			p.Name, p.Anchored = "메시" .. i, true
			p.Size = Vector3.new(girl.Size.X, girl.Size.Y / 2, girl.Size.Z)
			p.CFrame = CFrame.new(girl.Center + Vector3.new(0, girl.Size.Y * y, 0))
			p.Parent = rig
			local motor = Instance.new("Motor6D")
			motor.Part0, motor.Part1, motor.C0, motor.Parent = hub, p, p.CFrame, p
		end
		rig.Parent = store
		local multi, mbody = newStand(at, Vector3.new(2, 5, 2))
		eq("stand 여러 메시 붙음", Stand.Attach(multi, "mob.girl", 1, CFrame.new(0, -2.5, 0)), true)
		top, low, hub = multi.Visual["메시1"], multi.Visual["메시2"], multi.Visual.RootPart
		where("stand 여러 메시 자리", middle(), at * CFrame.new(0, -2.5, 0) * girl.Center)
		where("stand RootPart = 프리팹 원점", hub.Position, at * Vector3.new(0, -2.5, 0))
		eq("stand 이음매는 RootPart 하나", #mbody:GetChildren(), 1)
		Stand.Fit(multi, 0.5, CFrame.new(0, -1.25, 0))
		where("stand 여러 메시 절반 자리", middle(), at * CFrame.new(0, -1.25, 0) * (girl.Center / 2))
		where("stand 여러 메시 절반 간격", top.Position - low.Position, Vector3.new(0, girl.Size.Y / 4, 0))
		hidden = {}
		Stand.SetHidden(multi, true, hidden)
		Stand.SetHidden(multi, false, hidden)
		eq("stand 숨김 풀려도 RootPart 안 보임", hub.Transparency, 1)
		multi:Destroy()
		eq("stand 템플릿 그대로", #store["mob.legs"]:GetChildren() == 2 and legs.Size.Y > 0, true)
	end)
	check("stand 오류 없음", ok, tostring(err))
	store:Destroy()
	eq("stand 시험용 템플릿 지움", RS:FindFirstChild(Stand.StoreName) == nil, true)

	-- 11. 뼈 도우미: 올린 모델의 뼈를 유니티와 같은 순서로 돌려 뼈 자리를 비교한다(MobBoneGolden, 차이 0.02m 이하)
	Stand.StoreName = "StandInModels"
	local Golden = require(script.Parent.MobBoneGolden)
	local delta = Stand.UnityRotation(table.unpack(Golden.Delta))
	local tip = Vector3.new(-Golden.Tip[1], Golden.Tip[2], Golden.Tip[3]) * M
	local worst = {} -- 모델 → 가장 큰 차이(m). 보고용
	for name, want in Golden.Models do
		local model, body = newStand(at, Vector3.new(2, 6, 2))
		local boneOk, boneErr = pcall(function()
			eq("bone 붙음 " .. name, Stand.Attach(model, name, 1, CFrame.new(0, -3, 0)), true)
			local base = at * CFrame.new(0, -3, 0)
			local axes = { right = body.CFrame.RightVector, up = body.CFrame.UpVector, forward = body.CFrame.LookVector }
			local function gap(row)
				local most = 0
				for i, probe in want.probes do
					local frame = Stand.Bone(model, probe).TransformedWorldCFrame
					for k, point in { frame.Position, frame * tip } do
						local n = (i - 1) * 6 + (k - 1) * 3
						local exp = base * (Vector3.new(row.at[n + 1], row.at[n + 2], -row.at[n + 3]) * M)
						most = math.max(most, (point - exp).Magnitude / M)
					end
				end
				return most
			end
			worst[name] = 0
			for i, row in ipairs(want) do
				for _ = 1, 3 do -- 세 프레임 되풀이해도 쌓이지 않아야 한다
					Stand.ResetPose(model)
					if row.set then
						Stand.SetBone(model, row.set, delta)
					end
					for _, turn in row.turns or {} do
						Stand.TurnBone(model, turn[1], Stand.AxisTurn(axes[turn[2]], turn[3]))
					end
				end
				local most = gap(row)
				worst[name] = math.max(worst[name], most)
				check(`bone {name} {i}`, most <= 0.02, `차이 {most}m`)
				if row.set then -- 바탕 회전까지 합친 로컬 회전도 유니티와 같아야 한다
					local bone = Stand.Bone(model, row.set)
					local _, angle = (bone.CFrame.Rotation * bone.Transform):ToObjectSpace(Stand.UnityRotation(table.unpack(row.localRotation))):ToAxisAngle()
					check(`bone 로컬 {name} {row.set}`, math.abs(math.deg(angle)) < 0.5, `{math.deg(angle)}도`)
				end
			end
			Stand.ResetPose(model)
			check("bone 되돌림 " .. name, gap(want[1]) <= 0.02)
			local left, bones, names, distinct = 0, 0, {}, 0
			for _, d in model.Visual:GetDescendants() do
				if d:IsA("Bone") then
					bones += 1
					names[Stand.Bone(model, d.Name)] = true
					left += if d.Transform == CFrame.identity then 0 else 1
				end
			end
			for _ in names do
				distinct += 1
			end
			eq("bone 되돌린 뒤 남은 회전 " .. name, left, 0)
			eq("bone 이름 안 겹침 " .. name, distinct, bones)
		end)
		check("bone 오류 없음 " .. name, boneOk, tostring(boneErr))
		model:Destroy()
	end
	local box = newStand(at, Vector3.new(2, 6, 2)) -- 모델이 없는 상자 대역은 아무 일도 없어야 한다
	eq("bone 상자에는 없음", Stand.Bone(box, "head"), nil)
	Stand.TurnBone(box, "head", CFrame.identity)
	Stand.SetBone(box, "head", CFrame.identity)
	Stand.ResetPose(box)
	box:Destroy()

	-- 12. 복도 끝 모형 목 꺾임: 유니티 HallFigure와 같은 각도·뼈 자리(HallNeckGolden, 차이 0.02m 이하). 좌우로 돌려 세운 몸에서 잰다.
	local Hall = require(Controllers.HallFigure)
	local Neck = require(script.Parent.HallNeckGolden)
	eq("neck 상수", table.concat({ Hall.NeckTurnSeconds, Hall.NeckMaxYaw, Hall.NeckMaxPitch, Hall.NeckShare }, " "),
		table.concat({ Neck.TurnSeconds, Neck.MaxYaw, Neck.MaxPitch, Neck.Share }, " "))
	local figure = newStand(at, Vector3.new(2, 6, 2))
	local neckWorst = 0
	local neckOk, neckErr = pcall(function()
		eq("neck 모형 붙음", Stand.Attach(figure, "mob.dummy.stand", 1, CFrame.new(0, -3, 0)), true)
		local base = at * CFrame.new(0, -3, 0)
		local function world(x, y, z)
			return base * (Vector3.new(x, y, -z) * M)
		end
		local function gap(row)
			local most = 0
			for i, name in { "neck", "head" } do
				local frame = Stand.Bone(figure, name).TransformedWorldCFrame
				for k, point in { frame.Position, frame * tip } do
					local n = (i - 1) * 6 + (k - 1) * 3
					most = math.max(most, (point - world(row.at[n + 1], row.at[n + 2], row.at[n + 3])).Magnitude / M)
				end
			end
			return most
		end
		for i, row in ipairs(Neck) do
			local yaw, pitch
			for _ = 1, 3 do -- 되풀이해도 쌓이지 않는다
				yaw, pitch = Hall.Pose(figure, world(table.unpack(row.eye)), row.t)
			end
			neckWorst = math.max(neckWorst, gap(row))
			check(`neck 자리 {i}`, gap(row) <= 0.02, `차이 {gap(row)}m`)
			check(`neck 각도 {i}`, math.abs(yaw - row.yaw) < 0.1 and math.abs(pitch - row.pitch) < 0.1, `{yaw},{pitch} ~= {row.yaw},{row.pitch}`)
		end

		Stand.ResetPose(figure)
		local sounds = 0
		local function play(key)
			sounds += key == Hall.NeckSoundKey and 1 or 0
		end
		local camera = { CFrame = CFrame.new(world(2, 1.2, 1)) }
		local head = Stand.Bone(figure, "head")
		Hall.Update(camera, 1)
		eq("neck 신호 전에는 쉬는 자세", head.Transform, CFrame.identity)
		Hall.Turn(figure, play)
		Hall.Turn(figure, play)
		eq("neck 소리 한 번", sounds, 1)
		Hall.Update(camera, 0.225)
		Hall.Update(camera, 5)
		check("neck 절반", gap(Neck[10]) <= 0.02)
		Hall.Update(camera, 0)
		check("neck 다 꺾임", gap(Neck[12]) <= 0.02)
		Hall.Clear()
		Stand.ResetPose(figure)
		Hall.Update(camera, 1)
		eq("neck 지운 뒤 움직이지 않음", head.Transform, CFrame.identity)
	end)
	check("neck 오류 없음", neckOk, tostring(neckErr))
	figure:Destroy()
	local plainBox = newStand(at, Vector3.new(2, 6, 2))
	Hall.Turn(plainBox, function() check("neck 상자는 소리 없음", false) end)
	Hall.Update({ CFrame = at }, 1)
	plainBox:Destroy()

	-- 13. 모형 급습 뼈 자세: 유니티 MannequinRush.LateUpdate와 같은 뼈 자리(RushPoseGolden, 차이 0.02m 이하)
	local Rush = require(Controllers.MannequinRush)
	local RushGolden = require(script.Parent.RushPoseGolden)
	local runner, runnerBody = newStand(at, Vector3.new(2, 6, 2))
	local rushWorst = 0
	local rushOk, rushErr = pcall(function()
		eq("rush 모형 붙음", Stand.Attach(runner, "mob.dummy.stand", 1, CFrame.new(0, -3, 0)), true)
		local base = at * CFrame.new(0, -3, 0)
		for i, row in ipairs(RushGolden) do
			local bob = Rush.Bob(row.phase, row.runT, row.gait)
			near(`rush 들썩임 {i}`, bob, row.bob)
			runnerBody.CFrame = at + Vector3.yAxis * bob * M
			local eye = base * (Vector3.new(row.eye[1], row.eye[2], -row.eye[3]) * M)
			for _ = 1, 3 do -- 되풀이해도 쌓이지 않는다
				Rush.Pose(runner, row.phase, row.t, row.runT, row.gait, eye)
			end
			local most, where = 0, ""
			for j, name in RushGolden.Probes do
				local frame = Stand.Bone(runner, name).TransformedWorldCFrame
				for k, point in { frame.Position, frame * tip } do
					local n = (j - 1) * 6 + (k - 1) * 3
					local gap = (point - base * (Vector3.new(row.at[n + 1], row.at[n + 2], -row.at[n + 3]) * M)).Magnitude / M
					if gap > most then
						most, where = gap, name
					end
				end
			end
			rushWorst = math.max(rushWorst, most)
			check(`rush 자세 {i} {row.phase}`, most <= 0.02, `{where} 차이 {most}m`)
		end
	end)
	check("rush 오류 없음", rushOk, tostring(rushErr))
	runner:Destroy()
	local rushBox = newStand(at, Vector3.new(2, 6, 2)) -- 상자 대역은 아무 일도 없어야 한다
	Rush.Pose(rushBox, "Run", 1, 1, 1, at.Position)
	rushBox:Destroy()

	-- 14. 클립 자료(MobClips): 모듈이 모두 불러와지고, 뼈가 올린 모델에 있고, 키가 처음부터 끝까지 순서대로 있다
	local Clips = RS.Shared.MobClips
	local ClipGolden = require(script.Parent.MobClipGolden)
	local used = {}
	for standIn, entry in require(Clips) do
		local bones = {}
		for _, d in RS.StandInModels[Info.Alias[standIn]]:GetDescendants() do
			if d:IsA("Bone") then
				bones[d.Name] = true
			end
		end
		for _, kind in { "Loop", "Walk", "Bang" } do
			local name = entry[kind]
			if name then
				used[name] = true
				local clip = require(Clips[name])
				local missing, bad = {}, {}
				for bone, track in clip.Bones do
					if not bones[bone] and bone ~= "Pinky3.R" then -- 오리의 끝 뼈 하나는 업로드 때 빠졌다
						table.insert(missing, bone)
					end
					local n = #track.f
					local good = track.f[1] == 0 and #track.r == n * 4 and (not track.p or #track.p == n * 3)
						and (n == 1 or track.f[n] == math.round(clip.Length * clip.Fps))
					for i = 2, n do
						good = good and track.f[i] > track.f[i - 1]
					end
					if not good then
						table.insert(bad, bone)
					end
				end
				check(`clip 뼈 {standIn} {kind}`, next(clip.Bones) ~= nil and #missing == 0, table.concat(missing, ","))
				check(`clip 키 {standIn} {kind}`, #bad == 0, table.concat(bad, ","))
				check(`clip 정답 {standIn} {kind}`, ClipGolden[name] ~= nil and #ClipGolden[name] == 5)
			end
		end
	end
	for _, m in Clips:GetChildren() do
		check(`clip 쓰임 {m.Name}`, used[m.Name] == true)
	end

	-- 15. 클립 재생기(ClipPlayer): 클립마다 시각 5개의 모든 뼈 자리가 유니티와 같다(MobClipGolden, 차이 0.02m 이하). 배율을 바꿔도 같다.
	local Clip = require(Controllers.ClipPlayer)
	local clipWorst = {}
	local function clipGap(model, base, want, row, scale)
		local most, where = 0, ""
		for i, name in want.Bones do
			local bone = Stand.Bone(model, name)
			if bone then
				local n = (i - 1) * 3
				local exp = base * (Vector3.new(row.at[n + 1], row.at[n + 2], -row.at[n + 3]) * M * scale)
				local gap = (bone.TransformedWorldCFrame.Position - exp).Magnitude / M
				if gap > most then
					most, where = gap, name
				end
			end
		end
		return most, where
	end
	local feet = CFrame.new(0, -3, 0)
	for name, want in ClipGolden do
		local model = newStand(at, Vector3.new(2, 6, 2))
		local clipOk, clipErr = pcall(function()
			eq("play 모델 붙음 " .. name, Stand.Attach(model, want.StandIn, 1, feet), true)
			local clip = require(Clips[name])
			for _, scale in { 1, 0.5 } do
				Stand.Fit(model, scale, feet)
				for i, row in ipairs(want) do
					Clip.Sample(model, clip, row.t)
					Clip.Sample(model, clip, row.t) -- 되풀이해도 쌓이지 않는다
					local most, where = clipGap(model, at * feet, want, row, scale)
					clipWorst[name] = math.max(clipWorst[name] or 0, most)
					check(`play 자리 {name} {i} 배율 {scale}`, most <= 0.02, `{where} 차이 {most}m`)
				end
			end
		end)
		check("play 오류 없음 " .. name, clipOk, tostring(clipErr))
		model:Destroy()
	end

	local walker = newStand(at, Vector3.new(2, 6, 2))
	local walkOk, walkErr = pcall(function()
		Stand.Attach(walker, "mob.boy.stand", 1, feet)
		local walk, loop = Clip.Clip("mob.boy.stand", "Walk"), Clip.Clip("mob.boy.stand", "Loop")
		eq("play 없는 클립", Clip.Clip("mob.dummy.stand", "Walk"), nil)
		local thigh = Stand.Bone(walker, "Thigh.L")
		local function poseOf(clip, t)
			Clip.Sample(walker, clip, t)
			return thigh.Transform
		end
		local function same(label, want)
			check(label, thigh.Transform:FuzzyEq(want, 1e-3))
		end
		local camera = { CFrame = at }
		local w3, w5, l2 = poseOf(walk, 0.3), poseOf(walk, 0.5), poseOf(loop, 0.2)
		Clip.Play(walker, walk, 2)
		Clip.Update(camera, 0.15)
		same("play 속도 2배", w3)
		Clip.Update(camera, walk.Length / 2)
		same("play 되풀이", w3)
		Clip.Play(walker, walk, 1)
		Clip.Update(camera, 0.2)
		same("play 같은 클립은 이어서", w5)
		Clip.SetSpeed(walker, 0)
		Clip.Update(camera, 5)
		same("play 멈춤", w5)
		Clip.Play(walker, loop, 1, 0.4)
		Clip.Update(camera, 0.2)
		same("play 섞기 절반", w5:Lerp(l2, 0.5))
		Clip.Update(camera, 0.2)
		same("play 섞기 끝", (poseOf(loop, 0.4)))
		local order = {}
		local neck = Stand.Bone(walker, "Neck")
		Clip.SetLayer(walker, "head", function(m)
			table.insert(order, "head")
			Stand.TurnBone(m, "Neck", CFrame.Angles(0, 0.3, 0))
		end)
		Clip.SetLayer(walker, "breath", function()
			table.insert(order, "breath")
		end)
		Clip.SetSpeed(walker, 0)
		Clip.Update(camera, 0.1)
		local once = neck.Transform
		Clip.Update(camera, 0.1)
		eq("play 순서 숨 → 고개", table.concat(order, " "), "breath head breath head")
		check("play 덧붙인 회전이 쌓이지 않음", neck.Transform:FuzzyEq(once, 1e-4))
		Clip.Stop(walker)
		Clip.Update(camera, 0.1)
		eq("play 끝낸 뒤 부르지 않음", #order, 4)
		Clip.Play(walker, walk)
		walker.Parent = nil
		Clip.Update(camera, 0.1)
		eq("play 지운 모델은 잊음", Clip.Playing(walker), nil)
	end)
	check("play 재생 오류 없음", walkOk, tostring(walkErr))
	walker:Destroy()

	-- 16. 소년 머리 박기(클립): 유니티 BoyHeadBang.PlayClip과 같은 뼈 자리(BoyBangGolden, 차이 0.02m 이하)와 박자
	local BangGolden = require(script.Parent.BoyBangGolden)
	local boy, boyBody = newStand(at, Vector3.new(2, 6, 2))
	boy.Name = "mob.boy"
	local bangWorst = 0
	local bangOk, bangErr = pcall(function()
		eq("bang 상자는 클립 없음", Bang.ClipState(boy), nil)
		eq("bang 모델 붙음", Stand.Attach(boy, "mob.boy", 1, feet), true)
		local base = at * feet
		local c = Bang.ClipState(boy)
		near("bang 한 바퀴", c.cycle, BangGolden.Cycle)
		local function world(v)
			return base * (Vector3.new(v[1], v[2], -v[3]) * M)
		end
		for i, row in ipairs(BangGolden) do
			c.t, c.pauseAt, c.turn = row.t, row.t, row.turn
			for _ = 1, 3 do -- 되풀이해도 쌓이지 않는다
				(if row.pause then Bang.PausePose else Bang.BangPose)(boy, c, 0, world(row.eye))
			end
			local most, where = 0, ""
			for j, name in BangGolden.Probes do
				local frame = Stand.Bone(boy, name).TransformedWorldCFrame
				for k, point in { frame.Position, frame * tip } do
					local n = (j - 1) * 6 + (k - 1) * 3
					local gap = (point - world({ row.at[n + 1], row.at[n + 2], row.at[n + 3] })).Magnitude / M
					if gap > most then
						most, where = gap, name
					end
				end
			end
			bangWorst = math.max(bangWorst, most)
			check(`bang 자세 {i}`, most <= 0.02, `{where} 차이 {most}m`)
		end

		-- 60fps로 돌린다. seenAt(t) = 그때 바라보는가
		local eyeAt = world({ 2, 1.2, 1 })
		local function simulate(seconds, untilGone, seenAt)
			local s = { t = 0, played = 0, untilGone = untilGone, clip = Bang.ClipState(boy) }
			local log = { thuds = {}, offBeat = 0, paused = 0, fastest = 0, maxTurn = 0, ended = 0, s = s }
			for _ = 1, seconds * 60 do
				s.t += 1 / 60
				local before = s.clip.t
				Bang.PlayClip(boy, s, 1 / 60, seenAt(s.t), eyeAt, function(index)
					table.insert(log.thuds, s.t)
					if index ~= #log.thuds - 1 or s.clip.t - before > 0.1 then
						log.offBeat += 1
					end
				end, function()
					log.ended += 1
				end)
				log.paused += if s.t < s.clip.pauseUntil then 1 / 60 else 0
				log.fastest = math.max(log.fastest, s.clip.speed)
				log.maxTurn = math.max(log.maxTurn, s.clip.turn)
			end
			return log
		end
		local never, always = function() return false end, function() return true end
		local gone = simulate(20, true, never)
		check("bang 조우는 계속 박음", not gone.s.stopped and #gone.thuds > 35 and gone.thuds[#gone.thuds] > 19, `{#gone.thuds}번`)
		check("bang 첫 박기는 첫 닿는 순간", math.abs(gone.thuds[1] - c.thuds[1]) <= 1 / 60 + 1e-3, tostring(gone.thuds[1]))
		eq("bang 번호 차례대로", gone.offBeat, 0)
		check("bang 한 번 멈춤", gone.paused >= 0.85 and gone.paused <= 1.55, tostring(gone.paused))
		eq("bang 멈춘 동안 고개를 다 돌림", gone.maxTurn, 1)
		eq("bang 안 보면 속도 1", gone.fastest, 1)
		eq("bang 고개를 다시 풂", gone.s.clip.turn, 0)
		eq("bang 보면 가장 빠른 속도까지", simulate(6, true, always).fastest, 3.2)
		local c2 = simulate(10, false, never)
		check("bang C2 6초 뒤 멈춤", c2.s.stopped and c2.thuds[#c2.thuds] >= 6 and c2.ended == 0, tostring(c2.thuds[#c2.thuds]))
		check("bang 멈춘 자세는 닿은 순간", table.find(c.thuds, c2.s.clip.holdAt) ~= nil)
		local c2Seen = simulate(18, false, always)
		check("bang C2 끝까지 보면 놀람", c2Seen.s.stopped and c2Seen.thuds[#c2Seen.thuds] >= 14 and c2Seen.ended == 1, `{c2Seen.ended}`)
		eq("bang 몸은 그대로", boyBody.CFrame, at)
	end)
	check("bang 오류 없음", bangOk, tostring(bangErr))
	boy:Destroy()

	-- 17. 걷기(ClipPlayer.Walk): 재생 속도 = 이동 속도 ÷ NaturalSpeed. 옆걸음 소녀는 Loop가 걸음이고, 걷기 전에는 첫 자세로 멈춰 선다.
	local function walking(standIn, body)
		local model = newStand(at, Vector3.new(2, 6, 2))
		local ok, err = pcall(function()
			eq("walk 모델 붙음 " .. standIn, Stand.Attach(model, standIn, 1, feet), true)
			body(model)
		end)
		check("walk 오류 없음 " .. standIn, ok, tostring(err))
		Clip.Stop(model)
		model:Destroy()
	end
	local still = { CFrame = at }
	for _, standIn in { "mob.duck", "mob.windowman", "mob.boy.stand", "mob.girl.stand", "mob.blackman.glimpse" } do
		walking(standIn, function(model)
			local walk, entry = Clip.Clip(standIn, "Walk")
			Clip.Walk(model, standIn, 4.6)
			local s = Clip.Playing(model)
			eq("walk 클립 " .. standIn, s.clip, walk)
			near("walk 속도 " .. standIn, s.speed, 4.6 / entry.NaturalSpeed)
			check("walk 거의 끊어 바꿈 " .. standIn, s.fade > 0 and s.fade < 0.15, tostring(s.fade))
			Clip.Update(still, 0.2)
			near("walk 진행 " .. standIn, s.t, 0.2 * 4.6 / entry.NaturalSpeed % walk.Length)
			local t = s.t
			Clip.Walk(model, standIn, 2.3) -- 박자가 튀어도 걸음은 이어진다
			eq("walk 이어짐 " .. standIn, Clip.Playing(model).t, t)
			near("walk 박자 " .. standIn, s.speed, 2.3 / entry.NaturalSpeed)
		end)
	end
	walking("mob.girl", function(model)
		local loop, entry = Clip.Clip("mob.girl", "Loop")
		local thigh = Stand.Bone(model, "Thigh.L")
		Clip.Sample(model, loop, 0)
		local first = thigh.Transform
		Clip.Walk(model, "mob.girl", 0)
		Clip.Update(still, 1)
		check("walk 소녀는 첫 자세로 기다림", thigh.Transform:FuzzyEq(first, 1e-4))
		Clip.Walk(model, "mob.girl", 0.36)
		Clip.Update(still, 0.5)
		near("walk 소녀 진행", Clip.Playing(model).t, 0.5 * 0.36 / entry.NaturalSpeed)
	end)
	walking("mob.dummy.stand", function(model)
		Clip.Walk(model, "mob.dummy.stand", 4.6)
		eq("walk 클립 없는 대역은 그대로", Clip.Playing(model), nil)
	end)

	-- 18. 고개 돌림: DoorDuck.LateUpdate·ScareFace.Stare.Apply와 같은 각도·뼈 자리(HeadTurnGolden, 차이 0.02m 이하)
	local Duck = require(Controllers.DoorDuck)
	local Turns = require(script.Parent.HeadTurnGolden)
	local headWorst = 0
	local function turning(label, standIn, body)
		local model = newStand(at, Vector3.new(2, 6, 2))
		local ok, err = pcall(function()
			eq("head 모델 붙음 " .. label, Stand.Attach(model, standIn, 1, feet), true)
			body(model, function(v)
				return { CFrame = CFrame.new(at * feet * (Vector3.new(v[1], v[2], -v[3]) * M)) }
			end)
		end)
		check("head 오류 없음 " .. label, ok, tostring(err))
		Clip.Stop(model)
		model:Destroy()
	end
	local function headGap(model, bones, row)
		local most = 0
		for i, name in bones do
			local frame = Stand.Bone(model, name).TransformedWorldCFrame
			for k, point in { frame.Position, frame * tip } do
				local n = (i - 1) * 6 + (k - 1) * 3
				most = math.max(most, (point - at * feet * (Vector3.new(row.at[n + 1], row.at[n + 2], -row.at[n + 3]) * M)).Magnitude / M)
			end
		end
		headWorst = math.max(headWorst, most)
		return most
	end
	for name, want in { TurnDegreesPerSecond = Turns.Const.TurnRate, UnwindDegreesPerSecond = Turns.Const.UnwindRate, MaxYaw = Turns.Const.MaxYaw, MaxPitch = Turns.Const.MaxPitch, NeckShare = Turns.Const.NeckShare } do
		eq("head 상수 " .. name, Duck[name], want)
	end
	for i, row in ipairs(Turns.Duck) do
		turning(`{row.standIn} {i}`, row.standIn, function(model, camera)
			Duck.Attach(model)
			Clip.Update(camera(row.eye), 5)
			Clip.Update(camera(row.eye), 5) -- 되풀이해도 쌓이지 않는다
			local yaw, pitch = Duck.Angles(model)
			check(`head 각도 {i}`, math.abs(yaw - row.yaw) < 0.1 and math.abs(pitch - row.pitch) < 0.1, `{yaw},{pitch} ~= {row.yaw},{row.pitch}`)
			local most = headGap(model, { "Neck", "Head" }, row)
			check(`head 자리 {i}`, most <= 0.02, `차이 {most}m`)
		end)
	end
	for i, row in ipairs(Turns.Stare) do
		turning(`놀람 {row.standIn} {i}`, row.standIn, function(model, camera)
			Scare.Stare(model)
			Clip.Update(camera(row.eye), 0.1)
			Clip.Update(camera(row.eye), 0.1)
			local most = headGap(model, { "Head" }, row)
			check(`head 놀람 자리 {i}`, most <= 0.02, `차이 {most}m`)
		end)
	end
	turning("달아남", "mob.windowman", function(model, camera)
		local side = camera({ 1.5, 1.6, -3 })
		Duck.Attach(model)
		Clip.Update(side, 0.1)
		near("head 초당 140도", (Duck.Angles(model)), 14)
		Clip.Update(side, 5)
		near("head 좌우 한도", (Duck.Angles(model)), 85)
		Clip.Walk(model, "mob.windowman", 4.6)
		Duck.Leave(model)
		check("head 섞기 시작 자세에 고개가 안 들어감", Stand.Bone(model, "Neck").Transform:FuzzyEq(CFrame.identity, 1e-4))
		Clip.Update(side, 0.1)
		near("head 달아날 때 초당 400도로 풂", (Duck.Angles(model)), 45)
		Clip.Update(side, 0.2)
		near("head 다 풂", (Duck.Angles(model)), 0)
		local s = Clip.Playing(model)
		local neck = Stand.Bone(model, "Neck")
		local got = neck.Transform
		Clip.Sample(model, s.clip, s.t)
		check("head 다 풀면 걷기 자세 그대로", got:FuzzyEq(neck.Transform, 1e-3))
	end)
	local headBox = newStand(at, Vector3.new(2, 6, 2)) -- 상자 대역은 아무 일도 없어야 한다
	Duck.Attach(headBox)
	Duck.Leave(headBox)
	Scare.Stare(headBox)
	eq("head 상자는 그대로", Clip.Playing(headBox), nil)
	headBox:Destroy()

	-- 18-2. 놀람 얼굴 자리: ScareFace.HoldDistance·Pose와 같은 거리·대역 원점·머리 뼈·얼굴 가운데(ScareFaceGolden, 차이 0.01m 이하)
	local Shapes = require(RS.Shared.StandInShapes)
	local function mirrored(v) -- 시험 좌표: 앞뒤를 뒤집는다(거리는 stud)
		return Vector3.new(v[1], v[2], -v[3])
	end
	local faceWorst = 0
	for standIn, want in require(script.Parent.ScareFaceGolden) do
		for _, row in want.Hold do
			near(`놀람 거리 {standIn} {row.fov}`, Scare.HoldDistance(standIn, row.fov), row.d)
		end
		local centerY = Shapes.Of(standIn).CenterY * M
		local model, body = newStand(at, Vector3.new(2, 6, 2))
		local ok, err = pcall(function()
			eq("놀람 모델 붙음 " .. standIn, Stand.Attach(model, standIn, 1, CFrame.new(0, -centerY, 0)), true)
			for i, row in ipairs(want.Poses) do
				local cam = at * CFrame.lookAlong(mirrored(row.eye) * M, mirrored(row.look), mirrored(row.up))
				local yaw = math.rad(row.yaw)
				local home = at * CFrame.lookAlong(mirrored(row.home) * M, Vector3.new(math.sin(yaw), 0, -math.cos(yaw)))
				Scare.Pose(cam, model, standIn, home, row.d, row.tilt, Vector3.new(row.jitter[1], row.jitter[2], 0), row.w)
				local most = 0
				for name, got in {
					root = (body.CFrame * CFrame.new(0, -centerY, 0)).Position,
					head = Stand.Bone(model, "Head").TransformedWorldCFrame.Position,
					center = Scare.FaceCenter(model, standIn),
				} do
					most = math.max(most, (got - at * (mirrored(row[name]) * M)).Magnitude / M)
				end
				faceWorst = math.max(faceWorst, most)
				check(`놀람 얼굴 자리 {standIn} {i}`, most <= 0.01, `차이 {most}m`)
			end
		end)
		check("놀람 얼굴 오류 없음 " .. standIn, ok, tostring(err))
		model:Destroy()
	end
	near("놀람 거리 재지 않은 대역", Scare.HoldDistance("mob.dummy.stand", 70), 0.34)

	-- 19. 서 있을 때의 숨·흔들림: ProceduralIdle.LateUpdate와 같은 뼈 자리(IdleGolden, 차이 0.02m 이하). Loop 클립 위, 고개 돌림 아래.
	local Idle = require(Controllers.ProceduralIdle)
	local Idles = require(script.Parent.IdleGolden)
	local idleWorst = 0
	local function quiet(s) -- 움직임을 정해 둔다(무작위 고쳐 앉기 없음)
		s.nextShift = math.huge
		return s
	end
	for i, row in ipairs(Idles) do
		turning(`숨 {row.standIn} {i}`, row.standIn, function(model, camera)
			local s = quiet(Idle.Attach(model, row.standIn))
			s.seed, s.period, s.shiftFrom, s.shiftDur = row.seed, row.period, row.from, row.dur
			s.shiftPrev, s.shift = Vector2.new(row.prev[1], row.prev[2]), Vector2.new(row.shift[1], row.shift[2])
			local p = Clip.Playing(model)
			p.speed = 0
			p.t = row.loop
			local eye = still
			if row.eye then
				Duck.Attach(model)
				eye = camera(row.eye)
				Clip.Update(eye, 5)
				Clip.Update(eye, 5) -- 고개를 다 돌린다
			end
			for _ = 1, 3 do -- 되풀이해도 쌓이지 않는다
				s.t = row.t
				Clip.Update(eye, 0)
			end
			local most, where = 0, ""
			for j, name in Idles.Probes do
				local bone = Stand.Bone(model, name).TransformedWorldCFrame
				for k, point in { bone.Position, bone * tip } do
					local n = (j - 1) * 6 + (k - 1) * 3
					local gap = (point - at * feet * (Vector3.new(row.at[n + 1], row.at[n + 2], -row.at[n + 3]) * M)).Magnitude / M
					if gap > most then
						most, where = gap, name
					end
				end
			end
			idleWorst = math.max(idleWorst, most)
			check(`idle 자리 {row.standIn} {i}`, most <= 0.02, `{where} 차이 {most}m`)
		end)
	end
	turning("숨 걷기", "mob.duck", function(model)
		quiet(Idle.Attach(model, "mob.duck"))
		local loop, walk = Clip.Clip("mob.duck", "Loop"), Clip.Clip("mob.duck", "Walk")
		local chest = Stand.Bone(model, "Chest")
		eq("idle Loop를 틂", Clip.Playing(model).clip, loop)
		local breathed = false
		for i = 1, 5 do -- 숨의 시작 위상이 매번 달라 한 순간은 숨이 0일 수 있다. 0.5초 간격으로 여러 순간을 잰다
			Clip.Update(still, if i == 1 then 1 else 0.5)
			local pose = chest.Transform
			Clip.Sample(model, loop, Clip.Playing(model).t)
			breathed = breathed or not pose:FuzzyEq(chest.Transform, 1e-3)
		end
		check("idle Loop 위에 숨이 더해짐", breathed)
		Clip.Walk(model, "mob.duck", 4.6)
		Clip.Update(still, 1)
		local got = chest.Transform
		Clip.Sample(model, walk, Clip.Playing(model).t)
		check("idle 걷는 동안 쉼", got:FuzzyEq(chest.Transform, 1e-4))
	end)
	turning("숨 소년", "mob.boy", function(model)
		model.Name = "mob.boy"
		local s = Idle.Attach(model, "mob.boy")
		local spine, headBone = Stand.Bone(model, "Spine"), Stand.Bone(model, "Head")
		local moved, spineMost, headMost, last, jump = 0, 0, 0, nil, 0
		for _ = 1, 60 * 60 do -- 60초: 고쳐 앉기까지 포함해 한도 안에 머물고 튀지 않는다
			local before = s.nextShift
			Clip.Update(still, 1 / 60)
			moved += if s.nextShift ~= before then 1 else 0
			local _, a = spine.Transform:ToAxisAngle()
			local _, b = headBone.Transform:ToAxisAngle()
			spineMost, headMost = math.max(spineMost, math.deg(math.abs(a))), math.max(headMost, math.deg(math.abs(b)))
			if last then
				local _, step = last:ToObjectSpace(headBone.Transform):ToAxisAngle()
				jump = math.max(jump, math.deg(math.abs(step)))
			end
			last = headBone.Transform
		end
		check("idle 고쳐 앉음 횟수", moved >= 3 and moved <= 7, tostring(moved))
		check("idle 60초 뒤에도 작다", spineMost > 0.3 and spineMost < 1.2 and headMost > 0.3 and headMost < 4, `{spineMost} {headMost}`)
		check("idle 튀지 않음", jump < 0.2, tostring(jump))
		Bang.ClipState(model)
		eq("idle 머리 박기가 시작하면 끝남", Clip.Playing(model), nil)
	end)
	for standIn, plays in { ["mob.boy.stand"] = true, ["mob.girl.stand"] = true, ["mob.girl"] = false, ["mob.blackman.glimpse"] = false, ["mob.dummy.stand"] = false, ["mob.tree"] = false } do
		turning("Loop " .. standIn, standIn, function(model)
			eq("idle 숨 없음 " .. standIn, Idle.Attach(model, standIn), nil)
			local s = Clip.Playing(model)
			eq("idle Loop " .. standIn, s and s.clip, plays and Clip.Clip(standIn, "Loop") or nil)
		end)
	end
	local idleBox = newStand(at, Vector3.new(2, 6, 2))
	eq("idle 상자는 숨 없음", Idle.Attach(idleBox, "mob.duck"), nil)
	eq("idle 상자는 그대로", Clip.Playing(idleBox), nil)
	idleBox:Destroy()

	-- 20. 인체 나무: 흔들림 위에서 얼굴 일곱이 도는 각도·뼈 자리(TreeHeadsGolden, 차이 0.02m 이하). 나무 키마다 배율이 다르다.
	local Tree = require(Controllers.TreeHeads)
	local TreeGolden = require(script.Parent.TreeHeadsGolden)
	local treeWorst = 0
	for name, want in TreeGolden.Const do
		eq("tree 상수 " .. name, Tree[name], want)
	end
	local function unity(x, y, z)
		return at * feet * (Vector3.new(x, y, -z) * M)
	end
	for i, row in ipairs(TreeGolden) do
		turning(`나무 {i}`, "mob.tree", function(model, camera)
			Stand.Fit(model, row.scale, feet)
			local s = Tree.Attach(model)
			eq(`tree 얼굴 수 {i}`, #s.heads, #row.heads)
			Tree.Watch(model, row.eye ~= nil)
			local p = Clip.Playing(model)
			p.speed, p.t = 0, row.loop
			for _ = 1, 3 do -- 되풀이해도 쌓이지 않는다
				Clip.Update(row.eye and camera(row.eye) or still, 5)
			end
			local got = {}
			for _, h in s.heads do
				got[h.name] = h
			end
			local most, where, turnGap = 0, "", 0
			for _, h in row.heads do
				local mine = got[h[1]]
				turnGap = math.max(turnGap, math.abs(mine.yaw - h[2]), math.abs(mine.pitch - h[3]))
				local bone = Stand.Bone(model, h[1]).TransformedWorldCFrame
				for k, point in { bone.Position, bone * tip } do
					local n = k * 3
					local gap = (point - unity(h[n + 1], h[n + 2], h[n + 3])).Magnitude / M
					if gap > most then
						most, where = gap, h[1]
					end
				end
			end
			treeWorst = math.max(treeWorst, most)
			check(`tree 각도 {i}`, turnGap < 0.5, tostring(turnGap))
			check(`tree 자리 {i}`, most <= 0.02, `{where} 차이 {most}m`)
		end)
	end
	turning("나무 늦음·되돌림", "mob.tree", function(model, camera)
		local s = Tree.Attach(model)
		local side = camera({ 2, 1.6, -3 })
		for k, h in s.heads do
			check("tree 빠르기·늦음 범위 " .. h.name, h.speed >= 35 and h.speed <= 80 and h.delay >= 0 and h.delay <= 1.8)
			h.speed, h.delay = 40, (k - 1) * 0.25
		end
		Clip.Playing(model).speed = 0
		Clip.Update(side, 1)
		eq("tree 끄면 안 돎", s.heads[1].yaw, 0)
		Tree.Watch(model, true)
		Clip.Update(side, 0.1)
		near("tree 늦음 없는 얼굴", s.heads[1].yaw, 4)
		eq("tree 늦은 얼굴은 아직", s.heads[7].yaw, 0)
		Clip.Update(side, 5)
		near("tree 좌우 한도", s.heads[7].yaw, 70)
		Tree.Watch(model, false)
		Clip.Update(side, 1)
		near("tree 초당 30도로 되돌림", s.heads[7].yaw, 40)
		Clip.Update(side, 3)
		local bone = Stand.Bone(model, s.heads[7].name)
		local got = bone.Transform
		Clip.Sample(model, Clip.Clip("mob.tree", "Loop"), 0)
		check("tree 다 풀면 흔들림 자세 그대로", got:FuzzyEq(bone.Transform, 1e-4))
	end)
	local treeBox = newStand(at, Vector3.new(2, 6, 2))
	eq("tree 상자는 얼굴 없음", Tree.Attach(treeBox), nil)
	Tree.Watch(treeBox, true)
	eq("tree 상자는 그대로", Clip.Playing(treeBox), nil)
	treeBox:Destroy()

	return { pass = pass, fail = fail, lines = lines, treeWorst = treeWorst, idleWorst = idleWorst, headWorst = headWorst, faceWorst = faceWorst, boneWorst = worst, neckWorst = neckWorst, rushWorst = rushWorst, clipWorst = clipWorst, bangWorst = bangWorst }
end

return { run = run }
