# 야간 작업 상태 (2026-12-09)

> night-run.ps1과 Claude가 함께 쓰는 파일이다. 단계 줄의 앞부분 `- [ ] ID `는 형식을 바꾸지 않는다(스크립트가 읽는다).
> 표시: `[ ]` 할 일 · `[x]` 완료(스크립트가 커밋) · `[!]` 막힘(뒤에 사유 1줄)
> 범위 원칙: 연출 ②~④를 1:1로 이식(`DirectionService` 공유 → 반드시 순서대로, 병렬 금지). 소리는 `DirectionSounds` 키만(업로드 금지). CCTV 사람은 CCTV 시스템 시제품 결정이 먼저라 제외.

## 단계
- [x] S0 기준선 확인: Studio·Unity·Rojo 연결 확인 → 편집 rbx_check → Play 서버 전체 테스트 → 「기준선」에 기록. 코드 수정 없음. 실패가 있어도 기록만 하고 [x].
- [x] S1a 연출② 소등 중 손전등 끔·R 차단 + 화장실 문 잠금
- [x] S1b 연출② 발소리(소리 키만) + C4 등 재질 물들임·흔들림
- [x] S2a 연출③ 걷기·달려오기·덮치기 + 화면 효과
- [x] S2b 연출③ 소년 앉히기(자리 가려질 때)·머리 박기
- [!] S3a 연출④ 원거리 힐끗·시야 밖에서 사라지기·복도 끝 모형 상시 서 있기 — Rojo 끊김(포트 34872 OFF, 2회차 10:34). src 변경이 Studio에 반영되지 않아 검사·저장 불가
- [!] S3b 연출④ 노란 얼굴 문 열기(`RevealDoor`)·접근 — Rojo 끊김(포트 34872 OFF, 1회차 10:35). 순서상 S3a도 아직 막혀 있음
- [!] S3c 연출④ 창밖 얼굴(`stage.window.man` 덮어쓰기)·사람 나무 자리 고르기 — Rojo 끊김(포트 34872 OFF, 1회차 10:35). S3a·S3b도 아직 막혀 있음

## 추가 작업 (본 단계가 다 끝나거나 막힌 뒤, 위에서부터)
- [!] B1 이번 밤 새 연출 코드에서 테스트가 빠진 곳 보강(테스트만 추가, 본 코드 수정 금지) — Rojo 끊김(포트 34872 OFF, 1회차 10:35). 테스트 파일도 src라 Studio 반영·실행 불가
- [x] B2 Play 미확인 항목 검증: 02:16 늦은 항목 개방·`endnight`·`restart`·재시작 이동·`ZoneExited`·배터리 10% 미만 사거리 5 m를 DevMode로 확인해 「결과」에 표로 기록. 버그는 재현 방법과 원인 추정만 적고 고치지 않음.
- [x] B3 조사 메모만: `PatchPlanForProgram`·`HoldForProgram` 유니티 구현을 읽고 이식 범위·영향 파일·필요한 테스트를 `night/notes/B3.md`에 정리(코드 수정 금지 — 사용자 결정 대기 항목)
- [x] B4 조사 메모만: 배터리 10% 미만 사거리 5 m 연결 누락(B2 발견) — 유니티 `FinalRuleRelay.cs:220`·`NightRun.Battery.cs:71`과 Roblox `SensorService.litTarget`·`BatteryRules.LowBeamRange`를 대조해 고칠 범위·영향 파일·필요한 테스트를 `night/notes/B4.md`에 정리(코드 수정 금지)
- [x] B5 Play 검증: S2a 모형 급습(120008 비춤/시야 밖 → 달려옴 → 켜짐 점프스케어·넘어짐 / 꺼짐 스침)과 S1a 소등 중 손전등 끔·R 거부·화장실 잠금을 DevMode로 확인해 「결과」에 표로 기록. 버그는 재현 방법·원인 추정만, 고치지 않음
- [x] B6 Play 재검증: B2 「미확정」 02:16 늦은 항목 개방(루트는 Heartbeat로 밀고 카메라는 `BindToRenderStep(Last+1)`로 대상 고정)과 H2가 연 문이 `restart`·다음 날에 닫히는지 확인해 「결과」에 표로 기록. 고치지 않음

