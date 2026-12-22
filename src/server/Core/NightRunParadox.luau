-- NightRun에 붙이는 부분(유니티 Direction/NightRun.Paradox.cs): 역설과 변조(최종 기획서 「역설과 변조」).
-- 편성은 밤 시작에 확정(재시작해도 같다), 판정은 언제나 수칙서 원본 — 바뀌는 것은 문자와 태블릿에 보이는 글(DisplayDeck)뿐이다.
-- NightRun.luau가 require(...)(NightRun)로 부른다. 문자는 Bus.MessageSent, 끝남은 Bus.ParadoxEnded, 안전한 읽기는 Bus.SafeReadConfirmed.
-- 빈칸 해독(80차)은 DT 390007 기본값(끔)을 따른다 — 꺼져 있어 BlankDecoding 표는 옮기지 않았다(켜면 경고만 한다).
-- 회피 불가 역설의 밤 연결(_planUnavoidable·_beginUnavoidable·_unavoidableSettled·그날 빈 방 채널)은 NightRunUnavoidable.luau(X5).
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local Deltas = require(Shared.Deltas)
local ParadoxCatalog = require(Shared.ParadoxCatalog)
local CoreData = require(Shared.CoreData)
local NetCompat = require(Shared.NetCompat)
local ParadoxPlanner = require(script.Parent.ParadoxPlanner)
local ParadoxRun = require(script.Parent.ParadoxRun)
local FinalRuleBook = require(script.Parent.FinalRuleBook)

local P = CoreData.Paradox
local A = Vocabulary.FearAxis
local Step = ParadoxRun.Step

