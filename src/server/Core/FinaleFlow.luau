-- 5일차 피날레의 순서(유니티 FinaleDirector). 판정은 FinaleWatch가 하고, 여기는 순서와 시간만 쥔다. 그림은 클라 FinaleController.
-- 강제 복귀(암전 · 문구) → 문자 공지 → 메시지란 확인을 기다림 → 창밖 남자와 두드림 → 괴이문자가 「들여보내줘」로 바뀌는 동안 응시 판정 → 결말.
-- 봤다: 문자를 지움 → 태블릿 고정 → 「들어왔다」 → 문자 몰아치기 → 정지 → 검은 화면과 마지막 문구 → 정산. 안 봤다: 퇴근 안내 → 전화로 퇴근(Checkout) → 암전 → 정산.
-- 정산 뒤의 엔딩 크레딧은 ResultFlow가 잇는다. 유니티는 엔딩 1의 크레딧을 정산 앞에 두지만 화면의 순서는 같다.
-- K4 위반이면 붙잡힘 연출(재시작·카드 없음) 뒤 문자 공지부터 다시. 도는 동안 run.FinaleScene이 참이다(FinaleDirector.IsRunning) — 밤 시계가 서고 전화 퇴근은 run.FinaleCheckout일 때만 받는다.
local Shared = game:GetService("ReplicatedStorage").Shared
local FinaleData = require(Shared.FinaleData)
local ProgramCatalog = require(Shared.Core.ProgramCatalog)
local Vocabulary = require(Shared.Core.Vocabulary)
local FinaleWatch = require(script.Parent.FinaleWatch)

local A, Space = Vocabulary.FearAxis, Vocabulary.SpaceId
local GAZE_SECONDS = FinaleData.LetInMorphSeconds + FinaleData.LetInHoldSeconds
local REOPEN_SECONDS = 0.3 -- 붙잡힘 연출 뒤 클라가 태블릿을 다시 들 때까지(그 전에 온 문자는 알람이 울리지 않는다)

local LET_IN = {}
for _, code in utf8.codes(FinaleData.LetInLine) do
	table.insert(LET_IN, utf8.char(code))
end

local FinaleFlow = {}
FinaleFlow.__index = FinaleFlow

-- send(payload) = 클라에 단계를 알린다. place() = 출근 자리에 세운다. capture = CaptureFlow. random = Random.
-- tablet = {Wipe() 문자를 모두 지우고 수칙을 다시 읽힘, AddColored(글, 색)}.
-- Stage(DirectionService가 붙인다): Clear() 서 있는 연출을 거둠 · Seal()/Unseal() 경비실 문 · BlockDoors(참·거짓) 그 문의 상호작용도 막음 · ShowWindow()/HideWindow() 창밖 남자 · Knock() 두드림 소리 · WipeSound().
function FinaleFlow.new(run, send, place, capture, random, tablet)
	local self = setmetatable({
		-- "fadeOut" · "notice" · "fadeIn" · "wait" · "lead" · "gaze" · "violation" · "reopen",
		-- 봤다: "seen" · "locked" · "burst" · "freeze" · "black" · "final" · "dark", 안 봤다: "checkout" · "leave". 돌지 않으면 nil
		Phase = nil,
		Stage = nil,
		_run = run,
		_send = send,
		_place = place,
		_capture = capture,
		_random = random,
		_tablet = tablet,
		_ending = nil, -- 결말을 도는 코루틴. Tick이 지난 초를 넘겨 이어 간다
		_left = 0,
		_serial = 0,
		_knock = nil, -- 다음 두드림까지(초). 창밖 남자가 없으면 nil
		_sight = false,
	}, FinaleFlow)
	run.Finale.Violation:Connect(function() self:_onViolation() end)
	run.Bus.NightRestarted:Connect(function() self:Cancel() end)
	run.Bus.DayEnded:Connect(function() self:Cancel() end)
	return self
end

function FinaleFlow:_enter(phase, seconds)
	self.Phase, self._left = phase, seconds
	self._send({phase = phase})
end

function FinaleFlow:_message(text)
	self._serial += 1
	self._run.Bus.MessageSent:Fire({Id = "finale." .. self._serial, CardId = ProgramCatalog.FinaleRule, Space = Space.SecurityRoom, Text = text, Minute = self._run:NightMinute()})
end

-- 5일차 근무 끝 시각이거나 5일차에 전화로 일찍 퇴근했다. 밤이 열려 있고 붙잡히지 않았으면 시작하고 true.
function FinaleFlow:Begin()
	local run = self._run
	if self.Phase or not run:IsNightActive() or run:IsCaptured() or run.Day < FinaleWatch.Day or run.Finale.Active then return false end
	run.FinaleScene = true
	self._outside = run:CurrentSpace() ~= Space.SecurityRoom
	self:_enter("fadeOut", FinaleData.FadeSeconds)
	return true