## 기준선
- 측정: 2026-12-09 05:50경, 플레이스 v104(저장 안 된 변경 없음), Rojo ON, Unity ready.
- 편집 rbx_check(Clone): **실패 0 / 경고 1** (수칙 기준점 `rule.H1.object`·`C2.legs`·`C2.boy`·`S5.figure` MapData에 없음 — 기존과 같음).
- Play 서버(새 Play, SensorTests 먼저): `SensorTests` 38/0 · `CoreTests` 160/0 · `InspectionTests` 233/0 · `ProgramTests` 318/0 · `FinalRuleTests` 169/0 · `DutyTests` 99/0 · `TensionTests` 2536/0 (통과/실패). 실패 줄 없음.
- 실행 팁: 편집 rbx_check·Play 전체 테스트 모두 `task.spawn` + `_G` 값 읽기로 돌려야 「Target is not reachable」이 안 난다.

## 인계 메모
(각 단계 끝에 다음 단계용 5줄 이내: 관련 유니티 파일 경로, 고친 Luau 파일, 주의점. 다음 실행은 이것부터 읽는다)
- S0 → S1a: 기준선은 위 「기준선」 그대로(v104와 동일). 새 실패 0을 이 숫자와 비교한다.
- Studio id는 실행마다 바뀌므로 `list_roblox_studios`부터. Studio는 편집 모드로 두고 끝냈다.
- `Lighting:GetAttribute("DevLight_On")`이 nil로 읽혔다(Off로 간주). 저장 전 DevLight 확인은 `DevLight.Off()` 호출로 처리할 것.
- S1a → S1b: 유니티 `Assets/_Game/Flow/Direction/DirectionStage.cs`(소등 블록 ~630행 부근) · `Flow/Direction/LightGroup.cs`(C4 재질 물들임·흔들림) · `Flow/Editor/DirectionSoundTableBuilder.cs`(발소리 키).
- S1a에서 고친 Luau: `DirectionService.luau`(정리 목록 `entry.undo`·화장실 잠금 `sampleToilet`) · `BatteryService.luau`(`BlackoutStart/End`, 속성 `BlackoutDark`) · `BatteryController.luau`.
- 소등 정리는 `entry.undo`에 넣으면 중단·새 밤에서 같이 풀린다. 새 연출 정리도 이 목록을 쓸 것.
- 편집 rbx_check는 RbxCheck Clone을 require하면 **함수**가 돌아온다 → 그 함수를 `task.spawn`으로 호출하고 콘솔에서 결과를 읽는다.
- 1회차가 60턴 한도로 끊겼다(저장·문서는 됐고 NIGHT_STATE만 안 됨). 확인 단계는 짧게 묶을 것.
- S1b → S2a: 유니티 `Flow/Direction/MannequinRush.cs`·`DirectionWalker.cs`(StartWalk)·`DirectionScreenFx.cs`·`EncounterImpact.cs`·`ViolationScare.cs` · `DirectionStage.cs` 대면 블록(~680~720행, ModelRush).
- S1b에서 고친 Luau: 새 `client/Controllers/FootstepScene.luau`(발소리 두 종, 매 프레임 `Update`) · `DirectionController.luau`(`footstepRun`·`followSteps`·C4 `tintPart`/`sway`) · `DirectionService.luau`(대면 분기·클라→서버 `followTurn`/`followEnd`) · `DirectionSounds.FindExact`.
- Play 확인 요령: 클라에서 `Remotes.DevCommand:FireServer("night",n)`/`("minute",40)`/`("enc",id)`. `enc skip`은 창을 바로 닫으니 대면 확인엔 쓰지 말 것. `hum:Move`는 조작 모듈이 덮어써서 안 움직임 → Heartbeat로 루트 CFrame을 밀 것. 카메라는 `BindToRenderStep(Last+1)`로 돌림.
- 소리 표가 비어 있어 Play 연출 확인은 서버 로그(`[연출]`·`[소리]`)와 클라 인스턴스 상태로 한다. 소리 있는 경로는 클라에서 모듈 복제본+임시 소리 표로 돌렸다(저장 안 함).
- S2a → S2b: 유니티 `DirectionStage.cs`의 소년(120002 BoyBang) 앉히기·머리 박기 블록 + 관련 Walker/Scare 쪽을 Grep으로 찾을 것.
- S2a에서 만든 Luau: 클라 `MannequinRush`·`ScreenFx`·`EncounterImpact`·`ViolationScare`(+`CameraController.Offsets`·`MovementController`·`ClientState.Cutscene`) · `DirectionController`(`walk`·`rush`·`strike`) · `DirectionService`(`rush` 전송) · 테스트 `DirectionFxTests`(30건).
- 점프스케어는 `EncounterImpact.Confront/Hit`로, 넘어짐은 `ViolationScare.Knockdown`으로 재사용할 것. 머리 박기 세기는 `EncounterImpact.TierOf(BoyBang)` = Weak.
- 1회차가 60턴 한도로 끊겼다. 2회차는 코드 수정 없이 검사·저장만 해서 끝냄 — 다음 단계도 읽기를 줄여 턴을 아낄 것.
- S2b → S3a: 유니티 `Flow/Direction/UnseenDespawn.cs`(62차: 소년 등은 시야에서 벗어나야 사라짐 — 120002 대면에서 `UnseenDespawn.Mark` 호출이 아직 없음) · 원거리 힐끗은 `DirectionStage.cs` FakeScare 쪽 · 복도 끝 모형 `HallEndFigure`.
- S2b에서 만든 Luau: 새 클라 `BoyHeadBang`(Angle·JoltFor 순수 계산, Update) · `DirectionController`(`boyWait`·`bang`·`boyExit`, `boySeatHidden`·`boyWatched`·`boyScare`) · `DirectionService`(`onBoyHidden`·`sampleBoyExit`·`FinalRuleSettled` 110006) · 테스트 `DirectionFxTests` 49건.
- Play 확인 요령: `night 1` → `enc 120002` → 서버에서 교실 1-3 상자 가운데(자리 바로 옆)로 옮기고 자리를 등지면 앉힘. 교실 상자 밖 ±X/±Z 8 stud로 옮기면 덮침. 클라 로그는 Client `LogService:GetLogHistory()`로 읽을 것(get_console_output엔 서버만).
- execute_luau에서 클라 모듈을 require하면 별도 인스턴스라 `ViolationScare.Busy` 같은 상태는 못 읽는다.
- S3a 2회차 → 다음: Rojo serve가 OFF라 막음(Studio는 편집 모드·정상, 인스턴스 변경 없음). 1회차가 남긴 src 변경(새 `DistantGlimpse.luau`, `CorpseScene`·`DirectionController`·`ViolationScare`·`DirectionService`·`DirectionFxTests` 수정)은 검토·검사 전 상태 그대로 둠.
- 재개 방법: 사용자가 `rojo serve` 켠 뒤 S3a를 다시 돌리면, 위 변경을 유니티 `UnseenDespawn.cs`·`HallEndFigure`·FakeScare 블록과 대조 → DirectionFxTests → 전체 검사 → 저장 순으로 이어갈 것.
- S3b 1회차 → 다음: Rojo OFF라 착수하지 않음(코드·인스턴스 변경 없음). git status가 깨끗함 → S3a 1회차 src 변경은 스크립트 stash에 있을 것. 사용자가 `rojo serve`를 켜고 stash를 복원해 S3a를 먼저 끝낸 뒤 S3b(유니티 `RevealDoor`)를 진행할 것(DirectionService 공유라 순서 지킴).
- S3c 1회차 → 다음: Rojo OFF라 착수하지 않음(코드·인스턴스 변경 없음). 순서는 S3a(stash 복원) → S3b → S3c. Rojo가 꺼진 동안은 추가 작업 중 B3(조사 메모, src 수정 없음)만 진행할 수 있음.
- B1 1회차 → 다음: Rojo OFF라 착수하지 않음(코드·인스턴스 변경 없음). 테스트(`src/server/DevTools/*Tests`)도 Rojo로 들어가야 돌릴 수 있음. Rojo가 켜지면 S3a~S3c를 먼저 끝낸 뒤 B1(S1a `BatteryService` 소등·화장실 잠금 테스트 후보 — 결정 기록 S1a 참고).- B2 → 다음: 코드·인스턴스 변경 없음. 결과 표는 「결과」 B2. 배터리 5 m 연결 누락(`SensorService.litTarget` 367행이 항상 `SensingRules.BeamRange`) — 유니티 `FinalRuleRelay.cs:220`·`NightRun.Battery.cs:71` 참고해 고칠 단계 필요(사용자 결정).
- 보고 포커스 확인 요령: `target`은 대상에서 7 stud(≈1.96 m)에 세워 `ReportRange` 2 m 경계라 포커스가 잘 안 잡힘. HRP를 옮기면 카메라 조작 모듈이 시선을 바꿔 응시가 빠짐 → 다음엔 Heartbeat로 루트를 밀고 카메라는 `BindToRenderStep(Last+1)`로 대상에 고정할 것.
- 재시작 이동 확인은 축 잠김(붙잡힘)이 필요 — DevMode에 붙잡힘 명령이 없음. 위반 신호를 반복해 축 100을 만들거나 Dev 명령 추가가 필요.
- 시계는 5일차 기준 게임 1분 ≈ 실제 1.4초 — `minute` 뒤 몇 초 기다리면 02:15→02:17로 넘어가니 경계 확인은 02:00 같은 먼 값과 비교할 것.
- B3 → 다음: 메모는 `night/notes/B3.md`. 핵심은 Patch/Hold만 옮기면 묶은 항목이 끝내 지시되지 않는다는 것. `ReleaseToiletOrder`·`ReleaseLeadOrders`(유니티 `NightRun.Orders.cs:395`, `NightRun.Lead.cs:90`)를 같이 옮겨야 함.
- 삽입 지점: `NightRun.luau:_beginCore` 148~152행 사이(보정되면 `Board:Begin` 다시 호출), Release는 `_ordersTick` 280행 `Orders:Tick` 앞. CoreData 재생성은 필요 없음(`AfterOrder`·`ReportTriggerItem`이 이미 있음).
- 사용자 결정 4개(범위·무작위 슬롯 분기·S3와의 순서·CCTV K-1)는 메모 §6에 있음. 결정 전에는 구현 단계를 잡지 말 것.
- B4 → 다음: 메모는 `night/notes/B4.md`. 함정 3개: `BatteryRules.LowBeamRange`가 **stud**(5/0.28)인데 `litTarget`은 m 공간에서 `InBeam`을 부름 / 수치가 손으로 적은 값(DT 390016 덤프 없음) / `BatteryService.Get`이 밤 전 0을 돌려줘서 그대로 쓰면 5 m가 됨(유니티는 배터리 없으면 8 m).
- 권장 A: 덤프 `nightduty_rbx_coredump.cs:214` 옆에 `battery` 절(`Props(typeof(BatteryRules))`) → regen → `BatteryRules.BeamRange(charge)` 추가 → `SensorService.luau:367` 교체. B(5 m 하드코딩)는 규칙 위반이라 사용자 승인이 필요함.
- Roblox엔 BatteryRules 테스트가 없음 → 유니티 `BatteryTests:63·:182` 대응 3건 추가. Rojo가 필요하므로 S3 뒤에 할 것.
- B5 → 다음: 코드·인스턴스 변경 없음. 결과 표는 「결과」 B5. 손전등을 켠 채 오래 두면 배터리가 0이 되어 비춤 판정이 조용히 빠짐 → 서버에서 `DebugBattery = Vector2(1,2)`로 채우고 시작할 것.
- 대역 위치는 `DirectionLocal`에서 **PrimaryPart가 있는 Model**의 `PrimaryPart.Position`으로 읽을 것(상위 Model 피벗은 안 움직임). 서버→클라 연출 명령은 `Remotes.Direction.OnClientEvent`로 엿들으면 순서가 보인다.
- 클라 로그는 `GetLogHistory()` **인덱스**로 새 줄만 읽을 것(문구로 거르면 앞서 나온 같은 줄이 빠짐). `target toilet.stall.outer.inside`는 이동하지 않음 — 대역 옆으로 HRP를 밀어 들어감.
- B6은 같은 요령(Heartbeat로 루트 고정 + `BindToRenderStep(Last+1)`)을 쓰되, 시험 위치 바로 뒤에 벽이 없는지 먼저 볼 것.
- B6 → 다음: 코드·인스턴스 변경 없음. 02:16 개방 확인됨. 보고 포커스 요령: JT 둘레 4방향 레이로 빈 쪽을 찾고, 머리에서 JT 높이별 레이로 가리지 않는 점(L-1은 +1.2 stud)을 겨눌 것. Dev 리모트는 `ReplicatedStorage.Shared.Remotes`(`Remotes` 바로 아래 아님).
- 발견: H2가 연 문이 재시작·다음 날에도 열린 채 남음(Roblox엔 되돌리는 경로 없음). 유니티 `NightRunDriver.cs:198·315`는 `DoorRelay.RescanForNight`만 부르고 문을 닫는 코드는 못 찾음 → 유니티도 같은지(씬 재로드 여부 포함) 사용자가 확인한 뒤 고칠지 정할 것.
- 고친다면 후보: `openDoorAhead`에서 연 문을 `entry.undo`에 넣기(재시작·다음 날 `clearAll`에서 닫힘) — 단, 유니티 정본과 맞는지 먼저.

