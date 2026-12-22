-- 5일차 피날레의 판정(유니티 FinaleWatch). 판정만 한다 — 문·창·문자·화면은 연출이 맡는다.
-- · K4: 경비실을 나가면 위반(축은 오르지 않는다). 연출이 붙잡힘 장면 뒤 NightRun:RestartFinale로 처음부터.
-- · 「봤다」: 응시 창이 열린 동안 창밖 남자가 화면에 보인 시간(FeedSight)이 합쳐서 GazeSeconds초면. 조준점 응시·비춤은 세지 않는다.
-- · CCTV: 넘겨 본 채널 ID를 모은다(기록만).
local Shared = game:GetService("ReplicatedStorage").Shared.Core
local Vocabulary = require(Shared.Vocabulary)
local CoreData = require(Shared.CoreData)
local F32 = require(Shared.F32)
local Signal = require(Shared.Signal)

local F = F32.r
local K, Space = Vocabulary.SignalKind, Vocabulary.SpaceId
local GAZE = F(CoreData.Encounter.Finale.GazeSeconds)

local FinaleWatch = {}
FinaleWatch.__index = FinaleWatch
FinaleWatch.Day = CoreData.Encounter.Finale.Day
FinaleWatch.WindowTarget = CoreData.Encounter.Finale.WindowTarget
-- 결말: 창을 보지 않음(전화로 퇴근) / 창을 봄(인수인계)
FinaleWatch.Ending = table.freeze({ None = 0, ShiftOver = 1, ShiftChange = 2 })

function FinaleWatch.new()
	local self = setmetatable({
		Violation = Signal.new(),   -- ()
		SeenNow = Signal.new(),     -- ()
		ChannelSeen = Signal.new(), -- (채널 ID)
	}, FinaleWatch)
	self:Reset()
	return self
end

local function clearAttempt(self)
	self.Seen = false
	self.Violated = false
	self.ViolationReason = ""
	self.ChannelsSeen = 0
	self._channels = {}
	self.GazeWindowOpen = false
	self.GazeTotal = 0
end

function FinaleWatch:Reset()
	clearAttempt(self)
	self.Active = false
	self.Attempt = 0
end

function FinaleWatch:Begin()
	self:Reset()
	self.Active = true
	self.Attempt = 1
end

-- K4 위반 뒤 처음부터(봤다·채널·응시도 지운다).
function FinaleWatch:Restart()
	clearAttempt(self)
	self.Attempt += 1
end

-- 결말로 닫는다(봤다는 남겨 둔다).
function FinaleWatch:End()
	self.Active = false
	self.GazeWindowOpen = false
end

function FinaleWatch:OpenGazeWindow()
	if self.Active then self.GazeWindowOpen = true end
end

function FinaleWatch:CloseGazeWindow() self.GazeWindowOpen = false end

-- 창밖 남자가 이번 프레임 화면에 보였는지와 그 시간. 끊겨도 합쳐서 센다.
function FinaleWatch:FeedSight(visible, seconds)
	if not self.Active or self.Violated or not self.GazeWindowOpen or self.Seen or not visible or seconds <= 0 then return end
	self.GazeTotal = F(self.GazeTotal + F(seconds))
	if self.GazeTotal >= GAZE - 0.0001 then
		self.Seen = true
		self.SeenNow:Fire()
	end
end

local function violate(self, reason)
	self.Violated = true
	self.ViolationReason = reason
	self.Violation:Fire()
end

function FinaleWatch:Process(s)
	if not self.Active or self.Violated then return end
	if s.Kind == K.SpaceExited then
		if Vocabulary.Canonical(s.Space) == Space.SecurityRoom then violate(self, "경비실을 나감") end
	elseif s.Kind == K.SpaceEntered then
		if s.Space ~= Space.None and Vocabulary.Canonical(s.Space) ~= Space.SecurityRoom then
			violate(self, tostring(Vocabulary.SpaceIdName[s.Space]) .. " 진입")
		end
	elseif s.Kind == K.CctvChannel or s.Kind == K.CctvViewSample then
		if s.TargetId ~= "" and not self._channels[s.TargetId] then
			self._channels[s.TargetId] = true
			self.ChannelsSeen += 1
			self.ChannelSeen:Fire(s.TargetId)
		end
	end
end

return FinaleWatch
