# B4o 플레이스에 남은 중복·임시 인스턴스 (2026-12-24)

복사본(82882057791080, v25) 편집 모드에서 읽기만 했다. 지우거나 고친 것은 없다. 메인은 열지 않았다.

## 1. 결론
- 지워도 되는 것이 분명한 것은 `ServerStorage.InspectionTests` 하나다. 옛 사본이고 부르는 곳이 없다.
- 출처 기록이 없는 `ServerStorage` 폴더·모델이 5개 있다. 게임과 도구가 이름으로 부르지 않지만, 맵을 다시 세울 때 쓸 원본일 수 있어 사용자가 정한다.
- 시험용 Script·RemoteEvent와 `DevLight` 흔적은 본 범위에 없다.

## 2. `InspectionTests` 두 개 비교

| | `ServerStorage.InspectionTests` | `ServerStorage.DevTools.InspectionTests` |
|---|---|---|
| `Source` 길이 | 25,901 | 34,771 |
| 줄 수 | 533 | 729 |
| 한쪽에만 있는 줄(내용 기준) | 4 | 158 |

- 바깥 것에는 순차 지시기(`InspectionDispatcher`) 시험과 큰 시드 난수 시험이 없다. 바깥 것에만 있는 4줄도 머리말, 절 번호, 모듈 목록, 묶음 목록의 옛 형태다. 따라서 옛 버전으로 본다.
- `src`에서 이름으로 부르는 곳은 `RunAllTests`와 `RbxCheck`이고, 둘 다 `DevTools` 안에서 찾는다.
- 바깥 것은 9행에서 `script.Parent.CoreGolden`을 부르는데 `ServerStorage` 바로 아래에는 `CoreGolden`이 없다. 코드상 지금 자리에서는 `require`해도 실패한다(돌려 보지는 않음).
- Rojo는 `DevTools`만 관리하므로 바깥 것은 갱신되지도, 저절로 지워지지도 않는다. 언제 어떻게 생겼는지는 미확인이다.
- `PlaceManifest`는 스크립트를 빼고 적으므로 이 사본은 매니페스트에 나오지 않는다.

## 3. 사용자가 고를 것

「맵과 겹침」은 그 묶음의 서로 다른 MeshId 가운데 지금 `Workspace`에서도 쓰는 수다. 「여기만」은 맵에도 다른 묶음에도 없는 수다.

| 경로 | 종류 | 인스턴스 | MeshId / 맵과 겹침 / 여기만 | 출처 | 지워도 되는지 |
|---|---|---|---|---|---|
| `ServerStorage.InspectionTests` | ModuleScript | 1 | - | 없음 | **된다.** 2절 |
| `ServerStorage.RobloxTest_Map_v1_backup` | Model | 2,874 | 367 / 331 / 0 | 기록 없음(이름은 첫 맵의 백업) | 될 것으로 본다. 부르는 코드가 없고 메시는 모두 다른 곳에도 있다. 다만 첫 맵의 배치는 여기에만 남아 있을 수 있다 |
| `ServerStorage.RobloxTest_Templates` | Folder | 1,155 | 368 / 331 / 1 | 기록 없음 | 사용자 판단. 여기만 있는 메시는 `P000_StudentDeskB_StudentDeskB_LOD0` |
| `ServerStorage.RobloxTest_Templates_v2` | Folder | 1,630 | 510 / 499 / 0 | 기록 없음 | 사용자 판단. 옛 책 메시가 백업 폴더와 여기에 있다 |
| `ServerStorage.RobloxTest_Templates_v3d` | Folder | 508 | 163 / 158 / 0 | 기록 없음 | 사용자 판단 |
| `ServerStorage.RobloxTest_Templates_v4r` | Folder | 479 | 162 / 162 / 0 | 기록 없음 | 사용자 판단. 메시는 모두 맵에도 있다 |

