---
name: step-end
description: 단계 끝 절차 — rbx_check·테스트 → 저장 확인 → save_place → 저장 상태 기록
disable-model-invocation: true
---

# 단계 끝 (작업 → 검사 → 저장 → 기록)

`docs\로블록스_맵포팅_변경기록.md`(핵심)의 「저장 상태」·「불변조건 검사」를 직전 결과로 삼는다. ID·기대값은 거기서 읽고 이 파일에 적지 않는다.

## 1. 준비
- `list_roblox_studios`로 `studio_id`를 얻는다. 여러 개면 어느 것인지 묻는다. `get_studio_state`로 모드를 확인한다.
- 이번 단계에서 `src\`를 고쳤으면 Rojo 연결을 먼저 확인한다(토큰 규칙 20).

## 2. 검사
`execute_luau`에는 `studio_id`와 `datamodel_type`이 필요하다.

1. **Edit:** rbx_check
   ```lua
   local m = game.ServerStorage.DevTools.RbxCheck:Clone(); m.Parent = game.ServerStorage.DevTools
   local ok, r = pcall(require(m)); m:Destroy(); return r
   ```
2. `start_stop_play`로 Play를 시작한다. **Play 서버(`datamodel_type` = Server):** `CoreTests`·`SensorTests`·`InspectionTests`·`ProgramTests`·`FinalRuleTests`를 `require(game.ServerStorage.DevTools.<이름>).run()`으로 돌리고 이름별 pass/fail과 실패 줄만 반환한다. 편집 모드는 require 캐시가 낡을 수 있어 Play에서 돌린다. `src\tests\`에 테스트가 늘었으면 함께 돌린다.
3. Play를 끝낸다.

직전 결과와 비교해 보고한다. **실패가 있으면 저장하지 않고 멈춘다.**

## 3. 저장
1. DevLight가 꺼져 있는지 확인한다(Lighting 속성 `DevLight_On`). 켜져 있으면 `require(game.ServerStorage.DevTools.DevLight).Off()`.
2. **저장할지 묻는다.** 승인받은 뒤에만 `save_place`.

## 4. 기록 (바뀐 줄만)
- 핵심 변경기록: 「저장 상태」(버전, 저장 안 된 변경)와 마지막 rbx_check 결과 줄.
- 이번 달 로그(분리본이 있으면 최신 분리본)는 **세션 끝에 한 번만** 맨 아래에 원인 한 줄 / 조치 한 줄 / ID·버전을 붙인다. 세션이 끝나는지 모르면 묻는다.
- 저장하지 않았으면 「저장 안 된 변경」에 적는다.
- git은 실행하지 않는다.
