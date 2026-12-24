-- 하루 결산 표시(유니티 DaySummary 중 순수 부분).
local DaySummary = {}

-- 게임 분 → "H:MM"(하루가 넘으면 24시간으로 감는다). 음수는 "--:--".
function DaySummary.FormatMinutes(m)
	if m < 0 then return "--:--" end
	local mm = m % 1440
	return string.format("%d:%02d", mm // 60, mm % 60)
end

-- 근무일지 줄의 표시(유니티 DutyLogEntry.Mark): 어긴 줄만. 「불가피」가 「지시를 따름」보다 앞선다. 표시가 없으면 "".
function DaySummary.MarkOf(entry)
	if entry.Verdict ~= "Violated" then return "" end
	if entry.Unavoidable then return "불가피" end
	return if entry.Instructed then "지시를 따름" else ""
end

-- 태블릿 글(유니티 TMP 서식) → Roblox RichText. 글자는 이스케이프하고 색 태그(검은 줄)만 <font>로 바꾼다.
function DaySummary.RichText(s)
	local t = s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	return (t:gsub("&lt;color=(#%x+)&gt;(.-)&lt;/color&gt;", '<font color="%1">%2</font>'))
end

return table.freeze(DaySummary)
