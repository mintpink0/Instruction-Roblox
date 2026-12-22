# 야간 작업 상태 (다음 실행: N5 → X1~X6, 2026-12-22 작성)

> night-run.ps1과 Claude가 함께 쓰는 파일이다. 단계 줄의 앞부분 `- [ ] ID `는 형식을 바꾸지 않는다(스크립트가 읽는다).
> 표시: `[ ]` 할 일 · `[x]` 완료(스크립트가 커밋) · `[!]` 막힘(뒤에 사유 1줄)
> 범위 원칙: 연출 ④를 1:1로 이식(`DirectionService` 공유 → 반드시 순서대로, 병렬 금지). 소리는 `DirectionSounds` 키만(업로드 금지). CCTV 사람은 CCTV 시스템 시제품 결정이 먼저라 제외. B3(`PatchPlanForProgram`·`HoldForProgram`)는 S3 뒤 사용자 결정 전까지 손대지 않는다.
> 지난밤 기록: `night/REPORT_2026-12-09.md`(결과·결정 기록·Play 확인 요령 전부). S3a 1회차 stash(`stash@{0}`)는 **쓰지 않는다**(사용자 결정: 깨끗한 src에서 다시 이식).
> Rojo가 꺼지면 실행기가 단계를 돌리지 않고 기다린다. 단계 중에 Rojo가 꺼진 것을 알면 src를 더 고치지 말고 `[!] Rojo 끊김`으로 막는다.
> **S3 사슬 규칙(2026-12-10):** S3a1→S3a2→S3a3→S3b→S3c1→S3c2는 `DirectionService`를 이어 고친다. 앞 S3 단계가 `[!]`이면 뒤 S3 단계는 착수하지 말고 `[!] 선행 S3 막힘`으로 넘긴다(P2·B1·B5r은 S3와 무관하게 진행 가능).
> **턴 절약:** 지난밤 60턴 한도로 4번 끊겼다. 단계 줄의 유니티 줄 번호부터 읽고(파일 전체 읽기 금지), 구현 중 테스트는 `DirectionFxTests` 하나만, 전체 검사는 단계 끝 1번.

## 단계
- [x] S0 기준선 확인: Studio(야간 근무)·Unity·Rojo 연결 → Studio `DirectionService` 소스가 src와 같은지(CR 제외 바이트 수) → 편집 rbx_check → Play 서버 전체 테스트(+`DirectionFxTests`) → 「기준선」에 기록. 코드 수정 없음. 실패가 있어도 기록만 하고 [x].
- [x] P1 배터리 10% 미만 비춤 거리 연결(사용자 결정: 범위 A) — `night/notes/B4.md` §4 A 그대로: 덤프 `battery` 절 → regen-data → `BatteryRules.BeamRange(charge)`(m, 충전량 nil이면 기본) → `SensorService.litTarget` 연결 + 유니티 `BatteryTests:63·:84·:182` 대응 테스트. 연출 ④ `HallFigure`가 같은 함수를 쓰므로 S3보다 먼저.
- [x] S0b 기준선 재확인(2026-12-10 밤 시작, v128 기대) — S0과 같은 절차. v128이 아니거나 숫자가 아래 「기준선」 P1 값과 다르면 기록만 하고 [x]. 코드 수정 없음.
- [x] S3a1 연출④ 시야 밖에서 사라지기 — 유니티 `Flow/Direction/UnseenDespawn.cs`(137줄, 62차) + `DirectionStage.cs` 호출 3곳(667·692 소년 `mob.boy`·751). 위반 놀람 `ViolationScare.Holds` 확인 포함.
- [x] S3a2 연출④ 원거리 힐끗 — 유니티 `DirectionStage.cs` 1911행 부근 `TensionDirector.FakeGlimpse` 블록만.
- [x] S3a3 연출④ 복도 끝 모형 상시 서 있기 — 유니티 `Flow/Direction/HallFigure.cs`(297줄) + `DirectionStage.cs` 452·573·2127행(비춤 거리는 P1의 `BatteryRules.BeamRange` 사용).
- [x] S3b 연출④ 노란 얼굴 문 열기·접근 — 유니티 `DirectionStage.cs` 1225행(`fixedAt.RevealDoor`)·1529행 `RevealDoor` + `StageAnchor.cs`의 RevealDoor 필드. 기준점 자리는 MapData에 있는지 먼저 확인(없으면 `[!]` 데이터 없음).
- [x] S3c1 연출④ 창밖 노란 얼굴(`stage.window.man` 덮어쓰기) — 유니티 `Flow/Direction/WindowFace.cs`(448줄) + `DirectionStage.cs` 459~462·573·2101행(2초 응시하면 달아남, 지우지 않음).
- [x] S3c2 연출④ 사람 나무 자리 고르기·자라기 — 유니티 `Flow/Direction/HumanTreeGrowth.cs`(736줄)·`TreeSpots` + `DirectionStage.cs` 275~376·567·607·2093행. 크면 「자리 고르기+현관 복귀」까지만 하고 나머지는 「인계 메모」에 남긴 뒤 [x](남은 부분은 §4 미이식에 1줄).
- [x] P2 새 밤 시작 때 전체 문 초기 상태로 되돌리기(사용자 결정) — 유니티는 날마다 근무 씬을 새로 열어 문이 씬 초기 상태로 돌아감. Roblox: 서버 시작 때 Openable 문의 초기 열림/잠김 상태를 기억 → 새 밤 시작(`night`/다음 날)에 복원. **붙잡힘 재시작(`NightRestarted`)에서는 되돌리지 않음**(유니티 `NightRunDriver.OnNightRestarted` 295행과 1:1). Play: `enc 110002` → `endnight` → `night 2`에서 `corridor.door.auto` 닫힘 확인.

### 2026-12-22 (대화 세션, 복사본 placeId 82882057791080에서 작업)
- [x] N1 메인 이관 기반: `DevTools.PlaceSteps`·`PlaceManifest`, 장부 `docs/복사본_메인_이관.md`, 기준 `docs/place_manifest_copy.txt`.
- [x] N2 경비실 버티기: 유니티 `GuardRoomLoiter`·`NightRun.Camp`·`GuardRoomCamp`(CCTV 얼굴 화면 제외).
- [x] N3 현관 인체 나무 응시(울렁임·감각 축)·끌림·알아봄/떠남 소리 키: 유니티 `HumanTreeGrowth`.
- [x] N4 5일차 피날레 판정 Core만(`FinaleWatch`). 구동기·연출은 연결하지 않음(태블릿 P4 필요).
- [x] N5 몸 계기(`BodyMeter`): 코드·테스트는 있음. v5에 저장됨(2026-12-22). 정기 눈 깜빡임 Play 확인만 남음. 확인할 때 화면 fps를 같이 잰다. fps가 낮아 안 보이면 「미확인」으로 적고, 편집 rbx_check·RunAllTests 실패 0이면 저장하고 [x](사용자 결정 2026-12-22).

### 다음 실행: 역설·변조 이식 (사용자 결정 2026-12-22)
> **사슬:** X1→X5는 같은 파일(`NightRun`·`NightRunDirection`)을 이어 고친다. 앞 X가 `[!]`이면 뒤 X는 착수하지 말고 `[!] 선행 X 막힘`으로 넘긴다. 예외: X6은 앞 단계가 막혀도 된 것까지만 확인한다.
> **CCTV(사용자 결정):** Roblox에 CCTV가 없어 풀 수 없는 역설은 코드는 그대로 옮기고 추첨 후보에서만 뺀다. 스위치 하나(예: `ParadoxPlanner.CctvAvailable = false`)로 모으고, 테스트는 켠 상태(유니티와 같음)와 끈 상태를 둘 다 본다. 대상: 패턴이 「CCTV로」인 수칙, 빈 방 채널을 쓰는 K2(110030), 단서나 점검이 CCTV를 요구하는 회피 불가 쌍(K1xK-1·K2xK-1은 단서를 확인하고 정한다).
> **데이터:** 문구·확률·초는 손으로 적지 않는다. `nightduty_rbx_coredump.cs` → `core_payload.py` → `CoreData.luau`(regen-data 절차). 난수가 드는 편성은 `nightduty_rbx_coregolden.cs`에 연산을 더해 유니티와 같은 시드로 비교한다.
> 유니티 경로는 `Assets/_Game/Scripts/` 기준. 범위 밖: 태블릿 화면(P4)·변조 글자 효과·소리·CCTV. 문자와 수칙 글은 지금의 임시 HUD(`NightHud` "log"·"rules")로만 보인다.
- [x] X1 그날의 빈 칸 — 유니티 `Direction/NightRun.Direction.cs` 61~90행(`WildcardPool`·`PlanWildcard`)을 `NightRunDirection:_beginDirection`에 연결. 받는 쪽 `TensionDirector:SetWildcard`는 이미 있음. DT `Day_Table.Wildcard`와 설정 390174가 CoreData에 없으면 덤프에 추가. 테스트: 후보가 최고 축을 따르는지, 1일차에는 없는지, 재시작해도 유지되는지.
- [x] X2 역설 데이터와 편성(Core만, 게임에 연결 안 함) — 유니티 `Paradox/ParadoxCatalog.cs`·`Paradox/ParadoxPlanner.cs`(회피 불가 `PlanUnavoidable`은 X4). 덤프에 수칙별 역설 칸(문자·안전 방식·단서·대상·CCTV 공간·변조본)과 설정 390073~390082 추가. 테스트: `Tests/EditMode/ParadoxTests.cs` 45~148행 이식 + 편성 골든. 새 `ParadoxTests`를 `RunAllTests`의 `SUITES`에 넣는다.
- [x] X3 역설 진행과 밤 연결 — 유니티 `Paradox/ParadoxRun.cs` + `Direction/NightRun.Paradox.cs`(빈칸 해독은 DT 390007 기본값을 따름). `NightRun`의 Tick·Send·`_onFinalSettled`(「뒤 단계: ParadoxSettled」 자리)·재시작 복원·「지시를 따름」 기록·`DisplayDeck`의 변조본/검은 줄에 연결. 서버 판정은 언제나 수칙 원본. 테스트: `ParadoxTests.cs` 169~477행 중 태블릿 화면을 보지 않는 것. DevMode에 역설 강제 발송(`DebugSendParadox`) 추가.
- [x] X4 회피 불가 역설(Core만) — 유니티 `Paradox/UnavoidableCatalog.cs`·`UnavoidableRun.cs` + `ParadoxPlanner.PlanUnavoidable`. 덤프에 수칙 함정 칸과 설정 390079·390080 추가, 표에 없는 쌍 2개(S5xH3·H4xT1)도 덤프로 뽑는다. 테스트: `ParadoxTests.cs` 493~591행.
- [x] X5 회피 불가 역설 밤 연결 — 유니티 `Direction/NightRun.Unavoidable.cs` + `NightRun.Program.cs` 50~75행(`ForcedRules`·`ConfirmUnavoidable`). Roblox `NightRun.ForcedRules`와 `TensionDirector:SetUnavoidable`·`EmptyRoomChannel`은 자리가 있음. 재입실 금지가 점검 보고·지시에 주는 영향까지 옮긴다. 위반 얼룩은 표시라서 뺀다. 테스트: `ParadoxTests.cs` 619~780행 중 화면을 보지 않는 것.
- [x] X6 Play 검증(코드 수정 없음) — ① X1~X5: `night 4`에서 첫 역설(110006) 문자 도착 → 안전한 읽기 → 끝남, 붙잡힘 재시작 뒤 문자 유지. ② 12-10 B3에서 Play로 못 본 것: 조우 앞 지시 대기·유도 문자·03:30 시계 붙듦. 「결과」에 표로 적고, 버그는 재현 방법과 원인 추정만.

