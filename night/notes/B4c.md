# B4c 조사 메모 — 120008 급습 뒤 모형이 x≈-83에 남는 것 (2026-12-10, v148, 코드 수정 없음)

## 결론
**버그 아님. 유니티와 같다.** B5r에서 x≈-83에 「남은」 것은 복도 끝 모형(`hall.figure`)이 아니라 급습 대역(조우 120008 id로 따로 세운 `mob.dummy.stand`)이다.
이 대역은 사라진 뒤 투명해진 채 남아 있다가 조우 Result 때 지워진다. 유니티도 `Vanish()`(렌더러·충돌체 끔) 뒤 같은 대역을 `Cleanup`에서 `Destroy`한다.

## 유니티 (읽은 곳)
- `HallFigure.cs:119~139` — 급습 대역이 Staged/Presented면 `_rushedTonight = true` → `want = false` → `Remove()`(복도 끝 모형 `Destroy`). 그 밤에는 다시 세우지 않음(재시작이면 다시, 208).
- `DirectionStage.cs:690·695~715` — 급습 대역은 `SpawnAt`로 새로 세움(HallFigure 모형을 빌리지 않음) → `MannequinRush.Begin`.
- `MannequinRush.cs:302~364·415~421` — 뚫음/스침 뒤 `Coast` 최대 `ThroughDistance` 7m(또는 0.25초 뒤 등 뒤·화면 밖, 1.5초) → `Vanish()` = 렌더러·충돌체만 끔. 오브젝트는 남음.
- `DirectionStage.cs:2127~2151` — 조우 정리 때 `HallFigure.Owns`가 아니고 UnseenDespawn·Walker·Exit도 아니므로 `Destroy(go)`.

## Roblox (읽은 곳)
- 서버 `DirectionService.sampleHall`(452~483) — `st.presented/staged[120008]`이면 `hallRushed` → `removeHall`(클라 `clear hall.figure`). 유니티와 같음.
- 서버 `DirectionService`(729~732) — `borrow`는 120007만. 120008은 `spawn`으로 따로 세움 → `rush` 전송(964~966).
- 클라 `MannequinRush.luau` `coast`(211~225)·`vanish`(129~138) — 같은 조건으로 BasePart `Transparency = 1`·BillboardGui 끔. 몸은 처음부터 CanCollide·CanQuery 꺼짐(`buildStandIn` 148) → 충돌체 끄기와 같은 효과.
- 클라 `DirectionController.clear`(72~100) — 120008은 borrowed가 아니고 `UnseenDespawn`도 없으므로 `m:Destroy()`.

## Play 실측 (2026-12-10, v148, 새 Play·RunAllTests 뒤)
`night 5` → `enc "120008"` → 루트 (-90,8,62) 고정, 카메라 -X로 봄(Present → Confront 16s) → 3.2초에 카메라 +X로 돌림.

| 시각(s) | `mob.dummy.stand` 모델 |
|---|---|
| 0.0 | (-115,8,62) 불투명 1개 (급습 대역. 복도 끝 모형은 이미 거둠) |
| 4.0~4.7 | 「시야에서 벗어남 — 달려옴」 → x -110→-90 |
| 4.8 | (-80,8,65) **Transparency 1** (vanish) |
| 17.8 | 없음 — 서버 「WindowClose/Result 120008」(00:06) → clear에서 Destroy |

복도 끝 모형은 Result 뒤에도 다시 서지 않음(`hallRushed`). 클라 오류 0.

## 차이·고칠 곳 후보
- 없음(동작 같음). 사소한 차이 2개는 고치지 않아도 됨:
  - 유니티 `Vanish`는 충돌체를 끄고, Roblox는 대역 몸이 처음부터 충돌 없음 → 결과 같음.
  - 투명해진 대역이 남아 있는 동안 Explorer·`GetDescendants`로는 보임 → 검증할 때 위치 말고 `Transparency`를 함께 볼 것.
- B4a·B4b 관찰(붙잡힘 순간 모형·창밖 얼굴이 사라짐 / 결과 뒤 남은 시체가 밤이 닫혀도 `restart`까지 남음)은 이번 범위 밖이라 보지 않음. 볼 곳: 유니티 `DirectionStage`의 `_lingering` 정리와 `NightRun` 밤 닫힘(Captured) 때의 Cleanup 호출.
