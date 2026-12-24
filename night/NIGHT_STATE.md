# 야간 작업 상태 (다음 실행: C1 → L1 → L2 → K1 ~ K9, 2026-12-24 작성)

> night-run.ps1과 Claude가 함께 쓰는 파일이다. 단계 줄의 앞부분 `- [ ] ID `는 형식을 바꾸지 않는다(스크립트가 읽는다).
> 표시: `[ ]` 할 일 · `[x]` 완료(스크립트가 커밋) · `[!]` 막힘(뒤에 사유 1줄)
> 지난 기록: `night/REPORT_2026-12-24_2.md`(U1·F1~F3·B4m~B4o의 결과·결정 기록·스크린샷과 옛 인계 메모 전부), `night/REPORT_2026-12-24_1.md`(E0·BT·R1·M1~M3·B4j~B4l), `night/REPORT_2026-12-23.md`(그 전). 필요한 것만 Grep으로 찾는다.
> Rojo가 꺼지면 실행기가 단계를 돌리지 않고 기다린다. 단계 중에 Rojo가 꺼진 것을 알면 src를 더 고치지 말고 `[!] Rojo 끊김`으로 막는다.

## 단계
### 정리, 손전등이 벽을 뚫는 문제, 몹의 뼈 움직임 (사용자 결정 2026-12-24)
> **사용자가 정한 것:** ① 뼈 움직임은 전부, 아래 순서대로 옮긴다. ② 손전등은 `DoubleSided`를 먼저 시험하고, 안 되면 얇은 판을 쓴다. 효과를 확인한 방법은 맵 벽에 적용하고 저장한다. ③ `ServerStorage` 바로 아래의 `InspectionTests` 하나만 지운다. 출처 기록이 없는 템플릿·백업 5개는 그대로 둔다. ④ 시체는 지금대로 발이 플레이어 쪽이다.
> **순서와 의존:** L2는 L1이, K2~K9는 K1이, K5는 K4도, K6·K8·K9는 K4·K5도 `[x]`여야 한다. 필요한 단계가 `[!]`면 `[!] 앞 단계 <ID> 막힘`으로 막고 끝낸다. C1·L·K는 서로 상관없다.
> **K의 공통 규칙:** 정본은 유니티 코드와 클립이다. 각도·시간 숫자는 그 파일에서 읽는다. 자료는 `night/notes/M3.md`. 보이는 모습만 바꾼다: 판정 상자, 응시 판정, 이동 경로·속도, 사라지는 조건, 감각 축은 그대로 둔다. 모델이 없어 상자로 나오는 대역은 지금 동작을 유지한다. 새 밤·재시작·숨김 뒤에 뼈 값과 매 프레임 연결이 남지 않아야 한다. 업로드는 하지 않는다.

- [x] C1 옛 사본 삭제와 시체 주석 — ① 편집 모드에서 `ServerStorage` 바로 아래의 `InspectionTests`만 지운다. 지우기 전에 `DevTools` 안의 것이 아닌지와 `Source` 길이가 `night/notes/B4o.md` 2절의 바깥 사본과 같은지 확인하고, 다르면 지우지 말고 적는다. ② `src/client/Controllers/CorpseScene.luau`의 「머리가 플레이어 쪽」 주석을 실제(발이 플레이어 쪽, 유니티 `CorpseDrop.Spawn`의 계산과 같음)에 맞춘다. 동작은 바꾸지 않는다. ③ 검사 뒤 저장한다. 메인에도 있을 수 있으니 이관 장부 3절에 「병합 때 이름으로 확인해 지움」을 적는다.
- [!] L1 화면 안 찍힘(Studio 창 최소화 추정) — 밝기를 하나도 못 잼. 원래 할 일: 손전등 벽 막기 시험(저장 안 함) — `night/notes/V6.md` 「B4g 결론」과 `B4k.md`의 방법·자리를 그대로 쓴다. 자리 4곳: 두 장 벽(1-3 교실 ↔ 과학실), 한 장 벽 (75,24), 닫힌 문 07의 둘레(문 구멍 벽), 모서리 벽 1곳. 자리마다 손전등 끔, 켬(지금 상태), 켬 + 방법 ㉮ 벽 메시 `DoubleSided` 켬을 잰다. ㉮가 안 되는 자리는 ㉯ 벽 면 바로 뒤의 얇은 불투명 판(두께 0.1, `CastShadow` 켬, `CanCollide`·`CanQuery`·`CanTouch` 끔)도 잰다. **통과 기준:** 켬과 끔의 평균 밝기 차가 5 이하이고, 벽 앞면의 모습이 그대로이며, 판이 보이지 않는다. 바꾼 뒤 13초 기다린다. `DoubleSided`는 Play에서 못 바꾸면 편집 모드에서 그 벽만 바꾸고 끝에 되돌린다. 스크립트로 아예 못 쓰는 속성이면 그 오류를 적고 ㉯로 간다. 벽 종류마다 쓸 방법을 정해 `night/notes/L1.md`에 표로 적는다. 통과한 벽 종류가 하나도 없으면 `[!]`로 막는다. 사진 최대 16장.
- [!] L2 앞 단계 L1 막힘(통과한 벽 종류가 정해지지 않음) — 원래 할 일: 손전등 벽 막기 적용 — L1에서 **통과한 벽 종류에만** 정한 방법을 맵 전체에 적용한다. 통과 못 한 종류는 두고 노트에 남긴다. 벽은 이름만으로 고르지 말고 `B4k.md` 1절의 분류를 쓴다. 판을 쓰면 `Workspace.LightBlockers` 폴더에 모으고, 문·창 구멍과 열린 문이 지나는 자리를 막지 않는다. 메인에도 그대로 옮길 수 있게 `src/tests/PlaceSteps.luau`에 단계로 만들고, 그 단계로 적용한다(두 번 돌려도 결과가 같게). 확인: ① L1의 자리와 재지 않았던 자리 2곳에서 끔/켬 ② `V6.md` 자리별 밝기 표의 방 4곳을 손전등 끔으로 다시 재서 방이 달라졌는지 ③ 문 3개를 여닫아 본다 ④ 추가한 파트 수. 매니페스트를 다시 뜨고 이관 장부 3절에 적는다. 결과는 `night/notes/L2.md`. 사진 최대 16장.
- [x] K1 뼈 도우미 — `StandInModel`에 뼈 찾기(대역의 `Visual` 아래, 이름의 대소문자 차이 처리)와 「몸 또는 세계 기준 축으로 돌리기」, 뼈의 로컬 회전 넣기, 바탕 자세로 되돌리기를 더한다. 바탕 위에 덧붙이는 회전은 매 프레임 쌓이지 않아야 한다. 유니티와의 대조: 읽기 전용 `eval`로 프리팹을 `HideAndDontSave`로 잠깐 세워 머리·위팔·허벅지를 한 축씩 돌리고 손끝·발끝·머리 뼈 위치를 잰 뒤 지운다. 같은 회전을 Roblox에 넣어 위치를 비교한다. 대상은 모형·소년·오리·나무 4종(메시가 하나인 것과 여러 개인 것). 좌우 뒤집기 `(x,-y,-z,w)`가 맞는지 여기서 확정한다. **통과 기준:** 뼈 위치 차이 0.02m 이하. `DirectionFxTests`에 추가하고, 표와 쓰는 법은 `night/notes/K1.md`에 적는다.
- [x] K2 복도 끝 모형 목 꺾임 — `HallFigure.cs`의 목·머리(응시 시간은 `FixedMobStare`). 지금 서버 `DirectionService`의 `sampleHall`이 이 모형을 다루고 목 꺾임만 빠져 있다. 응시로 붙잡히는 것은 유니티에서 이미 빠졌으니 넣지 않는다. 재시작하면 목이 쉬는 자세로 돌아간다. 확인: 모형이 서는 밤에 바라보기 전·꺾이는 중·꺾인 뒤의 머리 각도를 재서 유니티 상수와 비교하고, 눈을 뗐을 때의 동작도 유니티와 비교한다.
- [x] K3 모형 급습 달리기 — `MannequinRush.cs` `LateUpdate`의 뼈 자세(지켜봄 → 고개를 홱 돌림 → 달리기)를 클라 `MannequinRush.luau`에 넣는다. 걸음 위상은 이미 있는 값을 쓴다. 확인: 5일차 급습을 손전등 켬/끔으로 한 번씩 일으켜 발이 바닥에 닿는 때와 걸음 소리 시점, 끝난 뒤 남는 것이 없는지를 본다(세우는 법은 「인계 메모」 B4j·B4m).
- [x] K4 클립 덤프와 생성기(게임 동작은 바꾸지 않음) — `M3.md` 3절의 클립을 `Wind_Sway_6s`만 빼고 옮긴다. ① 유니티 저장소 `Builds/RobloxTest/tools/`에 읽기 전용 덤프 `.cs`와 생성기 `.py`를 만들고 결과는 `export/`에 둔다. ② 생성기는 파일 자세 기준 회전으로 바꾸고, 움직이지 않는 뼈와 필요 없는 키를 줄인다(원본과 1° 이내). 회전 값이 같은 오리·창밖 남자 클립은 하나로 쓴다. 걷기의 골반 위치, 옆걸음 소녀의 `RedGirl_Skeleton` 위치, 머리 박기의 닿는 순간(`StandInClips`), 걸음 속도(`naturalSpeed`)도 싣는다. ③ `src/shared/Shared/MobClips/`에 클립마다 모듈 하나로 낸다. 첫 줄은 `-- 생성 파일`, 모듈 하나는 20만 자를 넘기지 않는다. ④ 클립마다 시각 5개의 유니티 뼈 위치를 정답으로 함께 뽑아 `src/tests/`에 둔다. 확인: 모듈이 모두 `require`되고 뼈 이름이 올린 모델에 있는지(빠진 `Pinky3.R`은 예외). 모듈 크기 표는 `night/notes/K4.md`. 유니티 저장소의 새 파일은 야간 커밋에 들어가지 않으니 「결정 기록」에 경로를 적는다.
- [x] K5 클립 재생기와 소년 머리 박기 — 클라에 클립 재생기(시각 → 뼈 자세, 반복, 속도, 섞기, 멈춤)를 만든다. 한 프레임의 순서는 유니티와 같게 클립 → 숨 → 고개이며, 뒤의 둘은 K7·K8이 끼울 자리만 둔다. K4의 정답과 비교하는 테스트를 추가한다(위치 차이 0.02m 이하). 이어서 `BoyHeadBang`이 몸 상자 전체를 숙이는 대신 클립을 쓰게 하고 고개 돌림(`HeadTurnMaxDegrees` 등)을 넣는다. 박는 소리·화면 툭·놀람은 닿는 순간에 맞춘다. 확인: `night 4`, 120002.
- [x] K6 걷기 4종과 옆걸음 소녀 — 걷기 클립을 이동하는 대역(원거리 힐끗, 창밖 얼굴이 달아남, 교탁 옆 사람 등 유니티가 `Walk`를 쓰는 곳)에 잇고, 옆걸음 소녀는 `mob.girl.loop`과 `DirectionWalker`를 쓴다. 재생 속도는 `이동 속도 ÷ naturalSpeed`. 어느 대역이 언제 걷는지는 유니티 호출부를 따른다. 확인: 대역마다 발이 닿아 있는 동안 미끄러진 거리, 사라질 때와 새 밤에 남는 것.
- [x] K7 고개 돌림 — `DoorDuck.cs`를 문 여는 노란 얼굴과 창밖 얼굴에 잇는다(좌우·위아래 한도, 도는 속도, 달아날 때 되돌림). `ScareFace.Stare`는 유니티에서 쓰는 곳을 먼저 확인하고, Roblox에 이미 이식된 연출에서 쓰는 것만 넣는다. 붙잡힘 컷신과 CCTV 얼굴처럼 아직 없는 연출은 만들지 말고 노트에 적는다. 확인: 플레이어가 좌우로 움직일 때 머리 각도가 한도 안에서 따라오는지.
- [x] K8 서 있을 때의 숨과 흔들림 — `ProceduralIdle.cs`를 유니티가 붙이는 세 대역(`mob.duck`·`mob.windowman`·`mob.boy`)에만 넣고, `Loop` 클립을 유니티에서 애니메이터가 트는 대역에 잇는다(나무는 K9). 머리 박기·걷기 중에는 쉰다. K7의 고개와 겹쳐도 각도가 쌓이지 않는지 테스트로 본다.
- [x] K9 나무 흔들림과 얼굴 — `mob.tree.loop`과 `TreeHeads.cs`(얼굴 7개, 켜는 조건 `HumanTreeGrowth.HeadsBand`)를 `HumanTree`에 잇는다. 나무는 배율이 바뀌므로 뼈의 위치 값에도 배율이 맞게 들어가는지 배율 3개로 본다. 뼈 계산에 걸리는 시간을 `os.clock`으로 재서(한 프레임 평균·최대, 나무만/다른 대역과 함께) `night/notes/K9.md`에 적는다. 평균 1ms를 넘으면 멀거나 화면 밖일 때 계산을 줄인다. fps는 무인 실행에서 5 안팎이라 기준으로 쓰지 않는다.

