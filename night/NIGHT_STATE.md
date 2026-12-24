# 야간 작업 상태 (다음 실행: U1 → F1 → F2 → F3, 2026-12-24 07시 작성)

> night-run.ps1과 Claude가 함께 쓰는 파일이다. 단계 줄의 앞부분 `- [ ] ID `는 형식을 바꾸지 않는다(스크립트가 읽는다).
> 표시: `[ ]` 할 일 · `[x]` 완료(스크립트가 커밋) · `[!]` 막힘(뒤에 사유 1줄)
> 지난 기록: `night/REPORT_2026-12-24_1.md`(E0·BT·R1·M1~M3·B4j~B4l의 결과·결정 기록·스크린샷 전부), `night/REPORT_2026-12-23.md`(그 전). 필요한 것만 Grep으로 찾는다.
> Rojo가 꺼지면 실행기가 단계를 돌리지 않고 기다린다. 단계 중에 Rojo가 꺼진 것을 알면 src를 더 고치지 말고 `[!] Rojo 끊김`으로 막는다.

## 단계
### 올린 몹 모델 확인, 찾은 버그 수정 (사용자 요청 2026-12-24)
> **모델은 이미 올라가 있다.** 사용자가 승인한 GLB 8개를 낮 세션에서 올려, 복사본의 편집 모드 `ReplicatedStorage.StandInModels`에 넣었다(에셋 ID는 「인계 메모」). **아직 저장되지 않은 상태다.** 밤에는 업로드·에셋 삽입을 하지 않는다(설정으로 막혀 있다).
> **순서:** U1이 이 모델들을 저장할지 정하므로 맨 먼저 한다. F1·F2·F3은 서로 상관없고 U1이 막혀도 진행한다. 단, F1·F2에서 저장하기 전에 `StandInModels`가 U1의 결론대로인지 본다.
> **숫자·문구**는 유니티 코드·DT를 따른다. 뼈 움직임(걷기·숨쉬기·고개)은 이번 범위가 아니다.

- [x] U1 올린 몹 모델 확인과 저장 — `night/notes/M2.md` 「실제 모델로 볼 것」. ① 편집 모드 검사: 모델 8개의 이름·Bone 수·MeshPart 수·크기를 `export/mob__manifest.json`과 `StandInModelInfo`에 대조하고, 스크립트가 섞여 있지 않은지 본다 ② Play에서 대역마다(나눠 쓰는 이름 포함) 세워 본다: 앞쪽 방향, 발·천장 높이, 메시끼리 어긋남, 나무가 커질 때 뼈와 메시가 같이 커지는지, 숨김, 새 밤의 정리, 「크기가 GLB와 다름」 경고 ③ 소녀 머리카락과 나무 뿌리에 뚫려 보이는 면이 있는지 ④ 시체의 머리 방향은 사진과 유니티 `CorpseDrop.Spawn` 계산을 적기만 한다(뒤집지 않음). 사진은 게임 조명 1~2장, 나머지는 DevLight 켬. 코드 쪽 잘못은 `StandInModel`에서 고친다. 모델 자체가 잘못된 것은 그 모델만 `StandInModels`에서 빼서 상자로 두고(에셋은 남아 있음) 「인스턴스 변경」에 적는다. 검사를 통과하면 저장한다. 결과 표는 `night/notes/U1.md`.
- [x] F1 원거리 힐끗이 숨을 자리 찾기 — 원인·잰 값·고칠 방향은 `night/notes/B4j.md` 「버그」. `src/client/Controllers/DistantGlimpse.luau`의 `flee`·`hiddenFrom`과 트인 거리 계산이 발 높이를 쓰게 한다(`PivotTo`에는 몸 가운데). 유니티 `DistantGlimpse.cs`와 대조한다. 확인: B4j와 같은 자리에서 `enc fake.glimpse`를 10번, 숨을 자리를 찾은 횟수와 사라질 때 가려졌는지를 고치기 전(0/10)과 비교. 가능하면 테스트도 추가.
- [x] F2 소등 중 예비 0개에서 R 안내 — 원인은 `night/notes/B4l.md` 3절. `BatteryRules.SwapRefusal`의 순서를 유니티 `FlashlightPower.cs`(`Update` → `BeginSwap`)와 같게 한다. 같은 원인인 「충전 90% 이상, 예비 0개」도 함께 확인한다. `BatteryTests`에 두 경우를 추가하고 Play에서 실제 R로 확인한다.
- [x] F3 몹 요약 파일의 빠진 항목(Studio·`src` 변경 없음, 저장 안 함) — 유니티 저장소 `Builds/RobloxTest/tools/check_mob_glb.py` 72행은 주석 `# use = …`가 같은 줄의 `ok`·`sizeMB`·`triangles`·`boneCount`를 삼켜 `export/mob__manifest.json`에 이 네 항목이 없다. 주석을 앞줄로 옮기고 같은 인자로 다시 돌린다(파일 순서와 그림은 그대로). 확인: 네 항목이 14개 파일에 모두 있고, 나머지 값이 전과 같고, `M1.md` 표의 삼각형·뼈 수와 맞는지.