## 추가 작업 (본 단계가 다 끝나거나 막힌 뒤, 위에서부터)
- [x] B1 연출 ②~④ 코드에서 테스트가 빠진 곳 보강(테스트만 추가, 본 코드 수정 금지) — 후보: S1a `BatteryService` 소등(끔·켜기 막힘·R 거부·교체 취소)·화장실 잠금, S3 새 순수 계산.
- [x] B5r Play 재검증(지난밤 B5는 Studio에 S3a 미검토 코드가 남았을 수 있어 무효 처리): 120008 모형 급습(비춤/시야 밖 → 달려옴 → 켜짐 점프스케어·넘어짐 / 꺼짐 스침)·120009 소등 중 손전등 끔·R 거부·120003 화장실 잠금 + S3 새 연출(완료된 것만) + P2 문 초기화를 DevMode로 확인해 「결과」에 표로 기록. 버그는 재현 방법·원인 추정만, 고치지 않음.
- [x] B4a Play 검증(코드 수정 없음): 붙잡힘 재시작 경로 — 실제 붙잡힘(Dev로 판정 위반 등)을 일으킨 뒤 `restart` → P2 「재시작 땐 문 유지」(`enc 110002` 자동문 열림 유지)·연출 clearAll(모형·창밖 얼굴·사람 나무 거둠)·재시작 이동을 확인해 「결과」에 표로 기록. 버그는 재현·원인 추정만.
- [x] B4b Play 검증(코드 수정 없음): B5r에서 못 본 S3a1 시야 밖 사라지기(`mob.boy`·`mob.corpse` 대역 — 조건 맞춰 세운 뒤 등 돌리면 `UnseenAwaySeconds` 뒤 지워지는지·중단 시 시체 즉시 지움)·S3c1 창밖 얼굴 2초 응시 달아나기를 DevMode로 확인해 「결과」에 기록.
- [x] B4c 조사 메모(코드 수정 없음): 120008 급습 뒤 모형이 플레이어 지난 자리(x≈-83)에 남는 것 — 유니티 `HallFigure.cs`·`DirectionStage.cs` 급습 끝 처리(제자리 복귀/지움/남김)를 줄 범위로 읽고 Roblox `DirectionService`·클라 대역과 비교해 `night/notes/B4c.md`에 차이·고칠 곳 후보만 적기.
- [x] B4d 조사 메모(코드 수정 없음): X6 버그 「110006 자연 응시 안전한 읽기 안 끝남(`JudgeId=rule.C2.boy` 0개)」 — 변경기록 §4는 `C2.boy`를 12-08 Play 확인으로 적었으니, 그 뒤 `DirectionService.spawnStandIn`/클라 대역의 판정 대상 붙이기(120001 `mob.boy`)와 유니티 `DirectionStage` 소년 세움(667·692)·`ParadoxRun` 안전한 읽기 대상 찾기를 줄 범위로 대조해 `night/notes/B4d.md`에 원인·고칠 곳 후보만 적기.
- [x] B4e Play 검증(코드 수정 없음): X5 회피 불가 역설 — 새 Play `night 3`에서 Dev `unavoidable`(또는 임시 서버 Script로 신뢰 축 올림) → 강제 수칙 표시·빈 방 채널 → 그 공간을 나간 뒤 재입실 금지(`run.Unavoidable.Banned`)·점검 보고 거절(SpaceClosed)·붙잡힘 `restart` 뒤 금지 유지·근무일지 `Unavoidable` 기록을 「결과」에 표로 기록. 버그는 재현·원인 추정만.
- [x] B4f Play 검증(코드 수정 없음): 변경기록 §4 「조우 때 생기는 판정 대상」 미확인 `rule.S5.figure`·`rule.L3.face`·`rule.C2.legs` — 해당 조우를 `enc`로 세운 뒤 서버에서 `JudgeId` 파트 존재·위치와 응시 판정(SensorService 대상 잡힘)을 재서 「결과」에 표로 기록(B4d와 같은 원인인지 함께 적기).

## 기준선
- 지난 측정: 2026-12-09 06:21경, 플레이스 v121 — 편집 rbx_check 실패 0/경고 1 · Play 서버 Sensor 38·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536·DirectionFx 49 전부 실패 0. S0에서 다시 재서 갱신한다.
- **S0 (2026-12-09 낮, 대화 세션):** v121 그대로 — Studio `DirectionService` = src (CR 제외 37,173바이트) · 편집 rbx_check 실패 0/경고 1(같은 경고 4개 기준점) · Play 서버 Sensor 38·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536·DirectionFx 49 전부 실패 0. Unity ready, 콘솔 에러 0(CLI 호출 기록 1건 제외).
- **오늘 밤 비교 기준(P1 뒤, v128):** 편집 rbx_check 실패 0/경고 1 · Play 서버 Sensor 44·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536·DirectionFx 49 전부 실패 0.
- 실행 팁(2026-12-09 변경): 편집 rbx_check는 맵·구조만 본다(단위 테스트 안 돌림 → Studio 재시작 불필요, RbxCheck Clone require → 함수 호출, 2~3초). 단위 테스트 8종은 새 Play 서버에서 `require(ServerStorage.DevTools.RunAllTests).start()` → 다른 호출로 `.read()`(「테스트: 실패 n (8/8종)」이 나올 때까지).

- **2026-12-22 시작 기준(복사본, 변경 전):** 편집 rbx_check 실패 1(Interactable `Enabled` 누락 2개)/경고 2 · Play 8종 실패 0(Sensor 57·Core 162·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2536·DirectionFx 59).
- **2026-12-22 중단 시점(N5 코드 포함, 저장 안 됨):** 편집 rbx_check 실패 0/경고 2(SpawnLocation 위치, 수칙 기준점 4개) · Play 10종 실패 0(Core 170·Camp 79·Body 45, 나머지는 시작 기준과 같음).

