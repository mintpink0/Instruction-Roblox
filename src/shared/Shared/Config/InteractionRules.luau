--[[
	InteractionRules — 조준·상호작용 규칙.
	정본(유니티): PlayerInteractor.cs, InteractionHud.cs, InteractionOutline.cs, DutyPickupItem.cs.

	상호작용 대상 표시 방법 (CollectionService 태그 + 속성):
	  태그  "Interactable"  (Model 또는 BasePart에 붙인다. 맞은 조각의 조상 중 처음 태그된 것이 대상)
	  속성  InteractKind : string   서버 핸들러 종류 ("Door", "BatteryPickup" …)
	        Prompt       : string   조준선 아래 안내 (예: "[E] 문 열기", "잠겨 있습니다")
	        Range        : number?  사거리(stud). 없으면 DefaultRange
	        Enabled      : bool?    false면 조준 대상에서 빠짐
]]

local M = 1 / 0.28

return {
	Tag = "Interactable",
	Key = Enum.KeyCode.E,

	DefaultRange = 1.8 * M, -- 문·수납 (≈6.4 stud)
	PickupRange = 2.1 * M, -- 줍기 (≈7.5 stud)
	AimRadius = 0.06 * M, -- 조준 구 반경 (≈0.21 stud). 처음 맞은 것 하나만 대상

	-- 서버 검증 여유(핑·눈/머리 위치 차이)
	ServerRangeSlack = 0.5 * M,
	RequestCooldown = 0.15,

	-- HUD
	CrosshairIdleAlpha = 0.25,
	CrosshairActiveAlpha = 0.95,
	CrosshairFadeSpeed = 10, -- 1/s

	-- 외곽선 (Roblox Highlight)
	OutlineFade = 0.15, -- 초
	OutlineAlpha = 0.85,
	OutlineColor = Color3.fromRGB(255, 255, 255),
}
