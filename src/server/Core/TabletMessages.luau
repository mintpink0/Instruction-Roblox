local ReplicatedShared = game:GetService("ReplicatedStorage").Shared
-- 플레이어 한 명의 태블릿 문자함(유니티 TabletMessageList + TabletBridge의 문자 처리). NightRun의 Bus를 듣고 목록만 만든다.
-- 화면·알람은 모른다 — 목록이 바뀌면 Changed, 화면이 지지직거릴 때면 Effect만 알리고, 보내는 것은 구동기(NightService)가 한다.
-- 문자 = {Key, Serial, Minute, Lines = {{Text, Done}}}. Lines의 Done이 유니티의 취소선(<s>)이다.
-- Serial은 새 문자마다 하나씩 늘고 새 밤에도 되감지 않는다. 같은 문자의 본문만 고치면 그대로다(클라는 새 Serial만 새 문자로 본다).
-- 빼 둔 것: 언어 전환(_live), 순차 지시에서 쓰지 않는 점검표 한 통(SyncChecklist).
local CoreData = require(ReplicatedShared.Core.CoreData)
local DutyCatalog = require(ReplicatedShared.Core.DutyCatalog)
local Signal = require(ReplicatedShared.Core.Signal)
local Vocabulary = require(ReplicatedShared.Core.Vocabulary)
local TabletData = require(ReplicatedShared.TabletData)

local G = TabletData.Glitch
local TRUST_LINE = DutyCatalog.D.TrustLine
local ORDER_PREFIX = "inspect.order." -- NightRun.OrderMessagePrefix

local TabletMessages = {}
TabletMessages.__index = TabletMessages