## 인계 메모
- **B4f 완료(2026-12-22 21시대, 복사본 v10, 코드 수정 없음):** 표는 「결과」 B4f. L3.face·S5.figure는 생기고 비춤에 잡힘, C2.legs는 유니티도 안 만듦(52차 뒤 AnchorId 쓰는 조우 없음) → rbx_check 경고의 C2.legs·S5.figure도 C2.boy처럼 오경보.
- 차이 1건(고치지 않음): 복도 끝 모형 `rule.S5.figure`는 유니티 `HallFigure.Place` 190행이 `Dress(_figure, true, …)`로 **몸 응시 상자**를 붙이는데, Roblox `DirectionService.sampleHall`은 `spawnStandIn`이 `StandInShapes`(`mob.dummy.stand` Gaze=false)를 따라 0.2스터드 Point로 만든다 → 응시 신호에 안 잡힘. 지금은 응시를 쓰는 곳(FixedMobStare 목 꺾임)이 미이식이라 판정 영향 없음. 목 꺾임을 옮길 때 `spawnStandIn`에 gaze 인자를 더할 것.
- 응시·비춤 실측법: Play 중 임시 서버 Script로 `SensorService.Emitted`를 듣고 `GazeSample`/`BeamSample`의 TargetId를 셈(execute_luau의 require는 별도 사본).
- **B4e 완료(2026-12-22 21시대, 복사본 v10, 코드 수정 없음):** X5 회피 불가 역설은 Play에서 다 맞게 돈다(표는 「결과」 B4e). 다음은 B4f.
- 보는 법: 임시 서버 Script로 `night 2`에서 신뢰 축을 올림(구간 3=값 26, 4=값 42) → `Paradoxes:MarkUnavoidable(nil)` → `night 3`면 진짜 `S2xScience`가 걸림. `minute 17` → `order` 4번(과학실 135014·135013 지시) → 과학실 (-95,8,45)에 서 있으면 약 23분에 `cue.glass`가 저절로 울림.
- 발견: CCTV를 끄면 3일차 **가짜** 후보가 0개다(K1·K2는 CCTV, C2xC-3은 4일차만, H4xT1은 고정 편성이라 빠짐). 「회차 첫 회피 불가는 가짜」 규칙 때문에 실제 게임에서는 4일차 C2xC-3이 걸린 뒤에야 진짜가 나온다(사용자 판단 필요하면 그때).
- 근무일지: 재시작 뒤 수칙 판정은 「NotTriggered」로 돌아가지만 「불가피」 표시는 남는다 — 유니티 `NightRun.Unavoidable.cs`도 `_unavoidableBroken`을 Begin·Dispose에서만 비워서 동작이 같다.
- **B4d 완료(2026-12-22 18시대, 복사본 v10, 코드 수정 없음):** X6 버그는 절차 문제 — `enc 120001`은 유니티·Roblox 모두 AnchorId가 없어 `rule.C2.boy`가 안 생김. 편성은 120001→120002로 합침(`ProgramDirector.MergedInto`), `enc 120002`면 대상 1개(@-88,7,26)가 생기고 자연 응시로 안전한 읽기 끝남. 메모 `night/notes/B4d.md`(고칠 곳 후보 3: 절차·Dev `enc` 합치기·rbx_check 경고 오경보). B4f는 `enc`로 세울 때 합쳐진 조우·AnchorId 있는 조우인지 먼저 볼 것.
- **X6 완료(2026-12-22 야간 시도 3, 복사본 v10, 코드 수정 없음):** 표는 「결과」 X6. 버그 1건: 110006 안전한 읽기(EyesOnly, 대상 `rule.C2.boy`)가 자연 응시로 끝나지 않음 — 맵·클라 대역 어디에도 `JudgeId=rule.C2.boy` 파트가 없음(rbx_check 경고의 MapData 기준점 누락과 같은 원인 추정). 볼 곳: MapData 기준점·`spawnStandIn`이 120001 `mob.boy`에 응시 대상을 붙이는지.
- 역설 문자는 판정 구간(16분~)에서만 나감 — 00:05 `enc 120001`은 문자 없음(정상), `minute 17` 뒤 Confront에서 발송.
- 실행 중 NightRun 상태는 Play 중 임시 서버 Script(`require(ServerScriptService.Services.NightService).RunOf(p)`)+BindableFunction으로 읽음. 유도·붙듦은 `Tension:Head()`·`HeadOpen`·`run._guides`·`ClockHeld()`.
- 1·2회차는 기록 없이 끊김(Play 켜진 채 발견) — 이번엔 Play 하나에서 묶어서 봄.
- **X5 완료(2026-12-22 야간 시도 1, 복사본 v10) → 다음 X6:** `Core.NightRunUnavoidable` — 덱 편성 전 `_planUnavoidable`(빈 방 채널+쌍 → ForcedRules)·뒤 `_confirmUnavoidable`·`_planParadox` 안 `_beginUnavoidable`(디렉터 `SetUnavoidable`·`EmptyRoomChannel`)·Send/Tick `_unavoidableObserve`·재시작 단서 유지·`UnavoidableBrokeFor`(근무일지 `Unavoidable`).
- `NightRun.BannedSpace`·`ForcedRules` 필드는 없앴다 → 재입실 금지는 `run.Unavoidable.Banned`(보고 거절·지시·Duties·Camp·NightService Describe가 이것을 읽음).
- Dev `unavoidable`(= `DebugStageUnavoidable`). 실제 게임은 신뢰 구간 3 이상이어야 편성되므로 X6에서 보려면 서버 임시 Script로 신뢰 축을 올린 뒤 `night 3`(진짜는 `run.Paradoxes:MarkUnavoidable()` 뒤 구간 4).
- 시험에서 seed 탐색으로 진짜 `S2xScience`가 3일차 고정 편성에서 걸림(과학실 문자 → 나가면 재입실 금지 → 보고 SpaceClosed) 확인.
- 기준: Paradox 462→482, Core 183(이번에 CoreTests는 안 고쳤는데 X4 기록 181과 다름 — 원인 미확인). RunAllTests 11종 실패 0.
- **X4 완료(2026-12-22 야간 시도 2, 복사본 v9) → 다음 X5:** `Core.UnavoidableCatalog`(Kind·Def `:Has`/`.Id`·`Find`·`Feasible`·`Placed`·`NoReentry`, `FixedSchedule`은 ProgramDirector 값 복사 — 테스트만 false), `Core.UnavoidableRun`(Step None/Staged/Banned·`Observe(s,current,spacePending,itemPending)`·`ForceStage`·`ResetEpisode(keepExitArmed)`).
- `ParadoxPlanner:PlanUnavoidable(day,band,inspections,canForce,allow)`·`:MarkUnavoidable(def)`·`.UnavoidableNeedsCctv(def)`(CCTV 끔이면 K1xK-1·K2xK-1 제외). `PickEmptyRoomChannel`은 X2부터 있음 — X5에서 덱 편성 앞에 굴려 `_planParadox`에 넘길 것.
- X5 자리: `NightRunParadox` 머리 주석 「아직 없음(X5)」, `_planParadox`는 아직 `unavoidable=nil, emptyRoomChannel=-1`.
- CoreData `Paradox.Unavoidable`(Entries 9·NoReentry·ChainWindowSeconds 15)은 1회차가 덤프로 생성 — `export/CoreData_x4.luau`와 src가 바이트 같음 확인.
- 기준: Paradox 305→462, Core 181. RunAllTests 11종 실패 0.
- **X3 완료(2026-12-22 야간 2회차, 복사본 v8) → 다음 X4:** `Core.ParadoxRun`(순수 상태기계)·`Core.NightRunParadox`(NightRun 확장: `_planParadox`·`_paradoxObserve/Tick/Settled/AfterRestore`·`DebugSendParadox/DebugSafeRead`) + Bus `MessageSent`·`ParadoxEnded`·`SafeReadConfirmed`, `NightService`가 문자를 "log"에 넣고 끝나면 뺌. Dev `paradox <id>`·`saferead`.
- **고친 버그:** `ParadoxPlanner.Plan`(클래스)이 같은 이름의 편성 메서드 `:Plan`에 덮여 있었다 → 클래스는 `ParadoxPlanner.ParadoxPlan`(.new·.None)으로 바꿈. X4는 이 이름을 쓸 것.
- X4 자리: `NightRunParadox` 머리 주석의 「아직 없음」(회피 불가·`PickEmptyRoomChannel`), `_planParadox`는 지금 `unavoidable=nil, emptyRoomChannel=-1`로 부른다.
- 기준: Paradox 197→305, Core 177(1회차 변경 포함). RunAllTests 11종 실패 0.
- **X2 완료(2026-12-22 야간, 복사본 v7) → 다음 X3:** 문구표 `Shared.Core.ParadoxCatalog`(Find·Subtle·Blacked + 유니티 `ParadoxRun.SpaceOf/SpaceOfChannel`을 여기 둠 — X3 ParadoxRun은 이걸 쓸 것), 편성기 `Core.ParadoxPlanner`(`.Plan` = ParadoxPlan 클래스, `.None`).
- CCTV 스위치 `ParadoxPlanner.CctvAvailable`(기본 false): 모호 역설 추첨에서 「CCTV로」(110031)·K2(110030)만 뺀다. X4 회피 불가 쌍도 이 스위치로 거를 것. 테스트는 run() 안에서 true로 두고 끝나면 되돌림.
- 덤프: coredump 끝에 최상위 `paradox` 절 → CoreData `Paradox`(추가만). 골든: coregolden 14절 `paradox`(시드 40×1~5일차, 몰이 난수 `seed+500`) → `CoreGolden.inspection.paradox`. X4는 이 절에 390079·390080이 이미 있음(`UnavoidableFakeMinBand`·`UnavoidableRealMinBand`).
- `unavoidable` 인자는 `:Has(id)`와 `.Id`만 쓴다 — X4 UnavoidableDef를 이 모양으로. PlanUnavoidable·MarkUnavoidable·`_unavoidableInRun`은 X4에서 Planner에 더한다.
- 기준: Paradox 197 추가, Core 170→173(실패 0). RunAllTests 11종.
- **X1 완료(2026-12-22 야간, 복사본 v6) → 다음 X2:** `NightRunDirection`에 `HighestSensory`·`WildcardPool`·`_planWildcard`(`_beginDirection` 끝에서 호출) 추가. 재시작은 `_beginDirection`을 안 불러 빈 칸이 유지됨.
- 덤프 `nightduty_rbx_coredump.cs` encounter 절에 `Wildcard{ByDay,Window,Pool}` 추가 → CoreData `Encounter.Wildcard`(추가만). X2도 같은 파일에 절을 더하면 된다(`eval_file`로 그 파일 경로를 바로 넘기면 됨, 결과는 `export/core_data.json`).
- 생성기 출력은 `export/_scratch/`가 없어 실패 → `export/CoreData_x1.luau`로 뽑아 diff 후 `cp`. X2는 `export/CoreData_x2.luau` 식으로.
- Bash에서 `$TEMP`·`$(...)` 변수 쓰면 권한에 막힘 → 경로를 문자 그대로 쓰고 명령은 하나씩.
- Unity 콘솔 경고 1·에러 0(시작 시점). TensionTests 기준 2536 → 2566.
- **N5 완료(2026-12-22 야간, 복사본 v5) → 다음 X1:** 정기 깜빡임은 미확인(무인 실행 중 Studio 화면 5fps). 사람이 Studio 창을 앞에 두고 30fps 이상에서 다시 볼 것.
- 조도 축은 밤 안에서 `Apply` 음수로 내려가지 않았다(92 유지) → 층 변화를 다시 보려면 새 Play에서 처음부터 올릴 것. `night 4` Dev 명령도 축을 0으로 돌리지 않았음(관찰).
- 클라 `SetAttribute`는 서버로 안 넘어간다 → 서버 임시 Script는 `task.wait` 지연으로 시점을 맞출 것.
- 깜빡임 관찰은 화면이 아니라 `PlayerGui.BodyBlink.Lid`의 `BackgroundTransparency` 변화 신호로 재면 fps와 무관하게 「그려졌는지」를 알 수 있다.
- **2026-12-22 중단 → 다음은 N5 마무리:** 정기 깜빡임을 Play에서 보지 못했다. 층 4 간격은 10~20초인데 45~50초 동안 경계 신호의 느린 깜빡임만 1번 보임. 그때 화면이 초당 약 5프레임이라 0.12초 깜빡임이 한 프레임(0.2초) 안에 끝나 안 그려진 것으로 추정(미확인). Studio 창을 앞에 두고 다시 잴 것. 볼 곳: 클라 `BodyMeter.luau`의 `blink`(시간을 먼저 더하고 그린다).
- Play 화면의 Esc 메뉴가 열려 있으면 `Paused`라 깜빡임·끌림이 멈춘다. 시험 전에 메뉴가 닫혔는지 볼 것.
- N5 코드는 편집 rbx_check 실패 0/경고 2·RunAllTests 10종 실패 0을 다시 확인하고 복사본 v5로 저장했다(2026-12-22).
- `STEP_PROMPT.md`의 Studio 선택 줄을 복사본(82882057791080)으로 바꿨다(2026-12-22). 메인은 열거나 저장하지 않는다.
- **B4c 완료(2026-12-10, v148, 코드 수정 없음):** x≈-83에 남는 것은 급습 대역(120008 id)이 vanish로 투명해진 것 → 조우 Result(Confront 16s 창 끝)에 Destroy. 유니티 `MannequinRush.Vanish`+`DirectionStage` 2151 `Destroy`와 같음 → 버그 아님. 메모 `night/notes/B4c.md`.
- 검증 때 대역 「남음」은 위치만이 아니라 `PrimaryPart.Transparency`를 같이 볼 것.
- 남은 조사 후보: B4a·B4b 관찰(붙잡힘 때 lingering 시체가 restart까지 남음) — 유니티 `_lingering` 정리·밤 닫힘 Cleanup 경로.
- **B4b 완료(2026-12-10, v148, 코드 수정 없음) → 다음 B4c:** 표는 「결과」 B4b. 소년은 `enc 120001`(stage.boy.seat (-88,7,26), (-76,10,26)에서 보임), 시체는 `enc 120012`(교실 (-80,10,26)에서 -X로 보면 (-86,5,24)에 떨어짐, 창 9초가 짧아 2초 안에 Result).
- 조우 중 붙잡힘(Aborted)은 Play 전용 임시 서버 Script가 `DevCommand.OnServerEvent`를 듣다가 `enc` 뒤 `task.delay`로 축 +100을 넣는 방식이 타이밍이 맞음.
- 관찰: 결과가 난 뒤 남은(lingering) 시체는 붙잡혀 밤이 닫혀도 보는 동안 그대로 남고, `restart`(clearAll)에서야 지워짐 — 유니티와 같은지 미확인(B4c와 함께 볼 후보).
- **B4a 완료(2026-12-10, v148, 코드 수정 없음):** 표는 「결과」 B4a. 실제 붙잡힘은 Play 중 서버에 임시 `Script`(ServerScriptService, Source 지정)를 넣으면 **실행 중인 모듈을 공유**한다 → `NightService.RunOf(p).Axes:Apply(2,100,…)`+`run:Tick(0.1)`로 붙잡힘 → Dev `restart`. execute_luau의 `require`는 별도 사본이라 안 됨.
- 붙잡히는 순간(재시작 전) 모형·창밖 얼굴이 이미 사라지고 사람 나무는 현관으로 돌아가 있음(밤 닫힘 처리) — 유니티와 같은지는 미확인(B4c와 함께 볼 후보).
- 임시 스크립트는 끝나면 `Destroy`(Play 정지로도 사라짐). B4b도 같은 방법으로 조건을 맞출 수 있다.
- **B5r 완료(2026-12-10, v148, 코드 수정 없음):** 표는 「결과」 B5r. 새로 안 것: Dev `restart`는 붙잡힘이 없으면 종류 0·횟수 0으로 **아무것도 안 함** → P2 「재시작 땐 문 유지」와 연출 정리(재시작)는 Play로 아직 확인되지 않음(붙잡힘을 실제로 일으켜야 함).
- 화장실·문 위치는 모델 피벗(y -8, 엉뚱함)이 아니라 `ClosedCFrame` 평균으로 볼 것: 화장실 출입문 `51_DoorNarrowSolid (4)`(84,9,18), 소녀 칸 앞 (62,10,20)에서 보여야 함(72,9,18에서는 칸막이에 가림).
- 복도 끝 모형은 클라 대역 id가 `hall.figure`(서버 `HALL_ID`), DirectionLocal 속 모델 이름이 `mob.dummy.stand`(대역 모양) — 찾을 때는 모델 이름으로. 급습 뒤 모형이 플레이어 지난 자리(x≈-83)에 남아 있음 — 유니티와 같은지 미확인(조사 후보).
- Play 중 screen_capture는 카메라 인자 없이 클라 카메라를 고정해도 회색 빈 화면 → Play 스크린샷은 더 시도하지 말 것.
- **B1 완료(2026-12-10, v148) → 다음 B5r:** SensorTests에 R 거부(`SwapRefusal` 6건)·소등(`BlackoutStart/End` 7건: 켜기 막힘·R 막힘·손전등 끔·교체 취소+예비 반환·겹침 수 세기) 추가. 기준 Sensor 44→57.
- 테스트의 `require`는 Start 안 된 별도 모듈 사본 → `FlashlightService.CanTurnOn`(Start가 덮어씀)은 테스트로 못 봄. 소등 중 켜기 거부 실제 동작은 B5r Play(120009)에서 확인.
- 화장실 잠금·클라 HumanTree/TreeSpots 계산은 local 함수라 본 코드 수정 없이는 테스트 불가 → 넣지 않음.
- **P2 완료(2026-12-10, v147) → 다음 B1:** `DoorService` 등록 때 `startProgress`·`startLocked` 기억 → `ResetAll()`(신호 없이 즉시 자세·IsOpen·Locked·Prompt 복원, 움직임·덜컹 취소).
- 호출은 `NightService.Begin`의 `BeginNight` 바로 뒤 1곳(연출 clearAll의 문 닫기·재잠금 뒤에 덮음). `Restart`에서는 안 부름.
- Dev 확인: `enc "110002"`(문자열 인자) → 자동문 `07_DoorNarrowSolid (8)`(-88,-7,79) 열림 · `doors true` 59개 → `restart` 유지 → `endnight`→`night 2` 59개 모두 시작 상태.
- 단위 테스트는 안 넣음(서버 인스턴스 의존). B1에서 넣을 거면 DoorService에 순수 부분이 없으니 Play 확인으로 대신.
- **S3c2 완료(2026-12-10, v145) → 다음 P2:** 사람 나무 = 현관 나무. 서버 `sampleTree`(서는지·키 → "tree") · 조우 120011 대면을 잡아 두고 "treeOut" → 클라 `Controllers/HumanTree`가 안 보일 때 복도 자리(TreeSpots) 고름 → "treePlaced" → 서버가 H1 대상 붙이고 대면 이음 · 결과/중단이면 "treeHome".
- CoreData `Encounter.Tree` 추가(덤프 `nightduty_rbx_coredump.cs` Tree 절, DT 390234·390235·Fx 421801 + TreeSpots 상수).
- Dev 확인: `night 3` → 현관 나무 (-21,8,61) 1.5m · `enc 120011` → 시작 자리(-43,7,63)에서 약 20초 뒤 「뒤·옆 9.4m」 (-76,8,57) · 60초 창 끝나면 현관으로. 복도 단면 85곳.
- 남은 것(§4에 1줄): 응시 울렁임·감각 축(AddLobbyTreeStare, Core)·끌림·알아봄/떠남 소리·고개 돌림·줄기 충돌체·TreeNow.
- **S3c1 완료(2026-12-10, v143) → 다음 S3c2:** 창밖 노란 얼굴은 서버 `placeWindow`(조우 Present 때 `placeOrBorrow`) + 클라 대역 id `window.face`(SuitMan이 borrow) + `sampleWindow`(Sampled마다: 새 편성·창밖 밤 아님·달아남).
- 응시 카운터는 Core `NightRun:_windowGazeObserve`(NightRunDirection) — `_beginCore`에서 `_resetWindowGaze`.
- Dev 확인: `night 3`(창밖 밤 고정) → `enc 120014` → 얼굴 @74,9,62~63(밖) · 응시 상자 x≈69.3(방 쪽). 도서관 (63,9,63)에서 +X로 2초 보면 달아남.
- S3c2 사람 나무도 같은 방식(DropPresented 573·Cleanup 2093 `HumanTreeGrowth.Owns`)으로 별도 클라 id + borrow를 쓰면 된다.
- 도서관 창 앞 Play 스크린샷도 검게 나옴(DevLight On) — Play 스크린샷은 B5r에서 다른 방법.
- **S3b 완료(2026-12-10, v142) → 다음 S3c1:** 문 열기는 서버 `spawnStandIn`에서 고정 자리 `RevealDoor`가 있으면 `revealDoor`(entry.undo로 닫기·재잠금). 대상 = `18_DoorWide (2)`(도서관 정문, JudgeId 없음).
- `closedCenter`를 `spawnStandIn` 위로 옮김(화장실 문도 같은 함수 사용).
- S3c1 `stage.window.man`은 MapData에 GazeProxy까지 있음(47.5,3.7,101.6). 유니티 `WindowFace.cs`는 448줄 — 줄 범위로 읽을 것.
- 도서관 정문 앞(38,9,47)도 DevLight On Play 스크린샷이 검게 나옴 → Play 스크린샷은 B5r에서 다른 방법(클라 카메라 직접 지정) 시도.
- **S3a3 완료(2026-12-10, v140) → 다음 S3b:** 복도 끝 모형은 서버 `DirectionService.sampleHall`(Sampled마다) + 클라 대역 id `hall.figure`. 조우 120007은 클라 `borrow`로 그 모형을 빌려 쓰고 clear가 지우지 않음.
- 5일차 급습: 복도에서 손전등이 가슴·머리(1.2·1.65m)에 닿으면 `run:TriggerStanding(120008)`(Core 새 함수). Dev 확인: `night 5` → 모형 서쪽 5m에서 모형을 보고 `FlashlightState(true)` → 「밤새 서 있던 120008 — 곧바로」·모형 물러남.
- clearAll(새 밤·재시작·DayEnded)이 모형도 거두고 다음 샘플에 다시 세운다. 목 꺾임(FixedMobStare)·사망 컷신 중 숨김은 미이식.
- 모형 자리 Roblox (-113,8,62). 이 근처는 DevLight를 켜도 화면이 검게 찍힘(S3a3 스크린샷).
- **S3a2 완료(2026-12-10, v138) → 다음 S3a3:** 원거리 힐끗은 서버 `onFake` → `glimpse{day}` → 클라 `Controllers/DistantGlimpse`(Init·Play·Update·Clear, `DirectionController`가 clearAll에서 Clear).
- Dev 확인: `DevCommand("night",3)` → `DevCommand("enc","fake.glimpse")`. 시작 자리(-44,7,63)·zone 1·3·4·5는 「자리 없음」(트인 12~22m가 없음), zone 2·6은 찾음. Play 중 카메라 방향은 루트를 돌려도 안 바뀜.
- S3a3 `HallFigure`는 `BatteryRules.BeamRange(charge)`(P1)를 쓴다. 대역 모양 없는 id(`mob.girl.stand`·`mob.blackman.glimpse`)는 `StandInShapes` 기본(사람 1.7m).
- **S3a1 완료(2026-12-10, v137) → 다음 S3a2:** 시야 밖 사라지기는 클라 `CorpseScene.Linger`/`Release`(lingering 목록, `D.UnseenAwaySeconds`·`UnseenMaxSeconds`) + `DirectionController.clear(id, finish)`가 담당. 표시는 모델 속성 `UnseenDespawn`(spawnStandIn: `mob.boy`·`mob.corpse`).
- S3a2 `FakeGlimpse`는 `DirectionStage.cs` 1911행 부근만 읽을 것. 가짜 놀람 경로는 서버 `DebugForceFake`(Dev `enc fake.<id>`).
- Play 확인: Dev 리모트 이름은 `Remotes.DevCommand`(`Dev` 아님). RunAllTests 직후엔 밤 상태가 흐트러져 `enc` 연출이 안 뜬 적 있음 → 스크린샷은 새 Play에서 `night` 뒤에.
(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)
- Studio id는 실행마다 바뀌므로 `list_roblox_studios`부터. 「테스트」 플레이스가 함께 떠 있을 수 있음 → 이름이 「야간 근무」인 것을 쓴다.
- 새 연출 정리는 `DirectionService`의 `entry.undo`에 넣는다(중단·새 밤에서 같이 풀림).
- Play 확인 요령은 `night/REPORT_2026-12-09.md` 「인계 메모」(Dev 리모트 `ReplicatedStorage.Shared.Remotes`, Heartbeat로 루트 고정, `BindToRenderStep(Last+1)` 카메라, 클라 로그는 `GetLogHistory()` 인덱스, 배터리는 `DebugBattery = Vector2(1,2)`).
- 지난밤 S1a·S2a·S3a·B6이 60턴 한도로 끊겼다 → 읽기를 줄이고 확인 단계는 묶을 것.

