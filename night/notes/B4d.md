# B4d 조사 메모 — 110006 자연 응시 안전한 읽기 안 끝남 (2026-12-22, 복사본 v10)

## 결론
코드 버그가 아니라 **X6 확인 절차 문제**다. X6은 `enc 120001`(앉은 소년 BoySeated)로 소년을 세웠는데, 이 조우는 판정 대상을 붙이지 않는다. 실제 편성은 120001을 120002(머리 박는 소년 BoyBang)로 합치고, 120002는 `rule.C2.boy`를 붙인다.

## 대조 (줄 범위)
| 위치 | 내용 |
|---|---|
| 유니티 `Scripts/Direction/Tension/EncounterScripts.cs` 224~231 | 120001: `StandIn="mob.boy"`, **AnchorId 없음** |
| 같은 파일 232~241 | 120002: `AnchorId = FinalCues.BoyTarget`(`rule.C2.boy`), 같은 `StageAnchor` |
| 유니티 `Flow/Direction/DirectionStage.cs` 690·1210~1223 → `StandInFactory.cs` 94~134 | `SpawnAt(..., script.AnchorId)` → `Dress`가 anchorId가 있을 때만 `JudgeTarget`. `Resources/StandIns/mob.boy.prefab`에도 JudgeTarget 없음 → **유니티도 120001에는 C2.boy 대상이 없음** |
| Roblox `CoreData.luau` 1386~1397 / 1416~1427 | 생성 데이터가 유니티와 같음(120001 `AnchorId=""`, 120002 `"rule.C2.boy"`) |
| Roblox `DirectionService.luau` 385~418·431~437 | `spawnStandIn`은 `anchorId ~= ""`일 때만 `SensorService.AddRuntimeTarget` — 유니티 `Dress`와 1:1 |
| Roblox `DirectionService.luau` 891~901 | 120002는 클라 `boyHidden` → `placeMain`(AnchorId 넘김) |
| Roblox `ProgramDirector.luau` 37~39 | `MergedInto(120001) = 120002` — 편성에는 120002만 나옴(X6 로그도 `조우[120003 120011 120002]`) |
| Roblox `ParadoxRun.luau` 141~147 | EyesOnly는 `GazeSample.TargetId == "rule.C2.boy"`만 셈 → 대상 파트가 없으면 진행 0 |
| Roblox `DevService.luau` 232~258 | `enc <id>`는 `DebugForceEncounter(arg)` 그대로 — MergedInto를 거치지 않음 |

## Play 실측 (2026-12-22, 복사본 Play)
- `night 4` → 교실 (-76,10,26)에서 자리 반대(+x)를 봄 → `enc 120002` → 「소년 자리가 시야 밖 — 앉히고 곧장 머리 박기」 → 서버 `JudgeId=rule.C2.boy` 파트 **1개**(Box, OwnerUserId 있음, @-88,7,26).
- `night 4` → `minute 17` → `enc 120002` → 소년 쪽 응시: 「역설 문자 110006 (EyesOnly)」 → 「안전한 읽기 110006 → Classroom 이상 없음」 → 「역설 끝 110006 — 안전한 읽기」 ✅ (같은 응시로 「소년 머리 박기(C2 위반)」도 나옴 — 수칙 110006 DontStare 3초 판정. 기획 내용이라 기록만.)

## 고칠 곳 후보 (사용자 결정 전까지 손대지 않음)
1. 확인 절차: 110006 Play 확인은 `enc 120002`로(문서·인계 메모만 고치면 됨).
2. (선택) `DevService` `enc`에서 `ProgramDirector.MergedInto`를 거쳐 120001 → 120002로 바꾸기 — 유니티 디버그 명령이 어떻게 하는지 먼저 확인 필요.
3. rbx_check 경고 「수칙 기준점이 MapData에 없음: … rule.C2.boy …」는 C2.boy에 한해 오경보 — 런타임 대상(조우 AnchorId)은 MapData에 없는 게 정상. 경고에서 EncounterScripts의 AnchorId·ExtraAnchorId를 빼는 안(나머지 H1.object·C2.legs·S5.figure는 B4f에서 따로 확인).
