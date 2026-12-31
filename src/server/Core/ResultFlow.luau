-- 밤 끝 → 근무 일지 → 다음 날의 순서(유니티 PlayResultRouter · ResultController · DayIntro). 순서는 서버가 쥐고, 그림은 클라 ResultController가 그린다.
-- 암전 → 근무 일지(확인을 누를 때까지) → 다음 일차 → 일차 소개. 마지막 날이면 다음 날 대신 toMain(유니티의 메인 화면 자리).
-- 결근도 같은 길이다(유니티 DayOutcome.Completed).
-- 5일차 피날레로 끝났으면 근무 일지를 건너뛰고 엔딩 크레딧(EndingCredits) → toMain. 창을 봤으면 엔딩 1, 안 봤으면 엔딩 2.
-- 임시: 엔딩 2의 크레딧 앞에 있는 성공 엔딩 씬(SuccessEndingSequence)은 아직 없다.
-- 유니티의 수치 결산 화면은 ResultScene에 연결돼 있지 않아(summaryRoot 없음) 뜨지 않는다.
local Shared = game:GetService("ReplicatedStorage").Shared
local FinaleData = require(Shared.FinaleData)
local ResultData = require(Shared.ResultData)
local DaySummary = require(Shared.Core.DaySummary)
local InspectionLedger = require(Shared.Core.InspectionLedger)
local Vocabulary = require(Shared.Core.Vocabulary)
local FinaleWatch = require(script.Parent.FinaleWatch)

local LedgerMark = Vocabulary.LedgerMark
local Ending = FinaleWatch.Ending
local CREDITS = FinaleData.Credits
local QUIT_SECONDS = CREDITS.QuitDelay + CREDITS.QuitFade -- QUIT 글자가 다 나타나야 넘길 수 있다
local INTRO_SECONDS = ResultData.IntroFadeInSeconds + ResultData.IntroHoldSeconds + ResultData.IntroFadeOutSeconds

local ResultFlow = {}
ResultFlow.__index = ResultFlow

-- 결과창에 보낼 것. 말만 싣는다 — 축 수치·수칙 ID·가짜 여부는 보내지 않는다.
function ResultFlow.Payload(summary)
	local lines, notes = {}, {}
	for _, row in summary.DutyLog do
		table.insert(lines, { text = row.Text, struck = row.Verdict == "Violated", mark = DaySummary.MarkOf(row), note = row.Note })
	end
	for _, m in summary.Marks do
		table.insert(notes, { name = m.Item.Name, label = InspectionLedger.Label(m.Mark), wrong = m.Mark ~= LedgerMark.Correct })
	end
	return { day = summary.Day, lines = lines, notes = notes }
end

-- toDay(day) = 그 일차의 밤을 연다. toMain() = 회차가 끝났다. send(payload) = 클라에 단계를 알린다.
function ResultFlow.new(toDay, toMain, send)
	return setmetatable({
		Phase = nil, -- "fade" · "log" · "intro" · "credits" · "creditsOut", 돌지 않으면 nil
		_toDay = toDay,
		_toMain = toMain,
		_send = send,
		_payload = nil,
		_shown = 0,
	}, ResultFlow)
end

function ResultFlow:_enter(phase, payload)
	self.Phase, self._shown = phase, 0
	payload = payload or {}
	payload.phase = phase
	self._send(payload)
end

-- 밤이 정산됐다(EventBus.DayEnded). ending = 이 회차의 피날레 결말(FinaleWatch.Ending).
function ResultFlow:Begin(summary, ending)
	if self.Phase and self.Phase ~= "intro" then return end
	if ending and ending ~= Ending.None then
		self:_enter("credits", { ending = if ending == Ending.ShiftChange then 1 else 2 })
		return
	end
	self._payload = ResultFlow.Payload(summary)
	self:_enter("fade")
end

-- 확인 버튼. 일지가 다 밝아진 뒤 한 번만 받는다. 크레딧에서는 QUIT(또는 아무 키).
function ResultFlow:Next()
	if self.Phase == "credits" and self._shown >= QUIT_SECONDS then
		self:_enter("creditsOut")
		return true
	end
	if self.Phase ~= "log" or self._shown < ResultData.FadeInSeconds then return false end
	self.Phase = nil
	local day = self._payload.day
	if day >= ResultData.FinalDay then self._toMain() else self._toDay(day + 1) end
	return true
end

-- 일차 소개. 도는 동안 밤이 흐르지 않는다(Holding).
function ResultFlow:Intro(day)
	self:_enter("intro", { day = day })
end

function ResultFlow:Holding() return self.Phase == "intro" end

-- 화면을 거둔다(새 밤 · 회차 끝).
function ResultFlow:Cancel()
	self.Phase = nil
	self._send({ phase = "clear" })
end

function ResultFlow:Tick(dt)
	if not self.Phase then return end
	self._shown += dt
	if self.Phase == "fade" and self._shown >= ResultData.FadeOutSeconds then
		self:_enter("log", self._payload)
	elseif self.Phase == "intro" and self._shown >= INTRO_SECONDS then
		self:Cancel()
	elseif self.Phase == "credits" and self._shown >= CREDITS.FadeInSeconds + CREDITS.AutoReturnAfter then
		self:_enter("creditsOut")
	elseif self.Phase == "creditsOut" and self._shown >= CREDITS.FadeOutSeconds then
		self.Phase = nil
		self._toMain()
	end
end

return ResultFlow