## 결과
(단계마다 3줄: 무엇을 했나 / 테스트·rbx_check / 저장 버전)
- **P1 (2026-12-09 낮):** 덤프 `battery` 절 + `core_payload.py` `Battery` → CoreData에 `Battery` 블록(추가만) · `BatteryRules.LowBelow/LowBeamRange`를 CoreData 참조(m)로, `BeamRange(charge)` 추가(nil이면 기본) · `BatteryService.ChargeOrNil` · `SensorService.litTarget` 연결 · SensorTests +6건(BatteryTests:63·:84·:182 대응).
  - Play 서버 8종 실패 0(Sensor 44). rbx_check 분리 뒤 편집 rbx_check 실패 0/경고 1(재시작 없이), `RunAllTests` 8종 실패 0. Play 실제 조준(배터리 <10%·5~8 m) 확인 안 함 → B5r.
  - 저장: 플레이스 v128(rbx_check 분리 포함).

- **S0b (2026-12-10 05시경):** 코드 수정 없음. Studio `DirectionService` = src(CR 제외 37,173바이트). 편집 rbx_check 실패 0/경고 1(같은 경고) · Play 서버 Sensor 44·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536·DirectionFx 49 전부 실패 0 → v128 기준선과 동일. 편집 모드 PlaceVersion 표시는 134(저장본 v128 이후 로컬 표시값, 저장 안 함). Unity는 Pipeline 인스턴스 없음(에디터 꺼짐) — S0b 범위엔 불필요.