## 결과
(단계마다 3줄: 무엇을 했나 / 테스트·rbx_check / 저장 버전)
- S0: 연결 확인(Studio 1개 = 야간 근무, Unity ready, Rojo ON) 후 기준선 측정. 코드·인스턴스 변경 없음.
- S0: rbx_check 실패 0/경고 1, Play 테스트 7종 전부 통과(기준선 v104와 같음).
- S0: 저장 안 함(바뀐 것이 없음) — 플레이스 v104 유지.
- S1a: 소등 순간 손전등 끔·2.5초 켜기 막음·소등 중 R 거부·갈던 중 취소(`BatteryService`), 소녀(120003) 세움 중 화장실 안 1.4m에서 출입문 닫고 잠금 → 대면·정리 시 풀림(`DirectionService`). 2회차는 1회차 코드를 유니티 104차와 대조만 함(수정 없음).
- S1a: 편집 rbx_check 실패 0/경고 1 · Play 서버 Sensor 38·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536 전부 실패 0(기준선과 같음).
- S1a: `save_place` → 플레이스 **v116**(DevLight Off 후).
- S1b: 120004 달려오는 발소리(뒤 15m→앞 6m, 길가 복도 등 두 번 깜빡, 소리 없으면 한 점 소리) · 120016 따라오는 발소리(뒤돌아봄 → `cue.follow.turn`, 사라짐 → 창 닫기) · C4 등 재질 어두운 초록·밝기 숨쉬기. Play: 120016 세 번 뒤돌아봄 → 110037 위반·청각 +15, 등 20개 깜빡 후 복원 0 남음, C4 다음 밤 복원.
- S1b: 편집 rbx_check 실패 0/경고 1 · Play 서버 Sensor 38·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536 전부 실패 0(기준선과 같음).
- S1b: `save_place` → 플레이스 **v118**(DevLight Off 후).
- S2a: 모형 급습(지켜보기→비추거나 시야 밖이면 달려옴→손전등 켜짐이면 뚫고 점프스케어+넘어짐, 꺼짐이면 스침)·걷기·위반 놀람·화면 효과·세기별 점프스케어 이식(1회차 코드, 2회차는 상수 대조·검사만). Play 연출 동작은 직접 못 봄 — 아침에 120008 확인 권장.
- S2a: 편집 rbx_check 실패 0/경고 1 · Play 서버 Sensor 38·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536·DirectionFx 30 전부 실패 0 · 클라 오류 0.
- S2a: `save_place` → 플레이스 **v120**(DevLight Off 후).
- S2b: 소년(120002) 자리가 화면에서 가려지면(교실 안) 앉히고 곧장 대면 → 사라질 때까지 머리 박기(상자 대역 숙임 8~46°, 박을 때 소리·화면 툭) · 3초 바라보면 놀람→증발 · 교실 나가면 덮침 · C2(110006) 위반이면 세 번 박고 엎드림. DevMode Play로 앉힘·머리 박기·나가기 덮침 확인, 오류 0.
- S2b: 편집 rbx_check 실패 0/경고 1 · Play 서버 Sensor 38·Core 160·Inspection 233·Program 318·FinalRule 169·Duty 99·Tension 2536·DirectionFx 49 전부 실패 0.
- S2b: `save_place` → 플레이스 **v121**(DevLight Off 후).
- B2: DevMode Play로 Play 미확인 6항목을 확인했다(2026-12-09 측정, 플레이스 v121, 코드·인스턴스 변경 없음):

