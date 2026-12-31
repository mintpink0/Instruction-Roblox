-- 「점검」 미끼 하나를 [E]로 누르고 있는 진행(순수 계산). 정본: 유니티 ParadoxLure.Update.
-- 판정과 무관하다 — 끝까지 눌러도 화면에 글만 뜨고 아무 데도 보내지 않는다.
local LureData = require(script.Parent.LureData)

local LureHold = {}
LureHold.__index = LureHold

function LureHold.new()
	return setmetatable({ Done = false, _held = 0, _shown = 0 }, LureHold)
end

-- 한 프레임. armed = 서버가 켜 둠, aimed = 조준선이 닿음, holding = [E]를 누르는 중.
-- 반환: 안내 글(없으면 nil), 외곽선을 켤지.
function LureHold:Step(dt, armed, aimed, holding)
	if self._shown > 0 then
		self._shown -= dt
		if self._shown > 0 then return if aimed then LureData.DoneText else nil, false end
	end
	if self.Done or not armed or not aimed then
		self._held = 0
		return nil, false
	end
	self._held = if holding then self._held + dt else 0
	if self._held >= LureData.HoldSeconds then
		self.Done = true
		self._shown = LureData.DoneSeconds
		return LureData.DoneText, false
	end
	if self._held > 0 then return ("%s%d%%"):format(LureData.HoldingText, math.round(self._held / LureData.HoldSeconds * 100)), true end
	return LureData.HoldText, true
end

return LureHold