- **S3a1 (2026-12-10 05시대):** 1회차 중단본(UnseenDespawn 지연 삭제·`ViolationScare.Holds`·테스트 2건)을 유니티와 대조해 이어받음. 빠진 두 곳 보탬 — 천장 구멍 시체(751) `UnseenDespawn` 표시, 중단(Aborted)이면 시체 즉시 지움(2143).
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(DirectionFx 49→51, 나머지 기준선과 동일). 클라 오류 0.
  - 저장: 플레이스 v137.

- **S3a2 (2026-12-10 05~06시대):** 유니티 `DistantGlimpse.cs`+`StandInExit.RunTo`를 새 클라 모듈 `DistantGlimpse.luau`로 이식, 서버 `onFake`의 print 자리를 `glimpse{day}` 전송으로 바꿈. 테스트 +8건(후보 몹·떠날 조건).
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(DirectionFx 51→59, 나머지 기준선과 동일). Play에서 `enc fake.glimpse` → zone 2에서 대역+뒤 빛 생성 확인(`뒤 빛` 인스턴스).
  - 저장: 플레이스 v138.

- **S3a3 (2026-12-10 06시대):** 유니티 `HallFigure.cs` + `NightRun.TriggerStanding`을 이식 — Core `IsStandingTonight/TriggerStanding`, 서버 `sampleHall`·`SensorService.BeamReaches`, 클라 `borrow`(120007이 모형을 빌려 씀). ProgramTests +5건(서 있는 날만·한 번·붙잡힘 거절·재시작 뒤 다시).
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(Program 318→323, 나머지 기준선과 동일). Play `night 4` → 모형 1개(-113,8,62), `night 5` 비춤 → 120008 곧바로·급습 달려옴·모형 물러남.
  - 저장: 플레이스 v140.

- **S3b (2026-12-10 07시대):** 유니티 `DirectionStage.RevealDoor`(1225·1529)를 서버 `DirectionService.revealDoor`로 이식 — MapData `RevealDoor`(이름·위치)로 문 모델 찾기, 잠금 풀고 열기·`door.open` 소리(키만), `entry.undo`에서 닫고 재잠금. Sealed·JudgeId 문 거부.
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(기준선 v140과 동일). Play `night 2`→`enc 120006` Present에서 `18_DoorWide (2)` IsOpen=true → `night 2`(clearAll) 뒤 false.
  - 저장: 플레이스 v142.

- **S3c1 (2026-12-10 08시대):** 유니티 `WindowFace.cs` + `NightRun.Lead` 창밖 응시(208~229)를 이식 — Core `WindowFaceFled`, 서버 블라인드 칸 고르기·머리 맞추기·응시 상자·소리 자리·달아나기(StandInExit.Leave 옆 걸음), 클라 1.3배·얼굴 스포트 조명. ProgramTests +5건(EightyFifthPassTests 157 대응 + 재시작).
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(Program 323→328, 나머지 기준선과 동일). Play `night 3`→`enc 120014` → 창밖 세움(@74,1,63 발) → 2초 응시 → 「본 것으로 끝냄」·옆으로 5.4m 걷고 사라짐.
  - 저장: 플레이스 v143.

- **S3c2 (2026-12-10 09시대):** 「자리 고르기+현관 복귀」 범위로 이식 — 현관 나무 심기·안 볼 때 자라기(HumanTreeGrowth Update·Tick·ComeOut·GoHome·ReturnHome·Rebuild), 복도 자리(TreeSpots 전체 검사 + DirectionStage.TreeWhenHidden 앞쪽 6초·모퉁이 20초), 대면 지연(607)·borrow·H1 대상. CoreData `Encounter.Tree` 재생성(추가만).
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(기준선 v143과 동일). Play `night 3`→`enc 120011` → 복도로 나옴·서버 H1 대상 @(-76,10,57)·창 끝 「현관으로 돌아감」 확인.
  - 저장: 플레이스 v145.

- **P2 (2026-12-10 10시대):** 직전 실행이 끊긴 src 변경(`DoorService.ResetAll`·`NightService` 호출)을 이어받아 검토 — 고칠 곳 없음. 새 밤 시작에 전체 문 시작 상태 복원, 붙잡힘 재시작은 그대로.
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(기준선 v145와 동일: Sensor 44·Core 160·Inspection 233·Program 328·FinalRule 169·Duty 99·Tension 2536·DirectionFx 59). Play `enc 110002` 자동문 열림 → `doors true` 59개 → `restart` 유지 → `night 2` 59개 복원·충돌 켜짐.
  - 저장: 플레이스 v147.

- **B1 (2026-12-10 10시대):** 테스트만 추가(본 코드 수정 없음) — SensorTests에 `BatteryRules.SwapRefusal` 6건 + `BatteryService` 소등(실제 플레이어 속성, 끝나면 되돌림) 7건.
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(Sensor 44→57, 나머지 기준선 v147과 동일). 1회차에 CanTurnOn 검사 2건 실패(별도 모듈 사본이라 기본 true) → 그 검사만 빼고 통과.
  - 저장: 플레이스 v148.

- **B5r (2026-12-10 10~11시대):** 코드 수정 없음. 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(Sensor 57·Core 160·Inspection 233·Program 328·FinalRule 169·Duty 99·Tension 2536·DirectionFx 59 = 기준선 v148). 새 Play에서 DevMode로 확인(클라 오류 0). 저장 v148(새 버전 없음).

  | 항목 | 방법 | 결과 |
  |---|---|---|
  | 120008 켜짐 | `night 5` → 모형(-113,8,62) 동쪽 5m에서 비춤 | 「손전등에 비춰짐 — 달려옴」 → `stinger.strong` · 「넘어짐 — 120008」 ✅ |
  | 120008 꺼짐 | 새 `night 5`, 비춘 직후 끄고 카메라 풀기 | 「시야에서 벗어남 — 달려옴」 → release, 놀람·넘어짐 없음(스침) ✅ |
  | P1 비춤 거리 | 6.5m에서 충전 5% / 100% | 5%(BeamRange 5m) 반응 없음 → 100%(8m)로 바꾸자 급습 ✅ |
  | 120009 소등 | `night 1` → `enc 120009`(손전등 켠 채) | BlackoutDark 2.0s·손전등 꺼짐·켜기 거부·R 거부(「정전 중에는 배터리를 갈 수 없습니다」) → 끝난 뒤 켜기·교체 정상 ✅ |
  | 120003 화장실 | `enc 120003` → 출입문(84,9,18)에서 안쪽 (72,9,18)로 | 「화장실 문 잠금 — 51_DoorNarrowSolid (4)」 → (62,10,20)에서 소녀 응시 → Confront·「풀림」 ✅ |
  | S3b 문 열기 | `night 2` → `enc 120006` → `night 2` | 도서관 정문 `18_DoorWide (2)` 열림 → 새 밤에 닫힘 ✅ |
  | P2 문 초기화 | `enc 110002` → `night 2` | 자동문 `07_DoorNarrowSolid (8)` 열림 → 새 밤에 닫힘 ✅ / `restart`는 종류 0(무동작) → 재시작 유지 **미확인** ⚠ |
  | S3c1 창밖 얼굴 | `night 3` → `enc 120014` | `mob.windowman` @74,9,63 ✅(달아나기는 이번에 안 봄) |
  | S3a2 힐끗 | `zone 2` → `enc fake.glimpse` | `mob.girl.stand` 18.7m + 뒤 빛 ✅ |
  | S3c2 사람 나무 | `night 3` → `enc 120011` | 23초 뒤 (-77,8,57)로 나옴(「뒤·옆 9.4m」) ✅ |
  | S3a3 모형 | `night 5` | `mob.dummy.stand` (-114,8,62) ✅ · 급습 뒤 x≈-83에 남음(관찰) |
  | S3a1 사라지기 | — | 이번에 안 봄(소년·시체 대역 조건 필요) |