| 항목 | 결과 | 근거 |
|---|---|---|
| 02:16 늦은 항목 개방 | 미확정 | 5일차 늦은 항목 L-1·L-5를 02:00에 보고하면 `NotOpenYet`. 그런데 포커스가 비어 있는 상태(id="")의 거부라 증거가 약함. 02:16 뒤 포커스는 거리 2 m 경계와 시선 문제로 일정하게 재현되지 않음. 코드(`Board:IsOpen` 133행)는 `minute >= Call2(136)` |
| `endnight` | 확인 | 정산 HUD(`summary` total=5, day=2)가 오고 `plan`이 「닫힘」 |
| `restart` | 부분 | 붙잡힘이 없으면 Kind=0(None)·횟수 0·시계와 위치 그대로. 코드 설계대로임 |
| 재시작 이동 | 미확인 | 축 잠김이 필요한데 DevMode에 붙잡힘 명령이 없음 |
| `ZoneExited` | 확인 | `toilet.stall.outer.inside` 들어갈 때 ZoneEntered, 나올 때 ZoneExited를 서버 센서 로그로 확인 |
| 배터리 10% 미만 5 m | **버그(연결 누락)** | `SensorService.litTarget`이 항상 `SensingRules.BeamRange`(8 m)를 씀. `BatteryRules.LowBeamRange`를 읽는 곳이 없음(유니티 `FinalRuleRelay.cs:220`은 `NightRun.BeamRange` → 10% 미만이면 5 m). 재현: 배터리 <10%에서 rule.* 기준점을 5~8 m 거리로 비추면 Roblox만 LitTarget이 잡힘. 고치지 않음 |
- B2: rbx_check와 Play 테스트 7종은 돌리지 않음(바뀐 것 없음, 아래 결정 기록). 클라·서버 오류 로그 없음.
- B2: 저장 안 함 — 플레이스 v121 유지. docs 로그에 2줄 추가.
- B3: 유니티 `PatchPlanForProgram`·`HoldForProgram`과 하위 함수 6개, 묶은 항목을 푸는 쪽 2개를 읽었다. Roblox 현재 상태(있는 API·없는 함수·삽입 지점)·영향 파일·이식할 테스트 9건·사용자 결정 4개를 `night/notes/B3.md`에 정리.
- B3: 조사만 해서 코드·인스턴스 변경이 없다. rbx_check·테스트는 돌리지 않았고 Studio도 쓰지 않았다(Rojo OFF).
- B3: 저장 안 함 — 플레이스 v121 유지.
- B4: 유니티 `FinalRuleRelay.LitTarget`·`NightRun.BeamRange`·`BatteryRules.BeamRange`·`BatteryTests`와 Roblox `SensorService.litTarget`·`BatteryRules`·`BatteryService.Get`을 대조했다. 연결 누락에 더해 단위(stud)·손수정·nil→0 함정을 찾아 범위 A/B·영향 파일·테스트를 `night/notes/B4.md`에 정리.
- B4: 조사만 해서 코드·인스턴스 변경이 없다. rbx_check·테스트를 돌리지 않았고 Studio도 쓰지 않았다(Rojo OFF).
- B4: 저장 안 함 — 플레이스 v121 유지. docs 로그에 1줄 추가.
- B5: DevMode Play로 S2a 모형 급습·S1a 소등/화장실 잠금을 확인했다(2026-12-09 측정, 플레이스 v121, 1일차, 코드·인스턴스 변경 없음):

