# 야간 작업 상태 (다음 실행: E0 → BT → R → M, 2026-12-24 작성)

> night-run.ps1과 Claude가 함께 쓰는 파일이다. 단계 줄의 앞부분 `- [ ] ID `는 형식을 바꾸지 않는다(스크립트가 읽는다).
> 표시: `[ ]` 할 일 · `[x]` 완료(스크립트가 커밋) · `[!]` 막힘(뒤에 사유 1줄)
> 지난 기록: `night/REPORT_2026-12-23.md`(V0~V7·B4g~B4i의 결과·인계 메모·결정 기록 전부), `night/REPORT_2026-12-22.md`(그 전). 필요한 것만 Grep으로 찾는다.
> Rojo가 꺼지면 실행기가 단계를 돌리지 않고 기다린다. 단계 중에 Rojo가 꺼진 것을 알면 src를 더 고치지 말고 `[!] Rojo 끊김`으로 막는다.

## 단계
### 배터리 줍기·이월, 불 꺼진 교실, 몹 모델 준비 (사용자 요청 2026-12-24)
> **유니티 경로:** 아래에서 `_Game/`은 `G:\NCAI_BrokenCompass\horror house\Assets\_Game\`이다. 숫자·문구는 이 파일에 적지 않았다. 유니티 코드·DT에서 덤프·생성기로 가져온다(손으로 옮겨 적지 않기).
> **사슬:** BT는 BT1 → BT2 → BT3 → BT4 순서로만 한다. 앞의 BT가 `[!]`이면 뒤의 BT도 `[!] 앞 단계 막힘`으로 넘긴다. R1은 BT와 상관없이 하고, M은 M1 → M2 → M3이지만 서로 막혀도 진행한다.
> **BT에서 가장 중요한 것:** Roblox에는 배터리·손전등 줍기가 아직 없다. 줍기 없이 「1일차 0%」나 이월을 켜면 손전등을 다시 켤 방법이 없다. 그래서 켜는 일은 마지막 BT4에서만 한다. BT1~BT3이 끝난 시점에는 지금처럼 100%로 시작해야 한다.
> **M의 범위:** 업로드는 하지 않는다. 밤에는 내보내기 파일과 불러오는 코드까지만 만들고, 업로드는 사용자가 낮에 승인한다. 그때까지 게임에는 지금의 상자 대역이 그대로 나와야 한다.

- [x] E0 기준선(코드 수정 없음) — 편집 rbx_check·Play RunAllTests를 「기준선」과 비교하고 실제 숫자를 「기준선」에 적는다. 복사본 v16에서 시작하는지 확인한다. 새 실패가 있으면 원인만 적고 `[!]`.
- [x] BT1 배터리 Core 이식(게임에 연결 안 함) — 유니티 `_Game/Scripts/Battery/`의 `FlashlightBattery.cs`·`DeskKit.cs`·`BatteryPlan.cs`·`BatteryRules.cs`와 `_Game/Tests/EditMode/BatteryTests.cs`. 지금 `BatteryService`가 쓰는 규칙 값과 겹치는 것은 새로 만들지 말고 합친다. 부족한 DT 값은 regen-data 절차로. 자리 뽑기(`BatteryPlan`)는 `NetCompat` 난수로 골든 검증(시드 여러 개 × 1~5일차). 새 테스트 모듈 `BatteryTests`를 `RunAllTests`의 `SUITES`에 추가.
- [x] BT2 배터리 놓는 칸과 줍기 — 유니티 `_Game/Flow/Battery/BatteryStash.cs`(칸 모으기 310~400행 근처, 무게, 라커룸 사물함 풀기, 줍기 조준, 반짝임, 외곽선). Roblox 칸은 `Openables`의 Storage 모델에서 모은다. 유니티의 칸 수·이름과 대조해 다른 것을 `night/notes/BT2.md`에 표로 적는다. 배터리 모양은 임시 파트, 조준은 `DutyController.AimedCard`와 같은 방식(서랍이 같이 닫히지 않게). 주운 칸·주머니 판정은 서버가 한다. 확인: 서랍을 열고 줍기 → 예비 +1, 가득 찼을 때 안내, 닫힌 칸에서는 안 보임. 반짝임이 커서 한 번에 안 끝나면 줍기를 먼저 끝내고 반짝임은 「인계 메모」에 남긴다.
- [x] BT3 1일차 책상 물품 — 유니티 `_Game/Flow/Battery/DeskStarterKit.cs`. 경비실 책상 위 손전등과 예비 배터리, 줍기, 손전등이 없을 때 켜지지 않음, 비어 있을 때의 안내. 자리는 유니티 책상·모니터 기준 식을 그대로 쓴다. 이 단계에서는 Dev 명령으로만 켜 볼 수 있게 하고 보통 밤에는 켜지 않는다(BT4에서 켬). 전·후 사진을 남긴다.
- [x] BT4 이월·1일차 0%·재시작 복원 연결 — 유니티 `_Game/Scripts/Direction/NightRun.Battery.cs`의 `BeginBattery`, `NightRun.cs` 410~420행(스냅샷에 싣는 것)과 806~821행(재시작 때 `RaiseTo`), `night/notes/B4h.md` 「고칠 때 주의」. `BatteryService.ResetNight`를 밤 시작에 그대로 부르면 안 된다. 붙잡힘·밤 종료·재시작의 `CancelSwap`(v16)은 유지한다. Play 확인: ① 1일차 0% → 책상에서 주워 갈아 끼우면 켜짐 ② 2일차로 충전·예비 이월 ③ 재시작하면 밤 시작 충전량까지만 올라가고 주운 칸이 스냅샷대로 돌아감 ④ Dev로 3일차부터 바로 시작했을 때의 값이 유니티와 같음.
- [x] R1 불 꺼진 교실 — 유니티 `_Game/Flow/Presentation/RoomDarkness.cs`의 `DarkRooms`(1-1·1-3 교실)만. 천장 등과 등 표면의 발광을 끄고, C4로 물든 동안만 켠다(`LateUpdate` 455행~, `LightGroup.IsLightTinted`). Roblox는 구운 빛이 없으므로 `BakedScale`은 옮기지 않고 「결정 기록」에 적는다. 등을 켜고 끄는 다른 코드(소등·복도 등·C4)와 겹쳐도 원래 상태로 돌아오는지 확인한다. DevLight 끔으로 1-3 교실과 사다리 방을 전·후 같은 카메라로 찍어 밝기를 잰다(V6: 사다리 방 29.6, 목표는 등을 끈 교실). `BlackoutRooms`(과학실 소등 밝기)는 사용자 결정 전이라 건드리지 않는다.
- [x] M1 나머지 몹 모델 내보내기 파일(업로드 안 함) — 도구와 `mob.dummy`는 2026-12-24 낮에 끝났다(「인계 메모」). 모드 파일 `%TEMP%/nightduty_rbx_fix_mode.txt`에 `mobs mob.dummy.stand mob.boy …`처럼 적고 `nightduty_rbx_fix2.cs`를 `eval_file`로 실행한다. 대상은 `_Game/Resources/StandIns/`의 나머지 `mob.*`. 프리팹마다 놓인 자세가 달라 파일은 프리팹별로 만든다(메시·자세가 모두 같으면 한 번만). 파일마다 `tools/check_mob_glb.py`로 뼈 수·가중치 합(1)·자세 오차(0에 가까움)·메시 하나 2만 삼각형 미만을 확인한다. 나무(`mob.tree`·`mob.humantree`)는 메시가 여러 개이고 재질의 발광·투명 처리를 따로 본다(유니티 `StandInFactory.KillGlow`). 뼈에 꺼진 렌더러·보조 메시가 있으면 표에 적는다. 끝나면 모드 파일을 `books`로 되돌린다. 요약은 `export/mob__manifest.json`(프리팹 → 파일, 삼각형·뼈 수, 키, 뼈 이름)과 `night/notes/M1.md`(업로드할 파일 목록).
- [x] M2 모델 불러오는 코드(모델 없으면 상자) — 올린 모델의 구조와 방향은 「인계 메모」의 실측을 따른다(에셋을 밤에 불러오지는 않는다). `DirectionController.buildStandIn`이 `ReplicatedStorage.StandInModels.<대역 이름>`을 찾고, 없으면 지금의 상자를 그대로 쓴다. 이미 있는 연출이 `PrimaryPart`(`Body`)를 움직이므로 `Body`는 보이지 않는 이동용 파트로 남기고 모델을 거기에 붙인다. `Body`의 투명도·색을 직접 바꾸는 곳(`BoyHeadBang`·`CorpseScene`·`HumanTree`·`MannequinRush`·`DistantGlimpse` 등)을 찾아 모델에도 적용되는 함수 하나로 모은다. 모델이 있으면 「[임시]」 이름표를 붙이지 않는다. 서버의 판정 상자는 바꾸지 않는다. 테스트: 시험용 템플릿을 잠깐 만들어 붙는 자리·숨김·정리를 확인하고 지운다. 템플릿이 없을 때 지금과 같은지도 본다. 저장본에 시험용 템플릿을 남기지 않는다.
- [x] M3 몹 자세·움직임 자료(코드 수정 없음) — 낮에 업로드한 뒤 움직임을 옮길 자료를 만든다. ① 유니티가 코드로 움직이는 것: `_Game/Flow/Direction/ProceduralIdle.cs`·`BoyHeadBang.cs`·`DoorDuck.cs`·`TreeHeads.cs`, `_Game/Scripts/Direction/FixedMobStare.cs`가 어느 뼈를 어떤 축·각도 범위로 돌리는지 ② 클립으로 움직이는 것(`*.loop`·`*.walk`·`Wind_Sway_6s`)의 길이·뼈 수·키 수 ③ 대역마다 「코드로 뼈를 돌림 / 클립을 옮겨야 함 / 몸 전체 이동이면 충분」 중 무엇이 맞는지. `night/notes/M3.md`에 표로 적고, 다음 단계 나누기 제안을 5줄 이내로 붙인다.

## 추가 작업 (본 단계가 다 끝나거나 막힌 뒤, 위에서부터)
- [x] B4j Play 검증(코드 수정·저장 없음): M2에서 장면으로 못 본 모형 급습(`MannequinRush`)과 원거리 힐끗(`DistantGlimpse`) — Play에서만 만든 시험용 템플릿(`night/notes/M2.md` 방식)을 넣고 실제 조우(`enc`, 번호는 `CoreData`에서 확인)로 세운다. 모델이 `Body`를 따라 움직이는지, 숨길 때 모델의 모든 파트가 숨는지, 끝난 뒤와 새 밤에 남는 것이 없는지를 템플릿이 없을 때(상자)와 나란히 표로 `night/notes/B4j.md`에 적는다. 사진 최대 4장. 버그는 재현 방법과 원인 추정만 적는다.
- [x] B4k 조사 메모(코드·저장본 수정 없음): 손전등이 뚫는 벽의 범위 — B4g는 벽 한 곳만 쟀다(`night/notes/V6.md` 「B4g 결론」). ① 편집 모드에서 읽기만 해서 두께 0인 벽 메시의 수를 메시 종류별로 세고, 벽이 한 장인 곳과 두 장이 맞붙은 곳을 나눈다 ② Play에서 B4g와 같은 방법(DevLight 끔, 맵 등 끔, 바꾼 뒤 12초 대기, 손전등 끔/켬 밝기 비교)으로 한 장 벽·두 장 벽·닫힌 문을 1곳씩 잰다. 사진 최대 8장. 고칠 방법은 정하지 말고, 사용자가 고를 때 쓸 표만 `night/notes/B4k.md`에 적는다.
- [x] B4l Play 검증(코드 수정·저장 없음): BT4·R1 뒤 실제 소등과 겹칠 때 — 새 Play에서 실제 소등 조우(`enc`, 번호는 `CoreData`에서 확인)를 일으킨다. ① 손전등이 꺼지고 켜기·R이 막혔다가 끝난 뒤 풀리는지, 충전량·예비가 `run.Battery`와 Player 속성에서 같은지, 배터리를 갈던 중에 소등이 오면 어떻게 되는지(유니티 `FlashlightPower.cs`와 비교) ② 소등과 복도 등 깜빡임이 끝난 뒤 1-1·1-3 교실 등은 꺼짐, 나머지 등은 원래 값인지. 서버·클라 값으로 재서 `night/notes/B4l.md`에 표로 적고 사진은 찍지 않는다. 버그는 재현 방법과 원인 추정만 적는다.

## 기준선
- **복사본 v16(2026-12-24):** 편집 rbx_check 실패 0/경고 2(SpawnLocation 위치, 수칙 기준점 4개) · Play `RunAllTests` 11종 실패 0. E0 실측(2026-12-24): Sensor 65 · Core 183 · Inspection 233 · Program 372 · FinalRule 169 · Duty 99 · Tension 2566 · DirectionFx 59 · Camp 85 · Body 45 · Paradox 529, 콘솔 오류 0.
- **복사본 v17(2026-12-24, BT1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` **12종** 실패 0. v16과 다른 것은 Core 189(새 Core 모듈 3개의 purity 검사 +6)와 새 Battery 250뿐, 콘솔 오류 0.
- **복사본 v18(2026-12-24, BT2 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0. v17과 다른 것은 Core 191(+2)·Battery 339(+89)뿐, 콘솔 오류 0.
- **복사본 v19(2026-12-24, BT3 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0. v18과 다른 것은 Battery 355(+16)뿐, 콘솔 오류 0.
- **복사본 v20(2026-12-24, BT4 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0. v19와 다른 것은 Battery 376(+21)·Sensor 63(−2, 교체 취소 때 예비를 돌려주던 검사 3개를 1개로 바꿈)뿐, 콘솔 오류 0.
- **복사본 v21(2026-12-24, R1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0. v20과 다른 것은 DirectionFx 70(+11)뿐, 콘솔 오류 0.
- **복사본 v22(2026-12-24, M2 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0. v21과 다른 것은 DirectionFx 112(+42)뿐, 콘솔 오류 0.

## 인계 메모
(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)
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
- **E0(2026-12-24):** 기준선을 다시 쟀다. 코드·인스턴스 변경 없음.
  - 편집 rbx_check 실패 0/경고 2(기준선과 같은 2건) · Play `RunAllTests` 11종 실패 0, 종목별 수 모두 같음, 콘솔 오류 0.
  - 저장 안 함. v16 번호는 직접 확인 못 함(`PlaceVersion`이 0). 간접 근거: 플레이스 갱신 시각 2026-12-24 04:41(KST), v16에서 넣은 `linkBody`·`CancelSwap`이 Studio에 있음(단 Rojo 동기화로 들어왔을 수도 있음).
- **BT1(2026-12-24):** 배터리 Core 3개(`FlashlightBattery`·`DeskKit`·`BatteryPlan`)를 이식하고, `BatteryRules`의 DT 숫자를 `CoreData.Battery`로 합쳤다. 게임에는 연결하지 않았고 Play에서 100%·예비 0으로 시작하는 것을 확인했다.
  - 골든(유니티 덤프): 자리 뽑기 시드 40개 × 1~5일차, 충전량 연산 10×300개, 빛 규칙 0~100% 모두 일치. `RunAllTests` 12종 실패 0(Battery 250) · 편집 rbx_check 실패 0/경고 2 · 콘솔 오류 0.
  - 저장: 복사본 **v17**.
- **BT2(2026-12-24):** 배터리 칸 29개(문 17 · 열린 선반 12)를 유니티 `BatteryStash`에서 덤프해 넣고, 놓기·보임·줍기·가득 참 안내·반짝임·가까운 외곽선을 이식했다. 칸 대조표는 `night/notes/BT2.md`.
  - Play에서 실제 [E]로 선반·서랍·관물대 줍기, 가득 찼을 때 안내, 닫힌 칸 안 보임을 확인. `RunAllTests` 12종 실패 0(Battery 339) · 편집 rbx_check 실패 0/경고 2 · 콘솔 오류 0. 라커룸 사물함 풀기는 유니티도 대상이 없어 장면으로 확인 못 함.
  - 저장: 복사본 **v18**.
- **BT3(2026-12-24):** 경비실 책상 위 손전등·예비 배터리 2개와 줍기, 손전등이 없을 때 켜기·R 막힘, 빈 손전등 안내를 이식했다. Dev `desk`(F7 버튼 있음)로만 놓이고 보통 밤은 100%·손전등 있음 그대로다.
  - Play에서 실제 [E]·[R]·좌클릭으로 0% → 줍기 → 갈기 → 켜짐까지 확인(표는 `night/notes/BT3.md`). `RunAllTests` 12종 실패 0(Battery 355) · 편집 rbx_check 실패 0/경고 2 · 콘솔 오류 0. 전체 검사 뒤에 F7 버튼 한 줄을 더했고, 그것은 새 Play에서 버튼 표시만 확인했다.
  - 저장: 복사본 **v19**.
- **BT4(2026-12-24):** 1일차 0%·책상 물품, 충전·예비 이월, 재시작 복원(밤 시작 충전량까지, 주운 칸·책상 물품은 스냅샷대로)을 보통 밤에 켰다. 배터리 상태를 `BatteryService`에서 `NightRun.Battery`로 옮겼다.
  - Play 확인 4가지 모두 맞음: ① 실제 [E]·[E]·[R]·좌클릭으로 0% → 켜짐 ② 교체 도중 2일차로 넘겨도 0.865·예비 1 이월 ③ 0.8125에서 재시작 → 0.865부터, 주운 칸·예비 복귀(체크포인트·1일차 재시작도 확인) ④ 새 Play에서 3일차 바로 시작 100%·예비 0(유니티 값은 코드로 읽음, 유니티 Play 아님). `RunAllTests` 12종 실패 0(Battery 376) · 편집 rbx_check 실패 0/경고 2 · 콘솔 오류 0.
  - 저장: 복사본 **v20**.
- **R1(2026-12-24):** 1-1·1-3 교실의 맵 천장 등 8개를 늘 끄고 C4로 물든 동안만 켜는 `RoomDarkness`를 이식했다. 화면 평균(DevLight·손전등 끔, 같은 카메라): 1-3 교실 29.4 → 2.0, 사다리 방 29.5 → 3.0.
  - Play에서 물들임·교실 소등·과학실 소등을 시험용 신호로 겹쳐, 끝난 뒤 교실은 꺼짐·과학실은 켜짐으로 돌아오는 것을 확인(실제 조우로 겹친 것은 아님). 경비실 정전·복도 등 깜빡임과는 겹쳐 보지 않았다(대상 등이 다름, 코드로만 확인). `RunAllTests` 12종 실패 0(DirectionFx 70) · 편집 rbx_check 실패 0/경고 2 · 콘솔 오류 0.
  - 저장: 복사본 **v21**.
- **M1(2026-12-24):** 나머지 `mob.*` 13개를 뼈대 있는 GLB로 내보냈다. 겹치는 4개와 쓰는 곳을 못 찾은 `mob.humantree`를 빼면 새로 올릴 파일은 8개다(`night/notes/M1.md`).
  - GLB 검사 14개(기존 `mob.dummy` 포함) 모두 통과. 씬 dirty 없음, 유니티 콘솔 오류 0. rbx_check·RunAllTests는 돌리지 않았다(Studio·`src` 변경 없음).
  - 저장 안 함(복사본 v21 그대로). 업로드 안 함, Roblox에서의 모습은 확인 전.
- **M2(2026-12-24):** 대역에 올린 모델을 붙이는 `StandInModel`을 만들었다. 모델이 없으면 지금의 상자와 「[임시]」 이름표 그대로다. `Body`는 투명한 이동용 파트로 남고, 숨기는 코드 3곳을 함수로 모았다.
  - Play에서 시험용 템플릿으로 모형·소년·노란 얼굴 세우기, 머리 박기와 놀람, 시체 낙하, 현관 나무 크기(2.17m), 새 밤의 정리를 확인. 실제 조우가 아니라 신호를 직접 보내 세운 것이 많다. 모형 급습·원거리 힐끗은 장면으로 보지 않았다. `RunAllTests` 12종 실패 0(DirectionFx 112) · 편집 rbx_check 실패 0/경고 2 · 콘솔 오류 0.
  - 저장: 복사본 **v22**(시험용 템플릿은 저장본에 없음).
- **M3(2026-12-24):** 몹이 움직이는 방식을 조사해 `night/notes/M3.md`에 정리했다(코드로 돌리는 뼈, 클립 길이·뼈·키 수, 대역별 판정, 다음 단계 5개). 지시에 없던 `HallFigure`·`MannequinRush`도 뼈를 돌려 표에 넣었다.
  - 유니티 프리팹·클립을 읽어 잰 값이고, Roblox에서 움직여 본 것은 없다. rbx_check·RunAllTests는 돌리지 않았다(Studio·`src` 변경 없음). 편집 모드에 임시 인스턴스 없음, 유니티 씬 dirty 없음.
  - 저장 안 함(복사본 v22 그대로).
- **B4j(2026-12-24):** 모형 급습과 원거리 힐끗을 실제 조우로 세워 상자와 시험용 템플릿을 비교했다. 모델은 `Body`를 어긋남 없이 따라가고, 숨길 때 모든 파트가 숨고, 끝난 뒤와 새 밤에 대역이 남지 않았다(`night/notes/B4j.md`).
  - 버그 1건: 힐끗이 숨을 자리를 못 찾는다(상자도 같음, 10번 중 10번). 고치지 않았다. rbx_check·RunAllTests는 돌리지 않았다(`src`·인스턴스 변경 없음). 편집 모드에 임시 인스턴스 없음, 콘솔 오류 0.
  - 저장 안 함(복사본 v22 그대로).
- **B4k(2026-12-24):** 두께 0인 벽 메시 133개를 나누고(두 장 112 · 한 장 10 · 일부 2 · 덧댄 판 9) 세 곳의 밝기를 쟀다. 손전등 끔 → 켬: 한 장 벽 3.3 → 101.7, 두 장 벽 2.3 → 84.1, 닫힌 문 1.4 → 36.2(문 둘레를 가리면 8.6). 표는 `night/notes/B4k.md`.
  - 두 벽은 뚫린다. 닫힌 문 자체가 새는지는 결론 못 냄. rbx_check·RunAllTests는 돌리지 않았다(`src`·인스턴스 변경 없음). 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v22 그대로).
- **B4l(2026-12-24):** 과학실·화장실 소등을 실제 조우로 걸어 손전등·배터리·등을 쟀다. 켜기와 R이 막혔다 풀리고, 갈던 중이면 예비를 쓰지 않고 취소되고, 끝난 뒤 등 25개가 모두 처음 값이었다(교실 1-1·1-3의 천장 등은 꺼짐). 표는 `night/notes/B4l.md`.
  - 유니티와 다른 점 1건: 소등 중 예비 0개로 R을 누르면 안내가 없다. 고치지 않았다. 복도 등 깜빡임은 시험용 소리로만 겹쳐 봤다. rbx_check·RunAllTests는 돌리지 않았다(`src`·인스턴스 변경 없음). 편집 모드에 임시 인스턴스 없음, DevLight 꺼짐.
  - 저장 안 함(복사본 v22 그대로).

## 결정 기록
- B4l: 복도 등 깜빡임은 소리가 없어 실제로는 돌지 않으므로, `FootstepScene` 사본에 엔진 기본 소리를 넣어 Play에서만 돌렸다.
- B4k: 한 장 벽 뒤는 빈 공간이라 비칠 것이 없어 시험용 판을 세워 쟀다. 문은 둘레를 가린 사진을 1장 더 찍었다. 둘 다 Play에서만 만들었다.
- M3: 클립은 애니메이션 에셋 업로드 대신 덤프 → 생성기 → Luau 모듈로 옮기는 쪽을 제안으로 적었다. 결정은 사용자가 한다.
- M2: 시체를 눕히는 방향은 유니티 `CorpseDrop.Spawn`의 회전 계산을 그대로 따랐다. 계산하면 발이 플레이어 쪽인데 유니티 주석은 「머리가 플레이어 쪽」이라고 적혀 있다(유니티 화면으로는 확인하지 않음). 주석대로가 맞으면 `StandInModel.CorpseOrigin`만 뒤집는다.
- M2: 프리팹 원점은 올린 모델에 남지 않아, GLB에서 잰 상자 중심으로 되찾는다. 숫자는 새 도구 `tools/mob_model_info.py`가 만든다. 나무 배율은 유니티처럼 길이 ÷ `ModelHeight`(2.8m)다.
- M1: `mob.tree`의 꺼진 보조 메시(`GazeFx` 아래 2개)는 유니티에서도 보이지 않아 파일에서 뺐다. `mob.humantree`는 파일만 만들고 업로드 목록에서는 보류로 두었다.
- R1: 구운 빛 배수(`BakedScale`)는 옮기지 않았다(Roblox에는 구운 빛이 없다). 그래서 손전등 없는 교실이 유니티보다 더 어두울 수 있다(유니티 화면과 비교하지 않음).
- R1: 등 표면 발광 끄기와 물든 동안의 붉은 발광(`RedGlow`)도 옮기지 않았다. Roblox 등에는 발광 맵이 없어(두 교실의 등 파트에서 확인) 빛을 끄면 표면도 어두워진다.
- R1: 등은 저장본에서 끄지 않고 클라가 실행 중에 끈다(유니티도 씬을 고치지 않음). 근무 중이 아닐 때도 꺼져 있다(유니티도 근무 씬이면 늘 켜짐 여부를 맞춤).
- BT4: 예비는 유니티처럼 다 갈았을 때 쓴다(전에는 시작할 때 빼고 취소하면 돌려줌). 갈고 있는 1.2초 동안 화면의 예비 수가 줄지 않는다. 밤 전·붙잡힘·밤 끝에는 닳지 않고 R도 받지 않는다.
- BT4: 켜진 채 0%인 밤에 들어오면 안내 없이 끈다(유니티는 씬을 새로 연다). Dev `desk`는 「다시 놓기」로 남겼다.
- BT3: 빈 손전등 안내는 유니티 순서(손전등 없음 → 예비 → 책상 → 찾기/남은 것 없음)를 통째로 옮겨 보통 밤에도 적용된다. 전에는 예비가 있어도 「찾으십시오」만 떴다. 알림 표시 시간도 임시 4초에서 유니티 DT 값으로 바꿨다.
- BT3: 손전등 모양은 새로 올리지 않고 맵에 있는 손전등 소품을 서버가 시작할 때 복제해 쓴다(저장본에는 안 남음). `CoreData`·`MapData`는 줄이 추가되기만 해서 확인 없이 반영했다.
- BT2: 배터리 놓기·줍기는 보통 밤에서 바로 켰다. BT4까지 막아 둔 것은 「1일차 0%」와 이월이고, 줍기만으로는 100% 시작이 바뀌지 않는다.
- BT2: 칸의 무게·자리·공간은 Roblox에서 다시 계산하지 않고 유니티 결과를 `MapData.BatteryCaches`로 옮겼다. 문이 있는 칸은 `Openables`에 짝이 있을 때만 쓴다. `MapData`·`CoreData`는 줄이 추가되기만 해서 확인 없이 반영했다.
- BT2: 반짝임은 유니티의 사각형 판 대신 `BillboardGui`(밝기 `Brightness`)로 만들었다. 크기·밝기 식은 같다.
- BT1: `BatteryTests.cs` 중 `NightRun`을 거치는 3개(재시작 되돌리기·다음 밤 이월·배터리 꺼짐)는 밤 연결이 필요해 BT4에서 옮긴다. 지금은 스냅샷에 싣고 되돌리는 것만 테스트했다.
- BT1: `CoreData`·`CoreGolden` 재생성은 줄이 추가되기만 했고 기존 내용은 그대로라 확인 없이 반영했다. `SwapBlockCharge`는 `FlashlightPower.cs` 값이라 덤프에 넣지 않고 그대로 두었다.

## 스크린샷
(`- <단계ID> night/shots/<파일> — 무엇이 보이는지`)
- BT2 night/shots/BT2_1_shelf_pickup.jpg — 과학실 책장 선반의 배터리를 겨눔, 외곽선과 「[E] 배터리 줍기」(DevLight 켬)
- BT2 night/shots/BT2_2_drawer_pickup.jpg — 1-3 교탁의 열린 서랍 속 배터리를 겨눔(DevLight 켬)
- BT2 night/shots/BT2_3_locker_glint.jpg — 복도 관물대 바닥의 배터리, 반짝임과 흐린 외곽선(DevLight 끔, 손전등 켬)
- BT3 night/shots/BT3_1_desk_before.jpg — 경비실 책상, 물품을 놓기 전(DevLight 켬)
- BT3 night/shots/BT3_2_desk_after.jpg — 같은 책상에 손전등·배터리 2개, 손전등을 겨눠 「[E] 손전등 줍기」(DevLight 켬)
- BT3 night/shots/BT3_3_picked_empty_hint.jpg — 손전등·배터리 하나를 주운 뒤, 빈 배터리 표시와 「[R] 배터리 갈아 끼우기」(DevLight 켬)
- BT4 night/shots/BT4_1_day1_empty_desk.jpg — 1일차 시작, 빈 배터리 표시와 책상 손전등 「[E] 손전등 줍기」(DevLight 끔, 손전등 없음이라 어둡다)
- BT4 night/shots/BT4_2_day1_swapped_light_on.jpg — 같은 책상, 손전등을 줍고 배터리를 갈아 켠 뒤(DevLight 끔)
- R1 night/shots/R1_1_classroom_before.jpg — 1-3 교실, 고치기 전(DevLight 끔, 손전등 끔, 평균 29.4)
- R1 night/shots/R1_2_ladder_before.jpg — 사다리 방, 고치기 전(DevLight 끔, 손전등 끔, 평균 29.5)
- R1 night/shots/R1_3_classroom_after.jpg — 같은 1-3 교실, 천장 등을 끈 뒤(DevLight 끔, 손전등 끔, 평균 2.0)
- R1 night/shots/R1_4_ladder_after.jpg — 같은 사다리 방, 기본 빛만 남음(DevLight 끔, 손전등 끔, 평균 3.0)
- R1 night/shots/R1_5_classroom_c4_tint.jpg — 같은 교실이 시험용 신호로 초록으로 물든 동안(DevLight 끔, 평균 16.1)
- R1 night/shots/R1_6_classroom_flashlight.jpg — 물들임이 끝난 교실을 손전등으로 봄(DevLight 끔, 평균 46.3)
- M2 night/shots/M2_1_boxes_without_model.jpg — 1-3 교실, 모델이 없을 때의 상자 대역과 이름표(DevLight 켬)
- M2 night/shots/M2_2_test_templates.jpg — 같은 자리·같은 카메라, 시험용 템플릿을 넣었을 때. 노란 판이 앞이고 이름표가 없다(DevLight 켬)
- M2 night/shots/M2_3_corpse_test_template.jpg — 시험용 템플릿 시체가 바닥에 누운 모습, 앞이 위(DevLight 켬)
- B4j night/shots/B4j_1_rush_test_template.jpg — 복도 서쪽 끝에서 지켜보는 모형 급습, 시험용 템플릿(DevLight 켬)
- B4j night/shots/B4j_2_glimpse_test_template.jpg — 복도 멀리 화면 가운데 오른쪽에 선 원거리 힐끗(소년), 시험용 템플릿(DevLight 켬)
- B4k night/shots/B4k_3_single_wall_on.jpg — 한 장 벽 (75,24) 뒤 빈 공간의 시험용 회색 판, 화장실에서 손전등을 켜자 밝아짐(DevLight 끔, 끄면 거의 검음)
- B4k night/shots/B4k_5_double_wall_on.jpg — 두 장 벽 (-30,18) 너머 방, 옆방에서 손전등을 켜자 방 전체가 보임(DevLight 끔, 끄면 거의 검음)
- B4k night/shots/B4k_7_closed_door_on.jpg — 과학실 안, 복도에서 닫힌 문을 비췄을 때(DevLight 끔, 끄면 거의 검음)
- B4k night/shots/B4k_8_door_surround_blocked.jpg — 같은 카메라, 문 둘레 벽을 시험용 판으로 가렸을 때. 훨씬 어둡지만 조금 보임(DevLight 끔)

## 인스턴스 변경
(src 밖, 플레이스에만 있는 변경: 경로와 이유. 실패해서 되돌렸으면 그 사실도)
- BT2: 없음.
- BT3: 없음.
- BT4: 없음.
- R1: 없음.
- M1: 없음.
- M2: 없음(시험용 템플릿은 Play에서만 만들었다).
- M3: 없음.
- B4j: 없음(시험용 템플릿은 Play에서만 만들었다).
- B4k: 없음(시험용 판은 Play에서만 만들었다).
- B4l: 없음(측정용 스크립트는 Play에서만 만들었다).