local function endsWith(s, tail) return string.sub(s, -#tail) == tail end
local function startsWith(s, head) return string.sub(s, 1, #head) == head end

-- later(초, fn): 나중에 부르기(구동기는 task.delay). 끝난 역설 문자를 지지직거리는 동안 남겨 두는 데 쓴다.
function TabletMessages.new(run, later)
	local self = setmetatable({
		Changed = Signal.new(), -- () 목록이 바뀌었다
		Effect = Signal.new(),  -- ({level = 세기, seconds = 길이, soft = 이미 지지직거리면 세기는 그대로, sounds = 앞에서부터 있는 것 하나를 낼 소리 키}) 지지직
		_run = run,
		_later = later,
		_serial = 0,
		_list = {},     -- 도착 순서
		_issued = {},   -- 지시 ID → 그 지시 문자의 Key(완료하면 그 문자에 취소선)
		_paradox = {},  -- 수칙 ID → 그 역설 문자의 Key들
	}, TabletMessages)
	local bus = run.Bus
	bus.InspectionOrdered:Connect(function() self:_syncOrders() end)
	bus.InspectionReported:Connect(function() self:_syncOrders() end)
	bus.NightRestarted:Connect(function()
		self:_syncOrders()
		self:_removeRewoundDuties()
	end)
	bus.DutySent:Connect(function(m) self:_onDuty(m) end)
	bus.MessageSent:Connect(function(m) self:_onMessage(m) end)
	bus.ParadoxEnded:Connect(function(ruleId) self:_onParadoxEnded(ruleId) end)
	bus.SafeReadConfirmed:Connect(function() self.Effect:Fire({level = G.ConfirmGlitch, seconds = G.ConfirmHoldSeconds, soft = true, sounds = {"tablet.buzz"}}) end)
	return self
end

-- ── 목록(TabletMessageList) ─────────────────────────────
function TabletMessages:_find(key)
	for i, m in self._list do
		if m.Key == key then return m, i end
	end
	return nil
end

function TabletMessages:_add(key, lines, minute, dutyId)
	self._serial += 1
	table.insert(self._list, {Key = key, Serial = self._serial, Minute = minute, Lines = lines, DutyId = dutyId})
end

function TabletMessages:_remove(key)
	local _, i = self:_find(key)
	if i then table.remove(self._list, i) end
	return i ~= nil
end

function TabletMessages:_now() return math.max(0, self._run:NightMinute()) end

-- 새 밤(유니티는 근무 씬을 새로 연다).
function TabletMessages:Clear()
	self._list, self._issued, self._paradox = {}, {}, {}
	self.Changed:Fire()
end

-- 글씨 색을 준 문자 한 통(피날레의 「들어왔다」). 지지직은 없다.
function TabletMessages:AddColored(text, color)
	self:_add(`colored.{self._serial + 1}`, {{Text = text, Done = false}}, self:_now())
	self._list[#self._list].Color = color
	self.Changed:Fire()
end

-- 클라에 보낼 것: 최신순 {n = 일련번호, t = 받은 분, c = 본문 색(없으면 nil), lines = {{text, done}}}. 종류나 ID는 싣지 않는다.
function TabletMessages:View()
	local out = {}
	for i = #self._list, 1, -1 do
		local m = self._list[i]
		local lines = {}
		for _, l in m.Lines do table.insert(lines, {text = l.Text, done = l.Done}) end
		table.insert(out, {n = m.Serial, t = m.Minute, c = m.Color, lines = lines})
	end
	return out
end

-- ── 점검 지시(SyncOrders) ───────────────────────────────
-- 지시마다 문자 하나. 없으면 넣고, 있으면 본문만 고친다. 재시작으로 되돌린 지시(번호가 지금 지시 수보다 큰 것)는 지운다.
function TabletMessages:_syncOrders()
	local board = self._run.Board
	local orders = if self._run.Orders then self._run.Orders.Orders else {}
	for i = #self._list, 1, -1 do
		local key = self._list[i].Key
		if startsWith(key, ORDER_PREFIX) and tonumber(string.sub(key, #ORDER_PREFIX + 1)) > #orders then table.remove(self._list, i) end
	end
	for _, order in orders do
		local lines = {}
		for _, id in order.ItemIds do
			local a = board.Plan:Find(id)
			if a then table.insert(lines, {Text = a.Item.TabletLine, Done = board:StateOf(a.Id) ~= Vocabulary.InspectionState.Pending}) end
		end
		local key = ORDER_PREFIX .. order.Index
		local found = self:_find(key)
		if found then
			found.Lines = lines
		elseif not self._run.Finale.Active then -- 피날레가 지운 문자는 다시 넣지 않는다
			self:_add(key, lines, self:_now())
		end
	end
	self.Changed:Fire()
end

-- ── 근무 지시(OnDutySent) ───────────────────────────────
function TabletMessages:_onDuty(m)
	if m.Text == nil or m.Text == "" then return end
	local previous = m.DutyId and self._issued[m.DutyId]
	if endsWith(m.Id, ".Done") then
		-- 완료 답장은 따로 넣지 않고 그 지시 문자에 취소선을 긋는다. 신뢰가 오른 완료만 아래에 한 줄을 덧붙인다.
		local issued = previous and self:_find(previous)
		if issued == nil then return end
		issued.Lines = {{Text = issued.Lines[1].Text, Done = true}}
		if string.find(m.Text, TRUST_LINE, 1, true) then table.insert(issued.Lines, {Text = TRUST_LINE, Done = false}) end
		self.Changed:Fire()
		return
	end
	local isIssue = endsWith(m.Id, ".Issued") and m.DutyId ~= nil
	-- 조우 유도 문자를 같은 카드로 다시 내면 옛 문자를 지우고 새로 넣는다.
	if isIssue and previous and startsWith(m.DutyId, CoreData.Encounter.Guide.CardPrefix) then self:_remove(previous) end
	local key = `{m.Id}.{self._serial + 1}`
	self:_add(key, {{Text = m.Text, Done = false}}, self:_now(), m.DutyId or "")
	if isIssue then self._issued[m.DutyId] = key end
	self.Changed:Fire()
end

-- 재시작이 되돌린 근무 지시의 문자(지시·답장)를 지운다. 역설·정시 문자는 남는다.
function TabletMessages:_removeRewoundDuties()
	for i = #self._list, 1, -1 do
		local id = self._list[i].DutyId
		if id and not self._run:DutyRecordStands(id) then table.remove(self._list, i) end
	end
	self.Changed:Fire()
end

-- ── 역설·정시 ───────────────────────────────────────────
function TabletMessages:_onMessage(m)
	if m.Text == nil or m.Text == "" then return end
	local key = `paradox.{m.Id}.{self._serial + 1}`
	self:_add(key, {{Text = m.Text, Done = false}}, self:_now())
	if m.Id == "paradox." .. tostring(m.CardId) then -- 답장(paradox.ack.*)과 회피 불가 문자는 끝나도 남는다
		self._paradox[m.CardId] = self._paradox[m.CardId] or {}
		table.insert(self._paradox[m.CardId], key)
	end
	self.Changed:Fire()
	self.Effect:Fire({level = G.MessageGlitch, seconds = G.GlitchHoldSeconds})
end

function TabletMessages:_onParadoxEnded(ruleId)
	local keys = self._paradox[ruleId]
	if keys == nil then return end
	self._paradox[ruleId] = nil
	self.Effect:Fire({level = G.EndGlitch, seconds = G.EndGlitchSeconds, sounds = {"tablet.corrupt", "tablet.buzz"}})
	self._later(G.EndRemoveDelay, function()
		for _, key in keys do self:_remove(key) end
		self.Changed:Fire()
	end)
end

-- 태블릿을 확대했다(ShowCorruptOnce). 변조·검게 지운 줄이 있는 편성이면 처음 한 번만 깨진다.
function TabletMessages:NoteOpened()
	if not self._run:IsNightActive() then return end
	local plan = self._run.Paradox.Plan
	if plan == self._corruptShownFor then return end
	self._corruptShownFor = plan
	if plan.Tampered == nil and plan.Blacked == nil then return end
	self.Effect:Fire({level = G.ConfirmGlitch, seconds = G.CorruptHoldSeconds, soft = true, sounds = {"tablet.corrupt"}})
end

-- 정시 알림(시 1~3). 받은 시각은 지금이 아니라 그 정시다. 재시작으로 같은 정시가 다시 울리면 옛 것을 지우고 새로 넣는다.
function TabletMessages:NoteHour(hour)
	local prefix = `clock.hour.{hour}.`
	for i = #self._list, 1, -1 do
		if startsWith(self._list[i].Key, prefix) then table.remove(self._list, i) end
	end
	self:_add(prefix .. (self._serial + 1), {{Text = TabletData.HourText[hour], Done = false}}, hour * 60)
	self.Changed:Fire()
end

return TabletMessages