| 항목 | 결과 | 근거 |
|---|---|---|
| 120008 비춤(켜짐) → 달려옴 | 확인 | 5 m·15 m 모두 대면 직후 `[MannequinRush] 손전등에 비춰짐 — 달려옴`(LitRange 25 m), Snap 0.27초 뒤 달림 |
| 120008 시야 밖/오래 버팀 → 달려옴 | 확인 | 카메라 고정이 풀린 순간 `시야에서 벗어남 — 달려옴`, 꺼짐으로 계속 보면 12초 뒤 `오래 버팀 — 달려옴` |
| 켜짐 → 뚫고 점프스케어·넘어짐 | 확인(5 m) | `120008.release` 소리 → `[놀람] 넘어짐 — 120008`. `EncounterImpact.Hit`는 같은 콜백 앞줄이고 경고 없음 |
| 꺼짐 → 스침 | 확인 | 3.2 m(<3.5)에서 옆으로 약 0.9 m 비킴, `120008.release`, 넘어짐 없음, 뒤에서 사라짐 |
| 저프레임 이상 동작 | 참고(이식 차이 아님) | Studio 약 7.5fps에서 프레임당 1.9 m 이동 → ① 5 m: 1 stud 지나친 뒤 방향이 뒤집혀 왔던 쪽으로 달림 ② 15 m: 플레이어 뒤 문간 벽(-59.6)에 `blocked`가 걸려 1.5 m 앞에서 점프스케어 없이 사라짐. 유니티도 같은 식. 재현: 플레이어 뒤 0.5 m에 벽을 두고 프레임 제한 |
| 120009 소등 순간 손전등 끔 | 확인 | 대면에서 `BlackoutDark`=true·캐릭터 `FlashlightOn`=false |
| 소등 후 2.5초 켜기 막힘 | 확인 | 켜기 시도 거부, 2.5초 뒤 `BlackoutDark`=false → 켜기 됨 |
| 소등 중 R 거부·갈던 중 취소 | 확인 | 충전 0.46에서 갈던 중 소등 → `BatterySwapping`=false·예비 1→2 복원. 소등 중 R 무시, 끝(약 9.6초)에 `SwapBlocked`=false → R 받음 |
| 120003 화장실 잠금 → 목격 시 풀림 | 확인 | 화장실 안(대역 옆 1 m)에서 `[연출] 화장실 문 잠금 — 51_DoorNarrowSolid (4)`, 소녀를 보자 Confront → `화장실 문 풀림` |
- B5: rbx_check·Play 테스트 7종은 돌리지 않음(B2와 같은 이유: 바뀐 것 없음). 클라·서버 오류 로그 없음.
- B5: 저장 안 함 — 플레이스 v121 유지. docs 로그에 2줄 추가.
- B6: DevMode Play로 B2 「미확정」 02:16 개방과 H2 문 되돌림을 다시 확인했다(2026-12-09 측정, 플레이스 v121, 코드·인스턴스 변경 없음):

