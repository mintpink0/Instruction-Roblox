-- 1일차 태블릿 안내가 떠 있는 동안 출근 시계를 붙드는 서버 쪽(유니티 TabletIntroCallout의 붙듦 부분). 안내 그림은 클라 TabletIntro가 그린다.
-- 끝나는 조건은 유니티와 같다: 확대했던 태블릿을 내림 · GiveUpSeconds 안에 확대하지 못함 · 붙잡힘이나 밤 종료 · 그 밤에 한 번만(재시작 뒤에는 없음).
-- 유니티에 없는 것 하나: 확대했다고 알린 클라에서 소식이 GiveUpSeconds 동안 끊기면 내린 것으로 본다(밤이 영원히 멈추지 않게).
-- 읽고만 있는 동안에는 유니티처럼 시간 제한이 없다.
local TabletData = require(game:GetService("ReplicatedStorage").Shared.TabletData)

local I = TabletData.Intro

local TabletIntroHold = {}
TabletIntroHold.__index = TabletIntroHold

function TabletIntroHold.new(run)
	return setmetatable({
		Active = false,
		Serial = 0, -- 안내마다 하나씩 는다(클라가 새 안내인지 안다)
		_run = run,
		_reading = false,
		_waited = 0,
	}, TabletIntroHold)
end

-- 새 밤이 열린 직후.
function TabletIntroHold:Begin()
	self.Active = self._run.Day == I.Day
	if not self.Active then return end
	self.Serial += 1
	self._reading, self._waited = false, 0
	self._run:HoldStartUntilReleased()
end

function TabletIntroHold:Stop()
	if not self.Active then return end
	self.Active = false
	self._run:ReleaseStartHold()
end

-- 태블릿을 확대했거나(true) 내렸다(false).
function TabletIntroHold:NoteTablet(open)
	if not self.Active then return end
	if open then self._reading = true elseif self._reading then self:Stop() end
end

-- silent: 클라의 마지막 소식에서 지난 실제 초.
function TabletIntroHold:Tick(dt, silent)
	if not self.Active then return end
	if not self._run:IsNightActive() or self._run:IsCaptured() then
		self:Stop()
	elseif self._reading then
		if silent > I.GiveUpSeconds then self:Stop() end
	else
		self._waited += dt
		if self._waited > I.GiveUpSeconds then self:Stop() end
	end
end

return TabletIntroHold
