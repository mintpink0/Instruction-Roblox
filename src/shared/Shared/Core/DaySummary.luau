-- 하루 결산 표시(유니티 DaySummary 중 순수 부분).
local DaySummary = {}

-- 게임 분 → "H:MM"(하루가 넘으면 24시간으로 감는다). 음수는 "--:--".
function DaySummary.FormatMinutes(m)
	if m < 0 then return "--:--" end
	local mm = m % 1440
	return string.format("%d:%02d", mm // 60, mm % 60)
end

return table.freeze(DaySummary)
