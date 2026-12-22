-- 역설·변조 문구표(유니티 Paradox/ParadoxCatalog.cs). 값은 CoreData.Paradox(유니티 덤프 — DT Rule_Table 역설 칸)에서 만든다.
-- 「없음」인 칸은 nil. Excluded_From_Paradox(T4·K4·G1·G3·H5)는 표에 줄이 없다. Roblox는 한국어만이라 Loc(ShownMessage·ShownVariant)은 옮기지 않았다.
-- K2(110030) 문자의 {0}은 그날의 빈 방 채널(ParadoxPlan.EmptyRoomChannel)로 채운다(X3).
-- Core 순수 모듈 — 월드를 참조하지 않는다.
local CoreData = require(script.Parent.CoreData)
local Vocabulary = require(script.Parent.Vocabulary)
local ProgramCatalog = require(script.Parent.ProgramCatalog)
local F32 = require(script.Parent.F32)

local P = CoreData.Paradox
local Space = Vocabulary.SpaceId

local ParadoxCatalog = {
	-- 안전한 읽기 패턴(유니티 SafeReadPattern). 눈으로만 · 멈춰서 · CCTV로.
	SafeReadPattern = table.freeze({None = "None", EyesOnly = "EyesOnly", StandStill = "StandStill", Cctv = "Cctv"}),
	BlackedColor = P.BlackedColor, -- 검은 막대 색(먹색)
	FirstParadoxDay = P.FirstParadoxDay, -- 유니티 ProgramCatalog.FirstParadoxDay(고정 편성 첫 역설 날)
}

local function orNil(s) return if s == "" then nil else s end

local byId, all = {}, {}
for _, r in P.Entries do
	local message = orNil(r.Message)
	local variant = orNil(r.Variant)
	local e = table.freeze({
		RuleId = r.Rule,
		Message = message, -- 역설 문자
		Pattern = if message == nil then "None" else r.Pattern,
		Cue = orNil(r.Cue), -- 방아쇠 단서 ID
		Target = orNil(r.Target), -- 「눈으로만」이 바라볼 대상 ID
		CctvSpace = Space[r.CctvSpace], -- 「CCTV로」가 볼 공간(대개 수칙의 공간, K3은 복도)
		Variant = variant, -- 변조본(붕괴형)
		HasMessage = message ~= nil,
		HasVariant = variant ~= nil,
	})
	byId[e.RuleId] = e
	table.insert(all, e)
end
ParadoxCatalog.All = table.freeze(all)

-- 그 수칙의 줄. 표에 없으면 nil.
function ParadoxCatalog.Find(ruleId)
	return if ruleId ~= nil then byId[ruleId] else nil
end

-- 미세 변조(신뢰 구간 3) — 끝의 「.」 앞에 「?」를 넣는다(「…마십시오.」 → 「…마십시오?.」).
function ParadoxCatalog.Subtle(original)
	if original == nil or original == "" then return original end
	local t = string.match(original, "^(.-)%s*$")
	local body = string.match(t, "^(.*)%.$")
	if body ~= nil then return body .. "?." end
	return t .. "?"
end

-- 검게 지운 줄(신뢰 구간 4) — 원문 길이(유니티 string.Length, 한글은 글자 수)에 맞춘 먹색 막대.
-- 유니티 (int)(Length * float 배율)을 float32로 흉내 낸다.
function ParadoxCatalog.Blacked(original)
	local n = 12
	if original ~= nil and original ~= "" then
		local len = utf8.len(original) or #original
		n = math.max(P.BlackedMinCells, math.floor(F32.r(len * F32.r(P.BlackedScale))))
	end
	return "<color=" .. P.BlackedColor .. ">" .. string.rep("█", n) .. "</color>"
end

-- 채널 번호(0~4)의 공간. 모르면 None. (유니티 ParadoxRun.SpaceOfChannel — X3 ParadoxRun도 이것을 쓴다)
function ParadoxCatalog.SpaceOfChannel(channel)
	local name = P.ChannelSpaces[channel + 1]
	return if name ~= nil and channel >= 0 then Space[name] else Space.None
end

-- 그 수칙의 역설이 드러내는 공간(「CCTV로」는 채널 공간, K2는 그날 빈 방 채널의 공간). (유니티 ParadoxRun.SpaceOf)
function ParadoxCatalog.SpaceOf(ruleId, emptyRoomChannel)
	if ruleId == "110030" then return ParadoxCatalog.SpaceOfChannel(emptyRoomChannel or -1) end
	local e = byId[ruleId]
	if e ~= nil and e.Pattern == "Cctv" then return Vocabulary.Canonical(e.CctvSpace) end
	local def = ProgramCatalog.Rule(ruleId)
	return if def ~= nil then Vocabulary.Canonical(def.Space) else Space.None
end

return table.freeze(ParadoxCatalog)