- **B4a (2026-12-10 10시대):** 코드 수정 없음. 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(Sensor 57·Core 160·Inspection 233·Program 328·FinalRule 169·Duty 99·Tension 2536·DirectionFx 59 = 기준선 v148). 붙잡힘은 Play 전용 임시 서버 Script로 배치 축 +100(실행 중 NightRun) → Dev `restart`. 서버·클라 오류 0. 저장 v148(새 버전 없음).

  | 항목 | 방법 | 결과 |
  |---|---|---|
  | 붙잡힘 | `night 5` 뒤 배치 0→100 | locked·captured=true, 다음 Tick에 밤 닫힘(active=false) ✅ |
  | 재시작 상태 | `restart` | 횟수 0→1·잠금 풀림·배치 0·밤 진행 ✅ |
  | P2 문 유지 | `enc 110002` → 붙잡힘 → `restart` | 자동문 `07_DoorNarrowSolid (8)` 재시작 뒤에도 열림(열린 문 1개 그대로) ✅ |
  | 재시작 이동 | (-80,7,57)로 옮긴 뒤 붙잡힘 → `restart` | 0.3초엔 그대로, 3초 안에 시작 자리(-43,7,63) ✅ |
  | 모형 | `night 5` | 붙잡힘 순간 `mob.dummy.stand` 사라짐 → 재시작 뒤 (-113,8,62)에 다시 섬 ✅ |
  | 창밖 얼굴 | `night 3` → `enc 120014` | `mob.windowman`(74,9,63) 붙잡힘 순간 사라짐 → 재시작 뒤 없음 ✅ |
  | 사람 나무 | `night 3` → `enc 120011` 26초 | 복도(-76,8,57) → 붙잡힘 순간 현관(-21,8,61) → 재시작 때 「현관 한가운데 다시 심음 1.50m」 ✅ |
  | 관찰 | — | `enc 120014`를 걸면 나와 있던 사람 나무가 현관으로 돌아감(강제 조우가 앞 조우를 끝냄, 버그 아님 추정) |

- **B4b (2026-12-10 11시대):** 코드 수정 없음. 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(Sensor 57·Core 160·Inspection 233·Program 328·FinalRule 169·Duty 99·Tension 2536·DirectionFx 59 = 기준선 v148). 카메라는 `BindToRenderStep(Last+1)`·루트는 Heartbeat로 고정, 붙잡힘은 Play 전용 임시 서버 Script. 클라 오류 0. 저장 v148(새 버전 없음).

  | 항목 | 방법 | 결과 |
  |---|---|---|
  | 소년 세움 | `night 1` → `enc 120001` | `mob.boy` (-88,7,26) `UnseenDespawn=true` ✅ |
  | 소년 보는 동안 유지 | (-76,10,26)에서 계속 봄 | 00:03 Result(finish) 뒤에도 30초 동안 남음 ✅ |
  | 소년 시야 밖 사라지기 | 카메라를 반대로 돌림 | 0.50초 뒤 지워짐(`UnseenAwaySeconds` 0.3 + 판정 프레임) ✅ |
  | 시체 결과 뒤 | `enc 120012` → 창 끝(Result)까지 봄 | 시체(-86,5,24) 보는 동안 남음 ✅ · 붙잡혀 밤이 닫혀도 남음 → `restart`에서 지워짐(관찰) |
  | 시체 중단 | `enc 120012` 1.5초 뒤 붙잡힘 주입 | 서버 「Aborted 120012 — 붙잡힘」 → 보는 중인데도 생긴 지 0.17초 만에 즉시 지워짐 ✅ |
  | 창밖 얼굴 안 봄 | `night 3` → `enc 120014`, (63,10,63)에서 -X로 4초 | `mob.windowman` @74,9,63 그대로 ✅ |
  | 창밖 얼굴 2초 응시 | +X로 돌려 봄 | 「대면 단계 밖에서 봄 — 본 것으로 끝냄」·Result → 「2초 응시 — 달아남」 → 걸어간 뒤 3.8초에 지워짐 ✅ |

- **B4c (2026-12-10 11시대):** 코드 수정 없음. 유니티 `HallFigure`·`MannequinRush`·`DirectionStage` Cleanup과 Roblox `DirectionService.sampleHall`·클라 `MannequinRush`·`DirectionController.clear` 대조 + Play 실측 → 차이 없음(`night/notes/B4c.md`).
  - 편집 rbx_check 실패 0/경고 1(같은 경고) · Play RunAllTests 8종 실패 0(Sensor 57·Core 160·Inspection 233·Program 328·FinalRule 169·Duty 99·Tension 2536·DirectionFx 59 = 기준선 v148). Play `night 5`→`enc 120008`: 4.8초 (-80,8,65) 투명 → 17.8초(Result) 지워짐. 클라 오류 0.
  - 저장 v148(새 버전 없음).

- **N1 (2026-12-22):** 복사본에서 `PlaceSteps.apply()`로 `CRT_Monitor`·`PC_Tower`에 `Enabled` 추가 → 빠진 것 0개, rbx_check 실패 1 → 0. 매니페스트는 적용 전과 `Workspace.RespawnRoom` 한 줄만 다름. 메인에서는 아직 돌려 보지 않음.
- **N2 (2026-12-22, 복사본 v3):** Play `night 2`에서 깜빡임 → 얼굴 단계 → 정전(등 0/2) → 붙잡힘 → 재시작 뒤 등 2/2 복구. CampTests 79.
- **N3 (2026-12-22, 복사본 v3 응시 · v4 끌림):** `night 3`에서 약 5초 응시에 감각 축 합 +8, 등지면 멈춤. 끌림은 현관 0.90 m·복도 1.50 m에서 멈추고, 벽 너머와 붙잡힌 동안에는 없음. 사람 나무 조우는 안 볼 때 7.9 m 자리로 나옴.
- **N4 (2026-12-22, 복사본 v3):** Core와 테스트만(CampTests에 포함).
- **N5 (2026-12-22, 저장 안 됨):** 층·경계 신호 전달과 층 4 박동 흔들림(0.55도)은 Play 확인. 정기 깜빡임은 미확인.
- **N5 마무리 (2026-12-22 16~17시, 야간 실행):** 코드 수정 없음. Play 서버 임시 Script로 조도 축 0→92(층 4) → 클라에서 `BodyBlink.Lid` 투명도 변화를 70초 기록: 깜빡임 0회, Heartbeat·Render 모두 **5.0fps** → 0.12초 깜빡임이 한 프레임(0.2초) 안에 시작·끝나 덮개가 한 번도 안 그려짐 → 정기 깜빡임 **미확인(fps 낮음)**.
  - 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 10종 실패 0(Sensor 57·Core 170·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2536·DirectionFx 59·Camp 79·Body 45 = 중단 시점 기준선과 같음).
  - 저장: 복사본 v5(save_place 결과 version 5, 내용 변경 없음).
- **X1 (2026-12-22 17시, 야간 실행):** 유니티 `NightRun.Direction.cs` 61~86행(`WildcardPool`·`PlanWildcard`)과 `NightRun.HighestSensory`를 `NightRunDirection`에 이식. 덤프에 DT `Day_Table.Wildcard`·390174·축별 후보 추가 → CoreData `Encounter.Wildcard`. TensionTests +30(1일차 없음·후보·시각 창·동점 순서·최고 축 배치·재시작 유지).
  - 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 10종 실패 0(Tension 2536→2566, 나머지 Sensor 57·Core 170·Inspection 233·Program 372·FinalRule 169·Duty 99·DirectionFx 59·Camp 79·Body 45 기준과 같음).
  - 저장: 복사본 v6.
- **X2 (2026-12-22 17~18시, 야간 실행):** 유니티 `ParadoxCatalog`·`ParadoxPlanner`(PlanUnavoidable 제외)를 `Shared.Core.ParadoxCatalog`·`Core.ParadoxPlanner`로 이식, 게임에는 연결 안 함. 덤프 `paradox` 절(수칙별 역설 칸·DT 390073~390084·390339·390340) → CoreData `Paradox`, 골든 14절 → CoreGolden. 새 `ParadoxTests`(편성표 45~159행·문구표·CCTV 켬/끔·골든 40시드) 197건.
  - 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 173·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 197).
  - 저장: 복사본 v7.
- **X3 (2026-12-22 야간, 시도 2):** 1회차가 남긴 `ParadoxRun`·`NightRunParadox`·NightRun/Duties/NightService/DevService 연결을 이어받아 `ParadoxPlanner.Plan` 이름 충돌(클래스가 메서드에 덮임 → `ParadoxRun.new` 오류) 수정, ParadoxTests에 유니티 169~449·454~464행(태블릿 점검표 2건 제외) 108건 추가.
  - 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 177·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 305). Play Dev `night 4`→`paradox 110006`→`saferead`: 문자·「안전한 읽기 → Classroom 확인 필요」·「역설 끝」 확인.
  - 저장: 복사본 v8.
- **X4 (2026-12-22 야간, 시도 2):** 1회차가 남긴 `UnavoidableCatalog`·`UnavoidableRun`·`PlanUnavoidable`·CoreData·ParadoxTests를 유니티 원본(UnavoidableRun.cs 전체·ParadoxPlanner 156~171·Catalog.Feasible)과 대조 — 차이 없어 고친 곳 없음, 검사만 돌림.
  - 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 181·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 462).
  - 저장: 복사본 v9.
- **X5 (2026-12-22 야간, 시도 1):** 유니티 `NightRun.Unavoidable.cs`(얼룩 제외)·`NightRun.Program.cs` 50~59행을 새 `Core.NightRunUnavoidable`로 이식하고 `BannedSpace` 자리를 `Unavoidable.Banned`로 바꿈. Dev `unavoidable` 추가. ParadoxTests에 유니티 619~720행 + 재시작 유지·불가피 20건.
  - 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 183·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 482).
  - 저장: 복사본 v10.
- **X6 (2026-12-22 18~19시, 야간 시도 3):** 코드 수정 없음. 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 183·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 482 = X5 기준). 새 Play에서 DevMode+임시 서버 Script로 확인, 서버·클라 오류 0. 저장 복사본 v10(새 버전 없음).

  | 항목 | 방법 | 결과 |
  |---|---|---|
  | 역설 편성 | `night 4` | 「모호 역설 110006(회차 첫 역설)」 자연 편성, 방아쇠 `cue.boy.seated`·대상 `rule.C2.boy` ✅ |
  | 판정 구간 밖 | 00:05 교실에서 `enc 120001` | Present·Confront 났지만 문자 없음(판정 구간 16분부터 — 정상) ✅ |
  | 문자 도착 | `minute 17` → `enc 120001` | 00:18 Confront에서 「역설 문자 110006 (EyesOnly)」·HUD `InspectionOrderHud`에 문구 ✅ |
  | 자연 안전한 읽기 | 교실 (-76,10,26)에서 소년(-88,7,26)을 계속 봄 | 진행 0 그대로 ❌ — `JudgeId=rule.C2.boy` 파트가 맵·대역에 0개 |
  | 재시작 유지 | 축 +100 붙잡힘 → `restart` | 횟수 1, Sent=true·HUD 문구 유지 ✅ |
  | 안전한 읽기 → 끝 | `saferead` | 「안전한 읽기 110006 → Classroom 확인 필요」·「역설 끝 — 안전한 읽기」·HUD에서 빠짐 ✅ |
  | 조우 앞 지시 대기 | 새 `night 4`, 01:00 | 「조우 차례 — 120003 (앞선 지시 먼저)」 → HUD 「화장실 3번 칸 변기의 상태를 보고해주십시오.」, 대역은 볼 때까지 기다림(01:49 Confront) ✅ |
  | 유도 문자 | 120011 차례(휴식 구간 136분 뒤 열림) | 열린 지 45.2초 뒤 「조우 유도 — 120011 · 복도를 순찰해주십시오.」·HUD 표시, 한 번만 ✅ |
  | 03:30 붙듦 | `minute 209`, 조우 남음 | 210분에서 25초 동안 멈춤(`ClockHeld`=true) ✅ |