end

function FinaleFlow:_hideWindow()
	if self._knock then
		self._knock = nil
		self.Stage.HideWindow()
	end
end

function FinaleFlow:_stop()
	self.Phase, self._ending = nil, nil
	self._run.FinaleScene, self._run.FinaleCheckout = false, false
	self._run.Finale:CloseGazeWindow()
	self:_hideWindow()
	self.Stage.Unseal()
	self._send({phase = "clear"})
end

-- 밤이 다시 열리거나 끝났다: 도는 중이면 모두 되돌린다.
function FinaleFlow:Cancel()
	if self.Phase then self:_stop() end
end

function FinaleFlow:_openMessage()
	self.Stage.Seal()
	self:_message(FinaleData.OpeningNotice)
	self:_enter("wait", math.huge)
end

-- 플레이어가 메시지란을 봤다(클라가 알린다). 기다리는 동안 한 번만 받는다.
function FinaleFlow:NoteChecked()
	if self.Phase ~= "wait" then return false end
	self:_enter("lead", FinaleData.K4Lead)
	return true
end

-- 창밖 남자가 지금 화면에 보이는지(클라가 바뀔 때마다 알린다). 태블릿을 확대했으면 클라가 거짓을 보낸다.
function FinaleFlow:NoteSight(visible)
	if self.Phase == "gaze" then self._sight = visible end
end