| 항목 | 결과 | 근거 |
|---|---|---|
| 02:16 늦은 항목 개방 | 확인 | 5일차 L-1(135022, 도서관 의자) 앞 +X 4.5 stud(≈1.26 m)에 루트 고정, 카메라는 탁자에 안 가리는 JT 위쪽(+1.2 stud)을 겨눔. 서버 센서 로그 `GazeSample id="inspect.L-1"` 확인. 02:00: 포커스 없음, 보고 → `NotOpenYet` / 02:17: 3초 안에 `focus 135022` → 정상 보고 → `state=ReportedNormal` |
| H2 문 → `restart` | 열린 채 남음 | 1일차 `enc 110002` → `[연출] RuleCue 110002`, `corridor.door.auto` 열림. `restart`(붙잡힘 없음, Kind None) 뒤에도 IsOpen=true |
| H2 문 → 붙잡힘 재시작 | 코드로만(Play 미확인) | DevMode에 붙잡힘 수단이 없음. `NightRestarted` 구독은 `DirectionService.clearAll`(entry.undo)뿐인데 `openDoorAhead`는 undo를 넣지 않고 `DoorService`엔 초기화가 없음 → 열린 채 남을 것으로 추정 |
| H2 문 → 다음 날 | **열린 채 남음** | `endnight` → `night 2` 뒤에도 `corridor.door.auto` IsOpen=true(열린 문 59개 중 1개). 다음 날 H2는 닫힌 문만 고르므로 지정 문을 다시 못 씀 |
- B6: rbx_check·Play 테스트 7종은 돌리지 않음(B2·B5와 같은 이유). 클라·서버 오류 로그 0. Play 정지 후 편집 모드.
- B6: 저장 안 함 — 플레이스 v121 유지. docs 로그에 2줄 추가.