## 추가 작업 (본 단계가 다 끝나거나 막힌 뒤, 위에서부터)
- [x] B4p Play 검증(코드 수정·저장 없음): 뼈 움직임을 실제 조우로 이어 보기 — 끝난 K 단계의 대역을 3·4·5일차 실제 조우로 일으킨다. 한 밤에서 다음 밤으로 넘어갈 때와 붙잡힘 재시작 때 뼈 자세·매 프레임 연결·`Workspace.DirectionLocal`에 남는 것이 없는지, 두 대역이 동시에 있을 때 서로의 자세가 섞이지 않는지를 클라 값으로 재서 `night/notes/B4p.md`에 표로 적는다. 사진 최대 6장. 버그는 재현 방법과 원인 추정만 적는다.
- [!] B4q 앞 단계 L2 막힘(문 07을 다시 잴 「L2 뒤 상태」가 없음) — 원래 할 일: 조사 메모(코드·저장본 수정 없음): 닫힌 문이 손전등 빛을 새게 하는지 — L2가 `[x]`일 때만 한다(아니면 `[!]`). `night/notes/B4k.md`에서 결론을 못 낸 문 07을 L2 뒤 상태에서 다시 재고, 문 자리까지 가린 사진과 비교한다. 다른 종류의 문 1개도 같은 방법으로 잰다. 결과는 `night/notes/B4q.md`. 사진 최대 8장.
- [x] B4r Play 검증(코드 수정·저장 없음): B4p에서 못 본 전환 — `night/notes/B4p.md` 1절의 방법(Play 클라의 임시 LocalScript로 게임이 쓰는 모듈을 읽음)과 「인계 메모」 K3·K6의 세우는 법을 쓴다. ① 급습 모형이 한창 달리는 중의 붙잡힘 재시작 ② 창밖 얼굴이 달아나는 중의 새 밤 ③ 교탁 옆 사람과 시체가 있을 때의 새 밤과 붙잡힘 재시작 ④ 나무가 복도에 나와 있을 때의 붙잡힘 재시작. 장면마다 지워진 대역의 뼈에 다시 쓰는 것, `ClipPlayer` 등록, `Workspace.DirectionLocal`에 남는 것을 재서 `night/notes/B4r.md`에 표로 적는다. 사진은 찍지 않는다. 두 번 놓친 장면은 「미확인」으로 적고, 버그는 재현 방법과 원인 추정만 적는다.
- [x] B4s 조사 메모(코드·저장본 수정 없음): 놀람 얼굴이 화면에서 벗어나는 정도 — `night/notes/K7.md` 5절의 소녀 문제를 놀람에 쓰이는 대역 전부로 넓힌다. ① 유니티 `ScareFace.Measure`·`Pose`를 줄 범위로 읽고, 읽기 전용 `eval`로 프리팹을 `HideAndDontSave`로 잠깐 세워 대역별 얼굴 가운데(머리 뼈 기준)·앞면 깊이·머리 높이를 잰 뒤 지운다 ② Play에서 Roblox `ViolationScare.pose`로 놓인 얼굴의 화면 자리를 대역별로 계산해 유니티 자리와 나란히 표로 적는다(실제 놀람은 소년으로 한 번 일으켜 본다). 유니티 저장소에 새 파일은 만들지 않는다. 고칠지는 사용자가 정할 일이니 `night/notes/B4s.md`에 표와 고칠 곳 후보만 적는다. 사진 최대 4장.
- [ ] B4t Play 검증(코드 수정·저장 없음): 아직 일으켜 보지 않은 시작과 끝 — ① 04:00이 저절로 되어 끝나는 밤(`endnight`를 쓰지 않고 Dev `minute`로 04:00 직전까지만 보낸다): 끝난 뒤 정산이 뜨는지, 대역·소등·화면 효과·소리 신호가 남는지, 현관 나무가 B4p 4절 1번처럼 굳는지, 이어서 건 다음 밤이 깨끗한지 ② 4일차 소년이 C2 위반으로 머리를 박기 시작하는 길(K5에서 못 봄): 유니티 호출부와 시작 조건·박자를 비교한다. 서버·클라 값으로 재서 `night/notes/B4t.md`에 표로 적는다. 사진은 찍지 않는다. 두 번 놓친 장면은 「미확인」으로 적고, 버그는 재현 방법과 원인 추정만 적는다.

