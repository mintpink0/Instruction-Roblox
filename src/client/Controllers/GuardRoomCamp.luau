--[[
	GuardRoomCamp — 경비실 버티기의 보이고 들리는 쪽(GuardRoomCamp.cs). 클라이언트(내 화면).
	판단은 서버 코어(NightRun:CampStage)가 하고 DirectionService가 "camp"{stage, center, size}로 알리면 단계대로 틀기만 한다.
	깜빡임: 경비실 등을 짧게 껐다 켠다(얼굴 단계는 더 잦게) · 정전: 경비실 등을 끈다(켤 때는 끄기 직전 상태로) · 무전 잡음: 경비실에서 낮게 반복, 얼굴 단계에 들 때 한 번 튄다.
	아직 없음: CCTV 화면을 채우는 검은 남자 얼굴(Roblox에 CCTV 화면이 없다 — 태블릿·CCTV 단계에서) · 잡음 소리 에셋(DirectionSounds 표가 비어 있다).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirectionSounds = require(Shared.DirectionSounds)
local UnityFrame = require(Shared.UnityFrame)

local S = UnityFrame.ToStuds
local UP = Vector3.yAxis
local Stage = { None = 0, Flicker = 1, CctvFace = 2, Blackout = 3 } -- Core.GuardRoomLoiter.Stage(서버 전용 모듈이라 값만)
local STATIC_SOUND = "K2.cue"
local STATIC_LOW, STATIC_HIGH = 0.18, 0.32 -- 깜빡임 단계 / 그 뒤

local GuardRoomCamp = {}

local folder, lightsIn, playNow, setDark
local random = Random.new()
local shown = Stage.None
local lights = {} -- 이번에 다룰 경비실 등
local off = nil -- 지금 꺼 둔 것: Light -> 끄기 직전 상태
local blipOff, untilNext = false, 0
local static -- 무전 잡음을 달아 둔 파트

local function turnOff()
	if off then
		return
	end
	off = {}
	for _, light in lights do
		off[light] = light.Enabled
		light.Enabled = false
	end
end

local function turnOn()
	if not off then
		return
	end
	for light, was in off do
		light.Enabled = was
	end
	off = nil
end

local function setStatic(volume, center)
	if not volume then
		if static then
			static:Destroy()
			static = nil
		end
		return
	end
	if not static then
		local entry = DirectionSounds.Find(STATIC_SOUND)
		if not entry then
			return
		end
		static = Instance.new("Part")
		static.Name = "경비실 무전 잡음"
		static.Anchored, static.CanCollide, static.CanQuery, static.CanTouch = true, false, false, false
		static.Transparency, static.Size, static.Position = 1, Vector3.one * 0.2, center + UP * S(0.8)
		local s = Instance.new("Sound")
		s.SoundId, s.Looped = entry.Id, true
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.Linear, S(2.5), S(14)
		s.Parent = static
		static.Parent = folder
		s:Play()
	end
	static:FindFirstChildOfClass("Sound").Volume = volume
end

function GuardRoomCamp.Init(parent, findLights, play, dark)
	folder, lightsIn, playNow, setDark = parent, findLights, play, dark
end

function GuardRoomCamp.Shown()
	return shown
end

function GuardRoomCamp.Set(data)
	local want, was = data.stage, shown
	if want == was then
		return
	end
	shown = want
	-- 깜빡임으로 꺼진 채 단계가 바뀌면 먼저 되켠다 — 「끄기 직전 상태」가 꺼짐으로 남지 않게(EndBlip).
	turnOn()
	blipOff, untilNext = false, 0
	if was == Stage.None then
		lights = lightsIn(data.center, data.size)
	end
	setStatic(want >= Stage.Flicker and (want >= Stage.CctvFace and STATIC_HIGH or STATIC_LOW) or nil, data.center)
	if want >= Stage.CctvFace and was < Stage.CctvFace then
		playNow({ name = STATIC_SOUND, position = data.center + UP * S(1) })
	end
	if want >= Stage.Blackout then
		turnOff()
	end
	setDark(want >= Stage.Blackout and data or nil)
	print(("[GuardRoomCamp] %d → %d (등 %d)"):format(was, want, #lights))
end

function GuardRoomCamp.Clear()
	turnOn()
	setStatic(nil)
	if setDark then
		setDark(nil)
	end
	shown, blipOff, untilNext = Stage.None, false, 0
end

function GuardRoomCamp.Update(dt)
	if shown < Stage.Flicker or shown >= Stage.Blackout then
		return
	end
	untilNext -= dt
	if untilNext > 0 then
		return
	end
	if blipOff then
		blipOff = false
		turnOn()
		untilNext = if shown >= Stage.CctvFace then random:NextNumber(0.25, 1.4) else random:NextNumber(0.8, 3)
	else
		blipOff = true
		turnOff()
		untilNext = random:NextNumber(0.05, 0.16)
	end
end

return GuardRoomCamp