## 결정 기록
(사람이 없어서 Claude가 고른 것: 무엇을, 왜 — 아침에 사용자가 확인)
- S0: `save_place`·docs 로그 추가를 하지 않음 — 코드·인스턴스 변경이 없어 저장·이력 남길 대상이 없음. 기준선은 이 파일에만 기록.
- S1a(2회차): DevMode Play 동작 확인(소등·잠금)은 다시 하지 않음 — 1회차가 로그에 확인했다고 남겼고, 이번에는 코드 대조와 테스트 7종·rbx_check로 갈음. 아침에 직접 한 번 확인 권장.
- S1a: 이번 단계에 새 단위 테스트는 없음(서비스 계층이라 기존 DevTools 테스트 대상 밖) — B1에서 보강 후보.
- S1b: 「발소리」에 120016 따라오는 발소리(H5 판정 단서를 내는 연출)도 넣음 — 판정기(110037)는 이미 있는데 단서를 내는 곳이 없었고 2일차 고정 편성에 들어 있음.
- S1b: Roblox 형광등엔 발광 맵·라이트가 없어(잼: LampFluo 159개 전부 Plastic, 라이트 23개는 `Lights` 폴더) ① 발소리 깜빡임 = 등 색을 어둡게 + 수평 1m 안 라이트 끄기 ② C4 물들임 = `SurfaceAppearance.Color`(없으면 파트 색)만 어두운 초록. 아침에 눈으로 확인 권장.
- S1b: 따라오는 발소리 바닥 소리 키는 `step.HALL.walk` 고정(플레이어 발소리·구역 앰비언스 미이식). 연출 상수(거리·초·각도)는 S1a처럼 유니티 상수 이름을 주석으로 달아 Luau 안에 둠(CoreData에 없는 연출 상수).
- S2a(2회차): 1회차 코드를 그대로 받아들이고 DevMode Play로 급습 동작은 확인하지 않음 — 턴 한도로 끊긴 전례가 있어 검사·저장을 먼저 끝냄. 근거: 상수 14개 유니티 일치, 순수 계산 테스트 30/0, 클라 오류 0.
- S2b: 머리 박기는 유니티의 **옛 절차 꺾기 경로**(아트 동작 없음: 0.81초 주기·속도 1, 빨라짐·불규칙 박자·멈춤·고개 돌림 없음)를 이식 — Roblox 대역이 상자 하나라 아트 동작 경로를 쓸 수 없음. 상자 전체를 골반 높이(0.51m)를 축으로 숙임. 아트 대역이 생기면 동작 경로로 바꿀 것.
- S2b: 머리 소리 최소 거리 8m·3D 60%는 소리 표가 비어 있어 넣지 않음(`playNow`가 거리 인자를 안 받음). 위반 놀람의 `ViolationScare.Holds` 확인과 소년 `UnseenDespawn`(시야 밖에서 사라지기)은 S3a 범위로 남김.