## 기준선
- **복사본 v25(2026-12-24, F2 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 125, Battery 378, Paradox 529), 콘솔 오류 0. C1은 이 줄과 비교한다.
- 저장하는 단계는 끝에 새 버전 한 줄을 여기에 더하고, 다음 단계는 가장 아래 줄과 비교한다.
- **복사본 v26(2026-12-24, C1 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(개수는 v25와 같음), 서버·클라 콘솔 오류 0.
- **복사본 v27(2026-12-24, K1 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 214, 나머지는 v26과 같음), 서버·클라 콘솔 오류 0.
- **복사본 v28(2026-12-24, K2 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 246, Program 380, 나머지는 v27과 같음), 서버·클라 콘솔 오류 0.
- **복사본 v29(2026-12-24, K3 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 290, 나머지는 v28과 같음), 서버·클라 콘솔 오류 0.
- **복사본 v30(2026-12-24, K4 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 336, 나머지는 v29와 같음), 서버·클라 콘솔 오류 0.
- **복사본 v31(2026-12-24, K5 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 502, 나머지는 v30과 같음), 서버·클라 콘솔 오류 0.
- **복사본 v32(2026-12-24, K6 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 549, 나머지는 v31과 같음), 서버·클라 콘솔 오류 0(에셋을 못 불러왔다는 `ContentId`·`TexturePack` 줄은 빼고 셈).
- **복사본 v33(2026-12-24, K7 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 637, 나머지는 v32와 같음), 서버·클라 콘솔 오류 0.
- **복사본 v34(2026-12-24, K8 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 722, 나머지는 v33과 같음), 서버·클라 콘솔 오류 0.
- **복사본 v35(2026-12-24, K9 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 12종 실패 0(DirectionFx 779, 나머지는 v34와 같음), 서버·클라 콘솔 오류 0.

## 인계 메모
(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다. 아래는 지난 실행에서 아직 쓸모 있는 것만 남긴 것이다)
- **B4s(2026-12-24) → B4t:** 소녀의 놀람 얼굴은 얼굴 자리를 대역 상자로 어림한 탓에 화면 아래로 벗어난다. 고칠 방법은 `night/notes/B4s.md` 5절(사용자 결정 필요). 복사본은 v35 그대로, 편집 모드이고 임시 인스턴스는 없다.
- B4s: 소년 놀람은 `night 4`, (-87.3,7.9,29.6), `FaceLook` yaw 90에서 `enc 120002` 뒤 6초 기다렸다가 **머리 뼈**를 0.5초마다 다시 겨누면 몇 초 안에 나온다. 몸 가운데를 한 번만 겨누면 9초를 기다려도 안 나왔다(1번). B4t ②에서 자리를 그대로 쓸 수 있다.
- B4s: 게임이 쓰는 `ViolationScare.Play(시험용 대역, 놀람 대역, 이름, nil, false)`를 임시 LocalScript에서 부르면 조우 없이도 진짜 연출이 돈다.
- **B4r(2026-12-24) → B4s·B4t:** 고칠 것 1건: 교탁 옆에 선 사람이 붙잡힌 뒤 재시작까지 남는다(유니티는 밤이 닫히면 지움, 코드로만 봄). 재현과 후보는 `night/notes/B4r.md` 4절. 복사본은 v35 그대로, 편집 모드이고 임시 인스턴스는 없다.
- B4r: 대역을 지우면 자식도 떨어져 `GetDescendants`로 뼈를 못 찾는다. 뼈 목록은 지워지기 전에 잡아 둔다.
- B4r: 클라에서 Dev 명령이나 붙잡힘을 보내면 0.4~0.6초 뒤에 반영됐다(5fps). 짧은 장면은 그만큼 앞서 보낸다.
- B4r: 5일차 급습은 (-72)·(-68)에서 대면이 섰고 (-56)에서는 40초 동안 서지 않았다(1번). 나무는 (-43)에서 `enc 120011` 뒤 20초쯤에 (-76,57)로 나왔고, 거기서는 벽에 가려 안 보인다. 보려면 (-62,7.9,60)으로 옮긴다.
- **B4q(2026-12-24, 막힘) → 다음:** 아무것도 재지 않았다. 다시 하려면 L1 → L2를 `[x]`로 끝낸 뒤 B4q 줄을 `[ ]`로 되돌린다. Studio는 편집 모드다.
- **B4p(2026-12-24) → 다음:** 고칠 것 1건: 근무가 끝나면(`endnight`) 현관 나무가 다음 밤까지 굳는다. `DirectionController.clearAll`의 `ClipPlayer.Clear()`가 남아 있는 나무의 재생까지 지운다. 표와 재현은 `night/notes/B4p.md` 4절.
- B4p: Play 클라에서 `PlayerScripts`에 임시 LocalScript를 만들어 `Source`를 넣으면 게임이 쓰는 모듈을 그대로 `require`한다(`execute_luau`의 사본 문제가 없다). 결과는 BindableFunction으로 받는다. Play를 끄면 사라진다.
- B4p: `FaceLook`의 yaw는 `math.deg(math.atan2(-dx, -dz))`다(90 = -X쪽, 180 = +Z쪽). pitch는 위가 +.
- B4p: B4q는 L2가 `[!]`라 단계 규칙대로 막으면 된다. 복사본은 v35 그대로, 편집 모드이고 임시 인스턴스는 없다.
- **K9(2026-12-24) → B4p:** 나무는 `HumanTree.plant`가 `TreeHeads.Attach`를 부른다. 값은 `night/notes/K9.md`. 게임 쪽 나무는 `Workspace.DirectionLocal["lobby.tree"]`이고 뼈의 `Transform` 각도로 본다(얼굴이 꺼져 있으면 3° 이하).
- K9: 3일차 현관에서는 얼굴이 꺼져 있고 4일차부터 켜진다. 3일차에 (-43,7.9,63), `FaceLook` yaw 90에서 `enc 120011`을 치니 24초 안에 복도 (-77,57)로 나와 얼굴이 켜졌다(1번).
- K9: 나무 앞 카메라 자리는 (-14,10,52)·(-28,10,52)에서 (-21,10,61)을 본다. 캐릭터는 (-18,8.4,38)에 두면 끌리지 않는다.
- K9: 붙잡힌 순간 고개가 풀리는 모습은 보지 못했다(볼 때는 나무가 이미 현관으로 돌아가 있었음).
- **K8(2026-12-24) → K9:** 대역을 세우는 `buildStandIn`이 `ProceduralIdle.Attach`를 부르고, 거기서 `Walk`가 있는 대역만 `Loop`를 튼다. 나무도 이 길로 세워지지만 `Head` 뼈가 없어 바로 빠진다. K9는 `HumanTree`에서 `ClipPlayer.Play(model, ClipPlayer.Clip("mob.tree", "Loop"))`를 부르고 `TreeHeads`를 `head` 자리에 끼우면 된다.
- K8: 유니티 `Mathf.PerlinNoise(x, y)` = `(math.noise(x, y) + 0.69) / 1.483`. 자세한 값은 `night/notes/K8.md`.
- K8: 유니티 정답은 `tools/nightduty_rbx_idlegolden.cs`(클립 `SampleAnimation` → 숨 → 고개를 되풀이). 나무도 클립 → `TreeHeads`로 같은 방법이 된다. 편집 모드의 `Time.time`은 바꿀 수 없다.
- K8 → B4p: 붙잡힘 재시작, 교탁 옆 사람, 실제 놀람 얼굴의 `Loop`는 Play에서 보지 않았다.
- **K7(2026-12-24) → K8:** 고개는 `DoorDuck.Attach(model)`이 `ClipPlayer`의 `head` 자리에 끼운다. K8은 `spawnStandIn`에서 `Loop`를 틀고 `breath` 자리를 쓰면 된다. 걷기로 바뀔 때 숨과 고개가 섞기 시작 자세에 들어가지 않게 `Play`를 고쳐 두었다. 값은 `night/notes/K7.md`.
- K7: 유니티는 놀람 얼굴(`ScareFace`)과 노란 얼굴에서 애니메이터가 계속 돈다. K8에서 `Loop`를 어디에 틀지 정할 때 놀람 얼굴도 본다(지금은 파일 자세로 멈춰 있음).
- K7: **소녀의 놀람 얼굴이 화면 아래로 벗어난다**(얼굴 자리를 상자로 어림한 탓으로 보임, 고치지 않음). `K7.md` 5절.
- K7: 노란 얼굴은 `night 2`, (38,7.9,47)에서 `FaceLook` yaw 90, `enc 120006`이면 2.8초쯤 뒤에 (26.8,47.7)에 선다. 창밖 얼굴은 (64,7.9,63)에서 얼굴을 보면 달아났다((64,66)에서는 4초를 봐도 그대로, 1번).
- K7: 유니티 정답은 `tools/nightduty_rbx_headgolden.cs`. `HideAndDontSave` 대역에 컴포넌트를 붙이고 `LateUpdate`를 되풀이해 부른다. K8·K9도 이 방법이 된다.
- **K6(2026-12-24) → K7·K8:** 걷기는 `ClipPlayer.Walk(model, 대역 이름, m/s)`. 걷는 중인지는 `ClipPlayer.Playing(model).clip`이 `Walk` 클립인지로 본다(소녀 `mob.girl`은 `Loop`가 걸음이라 K8의 `Loop`를 걸면 안 된다). 자세한 값은 `night/notes/K6.md`.
- K6: K8이 서 있는 대역에 `Loop`를 틀면 달아날 때 `Walk`가 그 자세에서 섞여 들어간다. 자리는 `DistantGlimpse.Play`, `CorpseScene.updateDesk`, 창밖 얼굴의 `spawn`이다. 창밖 얼굴이 달아날 때 K7의 고개 되돌림은 `DirectionController.startWalk`에서 시작하면 된다.
- K6: 클라 시험은 서버에 임시 RemoteEvent를 두고 `Direction:FireClient(p, "glimpse", {day=3})`를 되풀이하면 (20,7.9,47), yaw 105에서 네 대역이 다 나온다. 창밖 얼굴은 (64,7.9,61)에서 `enc 120014` 뒤 얼굴을 2초 보면 달아난다. 소녀는 (62,7.9,24)에서 `enc 120003`.
- K6: 교탁 옆 사람은 (-96.5,7.9,29)에서 시체를 본 뒤 돌아서면 선다. (-93)은 7.4m 안이라 서자마자 달려가 버린다(1번).
- **K5(2026-12-24) → K6~K9:** 재생기는 클라 `ClipPlayer`, 쓰는 법은 `night/notes/K5.md`. K6은 `Clip(대역, "Walk")`로 받아 `Play(model, clip, 이동 속도 ÷ NaturalSpeed)`를 부르면 된다. `Loop`·`Walk`를 트는 곳은 아직 없다.
- K5: K7·K8은 `ClipPlayer.SetLayer(model, "head"·"breath", fn)`에 끼운다. 매 프레임 바탕 자세부터 다시 놓으므로 `TurnBone`만 부르면 쌓이지 않는다. 머리 박기가 시작하면 그 대역의 재생과 덧붙이기는 `Stop`으로 끝난다.
- K5: `HallFigure`·`MannequinRush`·`BoyHeadBang`은 스스로 자세를 놓는다. 같은 대역에 `ClipPlayer.Play`를 같이 걸지 않는다.
- K5: `SetBone`은 이동에 대역 배율을 곱한다. 배율 0.5에서도 모든 클립이 유니티 자리와 맞았다(K9의 배율 확인은 다른 배율 몇 개만 더 보면 된다).
- K5: 소년은 (-87.3,7.9,29.6)에서 `FaceLook` yaw 90으로 등을 돌리고 `enc 120002`를 치면 앉는다. 자리는 (-88.5,7.8,26.6)이다. 카메라 가운데 16° 안에 3초 두면 놀람으로 사라지니 사진은 빨리 찍거나 멈춰 세운 대역으로 찍는다.
- **K4(2026-12-24) → K5·K6·K9:** 클립은 `Shared.MobClips`(목차)와 그 자식 모듈이다. 형식과 크기는 `night/notes/K4.md`. 값은 이미 Roblox 좌표라 `UnityRotation`을 거치지 않고, 키 사이는 `CFrame:Lerp`로 잇는다.
- K4: `SetBone`은 회전만 넣는다. K5는 이동 `p`까지 넣게 넓혀야 한다(걷기의 골반, 옆걸음 소녀의 `Root`). `RedGirl_Skeleton`의 움직임은 `Root`에 합쳐 두었다.
- K4: 정답은 `src/tests/MobClipGolden.luau`(클립마다 시각 5개, 모든 뼈). 임시 코드로 비교하니 가장 큰 차이가 0.0054m였다. K5가 재생기로 같은 비교를 테스트에 넣는다. 오리의 `Pinky3.R`은 모델에 없으니 건너뛴다.
- K4: 머리 박기는 척추가 1/60초에 50° 가까이 도는 구간이 있다. 닿는 순간은 목차의 `Thuds`(초)를 쓴다. 걷기는 첫 프레임과 끝 프레임이 최대 4° 다르다(M3).
- **K3(2026-12-24) → K4:** 급습 뼈 자세는 클라 `MannequinRush.Pose`에 있고 클립을 쓰지 않는다. 자세한 값은 `night/notes/K3.md`. K4에 주는 영향은 없다.
- K3: 유니티 정답은 임시 대역에 진짜 컴포넌트를 붙이고 리플렉션으로 `LateUpdate`를 불러 뽑을 수 있다(`tools/nightduty_rbx_rushgolden.cs`). K7·K8의 정답도 이 방법이 된다.
- K3: 급습은 5일차에 (-72,8.4,62.7), `FaceLook` yaw 90, 손전등 끔으로 `enc 120008` → 콘솔에 `120008.confront`가 찍힌 뒤 손전등을 켜거나 눈을 돌리면 일어난다. (-97)은 거리가 4.5m뿐이라 짧다. 눈을 먼저 돌려 두면 대면이 서지 않았다(1번).
- K3: 움직이는 자세를 사진으로 볼 때는 클라 `execute_luau`에서 `StandInModel`·연출 모듈을 `require`한 사본으로 대역을 세워 자세를 멈춰 두면 된다. 사본은 게임 쪽 대역을 다루지 못한다.
- **K2(2026-12-24) → K3:** 목 꺾임은 클라 `HallFigure.luau`, 자세한 값은 `night/notes/K2.md`. 5일차에 급습 대역이 서면 복도 끝 모형을 지우고 새 모형을 세우므로 목은 쉬는 자세로 시작한다(유니티도 새 대역). K3은 뼈를 처음부터 다루면 된다.
- K2: 유니티가 `head.rotation = turn * 쉬는 회전`처럼 세계 회전을 통째로 넣는 곳은, `TurnBone`으로 부모가 이미 돌린 몫을 빼고 넣는다(`HallFigure.Pose`). K3·K7에서도 같은 주의가 필요하다.
- K2: `mob.dummy.stand`는 원본부터 머리가 몸 앞에서 오른쪽으로 약 21~33° 돌아가 있다(유니티 메시에서 잼). 각도 0이어도 정면을 보지 않는다.
- K2: 5일차 급습은 (-97,8.4,62.7)에서 `FaceLook` yaw 90, 손전등 끔으로 `night 5`를 건 뒤 `FlashlightState:FireServer(true)`를 보내면 바로 일어난다.
- **K1(2026-12-24) → K2·K3·K4:** 쓰는 법과 표는 `night/notes/K1.md`. 매 프레임 `StandInModel.ResetPose` → `SetBone`(클립) → `TurnBone`(덧붙이기) 순서로 부른다. `ResetPose`를 빼면 쌓인다.
- K1: 각도는 `AxisTurn(축, 유니티 각도)`로 넣으면 부호가 맞는다. `transform.right/up/forward` = Body의 `RightVector/UpVector/LookVector`. 좌우 뒤집기 `(x,-y,-z,w)`는 맞는 것으로 확정했다.
- K1: 맨 위 뼈(`Root`·`pelvis`)는 로컬 회전의 절댓값이 유니티와 다르다. K4는 바탕 기준 회전(`Inverse(바탕) * 회전`)으로 뽑는다. `SetBone`은 위치를 넣지 않는다(K5에서 추가).
- K1: 넣은 `Transform`을 덮어쓰는 것은 없었다(모델에 `Animator` 없음, 4종 확인). `mob.girl`·`mob.boy.stand`·`mob.blackman`·`mob.legs`는 유니티와 대조하지 않았다.
- **L2(2026-12-24, 막힘) → K1:** 맵과 `src`를 바꾸지 않았다. 다시 하려면 L1을 먼저 끝낸 뒤 L2 단계 줄도 `[ ]`로 되돌린다. K 단계는 L과 상관없이 진행한다.
- **L1(2026-12-24, 막힘) → 다음:** Play 사진 3장이 모두 단색이었다. Studio 창 최소화로 보이나 창 상태는 확인하지 못했다. 사진이 필요한 단계는 첫 장부터 단색인지 본다. L1을 다시 하려면 Studio 창을 띄우고 단계 줄을 `[ ]`로 되돌린다.
- L1: 네 자리의 배치와 벽 면 좌표는 `night/notes/L1.md`에 있어 바로 이어서 잴 수 있다. `DoubleSided`는 `execute_luau`로 편집·Play 모두 써진다(빛을 막는지는 못 잼). 복사본은 v26 그대로, 편집 모드이고 임시 인스턴스는 없다.
- **C1(2026-12-24) → L1:** 손전등·벽·뼈에 영향을 주는 변경은 없다. 복사본은 v26, 편집 모드이고 임시 인스턴스는 없다. L1은 저장하지 않는 단계이니 끝날 때 v26 상태로 되돌린다.
- C1: 검사 한 묶음은 Play 시작 → 서버 `start()` → 클라 `task.wait(50)` → 서버 `read()` → 양쪽 `LogService` 오류 수를 한 응답에 넣어 한 번에 끝났다.
- **모델:** `ReplicatedStorage.StandInModels`에 8개가 있는 것이 정상이다(v23부터 저장됨). 비어 있거나 모자라면 다시 불러오지 말고 K 단계를 `[!] 모델 없음`으로 막는다. 에셋 ID는 모델의 `AssetId` 속성에 있다.
- **모델 구조:** 메시가 여러 개인 `mob.duck`·`mob.girl`·`mob.tree`는 뼈가 MeshPart가 아니라 투명한 `RootPart` 아래에 있다. `mob.duck`은 끝 뼈 `Pinky3.R`이 빠져 67개다.
- B4o: `RobloxTest_Templates_fix2`와 `RobloxTest_fix2_replaced_backup`은 `RbxCheck`가 쓰므로 지우지 않는다.
- B4o: `PlaceManifest`는 스크립트를 적지 않는다. 떠도는 스크립트 사본은 매니페스트 비교로는 안 잡힌다.
- B4n: 새 Play 초반에는 등과 손전등이 화면에 늦게 나타난다(약 25초에는 검고 51초에는 밝음, 값은 같음). DevLight 없이 찍을 때는 60초 기다린다. 표는 `night/notes/B4n.md`.
- B4m: 5일차에 손전등을 켠 채 복도 서쪽 끝을 보면 급습이 저절로 시작한다. 손전등 켬/끔을 비교하는 촬영은 5일차를 피한다.
- B4m: 나무를 복도로 부르려면 `night 3`에서 (-43,7.9,63), yaw 90으로 서서 `enc 120011` 뒤 20~45초 기다린다. 배치 축을 99까지 올린 뒤에는 나오지 않았다(1번). 축은 같은 Play의 새 밤에도 이어진다.
- B4m: 교탁 옆 사람은 교탁에서 7.4m 밖(-93,7.9,29)에 있어야 서 있는 모습이 보인다.
- F1: 원거리 힐끗은 이제 `active.feet`(발 자리)로 계산하고 모델에는 `lift`를 더해 넣는다. 콘솔에 `[Glimpse] 사각지대로 …`가 찍히고, 자리가 없으면 `(없음 — 반대쪽)`이 붙는다.
- U1: 대역은 서버에서 `Remotes.Direction:FireClient(p,"spawn",{id=,standIn=,cframe=,scale=1})`로 바로 세운다. 공중(y=300)에 임시 바닥을 두면 가림 없이 볼 수 있다. 몸은 `대역.Visual`, 이동은 `PrimaryPart`(Body).
- U1: 콘솔에 `Failed to upload TexturePack`(429)이 뜬다. v22 때는 없던 오류이고 원인은 확인하지 않았다. 오류 수를 볼 때 따로 센다.
- B4l: Dev `restart`는 붙잡힌 뒤에만 재시작한다. 붙잡히지 않은 밤에서 치면 연출도 그대로 남으니, 재시작을 볼 때는 `run:CaptureByEncounter`를 먼저 부른다.
- B4l: `execute_luau`에서 `require`한 모듈 표는 읽기 전용이라 함수를 바꿔 끼울 수 없다. 모듈을 복제해 `Source`를 고친 뒤 `require`하면 된다(Play에서만).
- B4k → B4l: 원격은 `ReplicatedStorage.Shared.Remotes`에 있다(`ReplicatedStorage.Remotes`가 아님). 2일차로 바로 시작하면 손전등이 있고, 서버에서 `DebugBattery`를 주면 충전된다.
- B4k: 벽이 맞붙었는지는 레이캐스트로 재면 틀린다(모서리 벽의 충돌 모양이 방 안까지 채워져 있음). 편집 모드에서 `AssetService:CreateEditableMeshAsync`로 삼각형을 읽으면 정확하다.
- B4j: 모형 급습은 5일차에 클라 `Remotes.Direction`의 `rush` 신호가 온 뒤에 눈을 돌려야 달려온다(그 전에 돌리면 그냥 끝남). 손전등을 켜고 (-88,7.9,60)에서 복도 서쪽 끝을 보면 저절로 시작한다.
- B4j: 원거리 힐끗은 12m 넘게 트인 곳에서만 뜬다. (20,7.9,47)에서 `FaceLook` yaw 105로 보면 10번 모두 떴다.
- M3: 옆걸음 소녀(`mob.girl`)는 클립을 옮기지 않으면 자세부터 다르다(손 117°). 몸 전체의 위치 움직임이 스킨 뼈가 아닌 `RedGirl_Skeleton`에 있어 GLB의 뼈에는 없다.
- M3: `FixedMobStare`는 뼈를 돌리지 않는다(시간만 셈). `Wind_Sway_6s`는 꺼진 보조 메시용이라 옮길 필요가 없고, 나무 흔들림은 `mob.tree.loop`이다.
- M2 → M3: 뼈는 `대역 모델.Visual` 아래에 있다. 머리 박기(`BoyHeadBang`)는 아직 몸 전체를 숙이고, 머리 위치도 상자 기준이다.
- **M1(2026-12-24) → M2:** 대역 이름과 파일의 짝은 `export/mob__manifest.json`의 `prefab` → `use`. 여러 대역이 한 모델을 나눠 쓴다: `mob.blackman`(glimpse·finale 포함), `mob.duck`(windowman), `mob.girl`(girl.stand), `mob.legs`(`mob.corpse`도, 유니티 `CorpseDrop.SourceStandIn`). M2에서 이름 짝 표가 필요하다.
- M1: 메시가 여러 개인 모델이 있다(duck 3, girl 2, tree 2). 숨김·색은 MeshPart 전부에 적용해야 한다.
- M1: 원점은 프리팹 원점이다. `mob.boy`는 몸 아래가 0.116m 위, `mob.legs`는 -0.966~0.684m(천장 자리 기준)이라 상자 아랫면에 맞추면 어긋난다.
- **R1(2026-12-24) → M1:** 1-1·1-3 교실과 사다리 방은 이제 손전등 없이는 거의 검다(화면 평균 2~3). 여기서 모델을 찍을 때는 DevLight나 손전등을 켠다. M1은 유니티 쪽 작업이라 R1의 영향이 없다.
- R1: 교실 등은 클라 `RoomDarkness`가 매 프레임 `Enabled`·색·밝기를 덮어쓴다. 시험으로 등을 켜려면 `Remotes.Direction` `roomTint`{id, room, color, scale}를 보내고 `clear`{id}로 되돌린다. 저장본의 등은 켜진 채 그대로다.
- **BT4(2026-12-24) → R1:** 이제 1일차 밤은 손전등이 책상에 있고 0%다. 1일차에서 손전등이 필요한 촬영은 `DutyAction:FireServer("deskFlashlight")` 뒤 서버에서 `DebugBattery`를 주거나, 2일차 이후로 바로 시작한다(새 Play면 100%).
- BT4: 충전량·예비의 원본은 `run.Battery`(FlashlightBattery)이고 Player 속성은 표시용이다. 서버에서 값을 바꾸면 `BatteryService.Sync(player)`를 부른다. `BatterySpare` 속성만 바꾸면 덮어써진다. 살아 있는 밤에만 닳는다.
- BT2: 유니티가 근무 중에만 세우는 물건은 `nightduty_rbx_export.cs` `targets` 모드에서 `HideAndDontSave`로 잠깐 세워 재고 지웠다(씬 dirty 안 됨). 책상 자리도 같은 방법이 된다.
- BT2: 촬영용 이동은 서버 임시 RemoteEvent + 클라 `FaceLook` 두 번이면 [E]까지 실제 키로 된다. 가림 검사는 `RespectCanCollide = true`로 해야 판정 상자(`JT_*`)에 막히지 않는다.
- **E0(2026-12-24) → BT1:** 기준선과 모두 같다. `RunAllTests`는 서버 `start()` → 클라 `task.wait(50)` → 서버 `read()`를 한 응답에 넣으면 한 번에 끝난다.
- E0: `game.PlaceVersion`은 편집·Play 모두 0이라 버전 확인에 못 쓴다. 저장 버전은 `save_place` 결과의 version으로 본다.
- 2026-12-24 올린 모델 구조: `Model/mob_dummy/mob_dummy_0`(MeshPart, `SurfaceAppearance`에 색·노멀) 아래에 최상위 뼈(`pelvis`)부터 이어진다. 그 옆에 `AnimationController`와 `InitialPoses` 폴더가 생긴다(쓰지 않으면 지워도 됨). 몸은 **-Z(LookVector)를 본다** — 맵 파트처럼 180° 돌리지 않는다. MeshPart 중심은 상자 중심이라 발바닥 기준점은 따로 맞춰야 한다.
- 2026-12-24: 뼈 이름은 유니티와 같다(`head`·`upper_arm.L` 등). 좌우 축을 뒤집어 내보냈으므로 유니티의 로컬 회전 `(x,y,z,w)`는 `(x,-y,-z,w)`로 옮기고, 위의 180° 차이는 실제 뼈로 다시 확인한다.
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

### C1
- `ServerStorage` 바로 아래의 옛 `InspectionTests`를 지웠다(지우기 전 길이 25,901로 B4o와 같음, `DevTools` 안의 34,771자짜리는 그대로). `CorpseScene.luau`의 시체 방향 주석을 「발이 플레이어 쪽」으로 고쳤다(동작 변경 없음).
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0, 서버·클라 콘솔 오류 0. 모두 기준선과 같다.
- 복사본 v26에 저장.

### L1 (막힘)
- 네 자리 중 A(두 장 벽)에서 손전등 끔·켬을 찍었으나 사진 3장이 모두 단색이라 밝기를 재지 못했다. ㉮·㉯ 모두 시험하지 못했다.
- `src` 변경이 없어 rbx_check·RunAllTests는 돌리지 않았다. Play를 멈춘 뒤 편집 모드에 시험용 인스턴스가 없고 `DoubleSided`가 켜진 벽이 0개인 것을 확인했다.
- 저장하지 않음(복사본 v26 그대로).

### L2 (막힘)
- L1이 `[!]`라 적용할 방법과 벽 종류가 정해지지 않았다. 단계 규칙대로 시작하지 않았다.
- 바꾼 것이 없어 rbx_check·RunAllTests와 촬영은 하지 않았다.
- 저장하지 않음(L2에서 플레이스를 건드리지 않음).

### K1
- `StandInModel`에 뼈 찾기·돌리기·로컬 회전 넣기·되돌리기를 더했다. 모형·소년·오리·나무를 유니티와 같게 돌려 뼈 자리를 비교했고 가장 큰 차이는 0.00018m다(기준 0.02m). 게임에서 부르는 곳은 아직 없다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 125 → 214), 서버·클라 콘솔 오류 0.
- 복사본 v27에 저장.

### K2
- 복도 끝 모형을 2.5초 이어서 보면 목이 0.45초 동안 꺾이고, 눈을 떼도 계속 카메라를 따라 본다. 목·머리 뼈 자리는 유니티와 0.0001m 이하로 같다. 붙잡힘 재시작·새 밤·5일차 급습 뒤에는 쉬는 자세로 돌아갔다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 214 → 246, Program 380), 서버·클라 콘솔 오류 0. 소리 `model.neck`은 에셋이 없어 콘솔에만 찍힌다.
- 복사본 v28에 저장.