return function(NightRun)
	NightRun.ParadoxLingerSeconds = P.LingerSeconds -- DT 390088 역설 문자 자동 종료
	NightRun.ParadoxAck = P.Ack -- Msg 140020 역설 문자를 따라 어겼을 때 오는 답장(51차)

	-- 편성기 난수는 seed + 5000. 다른 편성기처럼 회차가 바뀌어도 이어서 굴린다
	-- (NightService가 늘 씨앗을 넘기므로, 회차마다 되감으면 같은 플레이어의 역설 추첨이 매 회차 똑같아진다).
	function NightRun:_initParadox(seed)
		self.BlankDecodingEnabled = P.BlankDecodingEnabled -- DT 390007 빈칸 해독 — 기본값만 DT
		self._paradoxRng = if seed then NetCompat.NetRandom.new(seed + 5000) else nil
		self:_resetParadox()
	end

	-- 회차 시작(유니티 ResetParadox): 편성기를 새로 만들고 오늘 진행을 비운다.
	function NightRun:_resetParadox()
		self.DecodedBlanks = {} -- 80차: 해독은 회차 단위
		self.Paradoxes = ParadoxPlanner.new(self._paradoxRng)
		self:_disposeParadox()
		self:_resetUnavoidable() -- 유니티 ResetExtensions: ResetParadox → ResetUnavoidable
	end

	function NightRun:_disposeParadox()
		self._paradoxAcked = false
		self._paradoxEnded = false
		self._paradoxLive = 0
		self.Paradox = ParadoxRun.new(nil)
		self.Reveals = {}
		self:_disposeUnavoidable()
	end

	-- 오늘 역설이 끝났는지(받은 문자가 사라졌는지).
	function NightRun:ParadoxEndedTonight() return self._paradoxEnded end

	-- 그 공간에서 오늘 드러난 것. 없으면 nil.
	function NightRun:RevealOf(space)
		local s = Vocabulary.Canonical(space)
		for _, r in self.Reveals do
			if r.Space == s then return r end
		end
		return nil
	end

	-- 그 공간에 오늘 이상이 배정됐는지.
	local function spaceHasAnomaly(plan, space)
		if plan == nil then return false end
		local s = Vocabulary.Canonical(space)
		for _, a in plan.Assignments do
			if a.IsAnomaly and Vocabulary.Canonical(a.Item.Space) == s then return true end
		end
		return false
	end

	-- 그날 덱이 정해진 직후(판정 책·긴장 디렉터를 만든 뒤) 역설·변조를 편성한다(재시작 제외).
	function NightRun:_planParadox()
		self.Reveals = {}
		if self.Final == nil or self.Program == nil then
			self.Paradox = ParadoxRun.new(nil)
			self:_disposeUnavoidable()
			return
		end
		local inspections = self.Board.Plan
		local trust = self.Bands.Shown:GetBand(A.Trust)
		local plan = self.Paradoxes:Plan(self.Day, trust, self.Program.Deck, function(s) return spaceHasAnomaly(inspections, s) end, self._plannedUnavoidable, self.EmptyRoomChannel)
		self.Paradox = ParadoxRun.new(plan)
		self._paradoxAcked = false
		self._paradoxEnded = false
		self._paradoxLive = 0
		self:_beginUnavoidable(plan)
		if plan.Tampered ~= nil then
			self.Final:SetKeepReward(plan.Tampered, Deltas.TrustVariantKept, "변조본을 보고도 원본대로 지킴")
		end
		print("[NightRun] 역설 편성 — " .. plan.Report)
	end

	-- 104차: 역설 하나를 끝낸다 — 문자를 받았고 아직 끝나지 않았으면 한 번만 ParadoxEnded.
	function NightRun:_endParadox(why)
		local run = self.Paradox
		if not run.Sent or self._paradoxEnded or run.RuleId == nil then return end
		self._paradoxEnded = true
		print("[NightRun] 역설 끝 " .. run.RuleId .. " — " .. why)
		self.Bus.ParadoxEnded:Fire(run.RuleId)
	end

	function NightRun:_paradoxTick(dt)
		if not self.Paradox.Sent or self._paradoxEnded or self:IsCaptured() then return end
		self._paradoxLive += dt
		if self._paradoxLive >= NightRun.ParadoxLingerSeconds then self:_endParadox("시간") end
	end

	-- 판정 신호 하나(새 수칙 판정 뒤). 판정 구간에만 진행한다.
	function NightRun:_paradoxObserve(signal, judging)
		local run = self.Paradox
		if not judging or self:IsCaptured() or self.Final == nil or run.RuleId == nil then return end
		if self.Sandbox and not run.Sent then return end -- 71차: 흐름 정지 중에는 스스로 보내지 않는다
		local judge = self.Final:Judge(run.RuleId)
		self:_paradoxApply(run:Observe(signal, self._currentSpace, judge ~= nil and judge.Violated))
	end

	-- 새 수칙 정산 한 건(위협 대응 성공 = 「멈춰서」 안전한 읽기).
	function NightRun:_paradoxSettled(result)
		self:_unavoidableSettled(result)
		local run = self.Paradox
		if result.Outcome == FinalRuleBook.Outcome.Violated then
			-- 51차: 역설 문자를 따라 어기면 짧은 답장 하나(위반 표시는 하지 않는다).
			if run.Sent and result.RuleId == run.RuleId and not self._paradoxAcked then
				self._paradoxAcked = true
				self.Bus.MessageSent:Fire({Id = "paradox.ack." .. result.RuleId, CardId = result.RuleId, Space = run.Space, Text = NightRun.ParadoxAck, Minute = self:NightMinute()})
			end
			if result.RuleId == run.RuleId then self:_endParadox("어김") end
			return -- 위반 얼룩(RefreshRuleCards)은 유니티에서도 꺼져 있다
		end
		if result.Outcome ~= FinalRuleBook.Outcome.ThreatKept then return end
		self:_paradoxApply(run:NoteThreatKept(result.RuleId))
		if result.RuleId == run.RuleId then self:_endParadox("위협 대응") end
	end

	-- 재시작 — 판정 책 스냅샷이 방아쇠를 되돌려도 받은 문자는 남으므로 다시 표시한다.
	function NightRun:_paradoxAfterRestore(from)
		local run = self.Paradox
		run:ResetEpisode()
		self:_unavoidableAfterRestore(from)
		if run.Sent and self.Final ~= nil then self.Final:MarkTriggered(run.RuleId) end
	end

	function NightRun:_paradoxApply(step)
		local run = self.Paradox
		local id = run.RuleId
		if step == Step.Sent then
			self.Paradoxes:MarkSent()
			if self.Final ~= nil then
				self.Final:MarkTriggered(id)
				self.Final:SetKeepReward(id, Deltas.TrustParadoxKept, "역설 문자를 받고도 지킴")
			end
			local text = run:Message()
			print("[NightRun] 역설 문자 " .. id .. " (" .. run:Pattern() .. "): " .. text)
			self._paradoxEnded = false
			self._paradoxLive = 0
			self.Bus.MessageSent:Fire({Id = "paradox." .. id, CardId = id, Space = run.Space, Text = text, Minute = self:NightMinute()})
			-- 유니티 OrdersNoteMessage: 점검·근무 지시가 문자 바로 뒤에 겹치지 않게
			if self.Orders then self.Orders:NoteMessage() end
			if self.Duties then self.Duties:NoteMessage() end
		elseif step == Step.SafeRead then
			local reveal = ParadoxRun.Reveal(id, run.Space, spaceHasAnomaly(self.Board.Plan, run.Space))
			table.insert(self.Reveals, reveal)
			self:_decodeBlank(run.Space)
			print("[NightRun] 안전한 읽기 " .. id .. " → " .. tostring(Vocabulary.SpaceIdName[reveal.Space]) .. " " .. reveal.Label)
			self.Bus.SafeReadConfirmed:Fire(reveal)
			self:_endParadox("안전한 읽기")
		end
	end

	-- 80차 빈칸 해독 — DT 390007 기본 끔(104차). 켜져 있으면 BlankDecoding이 아직 없어 경고만 한다.
	function NightRun:_decodeBlank(_space)
		if self.Program == nil or not self.BlankDecodingEnabled then return nil end
		warn("[NightRun] 빈칸 해독이 켜져 있지만 BlankDecoding은 아직 이식하지 않았습니다(DT 390007)")
		return nil
	end

	-- 그 수칙이 플레이어에게 보이는 글 — 해독했으면 빈칸을 채운다(판정은 원본). 해독은 아직 없음.
	function NightRun:ShownRuleText(_ruleId, text)
		return text
	end

	-- 오늘 그 수칙을 겨눈 역설 문자를 받았는지(근무일지 「지시를 따름」).
	function NightRun:ParadoxSentFor(ruleId)
		return ruleId ~= nil and self.Paradox.Sent and self.Paradox.RuleId == ruleId
	end

	-- 근무일지 「확인함 → …」 메모(안전한 읽기를 마쳤을 때).
	function NightRun:ParadoxNoteFor(ruleId)
		if not self:ParadoxSentFor(ruleId) or not self.Paradox.SafeRead or #self.Reveals == 0 then return "" end
		return "확인함 → " .. self.Reveals[#self.Reveals].Label
	end

	-- 디버그: 오늘 모호 역설을 그 수칙으로 바꾸고 곧바로 문자를 보낸다(발송 확률 무시). 덱에 없거나 문구가 없으면 false.
	function NightRun:DebugSendParadox(ruleId)
		local e = ParadoxCatalog.Find(ruleId)
		if not self._nightOpen or self.Final == nil or e == nil or not e.HasMessage or self.Final:Judge(ruleId) == nil then return false end
		local old = self.Paradox.Plan
		local tampered = if old.Tampered == ruleId then nil else old.Tampered
		local blacked = if old.Blacked == ruleId then nil else old.Blacked
		self.Paradox = ParadoxRun.new(ParadoxPlanner.ParadoxPlan.new(old.TrustBand, ruleId, false, true, tampered, if tampered ~= nil then old.TamperText else nil,
			blacked, if blacked ~= nil then old.BlackedText else nil, old.Report .. " · 디버그 " .. ruleId))
		self:_paradoxApply(self.Paradox:ForceSend())
		return true
	end

	-- 디버그: 지금 역설의 안전한 읽기를 마친 것으로 한다. 보낸 문자가 없으면 false.
	function NightRun:DebugSafeRead()
		if not self._nightOpen or not self.Paradox.Sent or self.Paradox.SafeRead then return false end
		self:_paradoxApply(self.Paradox:ForceRead())
		return true
	end
end