## 추가 작업 (본 단계가 다 끝나거나 막힌 뒤, 위에서부터)
- [x] B4m Play 검증(코드 수정·저장 없음): 올린 몹 모델을 실제 조우로 보기 — U1은 대역을 신호로 직접 세웠고, B4j는 시험용 템플릿으로만 쟀다. 새 Play에서 모형 급습(`night 5`, 120008, 세우는 법은 「인계 메모」 B4j)·시체 낙하(120012)·소년 머리 박기(`night 4`, 120002)·현관 나무가 자라며 복도로 나오는 장면(`night 3`, 120011)을 실제로 일으킨다. 모델이 `Body`를 따라 움직이는지, 나무가 자라는 동안 뼈와 메시가 어긋나지 않는지, 사라질 때 MeshPart가 전부 숨는지, 새 밤에 `Workspace.DirectionLocal`에 남는 것이 없는지를 클라 값으로 재서 `night/notes/B4m.md`에 표로 적는다. 사진 최대 6장(DevLight 켬). 두 번 놓친 장면은 「미확인」으로 적고, 버그는 재현 방법과 원인 추정만 적는다.
- [x] B4n 조사 메모(코드·저장본 수정 없음): U1의 거의 검은 사진 원인 — `night/notes/U1.md` 5절, `V1.md`, `V6.md`를 먼저 대조한다. DevLight를 켜지 않은 새 Play에서 U1과 같은 복도 자리를 손전등 끔/켬으로 찍고(바꾼 뒤 12초 넘게 대기), DevLight를 켰다가 `.Off()`한 뒤 다시 같은 짝을 찍어 밝기를 잰다. 매번 클라의 `Lighting` 값·후처리 효과·등 `Enabled`와 `Brightness`·손전등 `SpotLight` 값·fps를 함께 적어, 촬영 순서(`Off()`가 값을 덜 되돌림), 렌더 지연, 실제 게임 밝기 중 어느 쪽인지 좁힌다. 사진 최대 8장. 조명 값은 고치지 말고 `night/notes/B4n.md`에 표와 원인 추정만 적는다. 결론이 안 나면 「미확인」으로 적는다.
- [x] B4o 조사 메모(편집 모드에서 읽기만, 코드·저장본 수정 없음): 플레이스에 남은 중복·임시 인스턴스 — F3이 찾은 `ServerStorage` 바로 아래 `InspectionTests`를 `DevTools` 안의 것과 `Source` 길이·내용으로 비교하고, 이것을 이름이나 경로로 부르는 코드가 있는지 `src`에서 Grep한다. 이어서 `ServerStorage`·`ReplicatedStorage`·`ServerScriptService`·`Workspace`·`Lighting`의 바로 아래 자식을 `default.project.json`·`src/tests/PlaceSteps.luau`·`docs/복사본_메인_이관.md`와 대조해 출처가 없는 것만 추린다(시험용 사본, 임시 Script·RemoteEvent, `DevLight_On` 흔적). 지우지 말고, 사용자가 지울지 고를 수 있게 경로·종류·지워도 되는지 근거를 `night/notes/B4o.md`에 표로 적는다.