### K3
- 급습 모형이 고개를 홱 돌린 뒤 팔다리를 휘두르며 달려온다. 뼈 자리는 유니티와 0.0001m 이하로 같고, 발이 가장 낮은 때와 걸음 소리가 나는 때가 맞는다. 손전등 켬(뚫고 넘어짐)·끔(옆으로 스침)과 달리는 중 새 밤에서 남는 자세가 없었다. 붙잡힘 재시작은 돌려 보지 않았다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 246 → 290), 서버·클라 콘솔 오류 0. 소리는 에셋이 없어 콘솔 시점으로 봤다.
- 복사본 v29에 저장.

### K4
- 유니티 클립 12개를 Luau 모듈 10개로 옮겼다(창밖 남자는 오리 것을 같이 씀). 올린 모델에 넣어 모든 뼈의 자리를 유니티와 비교하니 가장 큰 차이가 0.0054m다. 게임에서 부르는 곳은 아직 없다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 290 → 336), 서버·클라 콘솔 오류 0.
- 복사본 v30에 저장.

### K5
- 클립 재생기 `ClipPlayer`를 만들고, 앉은 소년이 클립으로 머리를 박게 했다. 박자가 바뀌고, 바라보면 빨라지고, 한 번 멈춰 고개를 플레이어 쪽으로 돌린다. 뼈 자리는 유니티와 0.0054m 이하 차이다. C2 위반으로 시작하는 박기와 붙잡힘 재시작은 Play에서 일으켜 보지 않았다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 336 → 502), 서버·클라 콘솔 오류 0. 소리는 에셋이 없어 콘솔 시점으로 봤다.
- 복사본 v31에 저장.

