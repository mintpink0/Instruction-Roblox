# 불변 조건 검사 스크립트 (rbx_check)

작업 뒤 "항상 참이어야 하는 것"을 한 번에 확인하는 스크립트. **Edit 모드에서 읽기만 하고 아무것도 바꾸지 않는다.** 출력은 첫 줄 요약 + 문제 줄만.

**스크립트 원본은 Roblox 프로젝트의 `G:\Instruction-Roblox\Instruction-Roblox\src\tests\RbxCheck.luau`다**(Rojo로 Studio `ServerStorage.DevTools.RbxCheck`에 동기화). 이 문서에는 더 이상 스크립트 본문을 두지 않는다(2026-12-03). 예전 본문은 P1~P3-1 검사(Core·센서·점검)가 빠져 낡았기 때문이다. 기대값은 파일 위쪽 `EXPECT` 표에 있다.

## 언제 돌리나
- 맵이나 시스템을 고친 뒤, `save_place` 전에 (작업 → rbx_check → 저장 → 변경 기록 한 줄)
- 새 세션 시작할 때 현재 상태 확인용
- 실패가 나오면 고치고 다시 돌린다. 경고는 의도한 변경이면 `EXPECT`를 고친다.

## 실행 (매번, 짧은 호출 한 번)
```lua
local m = game.ServerStorage.DevTools.RbxCheck:Clone(); m.Parent = game.ServerStorage.DevTools
local ok, r = pcall(require(m)); m:Destroy(); return r
```
복제해서 require하는 이유: require는 결과를 캐시하므로, 스크립트를 고친 뒤에도 새 내용으로 돌리기 위해. (Studio MCP `execute_luau`에는 `datamodel_type`과 `studio_id`가 필요하다.)

## 검사 항목 (맵·구조: 2026-11-20 작성분)
| # | 항목 | 기준 | 나왔던 버그 |
|---|---|---|---|
| 1 | 좌표 기준 | `RobloxTest_Map.OffsetFromExportCoords` = (77, 0, -103) | 맵 중앙 이동 |
| 2 | 맵 파트 상태 | 전부 Anchored, Y > -50 | — |
| 2 | 옛 책 메시 | 백업 폴더와 같은 MeshId를 쓰는 파트 없음 | reduce로 책 UV 깨짐 |
| 3 | 출입구 벽 | 이름에 `Doorway`가 들어간 MeshPart 45개 모두 PreciseConvexDecomposition | 출입구가 충돌로 막힘 |
| 4 | 움직이는 조각 | Hinge 75 / Slide 8, 속성(`ClosedCFrame`, `OrigParent`, `Pivot`·`Axis`·`Angle` 또는 `Move`), 닫힘 위치 오차 0.05 이내, CanCollide 켬, Openables 안에 있음 | 문 누락, 문 위치 |
| 5 | Openables | Model 58개, 태그 `Openable`, 속성 6종, Kind 개수 Storage 32 / Openable 7 / Sealed 19, 모델마다 움직이는 조각 1개 이상 | 문 메타데이터 |
| 6 | Doors 폴더 | 비어 있음 | 문을 Openables로 옮김 |
| 7 | 스폰 | SpawnLocation (-23, 5.46, 45.5) ±1 | 맵 이동 |
| 8 | Interactable | 태그 붙은 것마다 `InteractKind`·`Prompt`·`Range`·`Enabled` | 상호작용 규칙 |
| 9 | 시스템 구조 | Shared, Main, Services, ClientMain, Controllers, HUD, 템플릿 폴더 | 시스템 포팅 구조 |

이름은 `Door` 또는 `DoorService`처럼 접미사가 붙어도 통과.

**그 뒤에 추가된 검사(Core 구조·테스트 로드, 센서, P3-1 점검 구조·InspectionTests, 카탈로그 점검 대상의 씬 존재 경고, P3-2 편성 구조·ProgramTests[편집 모드 require 캐시가 낡으면 경고], P3-3a 수칙 판정 구조·FinalRuleTests[같은 경고]·수칙 기준점의 MapData 존재 경고 등)는 `src\tests\RbxCheck.luau`가 정본이다.** 항목 표가 필요하면 스크립트 위쪽 주석과 `EXPECT`를 본다. 마지막 실행 결과(실패/경고 수)는 `docs\로블록스_맵포팅_변경기록.md`에 있다.

## 고칠 때
- 기대값은 스크립트 위쪽 `EXPECT` 표에만 있다. 의도한 변경이면 거기만 고치고 변경 기록에 한 줄 남긴다.
- 새 버그가 나오면 원인을 검사 한 줄로 만들어 스크립트에 추가한다(스크립트는 로컬 `src\tests\`에서만 고친다). 같은 버그가 다시 생기지 않게 막는 게 목적이다.
- 아직 없는 검사: 손전등·배터리 동작(플레이 모드 필요), 책 텍스처 외 메시 품질.
