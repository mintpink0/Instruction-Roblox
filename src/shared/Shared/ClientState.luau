--[[
	ClientState — 클라이언트 쪽 공용 상태(컨트롤러끼리 공유). 클라이언트에서만 require.

	Caught           붙잡힘(사망 연출) — 이동·시점·상호작용 막음
	Paused           Roblox 메뉴(Esc) 열림 — 시점·상호작용 막음
	TabletZoomed     태블릿을 읽는 중(확대의 목표값, 유니티 TabletZoom.Reading) — 근무 지시 물건만 막음(InteractionController), 응시 기준점·G4 판정
	TabletZoomAmount 0~1, 확대 진행도 — 이동 속도를 TabletZoomSpeed로 보간. 둘 다 TabletController가 쓴다
	TabletIntro      1일차 태블릿 안내를 아직 거두지 않음 — 책상 손전등·배터리의 외곽선·줍기·알림을 가림. TabletIntro가 쓴다
	Cutscene         주요 연출 중 — 태블릿 확대 불가·내림 · 이동·시점 막음 (연출 쪽에서 켠다: ViolationScare)
	DocumentOpen     문서(계약서·근무 일지) 화면 열림 — 마우스 커서 풀림 · 이동·시점·상호작용 막음 (ContractController·ResultController)
	DayIntro         일차 소개 화면이 덮고 있음 — 상호작용 막음(이동·시점은 함께 켜는 Cutscene이 막는다). ResultController가 쓴다
	ControlsHeld     5일차 피날레의 강제 복귀 컷 — 이동·시점만 막음(태블릿은 그대로). FinaleController가 쓴다
]]

local changed = Instance.new("BindableEvent")

local state = {
	Caught = false,
	Paused = false,
	TabletZoomed = false,
	TabletZoomAmount = 0,
	TabletIntro = false,
	Cutscene = false,
	DocumentOpen = false,
	DayIntro = false,
	ControlsHeld = false,
}

local ClientState = {}
ClientState.Changed = changed.Event -- (key, value)

function ClientState.Get(key)
	return state[key]
end

function ClientState.Set(key, value)
	if state[key] == value then
		return
	end
	state[key] = value
	changed:Fire(key, value)
end

function ClientState.InteractionBlocked()
	return state.Caught or state.Paused or state.DocumentOpen or state.DayIntro
end

return ClientState
