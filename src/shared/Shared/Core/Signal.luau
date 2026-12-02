-- 동기 시그널. 유니티 event(Action)와 같다: 등록 순서대로 부르고, 구독자 하나의 오류가 나머지를 막지 않는다.
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({_h = {}}, Signal)
end

function Signal:Connect(fn)
	local list = self._h
	local h = {fn = fn}
	table.insert(list, h)
	return {
		Disconnect = function()
			local i = table.find(list, h)
			if i then table.remove(list, i) end
		end,
	}
end

function Signal:Fire(...)
	local snap = table.clone(self._h)
	for _, h in snap do
		local ok, err = pcall(h.fn, ...)
		if not ok then warn("[Signal] " .. tostring(err)) end
	end
end

function Signal:Count()
	return #self._h
end

function Signal:Clear()
	table.clear(self._h)
end

return Signal