### K6
- 원거리 힐끗 4종, 교탁 옆 사람, 창밖 얼굴이 달아날 때 걷기 클립을 이동 속도에 맞춰 튼다. 화장실 소녀는 첫 자세로 기다리다 옆걸음으로 들어간다. Play에서 이동 거리와 걸음이 맞았고, 사라진 뒤·새 밤·붙잡힘 재시작 뒤에 남은 것이 없었다. 소녀의 디딘 발은 거의 미끄러지지 않지만 **걷기 4종은 미끄러진다**(4.6m/s에서 한 번 디딜 때 발끝 0.12~0.18m). 유니티 클립이 걸음 반쪽만 되풀이하기 때문으로 보이고 유니티의 발 자리도 같다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 502 → 549), 서버·클라 콘솔 오류 0(에셋 불러오기 실패 줄 제외).
- 복사본 v32에 저장.

### K7
- 문 여는 노란 얼굴과 창밖 얼굴이 몸은 그대로 두고 고개로 플레이어를 따라 본다(좌우 85°·위아래 30°까지, 달아날 때 풀림). 위반 놀람 얼굴도 카메라를 본다. 뼈 자리는 유니티와 0.0002m 이하 차이다. **소녀의 놀람 얼굴은 화면 아래로 벗어나 거의 안 보인다**(고개와 별개, 고치지 않음, `night/notes/K7.md` 5절). 붙잡힘 재시작은 돌려 보지 않았다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 549 → 637), 서버·클라 콘솔 오류 0.
- 복사본 v33에 저장.