## 기준선
- **복사본 v22(2026-12-24, M2 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0. v21과 다른 것은 DirectionFx 112(+42)뿐, 콘솔 오류 0.
- 이번 실행에는 E0이 없다. U1의 검사를 이 줄과 비교한다. 모델이 들어가 달라진 것이 있으면 이유를 적는다.

- **복사본 v23(2026-12-24, U1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0(DirectionFx 119, Battery 376, Paradox 529). F1·F2는 이 줄과 비교한다.
- **복사본 v24(2026-12-24, F1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0(DirectionFx 125, Battery 376), 콘솔 오류 0. F2는 이 줄과 비교한다.
- **복사본 v25(2026-12-24, F2 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(Battery 378, 나머지 확인한 값은 v24와 같음), 콘솔 오류 0. 다음 저장 단계는 이 줄과 비교한다.

## 인계 메모
(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)
- **B4o(2026-12-24) → 사용자 결정:** 지울 후보는 `night/notes/B4o.md` 3절. 바깥 `InspectionTests`는 지워도 되고, 출처 기록이 없는 템플릿·백업 5개는 사용자가 고른다. Studio와 `src`는 바꾸지 않았다(v25 그대로).
- B4o: `RobloxTest_Templates_fix2`와 `RobloxTest_fix2_replaced_backup`은 `RbxCheck`가 쓰므로 지우지 않는다.
- B4o: `PlaceManifest`는 스크립트를 적지 않는다. 떠도는 스크립트 사본은 매니페스트 비교로는 안 잡힌다.
- **B4n(2026-12-24) → B4o:** Studio 저장본과 `src`는 바꾸지 않았다(v25 그대로). Play는 껐고 `Lighting`에 `DevLight` 속성은 없다.
- B4n: 새 Play 초반에는 등과 손전등이 화면에 늦게 나타난다(약 25초에는 검고 51초에는 밝음, 값은 같음). DevLight 없이 찍을 때는 60초 기다린다. 표는 `night/notes/B4n.md`.
- B4n: 편집 모드 `ServerStorage` 바로 아래에는 `DevTools`·`InspectionTests` 말고 `RobloxTest_*` 9개가 있고, `Workspace` 바로 아래에는 `Baseplate`·`RespawnRoom`도 있다. 출처는 확인하지 않았다(B4o에서 볼 것).
- **B4m(2026-12-24) → B4n:** Studio 저장본과 `src`는 바꾸지 않았다. 비교할 기준선은 v25 그대로다. 편집 모드에 임시 인스턴스는 없다.
- B4m: 5일차에 손전등을 켠 채 복도 서쪽 끝을 보면 급습이 저절로 시작한다. 손전등 켬/끔을 비교하는 촬영은 5일차를 피한다.
- B4m: 나무를 복도로 부르려면 `night 3`에서 (-43,7.9,63), yaw 90으로 서서 `enc 120011` 뒤 20~45초 기다린다. 배치 축을 99까지 올린 뒤에는 나오지 않았다(1번). 축은 같은 Play의 새 밤에도 이어진다.
- B4m: 교탁 옆 사람은 교탁에서 7.4m 밖(-93,7.9,29)에 있어야 서 있는 모습이 보인다.
- **F3(2026-12-24) → 다음:** Studio와 `src`는 바꾸지 않았다. 복사본은 v25 그대로이고 비교할 기준선도 v25다.
- F3: `export/mob__manifest.json`에 이제 `ok`·`sizeMB`·`triangles`·`boneCount`가 있다. `boneCount`는 GLB의 값이라 `mob.duck`은 68이다(올린 모델은 67).
- F3: 고친 `check_mob_glb.py`와 요약 파일은 유니티 저장소에 있어 야간 커밋에 들어가지 않는다. 사용자가 그쪽에서 따로 커밋해야 한다.
- F3: 편집 모드 `ServerStorage` 바로 아래에 `InspectionTests`가 하나 더 있다(정상 자리는 `DevTools` 안). 이번 단계에서 만든 것이 아니고 언제 생겼는지는 확인하지 않았다. 지우지 않고 두었다.
- **F2(2026-12-24) → F3:** F3은 유니티 저장소의 파일만 다루므로 F2의 영향이 없다. Studio는 편집 모드이고 v25로 저장돼 있다.
- F2: `BatteryRules.Text.TooFull`은 이제 `%d`가 든 형식 문자열이다. 화면에 쓸 문구는 `SwapRefusal`이 돌려주는 값을 쓴다.
- F2: 실제 R은 `user_keyboard_input` `keyPress` `R`로 된다. 과학실 소등은 `enc 120009` 뒤 약 2.6초에 R이 막혔다.
- **F1(2026-12-24) → F2:** 비교할 기준선은 v24다. `StandInModels`는 8개 그대로다.
- F1: 원거리 힐끗은 이제 `active.feet`(발 자리)로 계산하고 모델에는 `lift`를 더해 넣는다. 콘솔에 `[Glimpse] 사각지대로 …`가 찍히고, 자리가 없으면 `(없음 — 반대쪽)`이 붙는다.
- F1: 숨을 자리가 없을 때(10번 중 3번)는 3초 동안 달아나다 보이는 채로 사라진다. 유니티 코드도 자리가 없으면 이렇게 한다.
- F1: `night/_f1.py`·`night/_f1_docs.py`는 기록용 일회 스크립트다. 삭제가 금지라 남겼다.
- **U1(2026-12-24) → F1·F2:** `StandInModels`에 모델 8개가 모두 있는 것이 정상이다(v23 저장). 저장 전에 개수 8만 보면 된다. 비교할 기준선은 v23이다.
- U1: 손전등과 등이 켜져 있어도 사진이 거의 검게 나왔다(바닥·벽 포함, 5fps, 새 Play에서 약 25초 대기). 원인 미확인. F1은 DevLight를 켜고 찍는다.
- U1: 대역은 서버에서 `Remotes.Direction:FireClient(p,"spawn",{id=,standIn=,cframe=,scale=1})`로 바로 세운다. 공중(y=300)에 임시 바닥을 두면 가림 없이 볼 수 있다. 몸은 `대역.Visual`, 이동은 `PrimaryPart`(Body).
- U1: 콘솔에 `Failed to upload TexturePack`(429)이 뜬다. v22 때는 없던 오류이고 원인은 확인하지 않았다. 오류 수를 볼 때 따로 센다.
- U1: `night/_u1.py`는 기록용 일회 스크립트다. 삭제가 금지라 남겼다.
- **2026-12-24 07시 업로드(사용자 승인):** mob.dummy.stand 103826911740074 · mob.blackman 83172931845678 · mob.boy 139096669305826 · mob.boy.stand 113903742130898 · mob.legs 137986064570012 · mob.duck 116737772837863 · mob.girl 123866222681555 · mob.tree 107169862291205 (전부 Model, Approved, 모델의 `AssetId` 속성에도 있음). `StandInModels`가 비어 있거나 사라졌으면 밤에 다시 불러오지 말고 U1을 `[!] 모델 없음`으로 막는다.
- 2026-12-24: 편집 모드에서 잰 값: 메시만 감싼 크기는 8개 모두 GLB와 0.01% 안에서 같고 스크립트는 없다. **U1에서 고칠 것:** 메시가 여러 개인 `mob.duck`·`mob.girl`·`mob.tree`에는 업로드 때 생긴 투명한 `RootPart`(2×2×1, 프리팹 원점)와 `Motor6D`가 있고, 뼈가 MeshPart가 아니라 `RootPart` 아래에 있다. `StandInModel.Attach`는 모든 BasePart를 `boundsOf`에 넣어 크기·자리·앞 방향(첫 파트)이 틀어진다. 크기와 방향은 MeshPart로만 재고, `RootPart`는 함께 따라다니게 하고(기존 `Motor6D`와 용접이 겹치지 않는지 확인) 숨김에서 투명도가 되살아나지 않는지 본다. `mob.duck`은 끝 뼈 `Pinky3.R` 하나가 업로드에서 빠져 67개다(문제로 보지 않음).
- **B4l(2026-12-24) → 고칠 것:** 소등 중 예비가 0개일 때 R을 누르면 유니티는 「정전 중에는…」 안내를 띄우는데 Roblox는 조용하다. `BatteryRules.SwapRefusal`이 예비를 먼저 보는 탓이다(`night/notes/B4l.md` 3절).
- B4l: 달려오는 발소리(`120004`)의 복도 등 깜빡임은 소리 표가 비어 있는 동안 실제 밤에 나오지 않는다. 소리를 올린 뒤 다시 본다.
- B4l: Dev `restart`는 붙잡힌 뒤에만 재시작한다. 붙잡히지 않은 밤에서 치면 연출도 그대로 남으니, 재시작을 볼 때는 `run:CaptureByEncounter`를 먼저 부른다.
- B4l: `execute_luau`에서 `require`한 모듈 표는 읽기 전용이라 함수를 바꿔 끼울 수 없다. 모듈을 복제해 `Source`를 고친 뒤 `require`하면 된다(Play에서만).
- **B4k(2026-12-24) → 사용자 결정:** 손전등은 한 장 벽도 두 장 벽도 뚫는다. 고를 때 쓸 표는 `night/notes/B4k.md` 3절. 문 구멍 벽·모서리 벽도 앞면만 있는 메시라, 두께 0인 벽만 고치면 빠지는 곳이 생길 수 있다.
- B4k: 닫힌 문이 새는지는 결론을 못 냈다. 다시 잴 때는 문 자리까지 가린 사진을 1장 더 찍어 비교한다.
- B4k → B4l: 원격은 `ReplicatedStorage.Shared.Remotes`에 있다(`ReplicatedStorage.Remotes`가 아님). 2일차로 바로 시작하면 손전등이 있고, 서버에서 `DebugBattery`를 주면 충전된다.
- B4k: 벽이 맞붙었는지는 레이캐스트로 재면 틀린다(모서리 벽의 충돌 모양이 방 안까지 채워져 있음). 편집 모드에서 `AssetService:CreateEditableMeshAsync`로 삼각형을 읽으면 정확하다.
- **B4j(2026-12-24) → 고칠 것:** 원거리 힐끗이 숨을 자리를 못 찾고 늘 플레이어 반대쪽으로 달아난다. `DistantGlimpse.flee`가 `GetPivot()`(몸 가운데)을 발 위치로 쓰는 탓이다. 잰 값과 같이 볼 곳은 `night/notes/B4j.md`.
- B4j: 모형 급습은 5일차에 클라 `Remotes.Direction`의 `rush` 신호가 온 뒤에 눈을 돌려야 달려온다(그 전에 돌리면 그냥 끝남). 손전등을 켜고 (-88,7.9,60)에서 복도 서쪽 끝을 보면 저절로 시작한다.
- B4j: 원거리 힐끗은 12m 넘게 트인 곳에서만 뜬다. (20,7.9,47)에서 `FaceLook` yaw 105로 보면 10번 모두 떴다.
- **M3(2026-12-24) → 움직임 이식:** 표와 단계 제안은 `night/notes/M3.md`. 클립 없이 되는 것은 복도 끝 모형 목 꺾임(`HallFigure`)과 모형 급습 달리기(`MannequinRush`)라 여기부터가 쉽다. 먼저 `StandInModel`에 뼈 찾기·돌리기가 필요하다.
- M3: 옆걸음 소녀(`mob.girl`)는 클립을 옮기지 않으면 자세부터 다르다(손 117°). 몸 전체의 위치 움직임이 스킨 뼈가 아닌 `RedGirl_Skeleton`에 있어 GLB의 뼈에는 없다.
- M3: `FixedMobStare`는 뼈를 돌리지 않는다(시간만 셈). `Wind_Sway_6s`는 꺼진 보조 메시용이라 옮길 필요가 없고, 나무 흔들림은 `mob.tree.loop`이다.
- **M2(2026-12-24) → M3·업로드:** 붙이는 코드는 클라 `StandInModel`(`Attach`·`Fit`·`Vanish`·`SetHidden`), 이름 짝과 상자 중심은 생성 파일 `Shared/StandInModelInfo`. 올린 뒤 할 일은 `night/notes/M2.md`(폴더 `ReplicatedStorage.StandInModels`에 이름만 맞춰 넣으면 붙는다).
- M2: 확인은 파트로 만든 시험용 템플릿으로만 했다. 진짜 올린 모델(뼈·`SurfaceAppearance`)로는 붙여 보지 않았다. 특히 나무처럼 배율이 바뀔 때 `ScaleTo`가 뼈까지 맞게 줄이는지 먼저 본다.
- M2 → M3: 뼈는 `대역 모델.Visual` 아래에 있다. 머리 박기(`BoyHeadBang`)는 아직 몸 전체를 숙이고, 머리 위치도 상자 기준이다.
- **M1(2026-12-24) → M2:** 대역 이름과 파일의 짝은 `export/mob__manifest.json`의 `prefab` → `use`. 여러 대역이 한 모델을 나눠 쓴다: `mob.blackman`(glimpse·finale 포함), `mob.duck`(windowman), `mob.girl`(girl.stand), `mob.legs`(`mob.corpse`도, 유니티 `CorpseDrop.SourceStandIn`). M2에서 이름 짝 표가 필요하다.
- M1: 메시가 여러 개인 모델이 있다(duck 3, girl 2, tree 2). 숨김·색은 MeshPart 전부에 적용해야 한다.
- M1: 원점은 프리팹 원점이다. `mob.boy`는 몸 아래가 0.116m 위, `mob.legs`는 -0.966~0.684m(천장 자리 기준)이라 상자 아랫면에 맞추면 어긋난다.
- M1 → M3: 파일 자세는 프리팹에 놓인 자세이고 클립을 튼 자세가 아니다. 클립 길이는 loop 4~6초, walk 1.17초(실측). `mob.humantree`는 코드에서 불러오는 곳을 찾지 못했다.
- **R1(2026-12-24) → M1:** 1-1·1-3 교실과 사다리 방은 이제 손전등 없이는 거의 검다(화면 평균 2~3). 여기서 모델을 찍을 때는 DevLight나 손전등을 켠다. M1은 유니티 쪽 작업이라 R1의 영향이 없다.
- R1: 교실 등은 클라 `RoomDarkness`가 매 프레임 `Enabled`·색·밝기를 덮어쓴다. 시험으로 등을 켜려면 `Remotes.Direction` `roomTint`{id, room, color, scale}를 보내고 `clear`{id}로 되돌린다. 저장본의 등은 켜진 채 그대로다.
- R1: 교실 전체가 물드는 경로(`onRuleCue`의 110008)는 이어 두었지만 방아쇠 표에 110008이 없어 유니티도 Roblox도 실제 밤에는 오지 않는다. 실제 C4는 등 하나짜리 초록 등이다.
- R1: 변경기록 §4(45행)에 `RoomDarkness`를 적은 줄이 있다. 이번에 고칠 수 있는 범위(§1·§2)가 아니라 그대로 두었다.
- **BT4(2026-12-24) → R1:** 이제 1일차 밤은 손전등이 책상에 있고 0%다. 1일차에서 손전등이 필요한 촬영은 `DutyAction:FireServer("deskFlashlight")` 뒤 서버에서 `DebugBattery`를 주거나, 2일차 이후로 바로 시작한다(새 Play면 100%).
- BT4: 충전량·예비의 원본은 `run.Battery`(FlashlightBattery)이고 Player 속성은 표시용이다. 서버에서 값을 바꾸면 `BatteryService.Sync(player)`를 부른다. `BatterySpare` 속성만 바꾸면 덮어써진다. 살아 있는 밤에만 닳는다.
- BT4: 새 회차 개념이 Roblox에 아직 없다(같은 접속에서 `night 1`을 다시 걸어도 축·전날 칸이 이어짐, 유니티 Dev 일차 이동과 같음). 새 회차를 만들 때 `Battery`·`_batteryYesterday`·`NightStartCharge`도 비운다(유니티 `ResetBattery`).
- BT4: 붙잡힘은 임시 서버 Script에서 `run:CaptureByEncounter(1, "이름")`, 서명은 `NightClock.RelaxStart + 1`분으로 옮긴 뒤 `run:SignCheckpoint()`.
- **BT3(2026-12-24) → BT4:** 책상 물품은 `NightRun.DeskKit`(보통 밤은 nil, Dev `desk` → `DebugPlaceDesk`로만 놓임). 켤 때는 `NightRunBattery:_beginBattery`의 `self.DeskKit = nil`을 `DeskKit.new(self.Day)`로 바꾸고(유니티처럼 `BatteryEnabled`일 때만) `_snapshotParts`에 `BatteryPlan`과 함께 싣는다. BatteryTests의 「보통 1일차는 손전등 있음」도 그때 바뀐다.
- BT3: 화면·서버 판정은 Player 속성 `NoFlashlight`·`DeskFlashlight`·`DeskBatteries`·`BatteriesLeft`를 본다(`DeskStarterService`가 0.1초마다 맞춤). 재시작으로 `DeskKit`이 되돌아오면 모형도 저절로 다시 보인다(코드상, Play 미확인).
- BT3: 빈 손전등 안내는 `BatteryRules.EmptyHint(player)` 하나로 모았고 `EmptyNoneLeft`도 이어 두었다. BT4에 남은 것은 `_batteryYesterday`를 새 회차에 비우는 것, 충전 0% 시작과 이월.
- BT3: 밤 시작 자리에서 바로 책상에 손이 닿는다. `FaceLook`을 두 번 주면 [E]·[R]·좌클릭(`user_mouse_input`)이 실제 입력으로 된다. 충전량은 `DebugBattery`로 0을 준다.
- **BT2(2026-12-24) → BT3:** 새 파일은 Core `NightRunBattery`, 서비스 `BatteryStashService`, `Shared/BatterySpots`, 클라 `BatteryStashController`. 보통 밤에서 이미 켜져 있다(100%·예비 0 시작은 그대로). 책상 물품의 겨눔·외곽선·반짝임은 `BatteryStashController`의 방식(모델에 `DutyAction`·`DutyArg`·`Prompt` 속성, `InteractionController.aim`에서 문보다 먼저)을 따르면 된다.
- BT2: 원격은 새로 만들지 않았다. 줍기는 `Remotes.DutyAction("battery", 칸 ID)`, 표시는 `NightHud "battery"`. `Remotes`는 플레이스에만 있어 새로 만들면 메인 이관 거리가 생긴다.
- BT2: 유니티가 근무 중에만 세우는 물건은 `nightduty_rbx_export.cs` `targets` 모드에서 `HideAndDontSave`로 잠깐 세워 재고 지웠다(씬 dirty 안 됨). 책상 자리도 같은 방법이 된다.
- BT2 → BT4: 주운 칸은 아직 스냅샷에 없다(`_snapshotParts`에 `BatteryPlan` 추가). `EmptyNoneLeft` 문구와 `_batteryYesterday`를 새 회차에 비우는 것도 BT4에서 본다. 남은 것은 `night/notes/BT2.md`.
- BT2: 촬영용 이동은 서버 임시 RemoteEvent + 클라 `FaceLook` 두 번이면 [E]까지 실제 키로 된다. 가림 검사는 `RespectCanCollide = true`로 해야 판정 상자(`JT_*`)에 막히지 않는다.
- **BT1(2026-12-24) → BT2:** 새 모듈은 서버 `Core/BatteryPlan`·`FlashlightBattery`·`DeskKit`(셋 다 `SnapshotKey`·`CaptureState`·`RestoreState`가 있어 `NightSnapshot` 부품으로 바로 실린다). 아직 아무 데서도 부르지 않는다.
- BT1: 칸은 `BatteryPlan.Cache(id, weight, isLocker, starter, space)`(space는 `Vocabulary.SpaceId` 번호)로 만들고 `BatteryPlan.new(day, 전날 Placed, NetCompat.NetRandom.new(seed))` → `Fill(칸 목록)` → `Holds`/`Take`. 난수는 필수 인자다(유니티는 null 허용).
- BT1: 유니티 속성 중 `IsEmpty`·`PocketFull`·`BatteryOnDesk`·`Remaining`은 Luau에서 **메서드**(`:`로 부름)이고, `Charge`·`Spare`·`FlashlightOnDesk`·`BatteryCount`·`Placed`·`Unlocked`는 필드다.
- BT1: 칸 거르기는 `BatteryRules.Upright(upY)`. 실제 충전량·예비는 지금도 `BatteryService`(Player 속성)가 들고 있다 — BT2의 줍기는 `BatteryService.AddSpare`로 넣고, `FlashlightBattery`로 합치는 것은 BT4에서 정한다.
- **E0(2026-12-24) → BT1:** 기준선과 모두 같다. `RunAllTests`는 서버 `start()` → 클라 `task.wait(50)` → 서버 `read()`를 한 응답에 넣으면 한 번에 끝난다.
- E0: `game.PlaceVersion`은 편집·Play 모두 0이라 버전 확인에 못 쓴다. 저장 버전은 `save_place` 결과의 version으로 본다.
- **2026-12-24 조사:** 프리팹 실측 — 몹은 모두 `SkinnedMeshRenderer`. 삼각형/뼈: 검은 남자·피날레 4,920/22 · 모형 4,956/21 · 소년과 다리 8,968/66 · 소녀 9,684/91 · 노란 얼굴(`mob.duck`·`mob.windowman`) 14,844/68 · `mob.humantree` 19,999(메시 8개) · `mob.tree` 38,078(메시 10개, 가장 큰 것 15,072). 재질은 모두 Lit, 블렌드 셰이프 없음.
- **2026-12-24 시험 업로드 성공:** `mob.dummy` → 에셋 `95138188906926`(Model, Approved, 파일 `export/mob_dummy.glb`). 뼈 21개가 `Bone`으로 살아 있고 `Bone.Transform`을 돌리면 메시가 휜다. 크기도 GLB와 같다(3.175×4.389×2.993 stud). 플레이스에는 넣지 않았다. 고정 메시로 돌아갈 필요가 없다.
- 2026-12-24 올린 모델 구조: `Model/mob_dummy/mob_dummy_0`(MeshPart, `SurfaceAppearance`에 색·노멀) 아래에 최상위 뼈(`pelvis`)부터 이어진다. 그 옆에 `AnimationController`와 `InitialPoses` 폴더가 생긴다(쓰지 않으면 지워도 됨). 몸은 **-Z(LookVector)를 본다** — 맵 파트처럼 180° 돌리지 않는다. MeshPart 중심은 상자 중심이라 발바닥 기준점은 따로 맞춰야 한다.
- 2026-12-24: 뼈 이름은 유니티와 같다(`head`·`upper_arm.L` 등). 좌우 축을 뒤집어 내보냈으므로 유니티의 로컬 회전 `(x,y,z,w)`는 `(x,-y,-z,w)`로 옮기고, 위의 180° 차이는 실제 뼈로 다시 확인한다.
- 2026-12-24: 무작위 편성(`BuildRegular`)은 이식 후보가 아니다. 유니티가 `ProgramDirector.FixedSchedule`로 고정 편성만 쓴다.
- B4i: 근무 지시는 임시 서버 Script에서 `run:DebugIssueDuty("130009")`(책)·`("130007")`(1-3 서랍 카드)로 바로 낸다. [E]는 `user_keyboard_input` `keyPress` `E`로 눌린다.
- B4h: 수칙 위반을 볼 때는 `minute 90`으로 판정 구간에 들어간다. 밤 시작 직후에는 신호가 나가도 판정하지 않는다.
- B4h → B4i: 배터리는 Play 서버에서 `player:SetAttribute("DebugBattery", Vector2.new(충전, 예비))`로 채운다. [E]는 클라 `InteractRequest:FireServer(문 모델)`로 대신할 수 있다(실제 키는 아님).
- B4g → B4i: 손전등을 켜거나 끄고 13초 뒤에 찍으니 매번 반영됐다. 배터리는 켠 13초에 8~10%씩 줄었다.
- B4g: 클라에서 `Lighting.Technology`를 읽으면 오류로 그 호출이 멈춘다. `LightingStyle`은 읽힌다.
- **V6(2026-12-23) → V7:** 같은 응답에 이동(`execute_luau`)과 `screen_capture`를 번갈아 넣어도 순서대로 실행된다. 이동 뒤 4초 기다리면 찍혔다.
- V6: 카메라를 고정하고 손전등을 볼 때는 `ShotPin` 안에서 `CurrentCamera.FlashlightHolder.CFrame`도 같이 맞춘다. 켜는 것은 `FlashlightState:FireServer(true)`.
- **V5a(2026-12-23) → V5b:** HUD는 클라에서 `PlayerGui`의 ScreenGui를 모두 `Enabled=false`로 끄면 된다. 캐릭터 이동은 서버에 임시 RemoteEvent를 두고 클라에서 부르면 한 번에 「이동·카메라·대기」가 된다(Play를 끄면 사라짐).
- V5a: (-10,7.9,60)은 벽 사이 빈 공간이라 캐릭터가 맵 아래로 떨어진다. 유니티 `capture_scene_view`는 60초 시간 초과가 났으니 쓰지 않는다.
- V4: `enc auto`는 켬/끔 전환이고 새 밤에도 이어졌다(두 번째 밤에 치니 다시 켜짐) → 친 뒤 답 문구를 확인한다.
- **V3b(2026-12-23) → V4:** `screen_capture`는 부른 뒤 약 1초 뒤 화면을 찍는다. 짧은 순간은 1초 앞서 `execute_luau`를 끝낸다.
- **V3a(2026-12-23) → V3b:** `enc auto`로 자동 연출을 끄고 찍으면 다른 조우가 끼어들지 않는다(다시 치면 켜짐, `night`를 새로 걸면 다시 쳐야 함). 소년은 카메라를 자리 반대로 돌려야 앉고, 앉은 뒤 곧 머리를 박는다.
- V3a: 캐릭터가 책상·잔해 위에 올라서기 쉽다. 교실은 (-87.3,7.9,29.6), 복도는 (-65,7.9,59)이 평평하다. Dev `target inspect.C-3`은 맵 아래로 떨어지니 쓰지 않는다.
- **V2(2026-12-23):** 조준·안내·외곽선은 `ShotPin`이 아니라 캐릭터가 보는 방향을 따른다 → 클라에서 `Character:SetAttribute("FaceLook", Vector3.new(yaw, pitch, 새 번호))`로 돌리고, 카메라 위치를 기준으로 두 번 맞춘다.
- V2: `CanQuery`가 꺼진 맵 파트가 2,060개라 레이·`GetPartBoundsInRadius`에 안 잡힌다. 「맵에 없다」고 판단하기 전에 이름으로 찾는다(V3a·V5에도 해당).
- V2: 캐릭터를 가구에 바짝 세우면 눈높이가 9.3에서 8.6으로 내려간 채 찍힌다. 찍기 전에 카메라 y를 본다.
- V1: 클라에서 등 값을 바꾼 뒤에는 3~6초 기다렸다 찍는다(1.5초로는 모자랄 수 있다). 사진 밝기는 `uv run --with pillow python`으로 잰다.
- V1: `RunAllTests`는 서버 `Main`이 시작 중에 죽어도 통과할 수 있다(실제로 한 번 그랬다) → 콘솔 오류 수도 같이 본다.
- **V0(2026-12-23):** 촬영 절차가 그대로 된다. 순서: 새 Play → 클라 `night` 명령 → 서버 `DevLight.On()`과 `Character:PivotTo` → 클라 `ShotPin` → `screen_capture`(카메라 인자 없이).
- `execute_luau`는 `return a, b`에서 첫 값만 돌려준다 → 문자열 하나로 이어서 반환한다. `RunAllTests`는 `start()` 뒤 45초쯤 기다렸다 `read()`하니 끝나 있었다.
- **빈 화면의 원인(2026-12-23 확인):** 지난 Play 스크린샷이 모두 검었던 것은 DevLight나 조명 때문이 아니라 **Studio 창이 최소화**되어 3D를 그리지 않았기 때문이다(HUD만 찍힌다). 이제 실행기가 단계마다 창을 복원한다. 복원 뒤에는 정상으로 찍혔다.
- **Play 중 `screen_capture`의 카메라 인자는 듣지 않는다**(`CameraController`가 매 프레임 덮어쓴다) → `BindToRenderStep`으로 고정한다. 방법은 `STEP_PROMPT.md` 「스크린샷」.
- Dev 명령은 클라에서 `Remotes.DevCommand:FireServer("night", 4)`처럼 인자를 나눠 보낸다. `enc` 인자는 문자열("120002"). RunAllTests 뒤에는 연출이 안 뜰 수 있으니 촬영은 새 Play에서 `night`부터.
- 소년은 120001이 아니라 120002로 세운다(편성이 합친다). 소년은 (-76,10,26)에서 보이고, 소녀 칸은 (62,10,20)에서 보인다. 노란 얼굴 문은 (38,12,47) 근처 도서관 정문, 창밖 얼굴은 (74,9,62)를 (64,10,61)에서, 시체는 교실 (-80,10,26)에서 -X쪽 (-86,5,24), 현관 나무는 (-21,8,61). (-33,11,61)에서 나무 쪽은 벽 구멍 너머로 보이니 자리를 바꿀 것.
- 대역은 `Workspace.DirectionLocal` 아래, 모델 이름이 대역 모양 이름이다(모형 = `mob.dummy.stand`). 「남아 있는지」는 투명도도 같이 본다. 문 위치는 모델 피벗이 아니라 `ClosedCFrame` 평균.
- 실행 중 상태를 읽거나 축을 올리려면 Play 중 임시 서버 Script(`require(ServerScriptService.Services.NightService).RunOf(p)`). `execute_luau`의 `require`는 별도 사본이다. 끝나면 `Destroy`.
- Bash에서 `$TEMP`·`$(...)`·`cd ... &&`를 쓰면 권한에 막힌 적이 있다 → 경로는 문자 그대로, 명령은 하나씩.

## 결과
(단계마다 3줄: 무엇을 했나 / 테스트·rbx_check / 저장 버전)
- **U1:** 올린 모델 8개를 GLB·이름 13개로 대조하고, 여러 메시 모델의 자리를 틀던 `StandInModel` 계산을 고쳤다. 뺀 모델 없음. 게임 조명 모습은 사진이 검어 확인하지 못했다. 표는 `night/notes/U1.md`.
  - 편집 rbx_check 실패 0/경고 2(같은 2건) · RunAllTests 12종 실패 0(DirectionFx 112 → 119, 나머지 확인). 콘솔 오류는 TexturePack 429 하나.
  - 저장: 복사본 v23.
- **F1:** 원거리 힐끗이 몸 가운데 대신 발 자리로 숨을 곳을 찾게 고쳤다. 같은 자리에서 10번씩: 숨을 자리로 간 것 0 → 7번, 사라질 때 몸·머리가 모두 가려진 것 0 → 7번. 나머지 3번은 자리를 못 찾아 반대쪽으로 달아났다.
  - 편집 rbx_check 실패 0/경고 2(같은 2건) · RunAllTests 12종 실패 0(DirectionFx 119 → 125) · 콘솔 오류 0.
  - 저장: 복사본 v24.
- **F2:** R 거절 순서를 유니티와 같게 고쳤다. Play에서 실제 R로 예비 0개일 때: 충전 95%는 「충분합니다 (95%)」, 소등 중은 「정전 중에는…」, 충전 50%·소등 아님은 조용함. 소등이 끝난 뒤 예비 1개로는 정상으로 갈렸다.
  - 편집 rbx_check 실패 0/경고 2 · RunAllTests 12종 실패 0(Battery 376 → 378) · 콘솔 오류 0.
  - 저장: 복사본 v25.
- **F3:** `check_mob_glb.py`에서 코드를 삼키던 주석을 앞줄로 옮기고 14개 파일을 같은 순서로 다시 검사했다. 빠졌던 네 항목이 14개 모두에 생겼고(56/56), 나머지 값은 전과 같다. 삼각형·뼈 수는 `M1.md`와 맞는다.
  - GLB 검사 실패 0/14. rbx_check·RunAllTests는 Studio·`src` 변경이 없어 돌리지 않았다.
  - 저장: 안 함(복사본 v25 그대로).
- **B4m:** 모형 급습·시체 낙하·소년 머리 박기·나무가 복도로 나오는 장면을 올린 모델로 실제로 일으켰다. 메시와 뼈가 `Body`에서 어긋난 거리 0, 숨긴 뒤 보이는 MeshPart 0, 새 밤에 남은 대역 0. 버그는 찾지 못했다. 표는 `night/notes/B4m.md`.
  - rbx_check·RunAllTests는 Studio·`src` 변경이 없어 돌리지 않았다. 편집 모드에 임시 인스턴스 없음.
  - 저장: 안 함(복사본 v25 그대로).
- **B4n:** U1의 검은 사진은 새 Play 초반의 렌더 지연이다. DevLight 없이 손전등을 켜고 약 25초에는 밝기 1.48, 아무것도 바꾸지 않고 약 51초에는 54.84였다. `Off()` 복원과 게임 밝기는 원인이 아니다. 늦어지는 이유는 미확인. 표는 `night/notes/B4n.md`.
  - rbx_check·RunAllTests는 Studio·`src` 변경이 없어 돌리지 않았다. 편집 모드에 `DevLight` 속성 없음.
  - 저장: 안 함(복사본 v25 그대로).
- **B4o:** 다섯 서비스의 바로 아래 자식을 출처와 대조했다. `ServerStorage.InspectionTests`는 부르는 곳이 없는 옛 사본이고, 출처 기록이 없는 템플릿·백업이 5개 있다. 임시 Script·RemoteEvent와 `DevLight` 흔적은 없다. 표는 `night/notes/B4o.md`.
  - rbx_check·RunAllTests는 Studio·`src` 변경이 없어 돌리지 않았다. 지금 뜬 매니페스트가 저장된 42줄과 모두 같다.
  - 저장: 안 함(복사본 v25 그대로). 지운 것 없음.

## 결정 기록
- B4n: 사진 6장을 찍고 3장만 남겼다. 1은 5와, 2·4는 6과 밝기가 같다.
- B4m: 사진 6장을 찍고 4장만 남겼다. 나머지 2장은 대역이 이미 사라진 빈 교실이다.
- U1: 게임 조명 사진을 못 얻었지만 저장했다. 바닥·벽도 함께 어두워 모델만의 문제로 보이지 않았고, 저장 조건인 검사는 모두 통과했다.
- U1: 시체는 발이 플레이어 쪽이다. 유니티 회전 계산과 같고 주석과는 다르다 → 어느 쪽이 맞는지 사용자 결정.
- F1: 고치기 전 장면은 사진 대신 같은 측정 10번으로 남겼다. 달아나는 순간은 1초 미만이라 사진으로 비교하기 어렵다.
- F2: 「충분함」 문구가 유니티 주석의 말(「아직 충분하다」)로 들어가 있어, 실제로 뜨는 「배터리가 아직 충분합니다 (n%)」로 바꿨다. 단계 머리의 「문구는 유니티 코드를 따른다」에 맞춘 것이다.
- F3: 「그림은 그대로」를 그림 파일을 건드리지 않는 것으로 보고, 그림 인자만 `-`로 주었다(`mob__sheet.png` 해시 같음).

## 스크린샷
(`- <단계ID> night/shots/<파일> — 무엇이 보이는지`)
- U1 night/shots/U1_1_row_front_a.jpg — 모형·검은 남자 3·소년 2·다리, 공중 임시 바닥(빨간 판은 천장 자리), DevLight 켬
- U1 night/shots/U1_2_row_front_b.jpg — 시체·노란 얼굴 2·소녀 2·나무, 같은 자리, DevLight 켬
- U1 night/shots/U1_4_tree_roots_back.jpg — 나무 뿌리 뒤쪽 가까이, DevLight 켬
- U1 night/shots/U1_5_tree_scales.jpg — 나무 배율 0.6·0.25·1, DevLight 켬
- U1 night/shots/U1_6_corpse_feet_to_player.jpg — 교실에 떨어진 시체, 발이 플레이어 쪽, DevLight 켬
- U1 night/shots/U1_9_girl_hair_back.jpg — 소녀 머리카락 뒤쪽, 등에 검은 면, DevLight 켬
- U1 night/shots/U1_10_game_light_dark.jpg — 복도 대역 4개, 손전등 켬인데 거의 검음(문제 장면), DevLight 끔
- F1 night/shots/F1_1_glimpse_standing.jpg — 복도 끝에 선 노란 얼굴(18.6m), (20,7.9,47)에서 yaw 105, 고친 뒤, DevLight 켬
- B4m night/shots/B4m_1_rush_watching.jpg — 복도 서쪽 끝에서 지켜보는 모형(달려오기 전), (-88,7.9,60)에서, DevLight 켬
- B4m night/shots/B4m_2_corpse_dropped.jpg — 교실에 떨어져 책상 뒤에 비스듬히 걸린 시체, DevLight 켬
- B4m night/shots/B4m_5_boy_headbang.jpg — 의자에 앉아 머리를 박는 소년, DevLight 켬
- B4m night/shots/B4m_6_tree_in_corridor.jpg — 복도로 나온 나무(키 2.17m), (-65,7.9,59)에서, DevLight 켬
- B4n night/shots/B4n_3_flash_off_settled.jpg — 복도 (-65,7.9,59)에서 서쪽, 손전등 끔, 맵 등이 비친 뒤, DevLight 끔
- B4n night/shots/B4n_5_flash_on_25s_dark.jpg — 같은 자리, 손전등 켬, 새 Play 약 25초(문제 장면), DevLight 끔
- B4n night/shots/B4n_6_flash_on_51s_bright.jpg — 5에서 기다리기만 한 약 51초, 정상으로 밝음, DevLight 끔

## 인스턴스 변경
(src 밖, 플레이스에만 있는 변경: 경로와 이유. 실패해서 되돌렸으면 그 사실도)
- U1: `ReplicatedStorage.StandInModels`(모델 8개, 인스턴스 2,014개) 저장 — 낮에 올린 몹 모델. 이관 장부 3절과 매니페스트에 적음.
