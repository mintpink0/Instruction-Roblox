-- 붙잡힘 → 재시작의 순서(유니티 CaptureDirector.Run의 공용 틀). 순서와 시간은 서버가 쥐고, 그림은 클라 CaptureController가 그린다.
-- 흔들림 → 정적·암전 → 재시작 → 카드 → 카드 걷힘 → 다시 밝아짐. 축별 처형 장면(CaptureDirector.Scene)은 없다: 정적 뒤 바로 재시작한다.
-- 도는 동안 run.CaptureScene이 참이다(유니티 CaptureDirector.IsPlaying). 재시작은 카드보다 먼저라 그동안 IsCaptured는 거짓이다.
-- 결근이면 카드 없이 끝난다(암전은 클라가 결과 화면 뒤에 둔다). 도는 중에 또 붙잡히면 끝난 뒤 이어서 돈다.
local Shared = game:GetService("ReplicatedStorage").Shared
local CaptureData = require(Shared.CaptureData)
local FinaleData = require(Shared.FinaleData)
local CoreData = require(Shared.Core.CoreData)
local NightClock = require(Shared.Core.NightClock)
local Vocabulary = require(Shared.Core.Vocabulary)

local Camp, RestartKind = CoreData.Encounter.Camp, Vocabulary.RestartKind

local CaptureFlow = {}
CaptureFlow.__index = CaptureFlow

-- restart() → RestartAfterCapture의 결과(시계·자리까지 되돌린다). send(payload) = 클라에 단계를 알린다.
function CaptureFlow.new(run, restart, send)
	return setmetatable({
		Phase = nil, -- "rise" · "black" · "card" · "cardOut" · "wake" · "hold"(피날레 위반만), 돌지 않으면 nil
		_run = run,
		_restart = restart,
		_send = send,
		_left = 0,
		_shown = 0,
		_counts = {}, -- 이 밤 축마다 붙잡힌 수
		_pending = nil,
	}, CaptureFlow)
end

function CaptureFlow:_enter(phase, seconds, payload)
	self.Phase, self._left, self._shown = phase, seconds, 0
	payload = payload or {}
	payload.phase = phase
	self._send(payload)
end

-- 붙잡혔다(EventBus.Captured).
function CaptureFlow:Begin(axis)
	if self.Phase then
		self._pending = axis
		return
	end
	local run = self._run
	if run.RestartsTonight == 0 then table.clear(self._counts) end -- 새 밤의 첫 붙잡힘
	self._counts[axis] = (self._counts[axis] or 0) + 1
	run.CaptureScene = true
	local seconds = if self._counts[axis] == 1 then CaptureData.RiseSeconds else CaptureData.RiseRepeatSeconds
	self:_enter("rise", seconds, { axis = axis, seconds = seconds })
end

-- 5일차 피날레의 K4 위반(PlayFinaleCapture): 재시작·카드 없이 흔들림 → 정적·암전 → place() → 밝아짐 → done().
function CaptureFlow:BeginFinale(axis, place, done)
	if self.Phase then
		done()
		return
	end
	self._finale = { place = place, done = done }
	self._run.CaptureScene = true
	self:_enter("rise", CaptureData.RiseSeconds, { axis = axis, seconds = CaptureData.RiseSeconds })
end

-- 새 밤: 돌던 것을 거두고 화면을 되돌린다(결근 뒤 남은 암전도).
function CaptureFlow:Cancel()
	self.Phase, self._pending, self._finale = nil, nil, nil
	table.clear(self._counts)
	self._run.CaptureScene = false
	self._send({ phase = "clear" })
end

-- 카드 넘기기. 카드가 최소 시간을 넘겼을 때 한 번만 받는다.
function CaptureFlow:Skip()
	if self.Phase ~= "card" or self._shown < CaptureData.FadeSeconds + CaptureData.CardMinSeconds then return false end
	self:_enter("cardOut", CaptureData.FadeSeconds)
	return true
end

function CaptureFlow:_finish()
	self.Phase = nil
	self._run.CaptureScene = false
	local axis = self._pending
	self._pending = nil
	local finale = self._finale
	self._finale = nil
	if finale then finale.done() end
	if axis and self._run:IsCaptured() then self:Begin(axis) end
end

function CaptureFlow:_restartNow()
	local run = self._run
	local camp = run:IsCaptured() and run.Axes.Cause.SourceId == Camp.CaptureSource
	local result = self._restart()
	if result.Kind == RestartKind.Absent then
		self._send({ phase = "absent" })
		self:_finish()
	elseif result.Kind == RestartKind.None then -- 개발 명령이 먼저 재시작했다: 카드 없이 밝아진다
		self:_enter("wake", CaptureData.FadeSeconds)
	else
		local start = if result.Kind == RestartKind.FromCheckpoint then NightClock.Call2 else 0
		self:_enter("card", CaptureData.FadeSeconds + CaptureData.CardAutoSeconds, {
			title = run.Day .. CaptureData.DayText .. NightClock.Clock(start),
			sign = if start > 0 then CaptureData.SignCheckpoint .. NightClock.Clock(start) else CaptureData.SignNone,
			line = if camp then Camp.CaptureLine else nil, -- 붙잡힌 까닭은 경비실 버티기만 적는다
		})
	end
end

function CaptureFlow:Tick(dt)
	if not self.Phase then return end
	self._shown += dt
	self._left -= dt
	if self._left > 0 then return end
	local phase = self.Phase
	if phase == "rise" then
		self:_enter("black", CaptureData.SilenceSeconds)
	elseif phase == "black" and self._finale then
		self._finale.place()
		self:_enter("hold", FinaleData.CaptureReturnSeconds)
	elseif phase == "black" then
		self:_restartNow()
	elseif phase == "hold" then
		self:_enter("wake", CaptureData.FadeSeconds)
	elseif phase == "card" then
		self:_enter("cardOut", CaptureData.FadeSeconds)
	elseif phase == "cardOut" then
		self:_enter("wake", CaptureData.FadeSeconds)
	else
		self._send({ phase = "clear" })
		self:_finish()
	end
end

return CaptureFlow
