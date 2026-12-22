local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 그날 모호 역설 하나의 진행(유니티 Paradox/ParadoxRun.cs — ParadoxStep·SafeReadReveal·ParadoxRun). 순수 상태기계.
-- 문자를 보내고 표시를 바꾸는 일은 NightRun(NightRunParadox.luau)이 한다.
--   발송: 수칙에 방아쇠 단서가 있으면 그 단서가 시작될 때, 없으면 수칙의 공간에 들어갈 때. 판정 구간에만, 그 수칙을 아직 어기지 않았을 때만.
--   안전한 읽기: 눈으로만(대상 1초 · 대상이 없으면 그 공간 1초) · 멈춰서(단서 끝 · 위협 대응 성공) · CCTV로(그 공간 채널 2초).
-- 재시작해도 되돌리지 않는다 — 진행 중이던 누적만 버린다(ResetEpisode).
-- SpaceOf·SpaceOfChannel은 X2에서 Shared.Core.ParadoxCatalog로 옮겨 두었다. Roblox는 한국어만이라 ShownMessage = Message.
local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local ProgramCatalog = require(Shared.ProgramCatalog)
local ParadoxCatalog = require(Shared.ParadoxCatalog)
local F32 = require(Shared.F32)
local ParadoxPlanner = require(script.Parent.ParadoxPlanner)

local P = CoreData.Paradox
local K, Space = Vocabulary.SignalKind, Vocabulary.SpaceId
local Pattern = ParadoxCatalog.SafeReadPattern
local EmptyRoomRule = "110030" -- K2

local ParadoxRun = {
	Step = table.freeze({None = 0, Sent = 1, SafeRead = 2}), -- 유니티 ParadoxStep
	EyesOnlySeconds = P.EyesOnlySeconds, -- DT 390085 안전한 읽기 — 눈으로만
	CctvSeconds = P.CctvSeconds, -- DT 390086 안전한 읽기 — CCTV로
	EmptyRoomGlanceSeconds = P.EmptyRoomGlanceSeconds, -- DT 390087 K2 빈 방 채널 특례
	RevealAnomaly = P.RevealAnomaly, -- 점검표에 붙는 말 — 이상 있음
	RevealClear = P.RevealClear, -- 이상 없음
}
ParadoxRun.__index = ParadoxRun
local Step = ParadoxRun.Step

-- 안전한 읽기로 드러난 것(유니티 SafeReadReveal) — {RuleId, Space, HasAnomaly, Label}.
function ParadoxRun.Reveal(ruleId, space, hasAnomaly)
	return table.freeze({
		RuleId = ruleId or "", Space = space, HasAnomaly = hasAnomaly,
		Label = if hasAnomaly then ParadoxRun.RevealAnomaly else ParadoxRun.RevealClear,
	})
end

-- 단서 ID의 @ 앞부분.
function ParadoxRun.CueId(targetId)
	if targetId == nil or targetId == "" then return "" end
	local at = string.find(targetId, "@", 1, true)
	return if at == nil then targetId else string.sub(targetId, 1, at - 1)
end

-- 공간의 CCTV 채널 ID(cctv.ch0 복도 · 1 교실 · 2 과학실 · 3 화장실 · 4 도서관). 없으면 "".
function ParadoxRun.ChannelOf(space)
	local s = Vocabulary.Canonical(space)
	for c = 0, 4 do
		if ParadoxCatalog.SpaceOfChannel(c) == s then return "cctv.ch" .. c end
	end
	return ""
end

-- plan: ParadoxPlanner.Plan(ParadoxPlan). nil이면 빈 편성.
function ParadoxRun.new(plan)
	plan = plan or ParadoxPlanner.ParadoxPlan.None
	return setmetatable({
		Plan = plan,
		RuleId = plan.Ambiguous, -- 겨눈 수칙. 없으면 nil
		_entry = plan.AmbiguousEntry,
		Space = if plan.Ambiguous ~= nil then ParadoxCatalog.SpaceOf(plan.Ambiguous, plan.EmptyRoomChannel) else Space.None,
		_channel = if plan.EmptyRoomChannel >= 0 then "cctv.ch" .. plan.EmptyRoomChannel else "",
		_seen = 0,
		Sent = false, -- 문자를 보냈는지
		SafeRead = false, -- 안전한 읽기를 마쳤는지
	}, ParadoxRun)
end

-- 안전한 읽기 패턴.
function ParadoxRun:Pattern()
	return if self._entry ~= nil then self._entry.Pattern else Pattern.None
end

-- 오늘 보낼 문자가 있는지.
function ParadoxRun:Armed()
	return self._entry ~= nil and self._entry.HasMessage and self.Plan.WillSend
end

