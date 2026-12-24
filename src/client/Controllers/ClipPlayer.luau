--[[
	ClipPlayer — 대역의 클립(Shared.MobClips) 재생기(내 화면에만). 유니티 애니메이터의 Loop·Walk 상태와 AnimationClip.SampleAnimation을 대신한다.
	한 프레임의 순서(유니티와 같음): 바탕 자세 → 클립 → 숨(Layers.breath) → 고개(Layers.head).
	시각을 직접 정하는 연출(BoyHeadBang)은 Sample만 쓴다. 모델을 지우면 재생도 끝난다. 뼈가 없는 상자 대역이면 아무것도 하지 않는다.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MobClips = ReplicatedStorage:WaitForChild("Shared").MobClips
local Entries = require(MobClips)
local StandInModel = require(script.Parent.StandInModel)

local WALK_FADE = 0.05 -- StandInExit.BeginMove의 CrossFade: 앞 상태(Loop, 없으면 1초) 길이에 대한 비율, 재생 속도를 따른다

local ClipPlayer = {}

local playing = {} -- model -> { clip, t, speed, fade, faded, from = { [뼈 이름] = 섞기 시작한 자세 }, layers = { breath, head } }

-- 대역의 클립(kind = "Loop"·"Walk"·"Bang")과 목차 항목. 없으면 nil.
function ClipPlayer.Clip(standIn, kind)
	local entry = Entries[standIn]
	local name = entry and entry[kind]
	return name and require(MobClips[name]), entry
end

-- 뼈 하나의 시각 t(초) 자세. 끝을 넘으면 끝 자세.
local function poseAt(track, frame)
	local f, r, p = track.f, track.r, track.p
	local lo, hi = 1, #f
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if f[mid] <= frame then
			lo = mid
		else
			hi = mid
		end
	end
	local function key(i)
		local q, o = (i - 1) * 4, (i - 1) * 3
		return CFrame.new(p and p[o + 1] or 0, p and p[o + 2] or 0, p and p[o + 3] or 0, r[q + 1], r[q + 2], r[q + 3], r[q + 4])
	end
	if lo == hi then
		return key(lo)
	end
	return key(lo):Lerp(key(hi), math.clamp((frame - f[lo]) / (f[hi] - f[lo]), 0, 1))
end

-- 유니티 SampleAnimation: 시각 t(초)의 자세로 놓는다. 덧붙인 회전은 지워지고, 클립에 없는 뼈는 바탕 자세다.
function ClipPlayer.Sample(model, clip, t)
	StandInModel.ResetPose(model)
	for bone, track in clip.Bones do
		StandInModel.SetBone(model, bone, poseAt(track, t * clip.Fps))
	end
end

-- 덧붙이기를 뺀 지금 자세(클립과 섞기, 클립이 없으면 바탕).
local function place(model, s)
	if not s.clip then
		StandInModel.ResetPose(model)
		return
	end
	ClipPlayer.Sample(model, s.clip, s.t)
	if s.from then
		StandInModel.BlendFrom(model, s.from, math.min(1, s.faded / s.fade))
	end
end

-- 되풀이해서 튼다. 이미 이 클립을 틀고 있으면 속도만 바꾼다. fade = 지금 자세에서 섞어 들어가는 시간(초).
function ClipPlayer.Play(model, clip, speed, fade)
	local s = playing[model]
	if not s then
		s = { layers = {} }
		playing[model] = s
	end
	s.speed = speed or 1
	if s.clip == clip then
		return
	end
	if next(s.layers) then
		place(model, s) -- 덧붙인 고개·숨이 섞기 시작 자세에 들어가면 섞는 동안 두 번 더해진다
	end
	s.from = if fade and fade > 0 then StandInModel.GetPose(model) else nil
	s.clip, s.t, s.fade, s.faded = clip, 0, fade, 0
end

-- 이동 속도(m/s)에 발을 맞춰 걷는 클립을 튼다. 걷는 중에 다시 부르면 속도만 바뀐다.
-- Walk가 있는 대역은 StandInExit(거의 끊어 바꾼다), 없는 대역(옆걸음 소녀)은 Loop가 곧 걸음인 DirectionWalker. speed 0 = 그 자세로 멈춤(Hold).
function ClipPlayer.Walk(model, standIn, speed)
	local loop, entry = ClipPlayer.Clip(standIn, "Loop")
	if not entry or not entry.NaturalSpeed then
		return -- 걷는 클립이 없는 대역은 미끄러지듯
	end
	local rate = speed / entry.NaturalSpeed
	local walk = ClipPlayer.Clip(standIn, "Walk")
	if walk then
		ClipPlayer.Play(model, walk, rate, rate > 0 and WALK_FADE * (loop and loop.Length or 1) / rate or nil)
	else
		ClipPlayer.Play(model, loop, rate)
	end
end

function ClipPlayer.SetSpeed(model, speed) -- 0이면 그 자세로 멈춘다
	local s = playing[model]
	if s then
		s.speed = speed
	end
end

-- 클립 위에 덧붙이는 자세. name = "breath"(숨) 또는 "head"(고개), fn(model, dt, camera). nil이면 뗀다. 클립 없이도 쓸 수 있다.
function ClipPlayer.SetLayer(model, name, fn)
	local s = playing[model]
	if not s then
		s = { layers = {}, speed = 1, t = 0 }
		playing[model] = s
	end
	s.layers[name] = fn
end

-- 재생을 끝낸다. 자세는 그대로 둔다(바탕으로 돌리려면 StandInModel.ResetPose).
function ClipPlayer.Stop(model)
	playing[model] = nil
end

function ClipPlayer.Playing(model)
	return playing[model]
end

function ClipPlayer.Update(camera, dt)
	for model, s in playing do
		if not model.Parent then
			playing[model] = nil
			continue
		end
		if s.clip then
			s.t = (s.t + dt * s.speed) % s.clip.Length
			s.faded += dt
			if s.from and s.faded >= s.fade then
				s.from = nil
			end
		end
		place(model, s)
		if s.layers.breath then
			s.layers.breath(model, dt, camera)
		end
		if s.layers.head then
			s.layers.head(model, dt, camera)
		end
	end
end

function ClipPlayer.Clear()
	table.clear(playing)
end

return ClipPlayer
