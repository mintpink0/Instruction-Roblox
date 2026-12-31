--[[
	RunAllTests — 단위 테스트 전체를 Play 서버에서 돌린다(Play마다 모듈을 새로 불러오므로 Studio 재시작이 필요 없다).
	실행(Play 서버, execute_luau 두 번):
		require(game.ServerStorage.DevTools.RunAllTests).start()   -- 바로 돌아온다(task.spawn)
		return require(game.ServerStorage.DevTools.RunAllTests).read() -- 끝났으면 요약, 아니면 진행 중
	몇 초 넘게 붙잡으면 「Target is not reachable」이 나서 시작과 읽기를 나눈다. 결과는 _G.RunAllTests에 둔다.
	SensorTests는 문을 연 뒤에 돌리면 문 중심 1건이 실패하므로 맨 앞에 둔다(새 Play에서 돌릴 것).
]]

local SUITES = { "SensorTests", "CoreTests", "InspectionTests", "ProgramTests", "FinalRuleTests", "DutyTests", "TensionTests", "DirectionFxTests", "CampTests", "BodyTests", "ParadoxTests", "BatteryTests", "TabletTests", "CaptureTests", "ResultTests", "AnomalyTests", "DoorReopenTests", "ScienceModelTests", "LibraryDuckTests", "FinaleTests", "LureTests" }

local M = {}

function M.start()
	local state = { done = false, results = {} }
	_G.RunAllTests = state
	task.spawn(function()
		local devTools = game:GetService("ServerStorage"):FindFirstChild("DevTools")
		for _, name in SUITES do
			local mod = devTools and devTools:FindFirstChild(name)
			local line
			if not mod then
				line = { name = name, err = "모듈 없음" }
			else
				local ok, r = pcall(function() return require(mod).run() end)
				if not ok then
					line = { name = name, err = tostring(r) }
				else
					line = { name = name, pass = r.pass, fail = r.fail, first = r.fail > 0 and r.lines and r.lines[2] or nil }
				end
			end
			table.insert(state.results, line)
			task.wait()
		end
		state.done = true
	end)
	return "started"
end

function M.read()
	local state = _G.RunAllTests
	if not state then
		return "시작 안 됨 — start()부터"
	end
	local nFail, parts, detail = 0, {}, {}
	for _, r in state.results do
		if r.err then
			nFail += 1
			table.insert(parts, r.name .. " 오류")
			table.insert(detail, "  " .. r.name .. ": " .. r.err)
		else
			nFail += r.fail
			table.insert(parts, r.name:gsub("Tests$", "") .. " " .. r.pass .. (r.fail > 0 and ("/실패 " .. r.fail) or ""))
			if r.first then table.insert(detail, "  " .. r.name .. ": " .. tostring(r.first)) end
		end
	end
	local head = state.done and string.format("테스트: 실패 %d (%d/%d종)", nFail, #state.results, #SUITES)
		or string.format("진행 중 (%d/%d종)", #state.results, #SUITES)
	return head .. "\n" .. table.concat(parts, " · ") .. (#detail > 0 and ("\n" .. table.concat(detail, "\n")) or "")
end

return M