- **B4d (2026-12-22 18시대):** 코드 수정 없음. 줄 범위 대조(유니티 EncounterScripts 224~241·DirectionStage 690/1210~1223·StandInFactory 94~134 ↔ CoreData·DirectionService 385~437·891~901·ParadoxRun 141~147).
  - 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 183·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 482).
  - Play `night 4`→`minute 17`→`enc 120002`→응시: 「역설 문자 110006」→「안전한 읽기 110006」→「역설 끝」 ✅(같은 응시로 C2 머리 박기 위반도 나옴, 기록만). 저장 v10(새 버전 없음).

- **B4e (2026-12-22 20~21시, 야간 시도 1):** 코드 수정 없음. 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 183·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 482 = X5 기준). 새 Play에서 Dev와 임시 서버 Script(`B4eProbe`)로 확인. 저장 복사본 v10(새 버전 없음).

  | 항목 | 방법 | 결과 |
  |---|---|---|
  | 가짜 편성(구간 3) | `night 2` 신뢰 26 → `night 3` | 편성 없음 — 가짜 후보 0개(CCTV 끔 제외 K1·K2, C2xC-3 4일차만, H4xT1 고정 편성) ⚠ 관찰 |
  | 진짜 편성(구간 4) | `MarkUnavoidable` + 신뢰 42 → `night 3` | 「회피 불가 S2xScience」, 강제 수칙 110012가 덱에 들어감 ✅ |
  | 강제 수칙 표시 | 클라 HUD 찾기 | 110012 문구가 `InspectionOrderHud`에 보임 ✅ |
  | 빈 방 채널 | 상태 읽기 | `EmptyRoomChannel=0` → 디렉터 `cctv.ch0` ✅ |
  | 걸림(문자) | `minute 17` → 과학실 지시 2개 → 과학실 안에 서 있음 | 00:23 자연 `cue.glass` → 「과학실 점검이 끝나지 않았습니다. 금일 재입실은 불가합니다.」, HUD에 표시 ✅ |
  | 재입실 금지 | 복도 (-80,8,57)로 나감 | `Unavoidable.Banned=ScienceRoom`·「당일 재입실 불가」 ✅ |
  | 보고 거절 | `ReportInspection("135014")` | Accepted=false, 사유 6(SpaceClosed) ✅ |
  | 근무일지 | `_buildDutyLog` | 110012 Violated + 「불가피」 ✅ |
  | 재시작 뒤 유지 | 축 +100 붙잡힘 → `restart` | 횟수 1, 걸림·금지 유지, ExitArmed는 꺼짐(단서가 체크포인트 뒤라 정상), 135013 보고 SpaceClosed ✅ |
  | 지시 제외 | 재시작 뒤 `minute 17` → `order` 8번 | 경비실 1통만 나가고 과학실 2개는 「낼 지시 없음」 ✅ |
  | 근무일지(재시작 뒤) | `_buildDutyLog` | 110012 NotTriggered + 「불가피」 남음 — 유니티와 같은 동작(관찰) |

- **B4f (2026-12-22 21시대, 야간 시도 1):** 코드 수정 없음. 편집 rbx_check 실패 0/경고 2(같은 경고) · Play RunAllTests 11종 실패 0(Sensor 57·Core 183·Inspection 233·Program 372·FinalRule 169·Duty 99·Tension 2566·DirectionFx 59·Camp 79·Body 45·Paradox 482 = X5 기준). 새 Play에서 Dev와 임시 서버 Script(`B4fProbe`~`3`, `SensorService.Emitted` 2초 집계)로 확인, 클라 오류 0. 저장 복사본 v10(새 버전 없음).

  | 대상 | 방법 | 파트 | 응시(GazeSample) | 비춤(BeamSample) | 유니티 대조 |
  |---|---|---|---|---|---|
  | `rule.S5.figure` | `night 4`, (-106,8,62)에서 모형 쪽 | 1개 @-113,11,63 Point 0.2 | 0/20 ❌ | 20/20 ✅ | 유니티는 몸 응시 상자(Dress true) — **차이**, 응시 쓰는 목 꺾임 미이식이라 영향 없음 |
  | `rule.L3.face` | `night 2` → `enc 120006`, (38,8,50)에서 노란 얼굴 쪽+손전등 | 1개 @27,11,48 Point 0.2(조우 창 끝나면 거둠) | 0 | 20/20 ✅ | `mob.duck`은 유니티도 응시 상자 없음·110024는 비춤 판정 → 같음 |
  | `rule.C2.legs` | `night 1` → `enc 120012`(교실 시체) | 0개(전체 workspace) | — | — | 유니티도 52차 뒤 AnchorId·ExtraAnchorId로 넘기는 조우 없음 → 같음 |
  | B4d와 같은 원인? | — | — | — | — | 아님. C2.legs만 「대상이 원래 없음」이고 S5는 상자 종류 차이 |

## 결정 기록
- B4f: L3.face는 수칙 110024가 손전등 판정이라 응시 대신 비춤을 재서 「응시 판정」 칸을 채움. S5 응시 차이는 지시대로 고치지 않고 기록만. 스크린샷은 검증 단계라 찍지 않음. 변경이 없지만 지시대로 `save_place`(v10, 새 버전 없음).
- B4e: 실제 게임 조건(가짜 먼저)으로는 3일차 진짜를 못 걸어서, 지시대로 임시 Script로 신뢰를 올리고 `MarkUnavoidable(nil)`을 불렀다. Dev `unavoidable` 대신 자연 단서로 걸리는지 봤다(더 실제에 가까움). 스크린샷은 검증 단계라 찍지 않음. 변경이 없지만 지시대로 `save_place`(v10, 새 버전 없음).
- B4d: 원인 확인을 위해 Play로 `enc 120002`를 실측(조사 범위 안). 고칠 곳 후보는 메모에만 적고 고치지 않음. 스크린샷은 조사 단계라 찍지 않음.
- X6: 자연 응시 안전한 읽기가 안 돼 `saferead`(Dev)로 끝남 경로를 봤다. 버그는 고치지 않고 원인 추정만 적음. 변경이 없지만 지시대로 `save_place`(결과 v10, 새 버전 없음). 스크린샷은 검증 단계라 찍지 않음.
- X5: 유니티 시험 674는 옛 편성(LegacyScheduleFixture)·3일차지만 Roblox는 고정 편성만 있어 게임 편성 그대로 씨앗 40×(3·4·2일차)에서 진짜 「나가라」 쌍을 찾게 함. 723(얼룩)·735(태블릿 카드)·780(근무일지 표시 DutyMark — Roblox에 없음)은 화면이라 뺌. 재입실 금지 때 `RaiseTabletTextChanged`는 태블릿(P4) 몫이라 뺌. 테스트에 「재시작 뒤 금지 유지」·「불가피 기록」을 더함. 스크린샷은 Core 단계라 찍지 않음.
- X4: 유니티 `ChainWindowSeconds`(코드 상수 15)는 1회차가 덤프로 CoreData에 넣은 값을 그대로 씀. 유니티 테스트 파일 경로는 이번에 못 찾아(EditMode 경로 없음) 1회차 이식본을 줄 번호 주석 기준으로 둠. 스크린샷은 Core 단계라 찍지 않음.
- X3: 유니티 「점검표는 수칙 탭이 아니라 점검 지시 문자로」·SafeRead의 ChecklistMessage 검사는 태블릿 화면이라 뺌. 변조 테스트는 판정 원본(`Judge(id).Def.Text`)도 함께 봄. 스크린샷은 Core 단계라 찍지 않음(X1·X2와 같음). 1회차 변경은 diff 없이 유니티와 대조해 그대로 둠(git 실행 금지).
- X2: 유니티 테스트 「이일차_회차_첫_역설은_C2」(56행)는 2일차로 부르지만 지금 데이터는 `FirstParadoxDay = 4`라 Roblox에서는 4일차로 바꿔 이식함(유니티 테스트가 지금 통과하는지는 안 봄 — 테스트 실행 금지). `SafeReadPattern`은 덤프 열거형에 없어 문자열 이름("EyesOnly" 등)으로 둠. `ParadoxPlan.AmbiguousEntry`는 속성 대신 만들 때 채우는 필드. Loc(다른 언어)은 옮기지 않음. CCTV 스위치 기본값은 false(Roblox에 CCTV 없음). 스크린샷은 Core 단계라 찍지 않음.
- N1~N5: 단계를 먼저 등록하지 않고 구현부터 한 뒤 이 기록을 나중에 적었다(절차와 어긋남). 단계별 `COMMIT_MSG.txt`도 쓰지 않음.
- N2: CCTV 화면이 없어 얼굴 단계는 더 잦은 깜빡임과 소리 키만. 넘어짐 연출 중인지는 서버가 몰라 그동안에도 시간이 쌓인다(유니티는 멈춤).
- N3: 축을 올리는 것은 서버가 하고(0.9초 간격 제한), 바라보는지는 클라이언트가 판단. 대면이 먼저 왔을 때 바로 옮기도록 고쳤다가, 유니티 `DirectionStage.Confront`가 안 보일 때까지 기다리는 것을 확인하고 되돌림. 나무가 이미 복도면 그 자리에서 이어 쓴다.
- N5 마무리: 스크린샷은 찍지 않음(12-10 Play 스크린샷이 모두 빈 화면, 0.12초 깜빡임은 정지 화면으로도 안 보임). 깜빡임은 덮개 속성 변화로 판정.
- N5: 축 수치는 클라이언트에 보내지 않고 층과 신호만 보냄. 심박 소리가 없는 동안 박동 흔들림은 심박수 시계로 냄(유니티는 소리가 없으면 흔들지 않음). 먼 숨·한숨은 유니티에서도 꺼져 있어 옮기지 않음.
- X1: 유니티 `s_wildcardRoll`(시드 없는 별도 난수)을 따라 `_wildcardRng`를 따로 두고 시드는 `seed + 4000`(기존 `_directionRng` 순서를 건드리지 않으려고). 표에 없는 일차는 유니티 `DesignData.Day`처럼 마지막 행으로 맞춤. 스크린샷은 Core 단계라 찍지 않음.
- B4c: 코드 대조만으로도 결론이 났지만, 「남음」이 실제로 투명한 대역인지 확인하려고 Play로 한 번 재 봤음(임시 스크립트 없이 클라 execute_luau의 카메라·루트 고정만 씀). 변경이 없어 `save_place`는 하지 않음(B4b와 같음).
(사람이 없어서 Claude가 고른 것: 무엇을, 왜 — 아침에 사용자가 확인)
- S3a1: 유니티 `JudgeTarget` 끄기(Arm)는 Roblox 클라 대역에 판정 대상이 없고 `clear`가 probe를 거두므로 따로 이식하지 않음. 천장 구멍 시체는 Roblox에선 정지 상자 대역 그대로(물리 낙하는 이번 범위 밖).
- S3a2: 유니티의 매 프레임 「밤 아님·붙잡힘이면 사라짐」은 서버 clearAll(새 밤·재시작·DayEnded)로 대신함. `CheckCapsule`은 같은 높이의 상자 겹침, `SphereCastAll`은 `Spherecast` 첫 닿음으로 근사. 달리기 애니메이션 없이 상자가 미끄러짐(임시 대역).

