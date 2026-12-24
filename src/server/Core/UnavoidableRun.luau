local Shared = game:GetService("ReplicatedStorage").Shared.Core
-- 그날 회피 불가 역설 하나의 진행(유니티 Paradox/UnavoidableRun.cs). 순수 상태기계 — 문자·조우·재입실 금지는 NightRun이 한다(X5).
--   나가라(S2·L2·T1): 그 공간 점검이 남은 채 단서가 울리면 문자. 진짜에서 점검이 남은 채 나가면 재입실 금지.
--   항목(T2×T-1·K1/K2×K-1·C2×C-3): 그 항목이 남은 채 단서가 울리면 문자.
--   겹침(S5×H3): 복도 끝 단서에 문자 + 발소리 조우를 바로.
--   나서며(H4×T1): 물 내림 뒤 ChainWindowSeconds 안에 화장실을 나서 복도에 들어서면 문자 + 등 뒤 「Hey」.
-- 재시작해도 되돌리지 않는다(받은 문자는 남고, 고른 대가도 남는다) — 역설과 같다.
local CoreData = require(Shared.CoreData)
local Vocabulary = require(Shared.Vocabulary)
local F32 = require(Shared.F32)
local ParadoxRun = require(script.Parent.ParadoxRun)
local UnavoidableCatalog = require(script.Parent.UnavoidableCatalog)

local K, Space = Vocabulary.SignalKind, Vocabulary.SpaceId
local Kind = UnavoidableCatalog.Kind

local UnavoidableRun = {
	Step = table.freeze({None = 0, Staged = 1, Banned = 2}), -- 유니티 UnavoidableStep
	ChainWindowSeconds = CoreData.Paradox.Unavoidable.ChainWindowSeconds, -- 나서며: 물 내림 뒤 이 시간(판정 초) 안에 복도로 나서야 둘째 조우
}
UnavoidableRun.__index = UnavoidableRun
local Step = UnavoidableRun.Step

-- def: 그날 쌍(UnavoidableDef). nil이면 아무것도 하지 않는다.
function UnavoidableRun.new(def)
	return setmetatable({
		Def = def,
		Staged = false, -- 상황이 걸렸는지(문자를 보냈는지)
		Banned = Space.None, -- 재입실 금지된 공간
		_armedFor = -1,
		ExitArmed = false, -- 이번 시도에 단서가 울려 나가면 금지가 걸리는 상태인지(재시작 뒤에는 단서가 다시 울려야 한다)
	}, UnavoidableRun)
end

-- 진행 한 줄(디버그).
function UnavoidableRun:Status()
	local d = self.Def
	if d == nil then return "없음" end
	if self.Banned ~= Space.None then return `{d} · 걸림 · {Vocabulary.SpaceIdName[self.Banned]} 재입실 불가` end
	if self.Staged then return `{d} · 걸림` end
	return tostring(d) .. (if self._armedFor >= 0 then " · 물 내림 뒤 나서기 대기" else " · 대기")
end

function UnavoidableRun:_isCue(s)
	return s.Kind == K.CueStarted and ParadoxRun.CueId(s.TargetId) == self.Def.Cue
end

function UnavoidableRun:_stage()
	self.Staged = true
	self.ExitArmed = true
	self._armedFor = -1
	return Step.Staged
end

-- 판정 구간 신호 하나. spacePending(space): 그 공간에 아직 보고하지 않은 점검이 있는가. itemPending(itemId): 그 항목을 아직 보고하지 않았는가.
function UnavoidableRun:Observe(s, current, spacePending, itemPending)
	local d = self.Def
	if d == nil then return Step.None end

	if self.Staged then
		if not self.ExitArmed and self:_isCue(s) and Vocabulary.Canonical(current) == d.Space then self.ExitArmed = true end

		-- 진짜 「나가라」: 점검이 남은 채 그 공간을 나가면(=경고를 고름) 당일 재입실 불가.
		if self.ExitArmed and d.Real and d.Kind == Kind.ExitBeforeInspection and self.Banned == Space.None
			and s.Kind == K.SpaceExited and Vocabulary.Canonical(s.Space) == d.Space
			and spacePending ~= nil and spacePending(d.Space) then
			self.Banned = d.Space
			return Step.Banned
		end
		return Step.None
	end

	if d.Kind == Kind.ExitBeforeInspection then
		if self:_isCue(s) and Vocabulary.Canonical(current) == d.Space and spacePending ~= nil and spacePending(d.Space) then return self:_stage() end
		return Step.None
	elseif d.Kind == Kind.CueOnPendingItem then
		if self:_isCue(s) and itemPending ~= nil and itemPending(d.Item) then return self:_stage() end
		return Step.None
	elseif d.Kind == Kind.CrossCue then
		return if self:_isCue(s) then self:_stage() else Step.None
	elseif d.Kind == Kind.ChainOnExit then
		if self:_isCue(s) and Vocabulary.Canonical(current) == d.Space then
			self._armedFor = UnavoidableRun.ChainWindowSeconds
			return Step.None
		end
		if self._armedFor < 0 then return Step.None end
		if s.Kind == K.Tick then
			self._armedFor = F32.r(self._armedFor - F32.r(s.Value))
			if self._armedFor < 0 then self._armedFor = -1 end
			return Step.None
		end
		if s.Kind == K.SpaceEntered and Vocabulary.Canonical(s.Space) == Space.Corridor then return self:_stage() end
		return Step.None
	end
	return Step.None
end

-- 디버그: 지금 건다.
function UnavoidableRun:ForceStage()
	return if self.Def == nil or self.Staged then Step.None else self:_stage()
end

-- 진행 중이던 누적을 버린다(재시작) — 걸린 것·재입실 금지는 남는다.
-- keepExitArmed: 단서가 돌아가는 지점(체크포인트) 전에 이미 울렸으면 true — 되돌린 세계에서도 나가면 금지가 걸린다.
function UnavoidableRun:ResetEpisode(keepExitArmed)
	self._armedFor = -1
	self.ExitArmed = (keepExitArmed == true) and self.ExitArmed
end

return UnavoidableRun