- 「기록 없음」은 `default.project.json`·`PlaceSteps`·이관 장부에 없고, `docs`에서도 매니페스트 목록에만 나온다는 뜻이다.
- 뒤의 5개를 이름으로 부르는 코드는 `src`와 유니티 저장소 `Builds/RobloxTest/tools`에서 찾지 못했다. 맵 파트는 MeshId로 메시를 불러오므로 폴더를 지워도 맵은 그대로일 것으로 본다(지워 보지 않음).
- 5개를 합치면 인스턴스 6,646개다. `ServerStorage`는 클라이언트로 복제되지 않는다. 지웠을 때 파일 크기나 서버 메모리가 얼마나 주는지는 재지 않았다.

## 4. 남겨 둘 것

| 경로 | 근거 |
|---|---|
| `ServerStorage.RobloxTest_Templates_fix2` | `RbxCheck` 228행이 있는지 검사한다(없으면 구조 누락). 통메시 문 복구용이고 여기만 있는 메시가 20개다 |
| `ServerStorage.RobloxTest_fix2_replaced_backup` | `RbxCheck` 61행이 옛 책 메시 검사에 쓴다(없으면 경고가 뜨고 검사를 건너뜀) |
| `ServerStorage.RobloxTest_Templates_fix3`·`_gym` | 명세 3절에 에셋 ID와 함께 적혀 있다. 부르는 코드는 없고 메시는 모두 맵에도 있다 |
| `ServerStorage.DevTools` | Rojo(`src/tests`). 모듈 18개의 이름이 파일과 같다 |
| `ReplicatedStorage.StandInModels` | 이관 장부 3절(v23). 모델 8개 |
| `ReplicatedStorage.Shared` | Rojo. 스크립트 38개의 이름이 파일과 같다. `Remotes` 안의 15개와 `ClockInState`는 `PlaceSteps`에 있다 |
| `ServerScriptService`의 `Main`·`Services`·`Core` | Rojo. 모듈 이름이 파일과 같다(`Services` 15, `Core` 36) |
| `Workspace.RobloxTest_Map` | 맵. 묶음 22개가 매니페스트와 같다 |
| `Workspace.RespawnRoom` | 이관 장부 3절. 하나뿐인 `SpawnLocation`이 안에 있다 |
| `Workspace.Baseplate` | 진행과정 정리에 맵을 이 판의 가운데로 옮긴 기록이 있다. 윗면 y -20, 충돌 켬. V3a에서 맵 아래로 떨어진 캐릭터를 받은 판이라 지우면 끝없이 떨어질 수 있다 |
| `Lighting`의 `Sky`·`SunRays`·`Bloom`·`DepthOfField`·`Atmosphere` | 매니페스트에 있다. `SunRays`·`Bloom`·`Atmosphere`는 `DevLight`가 껐다 켜는 대상으로 로그에도 있다 |
| `Workspace.Camera`·`Terrain` | 엔진 기본 |

## 5. 임시 흔적 검사
- `Workspace` 아래 전체에 스크립트와 `RemoteEvent`가 없다.
- `ServerStorage`·`ReplicatedStorage`·`ServerScriptService` 바로 아래에 Script·RemoteEvent 사본이 없다(`Main`과 2절의 모듈 제외).
- `Lighting`과 그 자식에 `DevLight_On`·`DevLight_orig*` 속성이 없다. `Lighting`에 있는 속성 2개는 `RBX_`로 시작한다.
- 지금 뜬 `PlaceManifest`가 `docs/place_manifest_copy.txt`의 42줄과 모두 같다.

## 6. 지우기로 하면
1. 사용자가 고른 것만 편집 모드에서 지운다. 되돌릴 버전은 v25다.
2. `rbx_check`와 `RunAllTests`를 돌리고 저장한 뒤 `place_manifest_copy.txt`를 다시 뜬다.
3. 메인에도 같은 것이 있는지는 미확인이다. 병합하는 날 이관 장부 2절 순서로 확인한다. 바깥 `InspectionTests`는 매니페스트에 안 나오므로 이름으로 따로 찾는다.