-- ── 괴이문자(MorphLine · WeirdChar) ─────────────────────
function FinaleFlow:_weird()
	local function pick(list) return list[self._random:NextInteger(1, #list)] end
	return utf8.char(0xAC00 + (pick(FinaleData.WeirdInitials) * 21 + pick(FinaleData.WeirdMedials)) * 28 + pick(FinaleData.WeirdFinals))
end

-- 진행도 p(0~1): 「들여보내줘」의 글자가 자리마다 맞춰지고 길이도 그쪽으로 줄어든다.
function FinaleFlow:MorphLine(p)
	p = math.clamp(p, 0, 1)
	local settle = p * p * (3 - 2 * p)
	local length = math.max(#LET_IN, math.round(FinaleData.WeirdLength + (#LET_IN - FinaleData.WeirdLength) * settle))
	local out = {}
	for i = 1, length do
		table.insert(out, if LET_IN[i] and self._random:NextNumber() < settle then LET_IN[i] else self:_weird())
	end
	return table.concat(out)
end

function FinaleFlow:_beginGaze()
	self.Stage.ShowWindow()
	self._knock = 0 -- 대역에는 나타남·두드림 동작이 없어 서자마자 소리만 낸다(FinaleMob.KnockTimer)
	self._t, self._next, self._sight = 0, 0, false
	self._run.Finale:OpenGazeWindow()
	self:_enter("gaze", math.huge)
end

function FinaleFlow:_tickGaze(dt)
	local watch = self._run.Finale
	if self._t < GAZE_SECONDS then
		if self._t >= self._next then
			self:_message(if self._t < FinaleData.LetInMorphSeconds then self:MorphLine(self._t / FinaleData.LetInMorphSeconds) else FinaleData.LetInLine)
			self._next += FinaleData.LetInInterval
		end
		watch:FeedSight(self._sight, dt)
		self._t += dt
		return
	end
	print(("[Finale] 응시 판정 끝 — %s(합 %.1f초)"):format(if watch.Seen then "봤다" else "안 봤다", watch.GazeTotal))
	watch:CloseGazeWindow()
	self._ending = coroutine.create(if watch.Seen then self._seenEnding else self._checkoutEnding)
	self:_stepEnding(self)
end

-- ── 결말 ────────────────────────────────────────────────
function FinaleFlow:_stepEnding(value)
	local ok, err = coroutine.resume(self._ending, value)
	if not ok then error(err) end
end

-- 아래 셋은 결말 코루틴 안에서만 부른다.
local function wait(seconds)
	local t = 0
	while t < seconds do t += coroutine.yield() end
end

-- 문자를 interval마다 연달아 보낸다. lines가 여럿이면 그중 무작위.
function FinaleFlow:_repeat(lines, seconds, interval)
	local t, next = 0, 0
	while t < seconds do
		if t >= next then
			self:_message(lines[self._random:NextInteger(1, #lines)])
			next += interval
		end
		t += coroutine.yield()
	end
end

function FinaleFlow:_finish()
	self:_stop()
	if not self._run:EndFinale() then self._run:RequestEndNight() end
end

-- 문자를 전부 지우고 G3 빈칸을 채운다(두 결말 공통).
function FinaleFlow:_wipe()
	self._run:FillFinaleBlank()
	self._tablet.Wipe()
	self.Stage.WipeSound()
	self.Stage.BlockDoors(true)
end

function FinaleFlow:_seenEnding()
	local D = FinaleData
	self:_enter("seen", math.huge)
	self:_wipe()
	wait(D.SeenClearDelay)
	self:_hideWindow() -- 들어왔다 — 창밖에서 사라진다
	self:_enter("locked", math.huge)
	wait(D.CameInLineGap)
	self._tablet.AddColored(D.CameIn, D.CameInColor)
	for _, line in D.SeenLines do
		wait(D.CameInLineGap)
		self:_message(line)
	end
	wait(D.BeforeBurstSeconds)

	self:_enter("burst", math.huge)
	self:_message(D.IncidentLine)
	wait(D.SeenLineGap)
	self:_repeat({D.ConfirmedLine}, D.ConfirmedSeconds, D.BurstInterval)
	wait(D.SeenLineGap)
	self:_repeat({D.ActionLine}, D.ActionSeconds, D.BurstInterval)
	wait(D.SeenLineGap)
	self:_message(D.TerminatedLine)
	wait(D.SeenLineGap)
	self:_message(D.HandoverLine)
	wait(D.SeenLineGap)
	self:_repeat(D.ChaosLines, D.ChaosSeconds, D.ChaosInterval)

	self:_enter("freeze", math.huge)
	wait(D.FreezeSeconds)
	self:_enter("black", math.huge)
	wait(D.BlackSilenceSeconds)
	self:_enter("final", math.huge)
	wait(D.FinalLineSeconds)
	self:_enter("dark", math.huge)
	wait(D.FinalBlackSeconds)
	self:_finish()
end

function FinaleFlow:_checkoutEnding()
	self:_enter("checkout", math.huge)
	self:_wipe()
	self:_hideWindow()
	self:_message(FinaleData.CheckoutNotice)
	self._run.FinaleCheckout = true
	while self._run.FinaleCheckout do coroutine.yield() end
	self:_enter("leave", math.huge)
	wait(FinaleData.FadeSeconds)
	self:_finish()
end

-- 퇴근 안내 뒤 경비실 전화로 퇴근한다. 안내 전이면 false.
function FinaleFlow:Checkout()
	if not self._run.FinaleCheckout then return false end
	self._run.FinaleCheckout = false
	return true
end

-- ── K4 위반 ─────────────────────────────────────────────
-- 가장 높은 감각축(같으면 청각 → 조도 → 배치).
function FinaleFlow.HighestSensoryAxis(axes)
	local best = A.Auditory
	for _, axis in {A.Illuminance, A.Layout} do
		if axes:GetValue(axis) > axes:GetValue(best) then best = axis end
	end
	return best
end

function FinaleFlow:_onViolation()
	if not self.Phase or self.Phase == "violation" or self.Phase == "checkout" or self.Phase == "leave" then return end
	local run = self._run
	self._ending = nil
	print("[Finale] K4 위반(" .. run.Finale.ViolationReason .. ") — 붙잡힘 뒤 피날레 처음부터")
	run.Finale:CloseGazeWindow()
	self:_enter("violation", math.huge)
	self._capture:BeginFinale(FinaleFlow.HighestSensoryAxis(run.Axes), self._place, function()
		if self.Phase ~= "violation" then return end
		self:_hideWindow()
		self.Stage.BlockDoors(false)
		run:RestartFinale()
		self:_enter("reopen", REOPEN_SECONDS)
	end)
end

function FinaleFlow:Tick(dt)
	local phase = self.Phase
	if not phase then return end
	if self._knock and phase ~= "violation" then
		self._knock -= dt
		if self._knock <= 0 then
			self._knock += FinaleData.KnockInterval
			self.Stage.Knock()
		end
	end
	if self._ending then
		self:_stepEnding(dt)
		return
	elseif phase == "gaze" then
		self:_tickGaze(dt)
		return
	end
	self._left -= dt
	if self._left > 0 then return end
	if phase == "fadeOut" then
		if self._outside then self._place() end
		self.Stage.Clear()
		self:_message(FinaleData.ShiftOverNotice)
		self:_enter("notice", FinaleData.NoticeSeconds)
	elseif phase == "notice" then
		self:_enter("fadeIn", FinaleData.FadeSeconds)
	elseif phase == "fadeIn" then
		if self._run:BeginFinale() then
			self:_openMessage()
		else -- 열 수 없으면(밤이 닫힘 등) 평소처럼 정산한다
			self:_stop()
			self._run:RequestEndNight()
		end
	elseif phase == "reopen" then
		self:_openMessage()
	elseif phase == "lead" then
		self:_beginGaze()
	end
end

return FinaleFlow
