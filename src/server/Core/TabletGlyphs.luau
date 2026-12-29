-- 태블릿 글자 깨짐을 언제 몇 글자 낼지(유니티 TabletGlyphGlitch의 시각·개수). 신뢰 구간 1부터, 신뢰가 오를수록 잦고 많다.
-- 표시 연출일 뿐이라 판정과 글은 건드리지 않는다. 글자를 바꾸고 되돌리는 것은 클라 TabletController가 한다(신뢰 값은 보내지 않는다).
local Shared = game:GetService("ReplicatedStorage").Shared
local Bands = require(Shared.Core.Bands)
local TabletData = require(Shared.TabletData)

local TabletGlyphs = {}
TabletGlyphs.__index = TabletGlyphs

-- random(): 0 이상 1 미만.
function TabletGlyphs.new(random)
	return setmetatable({ _random = random, _wait = nil }, TabletGlyphs)
end

-- 그 신뢰 값에서의 글자 수와 간격(초) 범위. 구간 0이면 nil.
function TabletGlyphs.Plan(trust)
	local band = Bands.OfTrust(trust)
	local row = TabletData.Glyph.Bands[band]
	if row == nil then return nil end
	local lower = Bands.TrustLowerBound(band)
	local upper = if band == Bands.Count - 1 then Bands.Max else Bands.TrustLowerBound(band + 1)
	local k = math.clamp((trust - lower) / math.max(1, upper - lower), 0, 1)
	local from, to = row.From, row.To
	return math.floor(from.Count + (to.Count - from.Count) * k + 0.5), from.Min + (to.Min - from.Min) * k, from.Max + (to.Max - from.Max) * k
end

-- 이번에 깨질 글자 수(없으면 nil). live: 밤이 열려 있고 붙잡히지 않음.
function TabletGlyphs:Tick(dt, trust, live)
	local count, min, max
	if live then count, min, max = TabletGlyphs.Plan(trust) end
	if count == nil then
		self._wait = nil
		return nil
	end
	local due = false
	if self._wait then
		self._wait -= dt
		if self._wait > 0 then return nil end
		due = true
	end
	self._wait = min + (max - min) * self._random()
	return if due then count else nil
end

return TabletGlyphs
