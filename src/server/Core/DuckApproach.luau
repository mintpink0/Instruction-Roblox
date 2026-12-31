-- 도서관 노란 얼굴(120006)의 접근 단계(순수). 정본: LibraryDuck.cs의 상태와 상수(104차). 거리는 m, 시간은 초.
-- 다가옴(Approach) → 3초 비춤이면 코앞까지(Arrive) → 잠깐 섬(Pause) → 달아남(Flee). 안 비춘 채 가까워지거나 나가려 하면 붙잡음(Caught).

local DuckApproach = {}
DuckApproach.__index = DuckApproach

DuckApproach.ApproachSpeed = 1.25 -- 얼굴이 화면 안
DuckApproach.BehindSpeed = 2.1 -- 등지면
DuckApproach.FleeSpeed = 4.6
DuckApproach.SatisfySeconds = 3
DuckApproach.LitGapSeconds = 0.35
DuckApproach.CatchRadius = 1.1
DuckApproach.FaceStopRadius = 0.85
DuckApproach.ArriveMaxSeconds = 6
DuckApproach.FacePauseSeconds = 0.7
DuckApproach.ExitRadius = 2.4
DuckApproach.ExitGraceSeconds = 0.8
local D = DuckApproach
local EPS = 1e-6 -- 0.1초씩 더한 값이 경계에서 한 샘플 밀리지 않게

function DuckApproach.new()
	return setmetatable({ State = "Approach", Lit = 0, Why = nil, _gap = 0, _grace = D.ExitGraceSeconds, _pause = 0 }, DuckApproach)
end

-- 한 걸음. lit = 얼굴이 손전등에 가림 없이 듦, dist = 눈까지(수평), doorDist = 눈에서 문 밖 자리까지(수평).
-- 돌려주는 값 = 이번에 걸을 빠르기(m/s, 0이면 선다). 상태는 State.
function DuckApproach:Step(dt, lit, dist, doorDist, inLibrary, onScreen)
	if self.State == "Approach" then
		if lit then
			self.Lit += dt
			self._gap = 0
		else
			self._gap += dt
			if self._gap > D.LitGapSeconds then
				self.Lit = 0
			end
		end
		if self.Lit >= D.SatisfySeconds - EPS then
			self.State, self._pause = "Arrive", 0
			return D.BehindSpeed
		end
		self._grace -= dt
		local held = self.Lit > 0 -- 비추는 동안은 가까이 와도 잡지 않는다
		if dist <= D.CatchRadius and not held then
			self.State, self.Why = "Caught", "안 비춘 채 코앞"
			return 0
		end
		if self._grace <= EPS and (not inLibrary or doorDist <= D.ExitRadius) then
			self.State, self.Why = "Caught", "도서관을 나가려 함"
			return 0
		end
		if held and dist <= D.FaceStopRadius + 0.3 then
			return 0
		end
		return if onScreen then D.ApproachSpeed else D.BehindSpeed
	elseif self.State == "Arrive" then
		self._pause -= dt
		if dist <= D.FaceStopRadius or self._pause <= -D.ArriveMaxSeconds + EPS then
			self.State, self._pause = "Pause", D.FacePauseSeconds
			return 0
		end
		return D.BehindSpeed
	elseif self.State == "Pause" then
		self._pause -= dt
		if self._pause <= EPS then
			self.State = "Flee"
		end
	end
	return 0
end

return DuckApproach
