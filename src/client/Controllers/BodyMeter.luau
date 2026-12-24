--[[
	BodyMeter — 몸 계기의 보이고 들리는 쪽(BodyMeter.cs). 생존 수치를 HUD 없이 몸으로 알린다. 판정과 무관.
	청각 = 심박(층마다 다른 루프)·귀 먹먹함·이명(가끔), 층 4는 박동마다 화면이 툭 · 조도 = 눈 깜빡임 · 배치 = 발소리 에코(내 발소리가 아직 없어 미이식).
	경계 신호: 청각 심박 급등 · 조도 느린 깜빡임 · 배치 발소리 하나 더(미이식).
	층과 신호는 서버(BodyService)가 정한다. 규칙 숫자는 Core.BodyRules.
	임시: 심박 소리가 없으면(DirectionSounds 표가 비어 있다) 박동 흔들림은 심박수로 센 시계로 낸다.
	옮기지 않음: 먼 숨(PassiveBreath)·한숨(ReliefSigh) — 유니티에서도 꺼 두었다.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BodyRules = require(Shared.Core.BodyRules)
local A = require(Shared.Core.Vocabulary).FearAxis
local ClientState = require(Shared.ClientState)
local DirectionSounds = require(Shared.DirectionSounds)
local CameraController = require(script.Parent.CameraController)

local FADE_SECONDS = 1.5
local SHAKE_DEGREES = 0.55
local KICK_DECAY = 6 -- 초당
local TINNITUS_GAP = NumberRange.new(25, 45)
local TINNITUS_BURST = NumberRange.new(3.5, 5.5)
local TINNITUS_FIRST_DELAY = 2
local HEART_TIERS = 4
local OFFSET = "BodyMeter"

local BodyMeter = {}
BodyMeter.ScreenShakeEnabled = true -- 접근성: 흔들림
BodyMeter.BlinkEnabled = true -- 접근성: 눈 깜빡임

local play2D
local random = Random.new()
local hear, light = 0, 0
local loops = {} -- key -> { sound, volume }
local clock = 0
local kick, kickDegrees, kickSide = 0, SHAKE_DEGREES, 0
local beatClock, lastBeat = 0, -1
local tinnitusOn, tinnitusNext, tinnitusUntil = false, 0, 0
local blinkTimer, blinkFor, blinkT = -1, 0, nil -- blinkT = 시작 뒤 초(nil = 깜빡이지 않음)
local lid

local function makeLoop(parent, key)
	local entry = DirectionSounds.FindExact(key)
	if not entry then
		return
	end
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.Looped, s.Volume = "body " .. key, entry.Id, true, 0
	s.Parent = parent
	loops[key] = { sound = s, volume = entry.Volume or 1 }
end

local function fade(key, on, dt)
	local l = loops[key]
	if not l then
		return
	end
	local s, target, step = l.sound, on and l.volume or 0, dt / FADE_SECONDS
	s.Volume = if s.Volume < target then math.min(target, s.Volume + step) else math.max(target, s.Volume - step)
	if s.Volume > 0.0005 then
		if not s.IsPlaying then
			s:Play()
		end
	elseif s.IsPlaying then
		s:Stop()
	end
end

-- 이명 층이면 쉼과 울림을 번갈아 — 지금 울릴 차례인지.
local function tinnitusNow(tier)
	if not tier then
		tinnitusOn = false
		return false
	end
	if not tinnitusOn then
		tinnitusOn, tinnitusNext, tinnitusUntil = true, clock + TINNITUS_FIRST_DELAY, 0
	end
	if clock < tinnitusUntil then
		return true
	end
	if clock >= tinnitusNext then
		tinnitusUntil = clock + random:NextNumber(TINNITUS_BURST.Min, TINNITUS_BURST.Max)
		tinnitusNext = tinnitusUntil + random:NextNumber(TINNITUS_GAP.Min, TINNITUS_GAP.Max)
		return true
	end
	return false
end

local function startBlink(seconds)
	if BodyMeter.BlinkEnabled and not ClientState.Get("Paused") then
		blinkFor, blinkT = seconds, 0
	end
end

local function makeLid()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "BodyBlink", true, false, 300
	lid = Instance.new("Frame")
	lid.Name, lid.Size, lid.BorderSizePixel = "Lid", UDim2.fromScale(1, 1), 0
	lid.BackgroundColor3, lid.BackgroundTransparency, lid.Visible = Color3.new(), 1, false
	lid.Active = false
	lid.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function blink(dt)
	local paused = ClientState.Get("Paused")
	local min, max = BodyRules.BlinkGap(light)
	if max <= 0 or paused then
		blinkTimer = -1
	else
		if blinkTimer < 0 then
			blinkTimer = random:NextNumber(min, max) * 0.5
		end
		blinkTimer -= dt
		if blinkTimer <= 0 then
			blinkTimer = random:NextNumber(min, max)
			startBlink(BodyRules.BlinkSeconds)
		end
	end
	if paused then
		blinkT = nil
	end
	local cover = 0
	if blinkT then
		blinkT += dt
		local t = blinkT / math.max(0.01, blinkFor)
		if t >= 1 then
			blinkT = nil
		else
			cover = BodyRules.BlinkCover(t)
		end
	end
	if not BodyMeter.BlinkEnabled then
		cover = 0
	end
	lid.BackgroundTransparency = 1 - cover
	lid.Visible = cover > 0
end

local function pulse(dt)
	kick = math.max(0, kick - dt * KICK_DECAY)
	if not BodyRules.PulseShake(hear) then
		beatClock, lastBeat = 0, -1
		return
	end
	beatClock += dt
	local heart = loops["body.heart." .. BodyRules.HeartRate(HEART_TIERS)]
	local at = heart and heart.sound.TimePosition or beatClock
	local index = math.floor(at * BodyRules.HeartRate(HEART_TIERS) / 60)
	if index ~= lastBeat then
		if lastBeat >= 0 then
			kick, kickDegrees, kickSide = 1, SHAKE_DEGREES, 0
		end
		lastBeat = index
	end
end

local function applyShake()
	if not BodyMeter.ScreenShakeEnabled or kick <= 0.001 then
		CameraController.Offsets[OFFSET] = nil
		return
	end
	local k = kick * kick
	-- 유니티 Euler(−x) = 위를 봄 → Roblox Angles(+x)
	CameraController.Offsets[OFFSET] = {
		Rotation = CFrame.Angles(math.rad(kickDegrees * k), -math.rad(kickDegrees * k * (0.3 * math.sin(clock * 37) + 0.5 * kickSide)), 0),
	}
end

-- 화면을 한 번 툭 흔든다. degrees = 최대 각. 0.2초 안에 가라앉는다.
function BodyMeter.Jolt(degrees)
	if degrees > 0 then
		kick, kickDegrees, kickSide = 1, degrees, random:NextNumber(-1, 1)
	end
end

-- 놀람 — 심박 급등(경계 신호와 같은 소리).
function BodyMeter.Startle()
	if play2D then
		play2D("body.heart.boundary", 1)
	end
end

function BodyMeter.Set(data)
	hear, light = data.hear, data.light
end

function BodyMeter.Signal(data)
	if data.axis == A.Auditory then
		BodyMeter.Startle()
	elseif data.axis == A.Illuminance then
		startBlink(BodyRules.SlowBlinkSeconds)
	end
end

-- 검수용.
function BodyMeter.Describe()
	return { hear = hear, light = light, blinking = blinkT ~= nil, kick = kick }
end

function BodyMeter.Init(folder, play)
	play2D = play
	for tier = 1, HEART_TIERS do
		makeLoop(folder, "body.heart." .. BodyRules.HeartRate(tier))
	end
	makeLoop(folder, "body.ear")
	makeLoop(folder, "body.tinnitus")
	makeLid()
end

function BodyMeter.Update(dt)
	clock += dt
	for tier = 1, HEART_TIERS do
		fade("body.heart." .. BodyRules.HeartRate(tier), tier == hear, dt)
	end
	fade("body.ear", BodyRules.EarPressure(hear), dt)
	fade("body.tinnitus", tinnitusNow(BodyRules.Tinnitus(hear)), dt)
	blink(dt)
	pulse(dt)
	applyShake()
end

return BodyMeter