### K8
- 노란 얼굴·창밖 얼굴·앉은 소년이 숨을 쉬고 머리가 조금씩 흔들린다. 유니티 애니메이터가 `Loop`를 트는 서 있는 소년·소녀도 이제 움직인다. 걷기와 머리 박기 중에는 쉬고, 고개 돌림과 겹쳐도 쌓이지 않는다. 뼈 자리는 유니티와 0.0022m 이하 차이다. 실제 4일차 소년은 앉자마자 머리를 박아서, 앉은 숨은 시험용으로 세운 소년으로 봤다. 붙잡힘 재시작은 돌려 보지 않았다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 637 → 722), 서버·클라 콘솔 오류 0.
- 복사본 v34에 저장.

### K9
- 인체 나무가 흔들리고, 4일차부터(복도에 나오면 언제나) 얼굴 일곱이 하나씩 고개를 돌려 플레이어를 본다. 나무 키 3가지에서 뼈 자리는 유니티와 0.0042m 이하 차이다. 뼈 계산은 나무만 평균 0.21ms, 다른 대역 둘과 함께 0.37ms라 줄이는 처리는 넣지 않았다. 새 밤·붙잡힘 재시작 뒤에 남는 것은 없었다. 붙잡힌 순간 고개가 풀리는 모습은 보지 못했다.
- 편집 rbx_check 실패 0/경고 2, `RunAllTests` 12종 실패 0(DirectionFx 722 → 779), 서버·클라 콘솔 오류 0.
- 복사본 v35에 저장.