-- 안전한 읽기 진행(0~1, 디버그).
function ParadoxRun:Progress()
	if self.SafeRead then return 1 end
	if not self.Sent then return 0 end
	local p = self:Pattern()
	if p == Pattern.EyesOnly then return math.min(1, self._seen / ParadoxRun.EyesOnlySeconds) end
	if p == Pattern.Cctv then return math.min(1, self._seen / ParadoxRun.CctvSeconds) end
	return 0
end

-- 문자 본문(K2는 {0}에 그날 빈 방 채널 번호 01~05).
function ParadoxRun:Message()
	local text = if self._entry ~= nil then self._entry.Message else nil
	if text == nil or text == "" then return "" end
	if self._entry.RuleId == EmptyRoomRule then
		return (string.gsub(text, "{0}", string.format("%02d", self.Plan.EmptyRoomChannel + 1)))
	end
	return text
end

function ParadoxRun:_read()
	self.SafeRead = true
	return Step.SafeRead
end

function ParadoxRun:_isSendTrigger(s)
	if self._entry.Cue ~= nil then return s.Kind == K.CueStarted and ParadoxRun.CueId(s.TargetId) == self._entry.Cue end
	local def = ProgramCatalog.Rule(self.Plan.Ambiguous)
	local ruleSpace = if def ~= nil then Vocabulary.Canonical(def.Space) else Space.None
	return s.Kind == K.SpaceEntered and ruleSpace ~= Space.None and Vocabulary.Canonical(s.Space) == ruleSpace
end

-- K2 「눈으로만」 — 빈 방 채널을 잠깐(390087초) 본 뒤 다른 채널로 넘긴다.
function ParadoxRun:_observeEmptyRoom(s)
	local glance = ParadoxRun.EmptyRoomGlanceSeconds
	if s.Kind == K.CctvViewSample then
		if s.TargetId == self._channel then
			self._seen = F32.r(self._seen + F32.r(s.Value))
		elseif self._seen + 1e-4 >= glance then
			return self:_read()
		end
		return Step.None
	end
	if s.Kind == K.CctvChannel and s.TargetId ~= self._channel and self._seen + 1e-4 >= glance then return self:_read() end
	return Step.None
end

-- 판정 구간의 신호 하나. current는 지금 공간, violated는 그 수칙을 오늘 이미 어겼는지.
function ParadoxRun:Observe(s, current, violated)
	if not self:Armed() or self.SafeRead or violated then return Step.None end

	if not self.Sent then
		if not self:_isSendTrigger(s) then return Step.None end
		self.Sent = true
		self._seen = 0
		return Step.Sent
	end

	if self._entry.RuleId == EmptyRoomRule then return self:_observeEmptyRoom(s) end

	local p = self:Pattern()
	if p == Pattern.EyesOnly then
		if self._entry.Target ~= nil then
			if s.Kind == K.GazeSample and s.TargetId == self._entry.Target then self._seen = F32.r(self._seen + F32.r(s.Value)) end
		elseif s.Kind == K.Tick and Vocabulary.Canonical(current) == self.Space then
			self._seen = F32.r(self._seen + F32.r(s.Value))
		end
		return if self._seen + 1e-4 >= ParadoxRun.EyesOnlySeconds then self:_read() else Step.None
	elseif p == Pattern.StandStill then
		return if self._entry.Cue ~= nil and s.Kind == K.SequenceEnded and ParadoxRun.CueId(s.TargetId) == self._entry.Cue then self:_read() else Step.None
	elseif p == Pattern.Cctv then
		if s.Kind == K.CctvViewSample and s.TargetId == ParadoxRun.ChannelOf(self.Space) then self._seen = F32.r(self._seen + F32.r(s.Value)) end
		return if self._seen + 1e-4 >= ParadoxRun.CctvSeconds then self:_read() else Step.None
	end
	return Step.None
end

-- 위협 수칙 대응 성공(「멈춰서」 — 정지 조건을 끝까지 지켰다).
function ParadoxRun:NoteThreatKept(ruleId)
	if not self:Armed() or not self.Sent or self.SafeRead or ruleId ~= self.Plan.Ambiguous or self:Pattern() ~= Pattern.StandStill then return Step.None end
	return self:_read()
end

-- 디버그: 방아쇠 없이 보낸다.
function ParadoxRun:ForceSend()
	if self.Sent or self._entry == nil or not self._entry.HasMessage then return Step.None end
	self.Sent = true
	self._seen = 0
	return Step.Sent
end

-- 디버그: 안전한 읽기를 마친 것으로 한다.
function ParadoxRun:ForceRead()
	return if self.Sent and not self.SafeRead then self:_read() else Step.None
end

-- 진행 중이던 누적을 버린다(재시작). 보낸 문자·드러난 것은 남는다.
function ParadoxRun:ResetEpisode()
	self._seen = 0
end

return ParadoxRun