- S3a3: 오래 보면 목이 꺾이는 것(FixedMobStare 2.5초·`model.neck`)은 상자 대역에 목·머리 뼈가 없고 Core 응시 카운터도 없어 미이식(모형 에셋 단계). 사망 컷신 중 숨김도 컷신이 없어 뺌. `TriggerStanding`의 피날레 중 거절은 FinaleWatch가 없어 뺌. 개발자용 `DebugPlace`는 옮기지 않음.
- S3a3: 유니티 `Lit()`의 Linecast(모형·플레이어에 맞으면 통과)는 서버 `firstSolid`(캐릭터 제외, 클라 대역은 서버에 없음) — 맵이 가리지 않으면 닿은 것으로 근사.
- S3b: 문 찾기는 UnityPath 끝 이름 일치 + 수평 최단(MapData 위치). `door.open` 소리 위치는 유니티대로 문 피벗(바닥)+1.2m. 새 단위 테스트는 넣지 않음(서버 인스턴스 의존 — Play로 열림·닫힘 확인).
- S3c1: 블라인드 창은 유니티 경로(`JalousieE (6)·(7)`)가 Roblox 맵에 없어 MapData `inspect.L-2` 둘레 6m의 `JalousieE` 메시 2개로 찾음(실측 x 69.74, z 57.45·62.44). 창 앞뒤 축은 메시 LookVector. 고개 돌림(DoorDuck)·사망 컷신 중 숨김은 상자 대역·컷신이 없어 뺌. 얼굴 조명은 「이 모형만 비춤」 레이어가 없어 일반 SpotLight. 달아날 때 「화면 밖이면 바로 지움」은 빼고 끝까지 걸은 뒤 지움, `SphereCastAll`은 광선 하나로 근사. `DebugPlace`는 옮기지 않음.
- S3c2: 범위를 「자리 고르기+현관 복귀」로 잘랐다(단계 지시). 자리 고르기·보임 판정은 카메라가 있는 클라이언트가 하고 서버는 결과 자리를 믿는다(1인 이식). `RaycastAll`(수직면만)은 첫 닿음으로 근사(첫 닿음이 바닥·경사면이면 벽 없음). 런타임 판정 대상(서버 생성)은 문·점검 대상 피하기에서 빠질 수 있음. 고정 몹 반경은 `rule.S5.figure`만. 대면이 먼저 와도 곧바로 고르지 않고(TreeNow) 안 보일 때까지 기다림. 고르기 간격 0.25초(DirectionStage 비공개 상수)는 덤프하지 않고 주석으로 둠. 사망 컷신 조건은 컷신이 없어 뺌.
- P2: `ResetAll`은 씬을 다시 여는 것과 같다고 보고 Accepted·Changed 신호를 내지 않음(직전 실행 코드 그대로 둠). 서버 인스턴스에 의존하는 코드라 단위 테스트는 넣지 않고 Play로 확인.

- B5r: 「켜짐 점프스케어」는 로그의 `stinger.strong`+「넘어짐」으로 판정함(화면 확인 불가). 「꺼짐」은 비춰 급습을 건 직후 손전등을 끄는 방식으로 재현.
- B4a: 「실제 붙잡힘」은 판정 위반을 9번 쌓는 대신 Play 전용 임시 서버 Script로 실행 중인 NightRun 축에 +100을 넣는 방식으로 일으킴(src·저장본 변경 없음, Play 정지로 사라짐). 붙잡힘 뒤 처리(잠금·밤 닫힘·재시작)는 실제 경로 그대로.
- B4b: 검증 단계라 코드·인스턴스 변경이 없어 B5r·B4a처럼 `save_place`를 하지 않음(저장해도 같은 내용). `ViolationScare.Holds`(놀람 중 「안 보임」으로 안 셈)는 DirectionFxTests로 이미 확인돼 Play에서 따로 띄우지 않음.
- B1: 화장실 잠금·클라 나무 자리 계산은 local 함수라 노출하려면 본 코드를 고쳐야 해서 뺌(「본 코드 수정 금지」). 소등 테스트는 실제 플레이어 속성을 잠깐 바꾸고 되돌리는 방식으로 함.

## 스크린샷
(구현 단계마다 최대 2장 — `night/shots/<단계ID>_<n>.jpg` 경로와 무엇이 보이는지 1줄)
- S3a1 없음 — 보이지 않음: 「사라지기」는 정지 화면으로 안 보이고, RunAllTests 뒤 `enc 120002`가 대역을 세우지 않음(소년은 교실 안·자리 가려짐 조건). B5r에서 확인.
- S3a2 없음(1장 촬영, 파일 복사 권한 거부로 `night/shots`에 못 둠) — 보이지 않음: zone 2(-87,-17,25)에서 대역은 생겼으나 화면이 통째로 검음(지하·DevLight 범위 밖 추정). B5r에서 복도 자리로 확인.

- S3a3 없음(1장 촬영, 복사 안 함) — 보이지 않음: `night 4` 뒤 모형 서쪽 6m에서 모형을 보게 고정하고 Play DevLight On으로 찍었으나 HUD만 보이고 화면이 검음(복도 끝 비상구 쪽 조명·DevLight 범위 밖 추정). B5r에서 확인.
- S3b 없음(1장 촬영, 복사 안 함) — 보이지 않음: `enc 120006`로 문 열린 상태에서 (38,12,47)→도서관 쪽을 찍었으나 HUD만 보이고 화면이 검음(Play 중 screen_capture 카메라 지정이 안 먹거나 조명 범위 밖 추정). B5r에서 확인.
- S3c1 없음(1장 촬영, 복사 안 함) — 보이지 않음: `enc 120014`로 창밖 얼굴(74,9,62)이 선 상태에서 도서관 (64,10,61)→창 쪽을 찍었으나 HUD만 보이고 화면이 검음(앞 단계와 같은 증상 — Play 중 screen_capture 문제 추정).
- S3c2 없음(1장 촬영, 복사 안 함) — 보이지 않음: `night 3` 현관 나무(-21,8,61)를 (-33,11,61)에서 찍었으나 HUD만 보이고 화면이 검음(앞 단계와 같은 Play 중 screen_capture 증상).
- B5r 없음(1장 촬영, 복사 안 함) — 보이지 않음: 카메라 인자 없이 클라 카메라를 (63,11,62)→창밖 얼굴(74,9,63)로 고정·DevLight On으로 찍었으나 회색 빈 화면+HUD만(Play 중 screen_capture가 3D 뷰를 못 담는 것으로 추정).
- P2 없음(1장 촬영, 복사 안 함) — 보이지 않음: `night 2` 뒤 닫힌 자동문(-88,-7,79)을 (-88,0,70)에서 DevLight On으로 찍었으나 HUD만 보이고 화면이 검음(같은 Play 중 screen_capture 증상).

- N1~N5 없음 — 찍지 않음(12-10에 Play 스크린샷이 모두 빈 화면이었음).
- N5 마무리 없음 — 보이지 않음: 0.12초 깜빡임이 5fps에서 한 번도 그려지지 않음(덮개 속성 변화 0회).

## 인스턴스 변경
- B4f(2026-12-22 야간): Play 중에만 `ServerScriptService.B4fProbe`~`B4fProbe3`(임시 Script+BindableFunction) 생성 → Destroy, 편집 모드 잔여 0 확인. 저장본 변경 없음.
- B4e(2026-12-22 야간): Play 중에만 `ServerScriptService.B4eProbe`·`B4eProbe2`(임시 Script+BindableFunction) 생성 → Destroy, 편집 모드 잔여 0 확인. 저장본 변경 없음.
- X6(2026-12-22 야간): Play 중에만 `ServerScriptService.X6Probe`~`X6Probe3`(임시 Script+BindableFunction) 생성 → Destroy, 편집 모드 잔여 0 확인. 저장본 변경 없음.
- N5(2026-12-22 야간): Play 중에만 `ServerScriptService.N5Probe`~`N5Probe4`(임시 Script)와 workspace 속성 생성 → Destroy, Play 정지 뒤 편집 모드 잔여 0 확인. 저장본 변경 없음.
- N1(2026-12-22, 복사본): `Workspace.RespawnRoom.Furniture`의 `CRT_Monitor`·`PC_Tower` 속성 `Enabled = true`. 메인에는 `PlaceSteps`로 옮긴다.
(src 밖, 플레이스에만 있는 변경: RemoteEvent·UI·씬 인스턴스 — 경로와 이유. 실패해서 되돌렸으면 그 사실도)
- B4a: Play 중에만 `ServerScriptService.B4aProbe`(임시 Script+BindableFunction) 생성 → 검증 끝에 Destroy, 편집 모드에 없음 확인. 저장본 변경 없음.
- B4b: Play 중에만 `ServerScriptService.B4bProbe`·`B4bProbe2`·`B4bProbe3`(임시 Script)와 workspace 속성 `B4bArm` 생성 → 끝에 Destroy·nil, Play 정지 뒤 편집 모드에 잔여 0 확인. 저장본 변경 없음.