### B4p
- 3·4·5일차 조우를 이어 돌려 보니 새 밤·붙잡힘 재시작 뒤에 이전 대역의 자세나 매 프레임 연결이 남지 않았고, 대역 2~4개가 함께 있어도 자세가 섞이지 않았다. **버그 1건: 근무가 끝나면 현관 나무가 다음 밤까지 굳는다**(고치지 않음). 급습이 한창 달리는 중의 재시작, 창밖 얼굴이 달아나는 중의 전환, 교탁 옆 사람은 보지 못했다. 표는 `night/notes/B4p.md`.
- `src`와 플레이스를 바꾸지 않아 rbx_check·RunAllTests는 돌리지 않았다. Play를 끈 뒤 편집 모드에 임시 인스턴스가 없는 것을 확인했다. 콘솔 오류는 시험 코드의 오타 1건뿐이다.
- 저장하지 않음(복사본 v35 그대로).

### B4q (막힘)
- L2가 `[!]`라 단계 규칙대로 시작하지 않았다. 닫힌 문이 손전등 빛을 새게 하는지는 여전히 결론이 없다.
- 바꾼 것이 없어 rbx_check·RunAllTests와 촬영은 하지 않았다. Studio가 편집 모드인 것만 확인했다.
- 저장하지 않음(B4q에서 플레이스를 건드리지 않음).

### B4r
- B4p에서 못 본 네 장면(급습이 달리는 중, 창밖 얼굴이 달아나는 중, 시체와 교탁 옆 사람, 복도에 나온 나무)을 모두 일으켜 새 밤이나 붙잡힘 재시작으로 끊었다. 그 뒤에 남은 대역·재생 등록·뼈 쓰기는 없었다. **유니티와 다른 점 1건: 교탁 옆에 선 사람이 붙잡힌 뒤에도 재시작할 때까지 서 있다**(고치지 않음). 표는 `night/notes/B4r.md`.
- `src`와 플레이스를 바꾸지 않아 rbx_check·RunAllTests는 돌리지 않았다. Play를 끈 뒤 편집 모드에 임시 인스턴스가 없는 것을 확인했다. 서버·클라 콘솔 오류 0.
- 저장하지 않음(복사본 v35 그대로).

### B4s
- 놀람에 쓰이는 대역은 소녀와 소년 둘뿐이다. **소녀는 머무는 내내 얼굴 가운데가 화면 아래 밖(화면 높이의 1.12~1.20배 자리)에 있어 정수리만 보인다.** 소년은 얼굴이 다 보이지만 유니티보다 10%쯤 위에 있고 작다. 유니티 식대로 놓으면 둘 다 화면 가운데에 온다. 표와 후보는 `night/notes/B4s.md`.
- 소년은 4일차 실제 놀람으로, 소녀는 게임의 놀람 함수를 시험용 대역으로 불러 확인했다. `src`와 플레이스를 바꾸지 않아 rbx_check·RunAllTests는 돌리지 않았고, 편집 모드에 임시 인스턴스가 없는 것만 확인했다.
- 저장하지 않음(복사본 v35 그대로).

