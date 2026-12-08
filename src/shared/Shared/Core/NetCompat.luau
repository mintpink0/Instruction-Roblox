-- .NET 호환 도구. 유니티 편성기가 쓰는 두 가지를 그대로 옮긴다.
--  1) System.Random(seed): 옛 Knuth 감산 난수(Net5CompatSeedImpl). 같은 시드면 유니티와 같은 수열이 나온다.
--  2) List<T>.Sort(Comparison): 16개 이하 배열의 경로. 2개 = 교환, 3개 = 정렬 네트워크(안정적이지 않다), 4~16개 = 삽입 정렬.
-- 둘 다 InspectionTests의 편성 골든(시드 40개)이 유니티와 같은 결과인지 지킨다.
local MBIG = 2147483647
local MSEED = 161803398

-- C# int 뺄셈: 32비트를 넘으면 반대편으로 돌아간다. Luau 숫자는 돌지 않아 직접 맞춘다(없으면 큰 시드에서 범위 밖 값이 나온다).
local function sub32(x, y)
	local v = x - y
	if v > MBIG then v -= 4294967296 elseif v < -2147483648 then v += 4294967296 end
	return v
end

local NetRandom = {}
NetRandom.__index = NetRandom

-- seed: int32. SeedArray[k]는 a[k + 1].
function NetRandom.new(seed)
	local a = table.create(56, 0)
	local subtraction = if seed == -2147483648 then MBIG else math.abs(seed)
	local mj = MSEED - subtraction
	a[55 + 1] = mj
	local mk = 1
	for i = 1, 54 do
		local ii = (21 * i) % 55
		a[ii + 1] = mk
		mk = mj - mk
		if mk < 0 then mk += MBIG end
		mj = a[ii + 1]
	end
	for _ = 1, 4 do
		for i = 1, 55 do
			a[i + 1] = sub32(a[i + 1], a[1 + (i + 30) % 55 + 1])
			if a[i + 1] < 0 then a[i + 1] += MBIG end
		end
	end
	return setmetatable({_a = a, _inext = 0, _inextp = 21}, NetRandom)
end

local function internalSample(self)
	local a = self._a
	local inext, inextp = self._inext + 1, self._inextp + 1
	if inext >= 56 then inext = 1 end
	if inextp >= 56 then inextp = 1 end
	local r = sub32(a[inext + 1], a[inextp + 1])
	if r == MBIG then r -= 1 end
	if r < 0 then r += MBIG end
	a[inext + 1] = r
	self._inext, self._inextp = inext, inextp
	return r
end

-- Random.Next(maxValue): 0 이상 maxValue 미만의 정수. (int)(Sample() * maxValue).
function NetRandom:Next(maxValue)
	return math.floor(internalSample(self) * (1.0 / MBIG) * maxValue)
end

-- Random.NextDouble(): 0 이상 1 미만.
function NetRandom:NextDouble()
	return internalSample(self) * (1.0 / MBIG)
end

-- List<T>.Sort(Comparison<T>)의 작은 배열 경로. list는 1부터, cmp(x, y)는 음수·0·양수.
local function sortSmall(list, cmp)
	local n = #list
	assert(n <= 16, "NetCompat.SortSmall은 16개 이하만 안다")
	local function swapIfGreater(i, j)
		if cmp(list[i], list[j]) > 0 then
			list[i], list[j] = list[j], list[i]
		end
	end
	if n < 2 then
		return
	elseif n == 2 then
		swapIfGreater(1, 2)
	elseif n == 3 then
		swapIfGreater(1, 2)
		swapIfGreater(1, 3)
		swapIfGreater(2, 3)
	else
		for i = 1, n - 1 do
			local t = list[i + 1]
			local j = i
			while j >= 1 and cmp(t, list[j]) < 0 do
				list[j + 1] = list[j]
				j -= 1
			end
			list[j + 1] = t
		end
	end
end

return table.freeze({NetRandom = NetRandom, SortSmall = sortSmall})