- S3a(2회차): 1회차 src 변경을 검토하거나 고치지 않고 바로 막음. Rojo가 꺼져 있으면 Studio에서 검사할 수 없고, 지시상 Rojo를 직접 켤 수 없음.
- S3b(1회차): 유니티 조사·Studio 확인도 하지 않고 바로 막음 — S3a가 미완이라 DirectionService 기준 코드가 확정되지 않았고, Rojo OFF라 구현해도 검사·저장할 수 없음.
- S3c(1회차): 같은 이유로 바로 막음 — S3a·S3b 미완(DirectionService 공유), Rojo OFF.
- B1(1회차): Studio 확인 없이 바로 막음 — 테스트 추가도 src 수정이라 지시상 Rojo 끊김으로 막는 대상이고, 새 연출 코드(S3a 이후)도 아직 확정 전.
- B2: `save_place`·rbx_check·전체 테스트를 건너뜀. src와 인스턴스 변경이 없어 S0 때처럼 저장하거나 다시 검사할 대상이 없음(Play 중 위치·밤 상태 변경은 정지하면 사라짐). §1·§2 상태 줄도 그대로 둠(버전·다음 할 일이 바뀌지 않음).
- B2: 02:16 개방은 「미확정」으로 남기고 다른 항목으로 넘어감. 포커스 맞추기에 턴을 많이 써서 60턴 한도에 걸릴 위험이 있었음.
- B3: Studio 준비(`list_roblox_studios`)·검사·저장·docs 로그를 건너뜀. src·인스턴스를 건드리지 않는 조사라서, B2와 같은 이유. 메모에 「Release까지 최소 범위」를 권장으로 적었지만 결정은 사용자에게 남김.
- B4: Studio 준비·검사·저장·§1·§2 갱신을 건너뜀 — B3과 같은 이유(src·인스턴스 변경 없음, 버전·다음 할 일이 그대로). 권장안은 A(덤프 확장 + regen)로 적었지만 결정은 사용자에게 남김.
- B5: 저프레임 되돌아 달림·벽 막힘은 유니티와 같은 코드라 「버그」가 아니라 「참고」로 적음(1:1 이식 원칙). 실제 60fps에서 생기는지는 아침에 직접 확인 권장. 검사·저장·§1·§2는 B2와 같은 이유로 건너뜀.
- B6: H2 문이 열린 채 남는 것을 「버그」가 아니라 「발견(사용자 판단)」으로 적음 — 유니티에서도 문을 닫는 코드를 찾지 못해 이식 차이인지 확정할 수 없음. 붙잡힘 재시작은 Play 수단이 없어 코드로만 판단. 검사·저장·§1·§2는 B2와 같은 이유로 건너뜀.
- FIND_MORE: 추가 작업 ID를 B4·B5·B6으로 따로 붙임(스크립트가 ID로 단계를 구분하므로 겹치지 않게). Rojo OFF여도 돌 수 있도록 src를 고치지 않는 조사·Play 검증만 골랐다.

## 인스턴스 변경
(src 밖, 플레이스에만 있는 변경: RemoteEvent·UI·씬 인스턴스 — 경로와 이유. 실패해서 되돌렸으면 그 사실도)