## 결정 기록
- B4s: 유니티 `ScareFace.Measure`는 밖에서 부를 수 없고 편집 모드에서 오류를 내는 `Destroy`를 써서, 같은 식을 `eval` 안에 다시 써서 쟀다. 유니티 저장소에 만든 파일은 없다.
- K9: 얼굴을 켜는 구간(`HeadsBand`)은 DT 값이라 유니티 덤프 `nightduty_rbx_coredump.cs`에 한 항목을 더하고 `CoreData`를 다시 만들었다. 비교하니 늘어난 것은 이 한 줄뿐이었다.
- K9: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_treegolden.cs`와 `export/TreeHeadsGolden.luau`를 만들고, `tools/nightduty_rbx_coredump.cs`·`export/core_data.json`을 고치고, `tools/README_tools.md`에 1줄 더했다. 야간 커밋에는 들어가지 않는다.
- K8: 숨은 단계에 적힌 세 대역에만, `Loop`는 유니티처럼 놀람 얼굴을 포함해 `buildStandIn`으로 세우는 대역에 넣었다. 옆걸음 소녀(`mob.girl`)는 `Loop`가 걸음이라 뺐다. 유니티는 `mob.girl`을 걷기 없이 세우면 제자리에서 `Loop`가 돌지만, Roblox에서는 그런 경우 멈춰 선다.
- K8: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_idlegolden.cs`와 `export/IdleGolden.luau`를 만들고 `tools/README_tools.md`에 1줄 더했다. 야간 커밋에는 들어가지 않는다.
- K7: 소녀의 놀람 얼굴 자리는 고치지 않았다. 단계 범위가 고개 돌림이고, 고치려면 유니티에서 얼굴 크기를 새로 뽑아야 한다. 따로 단계로 넣을지는 사용자가 정할 일이다.
- K7: 붙잡힘 컷신·CCTV 얼굴의 고개 돌림은 연출이 없어 만들지 않았다. `DoorDuck`의 「문 안으로 몇 걸음」은 유니티에서도 부르는 곳이 없어 옮기지 않았다.
- K7: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_headgolden.cs`와 `export/HeadTurnGolden.luau`를 만들고 `tools/README_tools.md`에 1줄 더했다. 야간 커밋에는 들어가지 않는다.
- K6: 걷기 클립의 미끄러짐은 고치지 않았다(정본이 유니티 클립). 클립을 바꿀지는 사용자가 정할 일이다(`night/notes/K6.md` 3절).
- K6: 창밖 얼굴은 유니티와 달리 박자가 튀지 않고 일정하게 걷는다. 이동 속도는 그대로 두라는 규칙에 따라 서버 이동을 바꾸지 않고 걸음만 거기에 맞췄다.
- K6: 도서관 노란 얼굴의 걷기(`LibraryDuck`)·발소리 위반의 검은 사람(`FootstepsDash`)·CCTV 사람은 연출 자체가 이식되지 않아 만들지 않았다.
- K5: 바라봄을 재는 머리 자리를 상자 어림에서 실제 머리 뼈로 바꿨다(유니티와 같음). 몸 상자를 더는 숙이지 않아 어림값이 맞지 않기 때문이다. 각도·거리·시간 기준은 그대로다.
- K5: 덮친 뒤 사라진 소년은 박기를 멈추게 했다(유니티는 그때 대역을 지운다).
- K5: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_banggolden.cs`와 `export/BoyBangGolden.luau`를 만들고 `tools/README_tools.md`에 1줄 더했다. 야간 커밋에는 들어가지 않는다.
- K4: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_clips.cs`·`mob_clips_payload.py`와 `export/mob_clips.json`(약 9MB)·`export/MobClips/`·`export/MobClipGolden.luau`를 만들고 `tools/README_tools.md`에 2줄 더했다. 야간 커밋에는 들어가지 않는다.
- K4: `RedGirl_Skeleton`의 위치는 따로 싣지 않고 맨 위 뼈 `Root`의 이동에 합쳤다(올린 모델에 그 오브젝트가 없어서). 키는 30fps가 아니라 1/240초(느린 클립은 1/60초)로 잰 시각에서 골랐다. 30fps로는 머리 박기가 7.4° 어긋났다.
- K3: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_rushgolden.cs`와 `export/RushPoseGolden.luau`를 만들고 `tools/README_tools.md`에 1줄 더했다. 야간 커밋에는 들어가지 않는다.
- K3: 5fps에서 모형이 플레이어를 지나쳤다가 되돌아 달리는 것은 이동 계산이라 고치지 않았다(유니티와 같은 식, `K3.md` 4절).
- K2: 유니티는 이 모형에 응시 상자가 달린 판정 대상을 붙이지만 Roblox에는 비춤 기준점만 있어 응시가 잡히지 않는다. 판정은 그대로 두라는 규칙에 따라 판정 대상은 바꾸지 않고, 목 꺾임용 응시만 유니티와 같은 크기의 상자로 따로 잰다(`SensorService.GazesAt`). 그래서 `rule.S5.figure`는 여전히 응시 신호에 나오지 않는다.
- K2: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_neckgolden.cs`와 `export/HallNeckGolden.luau`를 만들고 `tools/README_tools.md`에 1줄 더했다. 야간 커밋에는 들어가지 않는다.
- K1: 유니티 저장소에 새 파일 `Builds/RobloxTest/tools/nightduty_rbx_bonegolden.cs`와 `export/MobBoneGolden.luau`를 만들고 `tools/README_tools.md`에 1줄 더했다. 야간 커밋에는 들어가지 않는다.
- K1: 로컬 회전은 유니티 절댓값이 아니라 바탕 자세 기준으로 받게 했다(맨 위 뼈의 부모가 유니티와 달라서).

## 스크린샷
(`- <단계ID> night/shots/<파일> — 무엇이 보이는지`)
- K2 night/shots/K2_1_neck_rest.jpg — 4일차 복도 끝 모형, 꺾이기 전(쉬는 자세). (-107,10,65)에서 봄, DevLight 켬
- K2 night/shots/K2_2_neck_turned.jpg — 같은 자리, 꺾인 뒤. 원본 머리가 이미 오른쪽으로 돌아가 있어 얼굴이 카메라를 지나쳐 보인다. DevLight 켬
- K3 night/shots/K3_1_watch.jpg — 5일차 복도 끝 모형, 달려오기 전. (-88,62.7)에서 봄, DevLight 켬
- K3 night/shots/K3_2_first_step.jpg — 실제 급습의 첫 걸음(한 발을 듦). (-72,62.7)에서 봄, DevLight 켬
- K3 night/shots/K3_3_run_pose.jpg — 달리기 자세를 멈춰 세운 시험용 대역 3개(왼쪽: 옆모습, 오른쪽: 앞모습, 가운데: 발이 닿는 때). 실제 조우 장면이 아니다. DevLight 켬
- K5 night/shots/K5_1_seated.jpg — 4일차 실제 조우의 앉은 소년(머리를 든 때). (-81,10,21)에서 봄, DevLight 켬
- K5 night/shots/K5_2_thud_pose.jpg — 머리가 책상에 닿는 순간을 멈춰 세운 시험용 대역(실제 조우 장면이 아님). DevLight 켬
- K5 night/shots/K5_3_head_turn.jpg — 한 번 멈춰 고개를 카메라 쪽으로 돌린 자세, 같은 시험용 대역. DevLight 켬
- K6 night/shots/K6_2_walk_poses.jpg — 걷기 자세를 멈춰 세운 시험용 대역 5개(맨 앞이 옆걸음 소녀, 실제 조우 장면이 아님). (23,10,47)에서 봄, DevLight 켬
- K6 night/shots/K6_3_girl_hold.jpg — 3일차 실제 조우의 화장실 소녀, 걷기 전 첫 자세로 기다림. (62,10,27)에서 봄, DevLight 켬
- K7 night/shots/K7_1_duck_head_turn.jpg — 2일차 실제 조우의 문 여는 노란 얼굴, 몸은 정면이고 고개만 카메라를 봄. (35,9,43)에서 봄, DevLight 켬
- K7 night/shots/K7_2_scare_before.jpg — 놀람 얼굴 고개 돌림 전, 멈춰 세운 시험용 소년(왼쪽)과 소녀(오른쪽 아래, 머리 위만 보임). 실제 조우 장면이 아니다. DevLight 켬
- K7 night/shots/K7_3_scare_after.jpg — 같은 대역, 고개를 카메라로 돌린 뒤. DevLight 켬
- K8 night/shots/K8_1_duck_idle.jpg — 2일차 실제 조우의 문 여는 노란 얼굴, 숨·`Loop`·고개가 함께 들어간 자세(정상 대표). (34,10,45)에서 봄, DevLight 켬
- K9 night/shots/K9_3_day3_heads_off.jpg — 3일차 현관 나무(키 1.5m), 얼굴이 돌아보지 않음. (-15.6,9.5,54)에서 봄, DevLight 켬
- K9 night/shots/K9_1_day4_heads_right.jpg — 4일차 현관 나무(키 2.17m), 얼굴 일곱이 카메라를 봄. (-14,10,52)에서 봄, DevLight 켬
- K9 night/shots/K9_2_day4_heads_left.jpg — 같은 나무, 카메라를 반대편 (-28,10,52)로 옮기니 얼굴이 따라옴. DevLight 켬
- B4p night/shots/B4p_2_tree_frozen_after_end.jpg — 4일차 근무 종료 글이 떠 있는 동안 현관 나무가 가려지지 않고 보임(이때 나무는 굳어 있음, 뼈 값으로 확인). (-14,10,52)에서 봄, DevLight 켬
- B4s night/shots/B4s_1_girl_now.jpg — 소녀 놀람 얼굴의 지금 자리, 화면 아래에 정수리만 보임. 멈춰 세운 시험용 대역(실제 조우 장면이 아님), DevLight 켬
- B4s night/shots/B4s_2_girl_unity_pose.jpg — 같은 소녀를 유니티 식 자리에 놓음(시험, 코드에는 없음). DevLight 켬
- B4s night/shots/B4s_3_boy_now.jpg — 소년 놀람 얼굴의 지금 자리, 시험용 대역. DevLight 켬
- B4s night/shots/B4s_4_boy_unity_pose.jpg — 같은 소년을 유니티 식 자리에 놓음(시험, 코드에는 없음). DevLight 켬

## 인스턴스 변경
(src 밖, 플레이스에만 있는 변경: 경로와 이유. 실패해서 되돌렸으면 그 사실도)
- C1: `ServerStorage.InspectionTests` 삭제(부르는 곳 없는 옛 사본, 사용자 결정). 이관 장부 3절에 적음. 되돌릴 버전은 v25.
- L1: 없음(시험용 인스턴스와 `DoubleSided` 변경은 Play에서만 했다).
- K1: 없음(`src`만 바뀜).
- K2: 없음(`src`만 바뀜).
- K3: 없음(`src`만 바뀜).
- K4: 없음(`src`만 바뀜).
- K5: 없음(`src`만 바뀜).
- K6: 없음(`src`만 바뀜).
- K7: 없음(`src`만 바뀜).
- K8: 없음(`src`만 바뀜).
- K9: 없음(`src`만 바뀜).
- B4p: 없음(시험용 스크립트는 Play에서만 만들었다).
- B4q: 없음(시작하지 않음).
- B4r: 없음(시험용 스크립트는 Play에서만 만들었다).
- B4s: 없음(시험용 스크립트와 대역은 Play에서만 만들었다).
