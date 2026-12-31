# 야간 작업 상태 (연속 실행: 큐가 비면 PLAN이 다음 단계를 세운다, 2026-12-31 바꿈)

> night-run.ps1과 Claude가 함께 쓰는 파일이다. 단계 줄의 앞부분 `- [ ] ID `는 형식을 바꾸지 않는다(스크립트가 읽는다).
> 표시: `[ ]` 할 일 · `[x]` 완료(스크립트가 커밋) · `[!]` 막힘(뒤에 사유 1줄)
> 지난 기록: `night/REPORT_2026-12-24_3.md`(C1·K1~K9·B4p~B4t의 결과·결정 기록·스크린샷과 옛 인계 메모 전부), `night/REPORT_2026-12-24_2.md`(U1·F1~F3·B4m~B4o), `night/REPORT_2026-12-24_1.md`(E0·BT·R1·M1~M3·B4j~B4l), `night/REPORT_2026-12-23.md`(그 전). 필요한 것만 Grep으로 찾는다.
> 2026-12-31 주기 1 정리 전 전체: `night/archive/NIGHT_STATE_2026-12-31_3_c1.md`(M0·L1~L2·G1~G4·TB1~TB6·B4q~B4y·PT1~PT12·RI1~RI4의 단계 줄, 결과, 옛 인계 메모, 옛 기준선).
> Studio·MCP·Rojo가 끊기면 단계 줄은 `[ ]`로 두고 `night/DISCONNECTED.txt`에 사유를 적는다(STEP_PROMPT 「연결 끊김」). 확인이 필요한 일은 「보류 목록」에 적고 `[!] 보류: 사유`로 넘어간다.

## 단계
### 남은 포팅 과제 (사용자 요청 2026-12-31: 이것을 먼저 한다)
> **사용자가 정한 것:** 남은 유니티 포팅을 재임포트(RI)와 버그 점검보다 먼저 한다. 과제 전체와 순서는 아래 「남은 포팅 과제」 절에 있다.
> **공통 규칙:** 정본은 지금 도는 유니티 코드다(`G:/NCAI_BrokenCompass/horror house/Assets/`). 클래스 주석에는 폐기된 옛 규칙이 섞여 있다. 문구·수치·시간은 손으로 옮기지 않고 기존 덤프와 생성기에 더한다. 판정은 이미 서버 Core에 있으니 바꾸지 않고, 화면과 흐름만 잇는다. 상태와 연출은 그 플레이어에게만(플레이어별 `NightRun`). 새 Remote를 만들지 않고 `NightHud`나 `Direction`에 종류를 더한다. 클라에 수칙 ID, 가짜 수칙 여부, 점검의 정답 표를 보내지 않는다(보이는 연출에 필요한 값만).
> **에셋:** 올리지 않는다. 플레이스에 있는 것과 파트·등·파티클로 만든다. 소리는 `DirectionSounds`처럼 키만 부른다. 유니티 프리팹이 꼭 있어야 하는 부분은 빼고 「보류 목록」에 적는다.
> **확인:** 순수 계산은 테스트로 남기고 `RunAllTests`에 넣는다. 끝나면 「남은 포팅 과제」의 그 줄을 `완료(버전)`로 바꾼다.
> **의존:** 줄 끝 「앞 단계」가 하나라도 `[x]`가 아니면 `[!] 앞 단계 <ID> 막힘`으로 막고 끝낸다. 한 번에 다 못 하면 된 데까지 검사·저장하고, 남은 것을 「남은 포팅 과제」에 적은 뒤 `[x]`로 한다.

(PT1~PT12는 모두 끝났다. 새 단계는 아래 「추가 작업」에 있다)

### 깨진 소품 재임포트와 맵 조명 (사용자 요청 2026-12-31, 메인 v193 기준)
> **정본:** `docs/다음작업_재임포트와_맵조명.md`. 원인과 수치는 다시 조사하지 않는다. 「추정」·「아직 안 쟀다」로 적힌 것만 확인한다.
> **사용자가 정한 것:** ① 재임포트(1부)를 먼저 하고, 1부를 저장한 뒤에 맵 조명(2부)을 한다. ② 1순위 5종은 감량 없이 다시 내보낸다. 새 스크립트를 만들지 않고 `Builds/RobloxTest/tools/nightduty_rbx_fix2.cs`에 모드를 더한다. ③ 업로드는 파일 이름과 크기를 보고 직접 승인한다. ④ 2순위는 화면에서 실제로 깨져 보이는 것만 목록으로 받고, 올릴지는 직접 정한다. ⑤ 예전 파트는 지우지 않고 `ServerStorage` 백업 폴더로 옮긴다.
> **무인 실행에서 하는 것:** RI1~RI4(내보내기, 비교, 교체 전 자료, 2순위 목록). 넷 다 플레이스를 바꾸지 않으므로 저장하지 않는다. 업로드·교체·조명은 이 실행에서 하지 않고, 아래 「낮에 이어서 할 일」에 둔다. PLAN도 이것들을 단계로 만들지 않는다.
> **공통:** 유니티는 지금 열린 `PlayScene`을 읽기만 한다(씬을 바꿔 열지 않는다). 쓰기는 `Builds/RobloxTest/tools/`의 그 스크립트와 `README_tools.md`, `Builds/RobloxTest/export/`, `%TEMP%/nightduty_rbx_fix_mode.txt`만. 사진 순서와 기다리는 시간은 문서 3절을 따른다. RI2~RI4는 서로 기대지 않는다.

(RI1~RI4는 모두 끝났다)

> **낮에 이어서 할 일(승인이 필요해 단계로 만들지 않음, 순서대로):**
> 1. RI1의 파일 목록을 보고 업로드 승인 → 한 번에 하나씩 업로드 → RI2의 표대로 제자리 교체(예전 파트는 백업 폴더로) → 같은 자리 사진 비교, 열쇠함 카드 자리 확인 → rbx_check·RunAllTests 실패 0이면 저장 승인.
> 2. RI3·RI4 목록에서 올릴 것을 정하고, 정한 것만 같은 방법으로 한다.
> 3. 1부 저장 뒤 맵 조명: 복도와 경비실에만 문서 2절의 제안안 시험(원래 값 보관) → 유니티·적용 전·적용 후 같은 구도 비교 → 정전·깜빡임 때 새 등이 꺼지는지, 옆방 누출, 손전등 근접 보조등 누출 측정 → 전후 fps 비교(60fps 측정이 필요하면 Studio 창을 띄워 달라고 부탁) → 승인 뒤 맵 전체로.

### 끝난 묶음에서 남은 결정 (손전등 L·버그 G는 2026-12-24, 태블릿 TB는 2026-12-30)
> **정하지 않은 것(하지 않는다):** 놀람 동안 시야각을 좁혀 얼굴 크기까지 맞추기, 걷기 클립의 미끄러짐 고치기. (놀람 얼굴·걷기)
> **정하지 않은 것(하지 않는다):** 태블릿 몸체 모델과 화면 글꼴 올리기. 몸체는 어두운 상자 파트로 두고, 글꼴은 Roblox에 있는 한글이 나오는 글꼴을 쓴다. (태블릿)

## 추가 작업 (본 단계가 다 끝나거나 막힌 뒤, 위에서부터)
> 네 단계는 서로 기대지 않는다. 위 「남은 포팅 과제」의 **공통 규칙·에셋·확인**을 그대로 따른다. 앞의 두 단계는 같은 파일(`InspectionAnomalyService`·`AnomalyData`)에 더하므로, 앞 단계가 막혀도 뒤 단계는 v206의 바탕만으로 할 수 있다.
- [x] A1231_3c1-1 점검 이상 연출 ④ [옮김] 떨어짐·쓰러짐·돌아앉음 6개 — C-4 교실 시계와 T-5 화장실 수건(벽 아래 바닥에 떨어짐), L-5 도서관 쓰레기통(누워 있던 것이 섬), K-3 경비실 화분(트인 쪽으로 쓰러짐), C-5 교사 의자(돌아앉음), K-2 경비실 접이식 의자(둘 중 그날 하나가 돌아앉음). 정본 `_Game/Flow/Presentation/InspectionAnomalies.cs`의 `Build` 531~558행과 `FallToFloor`·`StandUp`·`TipOver`·`TurnAboutUp`·`TurnOneChair`(642~772행), 소품 찾기는 `RuntimeInspectTargets`. 바탕은 PT3 것을 그대로 쓴다(`night/notes/PT3.md` 2절: 서버 `InspectionAnomalyService`·`Core/AnomalyPlaces`, 클라 `MovedProps`). 벽 방향·바닥 높이·트인 쪽처럼 레이캐스트가 필요한 자리는 유니티에서 셈해 `nightduty_rbx_anomaly.cs`로 뽑고, 손으로 옮기지 않는다. 점검 기준점이 소품을 따라가는지는 항목마다 유니티 코드대로(K-2는 의자만 돌고 기준점은 그대로). 확인: 항목마다 정상·이상, 구간 1과 4, 재시작 때 그대로, 새 밤에 원래 자리, 바닥·벽에 묻히거나 뜨지 않는지(값), 옮긴 자리에서 응시가 잡히는지, 늦게 열리는 도서관·화장실 항목은 안 볼 때 바뀌는지. `AnomalyTests`에 더한다. 사진 최대 12장(항목마다 정상·이상). 끝난 상태: 6개가 화면에 보이고 저장됨. 노트 `night/notes/A1231_3c1-1.md`.
- [x] A1231_3c1-2 점검 이상 연출 ⑤ 나머지 5개 — S-6 세계 지도(벽에서 기울거나 거꾸로, 겹친 두 번째 지도는 숨김), H-6 복도 벤치(한쪽 끝이 복도로 돌아 나옴), C-3 사다리(사라지고 바닥에 자국), S-4 지구본(혼자 천천히 돎), S-5 플라스크(유리가 붉게 빛나며 깜빡임). 정본 `InspectionAnomalies.cs`의 `Build` 515~518·534~549·559~561행과 `TiltOnWall`·`HideTwin`·`BenchOut`·`HideProp`·`EmptyMark`·`SpinGlobe`·`GlowFlasks`(577~930행), 도는 것은 `Update`·`LateUpdate`의 `look.Spin`. 바탕은 PT3(`MovedProps`)과 PT4(`Core/AnomalyLights`·클라 `OddLights`)를 쓴다. 도는 것은 클라에서 매 프레임 돌린다. 자국 그림은 올리지 않고 얇은 파트로 대신하고, 유리 발광이 메시 재질로 안 되면 붉은 빛만 두고 노트에 적는다. **C-3은 시체 낙하 조우의 응시 대상(`inspect.C-3`)이기도 하다:** 사다리가 사라진 밤에 그 조우가 어떻게 되는지 유니티 코드로 확인해 맞추고, 두 연출이 겹치지 않는지 본다. 확인: 항목마다 정상·이상, 구간 1과 4, 재시작·새 밤 뒤 원래 모습(두 번째 지도와 유리 재질 포함), 벤치가 길을 다 막지 않는지, 소등과 겹칠 때 S-5의 빛, 콘솔 오류. `AnomalyTests`에 더한다. 사진 최대 10장. 끝난 상태: 5개가 화면에 보이고 저장됨. 노트 `night/notes/A1231_3c1-2.md`.
- [ ] A1231_3c1-3 변기의 맑은 물과 물 내림 — 지금은 변기가 늘 비어 있고, 수칙 T1의 물 내림 단서는 소리 키와 미끼만 있다(`DirectionService` 1232행 주석). 정본 `_Game/Flow/Presentation/ToiletBowls.cs`(변기마다 맑은 물, ToiletC는 조금 낮게, 핏물 변기에서는 맑은 물을 감추고 걷히면 되돌림)와 `_Game/Flow/Direction/ToiletFlushCue.cs`(가장 가까운 변기에서 소용돌이·물방울, 단서 길이 동안 맑은 물을 감췄다가 되돌림). 물 면의 크기·높이·색과 소용돌이·물방울 값은 `Assets/_Game/Resources/StandIns/prop.toilet.water`·`prop.toilet.flush` 프리팹에서 읽기 전용으로 뽑는다. 변기 자리는 `Shared/LureData`의 4곳이 유니티 목록과 같은지 먼저 견준다. 화면은 클라 `OddWater`의 물 면을 다시 쓰고 소용돌이는 도는 얇은 면과 파티클로 만든다(그림은 올리지 않음). 물 내림은 이미 있는 단서 신호에 잇고, 단서 시간·판정·미끼는 바꾸지 않는다. 확인: 변기 4개의 물 높이(변기 밖으로 새지 않는지), T-1 핏물과 T4 역보고 때 맑은 물이 겹치지 않고 새 밤에 돌아오는지, 물 내림이 가까운 변기 하나에서만 돌고 끝나면 돌아오는지, 도중 붙잡힘·재시작·새 밤, 핏물 변기는 빼는지. 사진 최대 8장. 끝난 상태: 저장됨. 노트 `night/notes/A1231_3c1-3.md`.
- [ ] A1231_3c1-4 엔딩 2의 성공 엔딩(전화 퇴근과 크레딧 사이) — 지금은 전화 퇴근 뒤 바로 크레딧이다(`Core/ResultFlow` 5행 주석). 정본 `Assets/1. Design/01 Scene/SuccessEnding/SuccessEndingSequence.cs`의 `Run`(655~749행)·`DepartureTail`·`HeadcountGlitch`·`PlayLine`·`BreakLine`·`SpawnCopies`·`SpawnFlood`·`SustainFlood`·`HardCut`, 잇는 곳은 `GameFlow/SuccessEndingFlow.cs`. 값은 코드 기본값이 아니라 `Assets/0. Main/01 Scene/SuccessEnding.unity`에 저장된 것을 쓴다(씬을 열지 말고 YAML을 글로 읽는다. 문구는 유니코드 이스케이프). 그 씬은 `useDepartureTail: 1`이라 751행 뒤(끊김·알림·`DeathEnding`)는 돌지 않으니 옮기지 않는다. 줄 길이가 음성 길이를 따르므로(`extendToVoice`) 클립 길이도 에셋에서 읽어 자료에 넣는다. 순서: 생성기와 `Shared` 자료 → 시간표를 셈하는 순수 모듈과 테스트(`RunAllTests`에 넣음) → 클라 검은 화면·글자(타자, 무작위 자리, 가득 채움, 깨짐, 흔들림) → `ResultFlow`에서 엔딩 2의 `credits` 앞에 끼움. 소리는 키만 부르고 글꼴은 Roblox에 있는 것을 쓴다. 넘기기는 유니티에 없으면 넣지 않는다. 한 번에 다 못 하면 게임에 잇지 않은 데까지 검사·저장하고 남은 것을 「남은 포팅 과제」에 적는다. 확인: 전화 퇴근 → 성공 엔딩 → 「엔딩 2」 크레딧 → 계약서 방을 처음부터 끝까지, 단계별 시각을 자료와 비교, 「엔딩 1」 길은 전과 같은지, 도중에 새 밤을 걸면 글자가 남지 않는지, 클라가 소식을 보내지 않아도 서버가 크레딧으로 넘어가는지. 사진 최대 8장. 노트 `night/notes/A1231_3c1-4.md`.

## 보류 목록 (직접 결정·확인할 것)
(`- <단계ID> — 무엇을, 왜 확인이 필요한지, 권하는 답`. 보고서 맨 위에 그대로 실린다)
- PT1 — 재시작 카드의 「YOU DIED」 로고와 배경 그림(유니티 `HUD_Death_Design`의 `Txt_Death`·`Backgrond`)을 올릴지. 업로드 승인이 필요하다. 권하는 답: 다른 화면 그림을 올릴 때 함께 올린다. 지금은 글자로 대신한다.
- PT2 — 결과창 그림(배경·폴더·종이·빨간 줄)과 일차 로고 5장을 올릴지. 업로드 승인이 필요하다. 권하는 답: PT1의 화면 그림과 함께 올린다. 지금은 색 판과 글자로 대신한다.
- PT2 — 여럿일 때 한 명만 회차가 끝나면 어떻게 다시 출근할지. 지금은 모두가 다시 승인해야 하고 그때 모두의 밤이 새로 열린다(코드로만 봄). 다인 규칙이라 결정이 필요하다. 권하는 답: 다인 서버 기획에서 정하고 그때까지 그대로 둔다.
- PT3 — 소리로만 알 수 있는 점검(H-3 알림종·H-5 스피커·S-3 개수대)과 CCTV로만 알 수 있는 점검(K-1). 이상으로 뽑혀도 플레이어가 구별할 방법이 없다. 소리 에셋 업로드와 CCTV 결정이 필요하다. 권하는 답: 소리와 CCTV가 들어올 때까지 이 넷은 이상으로 뽑지 않게 한다(편성을 바꾸는 일이라 실행하지 않음).
- PT10 — 엔딩 크레딧의 배경 그림(`bg_final`)과 제작지원 로고 2개(NCAI·하이테커)를 올릴지. 업로드 승인이 필요하다. 권하는 답: PT1·PT2의 화면 그림과 함께 올린다. 지금은 색 판과 글자로 대신해 「제작지원」 아래가 비어 있다.
- PT12 — **3일차가 04:00에도 전화로도 끝나지 않는 버그**를 어떻게 풀지. CCTV가 없어 조우 120015(CCTV 사람)가 시작되지 못하고, 뒤의 조우 두 개와 03:30 뒤의 시계까지 막는다(`night/notes/PT12.md` 5절). 편성·진행 규칙을 바꾸는 일이라 결정이 필요하다. 권하는 답: CCTV가 들어올 때까지 Roblox에서만 120015를 차례에서 건너뛰어 끝난 것으로 치고, 그 조우의 유도 문자도 내지 않는다(편성표와 유니티는 그대로).
- RI1 — 1순위 소품 5종의 새 메시 `export/fix4_01.glb`(3,575,916바이트 = 3.41MB, 조각 9개, 삼각형 25,088)를 올릴지. 파일은 이것 하나다. 권하는 답: 올린다. 삼각형 수가 유니티와 모두 같고 한도 안이다. 교체할 때 싱크와 선반은 옛 크기·위치 대신 `night/notes/RI1.md` 4절의 새 값을 쓴다.
- RI4 — 2순위 중 깨져 보이는 것은 카드 서랍장 `LibraryCardCatalogC` 1종(2개)이다. 다시 내보내 올릴지. 깨진 앞면은 위층에서만 보이고, 1층 것은 앞면이 벽을 봐서 온전한 뒷면만 보인다. 위층은 길 찾기로 갈 수 없었다(`night/notes/RI4.md` 2절). 권하는 답: 플레이어가 위층에 가지 않는다면 올리지 않는다.
- 맵 조명 2부 — 1부(재임포트)를 저장한 뒤에 시작하기로 정해져 있다. 그 전에는 단계로 만들지 않는다.

## 남은 포팅 과제 (PLAN이 1순위로 고른다)
(2026-12-31에 문서와 `src`, 유니티 클래스 목록을 대조해 만든 표. `src`에 이름이 없는 것을 미이식으로 봤다. 위에서부터 고른다)
| 과제 | 상태 |
|---|---|
| 붙잡힘 재시작 흐름 · 결과와 다음 날 | PT1 완료(v194) · PT2 완료(v195) |
| 점검 이상 연출 | PT3 완료(v196) · PT4 완료(v197) · PT5 완료(v200) |
| 점검 이상 연출 — 맡은 단계가 없는 11개(C-3·C-4·C-5·H-6·S-4·S-5·S-6·T-5·L-5·K-2·K-3) | A1231_3c1-1(C-4·T-5·L-5·K-3·C-5·K-2) 완료(v207) · A1231_3c1-2(S-6·H-6·C-3·S-4·S-5) 완료(v208). 표는 `night/notes/PT3.md` 1절 |
| 변기마다 늘 있는 맑은 물(`ToiletBowls.Awake`) | A1231_3c1-3 할 일 |
| 출근 시선 · 저절로 열리는 문 | PT6 완료(v201) |
| 과학실 모형 · 노란 얼굴 접근 | PT7 완료(v202) · PT8 완료(v203) |
| 5일차 피날레 | PT9 완료(v204) · PT10 완료(v205) |
| 엔딩 2의 성공 엔딩 씬(`Assets/1. Design/01 Scene/SuccessEnding/SuccessEndingSequence.cs`, 전화 퇴근과 크레딧 사이) | A1231_3c1-4 할 일. 값은 씬 YAML을 글로 읽을 수 있음(2026-12-31 확인). 통화 음성과 소리는 에셋이 없어 글과 시간만 옮긴다 |
| 역설 미끼 | PT11 완료(v206) |
| 물 내림 단서(T1)의 소용돌이 모습(`ToiletFlushCue`) | A1231_3c1-3 할 일. 소리 자리와 미끼는 PT11에서 옮김 |
| 유니티에는 콜라이더가 없는 책 더미 4개 | 단계 없음. 조준선과 몸을 막는다. 자리는 `night/notes/PT11.md` 4절(책장 L1의 더미는 PT11에서 고침) |
| 찾은 버그 | A1231_3c1-2: ㄱ자 모서리 벽의 충돌이 안쪽을 비스듬히 메워 보이지 않는 벽이 됨. 벤치 H-6 앞의 하나는 고침(v208), 같은 이름의 벽 6개는 재지 않음(자리와 고친 방법은 `night/notes/A1231_3c1-2.md` 2절) · PT12: 3일차가 끝나지 않음(조우 120015가 CCTV를 기다리며 03:30에 시계를 붙듦. 「보류 목록」의 결정 뒤에 고친다. `night/notes/PT12.md` 5절) · PT6: 여럿이 함께 출근하면 벌려 서지 못하고 같은 자리에 설 것으로 보임(`ContractService.startSpots`, 편집 모드에서 잰 값으로 추정. `night/notes/PT6.md` 3절) |
| 붙잡힘 축별 처형 장면(`CaptureDirector.Scene`) | PT1 뒤. 모델·클립이 플레이스에 있는 축만 단계로 만든다 |
| 근접 자동문(`ProximityDoors`) · 배치 구간의 관물대(`LayoutCabinets`) | 김진선님 프리셋의 동작을 문·파트로 옮길 수 있는지 먼저 조사하는 단계로 만든다 |
| 배치 축 맵 변화(`LayoutCorridorMap`·`LayoutToiletMap`·`LayoutRoomMap`·`LayoutScienceMap`·`LayoutLibraryMap`·`LayoutClassroomMap`) | 위와 같음. 조사 뒤 공간별로 나눈다 |
| 지도의 현재 위치 점(`MapBoardYouAreHere`) · 놀람 때 손전등 끔(`ViolationScare`) · 재입실 금지 때 태블릿 맨 위로(B4w) · 남은 조우가 있을 때의 전화 안내 `PhonePatrolLine`(PT9) | 작은 이식. 묶어서 한 단계로 만든다 |
| 유도등 빛(`duty.c13.light`·`duty.exit.sign`) · 조우 앞 지시(W15·W2 예약) | 변경기록 §4에 미이식으로 적힘. 지금도 그런지 확인한 뒤 만든다 |

**단계로 만들지 않는 것(결정·승인 필요):** CCTV 전체와 CCTV 사람(시제품 결정 뒤) · 모든 소리(에셋 업로드) · 시체 래그돌과 바퀴벌레 · 조도 축 맵 변화 `IlluminanceMap`·`LibraryFill`(맵 조명 2부와 함께) · 왼쪽 위 조작 안내 `ControlHints`(옮길지 정하지 않음) · 메인 화면·옵션·일시정지 · 다인 규칙.
**이식할 필요가 없는 것:** 빈칸 해독 `BlankDecoding`(DT에서 꺼짐) · 무작위 편성 `BuildRegular`(고정 편성을 씀).

## 점검한 구간 (PLAN이 다시 고르지 않는다)
(`- <단계ID> | 구간 | 본 것 | 결과`)
- G1~G3·B4u | 현관 나무·교실 소년·교탁 옆 사람, 1·3·4일차 이어 돌리기 | 밤 종료·재시작 뒤 남는 것 | `night/notes/B4u.md`
- TB1~TB6·B4v~B4x | 태블릿, 1~5일차 밤 흐름 | 문자·알람·재시작·자동 연출 | `night/notes/B4v.md`·`B4w.md`·`B4x.md`
- L1·L2·B4q | 손전등이 벽·문을 뚫는 빛 | 벽 종류별 밝기 차 | `night/notes/L2.md`·`B4q.md`
- PT1 | 붙잡힘 → 재시작·결근 | 세 축, 02:16 앞뒤, 버티기, 한도 초과, Dev `restart`, 조우 중 붙잡힘 | 고침 1건(결근 화면에 카드가 남음)
- PT2 | 밤 끝 → 결과 → 다음 날 | 1~5일차 이어 넘기기, 결근, 5일차 뒤 새 회차, 넘기기 중복 | 고침 2건(일지 글자 겹침, 되돌려진 점검 보고가 결과에 남음)
- PT3 | 점검 이상 S-1·C-1·L-1 | 정상·이상, 구간 1과 4, 새 밤·재시작·새 회차, 옮긴 자리에서 보고, 안 볼 때 옮기기 | 새로 이식, 문제 없음(여러 명·스트리밍은 안 봄)
- PT4 | 점검 이상 H-1·C-2·S-2·T-3·L-2 | 이상 모습, 소등과 겹침, 새 밤·재시작·새 회차, 늦은 T-3, 벽 너머 | 새로 이식. H-1·T-3 빛이 벽 뒤 다른 벽면에 조금 닿음(보이는지 미확인)
- PT5 | 점검 이상 H-2·T-1·H-4 | 물·핏물·걷어차임, 정상, 재시작·새 밤, 역보고 | 새로 이식, 문제 없음(어두운 화면·여러 명은 안 봄)
- PT6 | 출근 자리·시선, 저절로 열리는 문 | 새 밤·계약서·재시작의 자리와 시선, 문이 열리는·열리지 않는 조건 9가지 | 새로 이식, 문제 없음(연출이 문을 쥔 중·여러 명은 안 봄)
- PT7 | 과학실 인체 모형 | 1~5일차 시작 자리, 나갈 때 옮기기, 안 볼 때 다가서기, 재시작·새 밤, S3 비춤 대상 | 새로 이식, 문제 없음(몸에 부딪히는지·S3 위반까지는 안 봄)
- PT8 | 도서관 노란 얼굴의 접근 | 비춤·안 비춤·나가려 함·창 강제 종료·붙잡힘 도중, 책장 사이 길, 끝난 뒤 문과 대역, L3 판정 | 새로 이식, 고침 1건(옆 벽을 뚫는 길). 책장 모서리를 스칠 수 있음(여러 명·넘어진 동안 정말 붙잡힘은 안 봄)
- PT9 | 5일차 피날레, 강제 복귀부터 응시 판정까지 | 04:00·전화로 시작, 메시지 확인, 봄·안 봄·확대, K4 위반 뒤 다시, 문 잠금과 풀림, 도는 중 새 밤, 4일차 | 새로 이식, 문제 없음(여러 명·실제 키·소리는 안 봄)
- PT10 | 5일차 피날레의 두 결말과 엔딩 크레딧 | 봄·안 봄 처음부터 끝까지, 전화 퇴근, 태블릿 고정·떨림, 크레딧 넘기기와 저절로 끝남, 끝난 뒤 풀림, 검은 화면 도중 새 밤 | 새로 이식, 문제 없음(여러 명·실제 키·소리·결말 도중 K4 위반은 안 봄)
- PT11 | 역설 문자의 「점검」 미끼(도서관 쓰러진 책장, 화장실 변기) | 문자 전후, 누르기·떼기·끝, 어김, 붙잡힘·재시작·새 밤, 핏물 변기, 판정·보고 값 | 새로 이식, 고침 2건(기준점만 있는 수칙 L1·L4·S1이 판정되지 않던 것, 책장 앞 더미의 충돌). 여러 명·실제 키는 안 봄
- PT12 | 1~5일차 이어 넘기기, 피날레 뒤 새 회차 | 일차별 점검·수칙·배터리, 다음 날에 남는 것, 중간 붙잡힘, 결근, 콘솔 | 버그 1건(3일차가 끝나지 않음, 고치지 않음). 그 밖에는 문제 없음(실제 걸음·키, 3·4일차의 뒤쪽 조우 네 개는 안 봄)
- RI1 | 1순위 소품 5종의 내보내기 | 삼각형 수·UV·법선·텍스처·크기, 지금 맵 파트와 비교 | 새 GLB 문제 없음(올린 뒤의 모습은 안 봄)
- RI2 | 1순위 소품 5종의 교체 전 상태 | 파트 29개의 값, 판정·문·코드와의 관계, 사진 9장 | 개수는 문서와 같음. 5종 모두 깨진 모습을 사진으로 확인(고치지 않음)
- RI3 | 2순위 소품 약 25~35% 묶음 13종 | DevLight를 켜고 약 2~7 stud에서 본 모습, 삼각형 수·겉넓이 | 깨져 보이는 것 없음(괜찮음 6, 조금 거칢 7). 위층 블라인드와 소품 뒷면은 안 봄
- RI4 | 2순위 소품 약 50~57% 묶음 36종 | DevLight를 켜고 본 모습, 삼각형 수·겉넓이·빠진 조각 | 깨져 보임 1(위층 카드 서랍장, 고치지 않음), 괜찮음 30, 조금 거칢 3. `LampFluoHangingE`와 대걸레 머리는 못 봄
- A1231_3c1-1 | 점검 이상 C-4·T-5·L-5·K-3·C-5·K-2 | 정상·이상, 구간 1과 4, 새 자리 응시, 재시작·새 밤, 늦은 L-5·T-5 | 새로 이식, 문제 없음(시계가 기대 둔 칠판에 일부 파묻힘, 유니티도 같은 자리. 보고·여러 명·게임 조명은 안 봄)
- A1231_3c1-2 | 점검 이상 S-6·H-6·C-3·S-4·S-5 | 정상·이상, 구간 1과 4, 응시, 재시작·새 밤, 소등과 겹침, C-3과 시체 낙하 | 새로 이식, 고침 1건(정상인 벤치도 응시가 안 잡히던 보이지 않는 벽). 실제 보고·여러 명은 안 봄

## 기준선
- **메인 v204(2026-12-31, PT9 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 20종 실패 0(Core 212 → 214, 새 Finale 58, 나머지는 v203과 같음), 서버·클라 콘솔 오류 0(에셋 불러오기 실패 메시지는 경고라 세지 않음).
- **메인 v205(2026-12-31, PT10 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 20종 실패 0(Finale 58 → 77, Result 113, Core 214, Tablet 77), 서버·클라 콘솔 오류 0(에셋 불러오기 실패 메시지는 경고라 세지 않음).
- **메인 v206(2026-12-31, PT11 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 21종 실패 0(Sensor 63 → 67, Core 214 → 216, 새 Lure 28, 나머지는 v205와 같음), 서버·클라 콘솔 오류 0(에셋 불러오기 실패 메시지는 경고라 세지 않음).
- **메인 v207(2026-12-31, A1231_3c1-1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 21종 실패 0(Anomaly 155, 나머지는 v206 기준선에 적힌 값과 같음), 서버·클라 콘솔 오류 0.
- **메인 v208(2026-12-31, A1231_3c1-2 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 21종 실패 0(Anomaly 155 → 240), 서버·클라 콘솔 오류 0.
- 저장하는 단계는 끝에 새 버전 한 줄을 여기에 더하고, 다음 단계는 가장 아래 줄과 비교한다.

## 인계 메모
- **A1231_3c1-2 → A1231_3c1-3:** 메인 v208, 편집 모드, 임시 인스턴스 없음. 점검 이상은 이제 [소리]와 CCTV 항목만 남았다.
- A1231_3c1-2: 응시가 이유 없이 안 잡히면 눈에서 대상까지 레이를 쏴 막는 파트를 본다. ㄱ자 모서리 벽(`WallInterior_CornerOutside`)이 보이지 않게 막는 곳이 있다.
- A1231_3c1-2: 클라 `NightHud` 「props」 항목은 `to`가 없으면 숨기기만, `mark`는 바닥 자국, `spin`은 제자리 돌기다. 「glows」의 `glass`는 맵 메시 위에 빛나는 막을 씌운다.
- A1231_3c1-2: SurfaceGui에서 정사각형이 아닌 고리를 `UIStroke`로 그리면 틈이 생긴다. 비율 크기의 `Frame` 띠를 쓴다.
- **사람 확인(A1231_3c1-2):** 게임 조명에서 붉은 플라스크가 너무 튀지 않는지, 사다리 자국을 알아볼 만한지, 벤치 앞을 걸어 지날 수 있는지.
- **A1231_3c1-1 → A1231_3c1-2:** 메인 v207, 편집 모드. 새 [옮김]은 `nightduty_rbx_anomaly.cs`의 「C-4·T-5 떨어짐」 블록에 더하면 된다(`Settled`·`BoundsAt`·`TurnRow` 도우미). 소품은 `RuntimeInspectTargets.Prop(id, 번호)`로 찾는다.
- A1231_3c1-1: 서버 look은 이제 `moved`(옮길 메시들)와 `move`(왼쪽에서 곱할 CFrame)이다. `to`는 블라인드와 쓰레기통만 쓴다. 숨기기만 하는 소품(C-3·S-6의 두 번째 지도)은 클라 `props`에 `to` 없이 보내면 `MovedProps`가 숨기기만 한다(코드로만 봄).
- A1231_3c1-1: `AnomalyData.Items`에 넣은 항목은 `findProps`가 찾고 `AnomalyPlaces:Pick`이 자리를 준다. `Pick`은 모르는 모양이면 화분으로 넘어가 오류가 난다.
- A1231_3c1-1: 밤을 여러 번 여는 시험 뒤에는 `get_console_output`이 매우 길다. 오류는 `LogService:GetLogHistory()`에서 `MessageError`만 센다.
- **사람 확인(A1231_3c1-1):** 어두운 교실에서 떨어진 시계를 알아볼 만한지(칠판에 일부 가려짐).
- **PLAN 주기 1(2026-12-31) → 다음:** 메인 v206 그대로이고 편집 모드다(RI4가 끝난 때 기준, PLAN은 Studio를 보지 않음). 아래는 앞으로 쓸모 있는 것만 남긴 것이고, 메모 안의 화살표는 지난 단계를 가리킨다.
- RI4 → 사진: 캐릭터를 경비실에 둔 채로 위층도 찍힌다. 대상 앞이 벽인지는 투명 파트와 `LightBlockers`를 뺀 레이캐스트로 먼저 본다.
- RI3 → RI4: 캐릭터를 경비실에 둔 채 카메라만 옮겨도 x -115 ~ -7의 1층은 모두 보였다. Roblox 삼각형 수는 편집 모드에서 `AssetService:CreateEditableMeshAsync(Content.fromUri(MeshId))`의 `GetFaces()`로 센다. 겉넓이를 유니티와 견주면 빠진 면을 숫자로도 의심해 볼 수 있다.
- RI3 → RI4: 찍기 전에 Client에서 그 파트의 `Transparency`를 본다. 점검 소품은 `Workspace.MovedProps`의 사본이 보이고, 과학실 바닥 토르소는 PT7이 숨긴다.
- RI2 → RI3·RI4: 사진은 「night」 2 → 서버 `DevLight.On()` → 45초 → `ShotPin`으로 찍으면 잘 나온다. 같은 렌더 단계에서 화면 GUI를 끄고 `Camera.HeldTablet`을 숨긴다. 카메라를 옮긴 뒤에는 3초면 된다. 캐릭터는 옮기지 않아도 1층은 보였다.
- RI2 → 교체: 옛 파트는 `ServerStorage.RobloxTest_fix2_replaced_backup`으로 옮기면 빠뜨린 것을 rbx_check가 잡아 준다. `CellShelves` 7개 중 3개는 판자가 아니라 빈 책장이다.
- RI1 → 교체: 싱크의 수도꼭지·검은 부분은 옛 조각이 원본보다 작아 가운데가 0.4~0.6 stud 다르다. 크기와 위치는 `fix4_01_placements.json`으로 셈한다. 맵 위치 = 내보낸 위치 + (77, 0, -103).
- RI1: 여러 명령을 이은 Bash는 권한에 막힌다. 한 번에 명령 하나씩 쓴다.
- PT12: 3일차는 03:30에서 멈춘다(버그 1). 3일차를 지나야 하는 시험은 `NightService.EndShift`(전화 퇴근과 같은 함수)나 개발 명령 `endnight`로 끝낸다.
- PT12: 1일차 시작 때 태블릿이 펼쳐진 채면 시계가 멈춰 있다. 임시 LocalScript에서 `TabletController.PressZoom()`으로 내리면 흐른다.
- PT12: 조우는 유도 문자가 나간 뒤 그 방에 서 있기만 해도 시작된다(CCTV 사람은 빼고). 2일차와 5일차는 순간이동만으로 04:00까지 갔다.
- PT11: 덱에 어떤 수칙이 있는 밤은 `NightService.Begin(p, 2)`를 되풀이해 `run.Final:Judge(id)`가 있을 때까지 찾으면 된다(40번 안).
- **사람 확인(PT11):** 실제 [E]를 2.5초 누르기(책장·변기), 어두울 때 외곽선이 너무 튀지 않는지.
- PT10 → PT12: 5일차 뒤는 근무 일지가 아니라 피날레 → 크레딧(「엔딩 1」 또는 「엔딩 2」) → 계약서 방이다. 크레딧은 6.5초 뒤부터 `ResultController.Quit()`(또는 `NightHud` 「resultNext」)로 넘기고, 그냥 두면 약 17.5초 뒤 끝난다.
- PT10: Play 시작 직후 `start_stop_play`가 「시작됨」이라고 해도 편집 모드에 남은 적이 한 번 있다. `get_studio_state`로 확인하고 다시 시작하면 된다.
- **사람 확인(PT10):** 실제 키로 전화 [E] 두 번, QUIT 클릭과 아무 키로 넘기기, 몰아치기 때 손 떨림의 느낌(60fps).
- **사람 확인(PT9):** 실제 키로 전화 [E] 두 번과 Tab, 암전 중 마우스로 시점이 돌지 않는지, 괴이문자가 빨리 쌓일 때 태블릿이 읽을 만한지.
- PT8 → PT9: 죽지 않고 넘어지는 동안 시계·배터리를 세우고 태블릿을 내리는 값은 `run.KnockedDown`(붙잡힘 연출은 `run.CaptureScene`). 점이 화면 안인지는 서버 `SensorService.OnScreen(player, point)`.
- PT8: 수칙 판정은 00:16부터다. 조우를 시험할 때 `minute` 30 뒤에 걸어야 L3 같은 판정이 난다.
- PT8: 길 찾기(`PathfindingService`)는 문틀에도 막힌다. 지날 문은 모델 전체에 `PathfindingModifier.PassThrough`를 단다(실행 중에만).
- **사람 확인(PT8):** 60fps에서 걸음이 매끄러운지, 어두울 때의 모습, 책장 모서리를 스치는 것이 거슬리는지, 달아날 때 닫히는 문을 뚫고 지나가는 것(유니티 코드도 창이 끝나는 순간 문을 닫음).
- PT7 → PT8: 서 있는 대역을 단번에 옮기려면 `Direction` 「move」(id, 발 자리 cframe), 부딪히게 하려면 `spawn`에 `solid`. 대역이 화면에 보이는지는 `SensorService.SeesModel(player, 판정 상자)`로 잰다(파트도 받는다).
- PT7: 시험에서 `PivotTo` 높이는 9.6으로 준다. 8.3이면 발이 바닥 아래로 들어가 공간이 잠깐 None이 된다.
- PT7: 임시 서버 Script(`ServerScriptService`에 만든 것)에서 `require`하면 게임이 쓰는 모듈을 그대로 읽는다. 손전등은 `run.Battery.Charge = 1` 뒤 `BatteryService.Sync`로 켤 수 있다.
- **사람 확인(PT7):** 과학실 모형에 몸이 막히는지, 뒷걸음으로 나갈 때 모형이 옮겨지는 것이 보이는지(유니티도 확인 없이 옮김), 어두울 때의 모습.
- PT6 → PT7·PT8: 모델이 화면에 보이는지는 서버 `SensorService.SeesModel(player, model)`로 잰다(서버에 있는 모델만, 문 말고는 써 보지 않음). 출근 자리로 옮길 때는 `NightService.PlaceAtStart(player)`(PT9의 강제 복귀도).
- PT6: 플레이어가 닫은 방문은 6~14초 뒤 안 볼 때 다시 열린다. 시험 중 문이 닫혀 있어야 하면 잠그거나 새 밤을 연다.
- PT6: 서버 `log`를 켠 채 `get_console_output`을 부르면 응시 신호로 수백 줄이 온다. 필요한 신호만 임시 Script로 모은다.
- **사람 확인(PT6):** 화장실에서 소녀가 나올 때(120001)와 노란 얼굴이 문을 열 때(120006), 직접 닫아 둔 그 문이 어색하게 움직이지 않는지.
- PT5: `FaceLook`은 방향 벡터가 아니라 (yaw°, pitch°, 매번 다른 번호)이다. yaw 0 = −Z, −90 = +X.
- PT5 → PT11: 변기 핏물·머리카락은 클라 `OddWater`가 그린다. 맑은 물은 아직 없다.
- **사람 확인(PT5):** 어두운 복도에서 식수대 물이 보이는지, 걷어차인 쓰레기통이 굴러가는 모습, 솟는 핏물이 자연스러운지.
- PT4 → PT5: 소품을 그대로 두고 무엇을 더 세우는 항목은 `InspectionAnomalyService`의 `buildLight`처럼 `box` 없는 look으로 만든다. `onPlan`의 거르는 조건에도 그 항목을 더해야 선다.
- PT4 → PT5: 소품은 `findProps`가 이름과 자리(`PropAt`)로 찾는다. 맵 메시 중 `CanQuery`가 꺼진 것은 공간 조회와 레이에 안 잡힌다.
- PT4: 살아 있는 서비스는 Play 서버에 임시 Script와 `BindableFunction`을 만들어 불렀다. `execute_luau`의 `require`는 다른 사본이다.
- **사람 확인(PT4):** S-2 현미경 아래 실험대 빛의 최종 밝기, 깜빡이는 모습, 구간 1과 4에서 알아볼 만한지.
- PT3 → PT4·PT5: 새 항목은 서버 `InspectionAnomalyService`의 `onPlan`·`build`에 더한다. 지금은 `AnomalyData.Items`에 있는 항목만 세운다. 수치는 `nightduty_rbx_anomaly.cs`에 더해 다시 뽑는다(빛 세기·깜빡임·번짐은 아직 안 뽑음).
- PT3 → PT4: `InspectionAnomalies.cs`는 1,899줄이다. 빛은 442~477·602~627·899~1022행. 후광 링은 DT가 켜고 끈다(`HaloRing`, 값은 재지 않음).
- PT3: 시험 때 `PivotTo` 직후의 `CameraOf`는 옛 자리일 수 있다. 1초 기다린 뒤 `FaceLook`을 준다. 1일차 시작 직후에는 응시가 잡히지 않은 적이 있다(펼친 태블릿 탓으로 추정).
- PT2: 소개까지 하며 밤을 열려면 `NightService.BeginDay`, 바로 열려면 `Begin`(개발 명령 `night`), 회차를 비우려면 `StartNewRun`. 소개 동안은 `e.result:Holding()`이 참이라 시계와 판정이 멈춘다.
- PT1: `CanvasGroup`은 완전히 투명해도 지난 그림이 남을 때가 있다. `Visible`도 같이 끈다.
- B4x: Dev `zone`·`target`으로 교실에 옮기면 바닥 아래(y -17.5)로 떨어져 있을 수 있다. 서버에서 `RequestStreamAroundAsync` 뒤 (-93,7.9,29)로 옮긴다.
- B4x: 5분 넘는 확인은 `task.spawn`으로 돌리고 값을 따로 읽는다(도구 호출이 시간 초과로 끊김).
- B4w: 서버에서 과학실로 옮길 때 (-95,8,45)는 책상과 겹쳐 공간이 「없음」으로 바뀐다. (-100,8,50)을 쓴다. 복도 (0,8,60)은 바닥이 없어 떨어진다.
- B4v: 서버와 클라를 견줄 때는 임시 RemoteFunction으로 서버가 클라를 부르면(`InvokeClient`) 서버 쪽 호출 한 번으로 끝난다.
- B4u → B4v: 붙잡힌 채 새 밤을 걸면 밤이 바로 닫힌다(유니티 코드도 같음). 먼저 재시작한다. 1일차 시계 붙듦은 서버에서 `run:ReleaseStartHold()`로 풀었다.
- B4q: 카메라를 고정해 찍을 때 태블릿이 화면을 가리지 않게 하려면 `ShotPin` 안에서 `CurrentCamera.HeldTablet:PivotTo(CFrame.new(0,-400,0))`을 매 프레임 부른다.
- **TB6(2026-12-30) → B4q·B4u·B4v:** `night 1`은 이제 태블릿을 확대한 채 시작하고, 내릴 때까지 시계와 지시가 멈춘다. 1일차를 볼 때는 2초 뒤 임시 LocalScript에서 `TabletController.PressZoom()`을 한 번 부른다(서버에서 풀려면 `run:ReleaseStartHold()`). 재시작과 2일차부터는 없다. 값은 `night/notes/TB6.md`.
- **TB5(2026-12-30) → TB6:** `TabletController`에서 화면 글은 모두 `setText(칸, 글)`로 쓴다(`clean`에 원래 글이 남아 깨진 뒤 되돌아온다). 글자 바꾸기(`TabletGlyphGlitch`)도 `clean`을 바탕으로 하고, 본문이 밀리는 동안은 `strips` 사본이 보이니 그쪽 글(`bodyText`)도 같이 바꾼다. 표는 `night/notes/TB5.md`.
- **G4(2026-12-30) → TB1:** 유니티 편집기는 켜져 있고 `eval_file`로 덤프가 된다(콘솔 오류 0, 씬은 바뀌지 않음). 덤프 하나로 자료와 정답을 같이 뽑는 예는 `tools/nightduty_rbx_scareface.cs`. 편집 모드이고 임시 인스턴스는 없다. 값은 `night/notes/G4.md`.
- G4: 새 `src` 파일은 저장 뒤 몇 초 안에 Studio에 들어왔다. `src/tests`의 파일은 `ServerStorage.DevTools`로 간다.
- **M0(2026-12-30) → G4:** Studio Play에서는 게임 화면을 클릭하기 전까지 커서가 묶이지 않는다. `FaceLook`으로 시점을 돌리는 것은 그대로 된다. 마우스로 시점이 도는 것을 봐야 하면 사람 확인으로 남긴다. 값은 `night/notes/M0.md`.
(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다. 아래는 지난 실행에서 아직 쓸모 있는 것만 남긴 것이다. 메모 안의 「다음」과 화살표는 지난 실행의 단계를 가리킨다)
- B4t: 수칙 판정은 16분부터다. C2 같은 판정을 보려면 `minute` 60을 먼저 보낸다. 판정 상자는 `Workspace.DirectionRuntime`에 있고 클라에서도 보인다.
- B4p: Play 클라에서 `PlayerScripts`에 임시 LocalScript를 만들어 `Source`를 넣으면 게임이 쓰는 모듈을 그대로 `require`한다(`execute_luau`의 사본 문제가 없다). 결과는 BindableFunction으로 받는다. Play를 끄면 사라진다.
- B4p: `FaceLook`의 yaw는 `math.deg(math.atan2(-dx, -dz))`다(90 = -X쪽, 180 = +Z쪽). pitch는 위가 +.
- **모델:** `ReplicatedStorage.StandInModels`에 8개가 있는 것이 정상이다(v23부터 저장됨). 비어 있거나 모자라면 다시 불러오지 말고 K 단계를 `[!] 모델 없음`으로 막는다. 에셋 ID는 모델의 `AssetId` 속성에 있다.
- B4n: 새 Play 초반에는 등과 손전등이 화면에 늦게 나타난다(약 25초에는 검고 51초에는 밝음, 값은 같음). DevLight 없이 찍을 때는 60초 기다린다. 표는 `night/notes/B4n.md`.
- U1: 대역은 서버에서 `Remotes.Direction:FireClient(p,"spawn",{id=,standIn=,cframe=,scale=1})`로 바로 세운다. 공중(y=300)에 임시 바닥을 두면 가림 없이 볼 수 있다. 몸은 `대역.Visual`, 이동은 `PrimaryPart`(Body).
- B4l: Dev `restart`는 붙잡힌 뒤에만 재시작한다. 붙잡히지 않은 밤에서 치면 연출도 그대로 남으니, 재시작을 볼 때는 `run:CaptureByEncounter`를 먼저 부른다.
- B4l: `execute_luau`에서 `require`한 모듈 표는 읽기 전용이라 함수를 바꿔 끼울 수 없다. 모듈을 복제해 `Source`를 고친 뒤 `require`하면 된다(Play에서만).
- B4k → B4l: 원격은 `ReplicatedStorage.Shared.Remotes`에 있다(`ReplicatedStorage.Remotes`가 아님). 2일차로 바로 시작하면 손전등이 있고, 서버에서 `DebugBattery`를 주면 충전된다.
- BT4: 충전량·예비의 원본은 `run.Battery`(FlashlightBattery)이고 Player 속성은 표시용이다. 서버에서 값을 바꾸면 `BatteryService.Sync(player)`를 부른다. `BatterySpare` 속성만 바꾸면 덮어써진다. 살아 있는 밤에만 닳는다.
- E0: `game.PlaceVersion`은 편집·Play 모두 0이라 버전 확인에 못 쓴다. 저장 버전은 `save_place` 결과의 version으로 본다.
- B4h → B4i: 배터리는 Play 서버에서 `player:SetAttribute("DebugBattery", Vector2.new(충전, 예비))`로 채운다. [E]는 클라 `InteractRequest:FireServer(문 모델)`로 대신할 수 있다(실제 키는 아님).
- **V6(2026-12-23) → V7:** 같은 응답에 이동(`execute_luau`)과 `screen_capture`를 번갈아 넣어도 순서대로 실행된다. 이동 뒤 4초 기다리면 찍혔다.
- V6: 카메라를 고정하고 손전등을 볼 때는 `ShotPin` 안에서 `CurrentCamera.FlashlightHolder.CFrame`도 같이 맞춘다. 켜는 것은 `FlashlightState:FireServer(true)`.
- **V5a(2026-12-23) → V5b:** HUD는 클라에서 `PlayerGui`의 ScreenGui를 모두 `Enabled=false`로 끄면 된다. 캐릭터 이동은 서버에 임시 RemoteEvent를 두고 클라에서 부르면 한 번에 「이동·카메라·대기」가 된다(Play를 끄면 사라짐).
- V3a: 캐릭터가 책상·잔해 위에 올라서기 쉽다. 교실은 (-87.3,7.9,29.6), 복도는 (-65,7.9,59)이 평평하다. Dev `target inspect.C-3`은 맵 아래로 떨어지니 쓰지 않는다.
- **V2(2026-12-23):** 조준·안내·외곽선은 `ShotPin`이 아니라 캐릭터가 보는 방향을 따른다 → 클라에서 `Character:SetAttribute("FaceLook", Vector3.new(yaw, pitch, 새 번호))`로 돌리고, 카메라 위치를 기준으로 두 번 맞춘다.
- V2: `CanQuery`가 꺼진 맵 파트가 2,060개라 레이·`GetPartBoundsInRadius`에 안 잡힌다. 「맵에 없다」고 판단하기 전에 이름으로 찾는다(V3a·V5에도 해당).
- V2: 캐릭터를 가구에 바짝 세우면 눈높이가 9.3에서 8.6으로 내려간 채 찍힌다. 찍기 전에 카메라 y를 본다.
- V1: 클라에서 등 값을 바꾼 뒤에는 3~6초 기다렸다 찍는다(1.5초로는 모자랄 수 있다). 사진 밝기는 `uv run --with pillow python`으로 잰다.
- V1: `RunAllTests`는 서버 `Main`이 시작 중에 죽어도 통과할 수 있다(실제로 한 번 그랬다) → 콘솔 오류 수도 같이 본다.
- `execute_luau`는 `return a, b`에서 첫 값만 돌려준다 → 문자열 하나로 이어서 반환한다. `RunAllTests`는 `start()` 뒤 45초쯤 기다렸다 `read()`하니 끝나 있었다.
- **빈 화면의 원인(2026-12-23 확인):** 지난 Play 스크린샷이 모두 검었던 것은 DevLight나 조명 때문이 아니라 **Studio 창이 최소화**되어 3D를 그리지 않았기 때문이다(HUD만 찍힌다). 이제 실행기가 단계마다 창을 복원한다. 복원 뒤에는 정상으로 찍혔다.
- **Play 중 `screen_capture`의 카메라 인자는 듣지 않는다**(`CameraController`가 매 프레임 덮어쓴다) → `BindToRenderStep`으로 고정한다. 방법은 `STEP_PROMPT.md` 「스크린샷」.
- Dev 명령은 클라에서 `Remotes.DevCommand:FireServer("night", 4)`처럼 인자를 나눠 보낸다. `enc` 인자는 문자열("120002"). RunAllTests 뒤에는 연출이 안 뜰 수 있으니 촬영은 새 Play에서 `night`부터.
- 대역은 `Workspace.DirectionLocal` 아래, 모델 이름이 대역 모양 이름이다(모형 = `mob.dummy.stand`). 「남아 있는지」는 투명도도 같이 본다. 문 위치는 모델 피벗이 아니라 `ClosedCFrame` 평균.
- 실행 중 상태를 읽거나 축을 올리려면 Play 중 임시 서버 Script(`require(ServerScriptService.Services.NightService).RunOf(p)`). `execute_luau`의 `require`는 별도 사본이다. 끝나면 `Destroy`.
- Bash에서 `$TEMP`·`$(...)`·`cd ... &&`를 쓰면 권한에 막힌 적이 있다 → 경로는 문자 그대로, 명령은 하나씩.

## 결과
(단계마다 3줄: 무엇을 했나 / 테스트·rbx_check / 저장 버전)
(지난 결과는 모두 보관본에 있다)
- **A1231_3c1-1:** 점검 이상 6개(C-4·T-5·L-5·K-3·C-5·K-2)가 화면에 보이고, 기준점이 유니티처럼 따라간다(K-2는 그대로).
  - rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0(Anomaly 155) · 콘솔 오류 0.
  - 메인 v207 저장. `night/notes/A1231_3c1-1.md`.
- **A1231_3c1-2:** 점검 이상 5개(S-6·H-6·C-3·S-4·S-5)가 화면에 보인다. 정상인 벤치도 응시가 잡히지 않던 보이지 않는 벽 하나를 고쳤다.
  - rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0(Anomaly 240) · 콘솔 오류 0.
  - 메인 v208 저장. `night/notes/A1231_3c1-2.md`.

## 결정 기록
- **A1231_3c1-2:** 단계 줄에 없던 벽 충돌을 하나 껐다. 그대로 두면 벤치를 점검할 수 없었고, 유니티에는 그 자리에 막는 것이 없다. 같은 이름의 벽 6개는 이 단계의 구역이 아니라 「남은 포팅 과제」에 적었다.
- **A1231_3c1-2:** S-5의 유리 발광은 네온 막을 덧씌워 만들었다. 유리 무늬가 가려져 한 색으로 보인다.
- **A1231_3c1-2:** 유니티 쪽 `nightduty_rbx_anomaly.cs`·`README_tools.md`·`export/AnomalyData.luau`를 고쳤다(야간 커밋에는 들어가지 않는다). 일회용 스크립트 4개가 `night/notes`에 남아 있다(삭제 금지).
- **A1231_3c1-1:** 떨어진 시계가 기대 둔 칠판에 일부 파묻히지만, 유니티의 자리와 같아 옮기지 않았다.
- **A1231_3c1-1:** 유니티 쪽 `nightduty_rbx_anomaly.cs`·`README_tools.md`·`export/AnomalyData.luau`를 고쳤다(야간 커밋에는 들어가지 않는다). 일회용 스크립트 3개가 `night/notes`와 `night/archive`에 남아 있다(삭제 금지라 지우지 않음).
- **PLAN(주기 1):** 「남은 포팅 과제」 표를 위에서부터 골라 4단계를 세웠다. 점검 이상 11개는 둘로, 맑은 물과 물 내림은 하나로 묶었다. 성공 엔딩은 두 단계로 나누면 뒤가 앞에 기대게 되어 한 단계로 두고, 다 못 하면 멈출 자리를 줄 안에 적었다.
- **PLAN(주기 1):** 「결정 기록」과 「스크린샷」은 아침 보고서에 실리므로 줄이지 않았다. 정리에 쓴 `night/archive/plan_c1.py`가 남아 있다(삭제 금지라 지우지 않음).
- **RI4:** 카드 서랍장은 플레이어가 갈 수 없어 보이는 위층에서만 깨져 보이지만, 위층에 정말 못 가는지는 걸어서 확인하지 않아 「깨져 보임」으로 올리고 권하는 답에 사정을 적었다.
- **RI3:** 저울은 접시 테두리가 각져 보이지만 구멍이나 빠진 면이 보이지 않아 「조금 거칢」으로 두었다. 하나를 더 올린다면 저울을 먼저 권한다.
- **RI2:** 사진은 교체 뒤와 비교하려고 9장을 모두 남긴다. 화면 GUI와 손에 든 태블릿은 가려지지 않게 숨기고 찍었다.
- **RI1:** 다섯 소품을 파일 하나로 묶었다. 합쳐도 3.41MB라 업로드 승인을 한 번만 받으면 된다.
- **RI1:** 메시는 원본 좌표(작은 메시와 큰 배율) 그대로 내보냈다. 지금 맵의 파트와 같은 방식이라 교체 셈이 간단하다.
- **PT12:** 3일차의 막힘은 `NightService.EndShift`를 직접 불러 넘겼다. 붙잡힘 6번의 결근으로 넘기면 4일차 결근 시험과 겹쳐서다.
- **PT11:** 단계 줄에 없던 `SensorService.centerOf`를 고쳤다. 「어기면 꺼짐」이 이 버그 때문에 성립하지 않았고, 유니티에서는 세 수칙이 모두 판정된다.
- **PT11:** 쓰러진 책장을 덮은 책 더미 1개의 충돌을 유니티처럼 껐다. 같은 문제의 다른 더미 4개는 이 단계의 소품이 아니라 두고 「남은 포팅 과제」에 적었다.
- **PT11:** 덤프는 `Builds/RobloxTest/tools/nightduty_rbx_lure.cs` → `export/LureData.luau`. 물 내림 소리의 자리도 유니티처럼 그 변기로 옮겼다.
- **PT10:** 단계 줄의 「결과 화면으로 이어짐」 대신 유니티 코드(`PlayResultRouter`)대로 근무 일지를 건너뛰고 크레딧으로 간다. 메인 화면이 없어 크레딧 뒤에는 PT2처럼 계약서 방으로 간다.
- **PT10:** 단계 줄에 없던 성공 엔딩 씬은 이번에 옮기지 않고 「남은 포팅 과제」에 더했다.
- **PT10:** 배경 그림 안의 글(「야간 근무 완료」·「TEAM BROKEN COMPASS」)은 읽어 낼 수 없어 덤프 도구에 직접 적었다. 자리는 그림에서 눈으로 쟀다.
- **PT9:** 단계 줄의 05:00 대신 유니티 코드대로 근무 끝 시각(`NightClock.ShiftEnd`, 화면 시계 04:00)에 시작한다.
- **PT9:** 창밖 남자가 보이는지는 클라가 재서 알린다(화면 비율을 서버가 모름). 꾸며 보내도 자기 결말만 바뀌므로 서버에서 따로 거르지 않는다.
- **PT9:** 덤프는 `Builds/RobloxTest/tools/nightduty_rbx_finale.cs` → `export/FinaleData.luau`. 암전 동안 태블릿을 내리지 않고 이동·시점만 막는 `ClientState.ControlsHeld`를 더했다.
- **PT8:** 붙잡힘은 유니티의 지금 코드(`KnockdownOnCatch` 참)대로 죽지 않는다. 조도 처형 장면은 아직 없어 이미 있는 놀람 얼굴과 암전 넘어짐(`ViolationScare`)으로 대신했다. 일어나는 시간은 그 연출의 값이라 유니티 장면보다 짧다.
- **PT8:** 자리·빛·거리·길은 서버가 정하고 0.1초마다 `Direction`으로 보낸다(판정 대상도 같이 옮김). 새 Remote는 없다.
- **PT7:** 과학실을 나갈 때 옮기기는 유니티 코드대로 보이는지 확인하지 않는다(단계 줄의 「보는 앞에서 옮기지 않는지」는 다가서기에만 해당).
- **PT7:** 자리와 수치는 `MapData.ScienceModel`에 넣었다. 유니티 쪽 `nightduty_rbx_export.cs`·`targets_payload.py`·`README_tools.md`·`export/targets.json`을 고쳤다(야간 커밋에는 들어가지 않는다). `export/_scratch/`의 덤프와 `%TEMP%/MapData_pt7.luau`가 남아 있다(삭제 금지라 지우지 않음).
- **PT6:** 시간과 거리는 `MapData.DoorReopen`에 넣었다. 새 생성 파일을 만들지 않으려고 같은 덤프(`nightduty_rbx_export.cs`의 `targets` 모드)와 `targets_payload.py`에 더했다. 유니티 쪽 두 파일과 `README_tools.md`, `export/targets.json`을 고쳤다(야간 커밋에는 들어가지 않는다).
- **PT6:** 덤프 모드 파일 `%TEMP%/nightduty_rbx_mode.txt`가 없어서 새로 만들었고 `targets scratch`인 채 남아 있다(삭제 금지라 지우지 않음).
- **PT6:** 다른 플레이어가 보고 있어도 닫은 사람이 안 보면 문이 열린다. 다인 규칙이 없어 닫은 사람만 본다.
- **PT5:** 직전 저장은 v197인데 이번 저장이 v200이다. v198·v199는 이 실행이 만들지 않았고 무엇인지 확인하지 않았다.
- **PT5:** 유니티의 물·머리카락 그림을 올리지 않고 얇은 면과 Beam으로 대신했다. 투명도는 사진으로 정했다.
- **PT5:** 유니티 쪽 `nightduty_rbx_anomaly.cs`와 `README_tools.md`를 고쳤다(야간 커밋에는 들어가지 않는다). 임시 스크립트 `night/pt5_*.py`가 남아 있다(삭제 금지라 지우지 않음).
- **PT4:** 후광 링은 유니티 DT 420606에서 꺼져 있어 옮기지 않았다. 값이 켜지면 `AnomalyTests`가 실패해 알려 준다.
- **PT4:** 빛 밝기는 유니티 세기를 그대로 쓸 수 없어 Roblox 사진으로 맞췄다(`AnomalyLights`의 0.6과 2.4 m). 유니티 화면과 나란히 비교하지는 않았다.
- **PT4:** 자료를 복사하려던 첫 명령에 금지된 `git diff`를 넣어 거부됐다. git은 실행되지 않았고, 일반 `diff`로 비교한 뒤 파일 하나만 복사했다.
- **PT4:** 유니티 쪽 `nightduty_rbx_anomaly.cs`를 고쳤다(`Builds/RobloxTest/tools`). 야간 커밋에는 들어가지 않는다.
- **PT3:** 옮길 자리는 유니티 씬에서 미리 계산해 `Core/AnomalyData`로 뽑았다(`nightduty_rbx_anomaly.cs`, `README_tools.md`에 1줄. 야간 커밋에는 들어가지 않는다). 벽 화분은 가까운 벽부터 보게 정렬했다.
- **PT3:** 임시 스크립트 `night/pt3_edit.py`·`pt3_edit2.py`·`pt3_docs.py`가 남아 있다(삭제 금지라 지우지 않음).
- **PT2:** 메인 화면이 없어 5일차 뒤에는 회차를 비우고 계약서 방에서 다시 태어나게 했다. 개발 명령 `night`에는 일차 소개가 없다.
- **PT2:** 유니티 `ResultScene`에 연결돼 있지 않은 수치 결산 화면은 옮기지 않았다. 빨간 줄은 그림이 없어 두께 3의 선으로 했다(유니티 8).
- **PT2:** 붙잡힘 재시작으로 되돌려진 점검 보고가 결과에 남던 것을 점검판 상태를 따르게 고쳤다.
- **PT2:** 결과 자료는 유니티 저장소의 새 스크립트 `Builds/RobloxTest/tools/result_payload.py`가 `Shared/ResultData`로 만든다. `README_tools.md`에 1줄 더했다(야간 커밋에는 들어가지 않는다).
- **PT2:** 임시 스크립트 `night/pt2_dump.py`·`pt2_edit.py`·`pt2_fix.py`·`pt2_docs.py`가 남아 있다(삭제 금지라 지우지 않음).
- **PT1:** 카드에 「축을 올린 항목 이름」을 넣지 않았다. 지금 유니티 코드가 숨기고(64차), 경비실 버티기일 때만 한 줄을 띄운다(104차).
- **PT1:** 같은 축 세 번째부터 흔들림을 건너뛰는 유니티 동작은 뺐다(단계 줄의 「넘기기는 한 번만」을 따름).
- **PT1:** 카드 자료는 유니티 저장소의 새 스크립트 `Builds/RobloxTest/tools/capture_payload.py`가 소스에서 뽑아 `Shared/CaptureData`로 만든다. `README_tools.md`에 1줄 더했다(야간 커밋에는 들어가지 않는다).
- **PT1:** 임시 스크립트 `night/pt1_edit.py`·`pt1_fix.py`·`pt1_docs.py`가 남아 있다(삭제 금지라 지우지 않음).
- **B4x:** 첫 시도가 끊기며 남긴 Play와 세션 기록의 값을 이어받고, 두 밤을 처음부터 다시 돌리지 않았다.
- **B4w:** 3일차를 다시 볼 때 같은 쌍이 또 편성되도록 시험용으로 회차 기록(`_unavoidableInRun`)을 비웠다. 재입실 금지 때의 스크롤 차이는 고치지 않고 적기만 했다(사용자가 정함).
- **B4v:** 재시작 뒤 알람 개수는 유니티와 같은 식이라 버그로 치지 않았다. 남은 안 읽은 수로 바꿀지는 사용자가 정한다.
- **B4q:** 다른 종류의 문으로 유리가 있는 `42_DoorNarrow (3)`을 골랐다(문 07과 같은 복도 쪽 벽이라 배치가 같음).
- **TB6:** 확대했다고 알린 클라의 소식이 10초 끊기면 시계 붙듦을 푼다(유니티에 없는 조건 하나). 읽고 있는 동안에는 유니티처럼 시간 제한이 없다.
- **TB6:** `.claude/rules/game-design.md`에는 「신뢰로 태블릿 글자를 일그러뜨리지 않는다(폐기)」가 있지만, 단계 줄과 지금 도는 유니티 코드를 따라 글자 깨짐을 옮겼다. 규칙 문서를 고칠지는 사용자가 정한다.
- **TB6:** 플레이스의 `Remotes.InspectionOrders`는 쓰는 곳이 없지만 지우지 않았다(허락된 삭제가 아님).
- **TB6:** 임시 스크립트 `night/tb6_edit.py`·`tb6_fix.py`가 남아 있다(삭제 금지라 지우지 않음).
- **TB5:** 재시작으로 안 읽은 문자가 하나도 남지 않으면 알람을 끈다. 유니티는 메시지 탭을 볼 때까지 울리지만, 단계 줄의 「재시작 뒤 알람이 남지 않는지」를 따랐다.
- **TB5:** 알람 소리 키는 새로 `tablet.alarm`으로 정했다(유니티는 컴포넌트에 직접 꽂혀 있음). 왼쪽 치우침은 소리를 올릴 때 정한다. 잡음은 조각으로 어림하고 주사선은 뺐다.
- **TB5:** 유니티 저장소의 덤프 `Builds/RobloxTest/tools/nightduty_rbx_tablet.cs`에 `CorruptHoldSeconds` 한 줄을 더해 `TabletData`를 다시 만들었다(야간 커밋에는 들어가지 않는다).
- **TB5:** 임시 스크립트 `night/tb5_*.py` 5개가 남아 있다(삭제 금지라 지우지 않음).
- **TB4:** G4가 실제 서버에서 덜 걸릴 수 있다(확대 걸음 0.05m, 기준 0.04m, 위치가 고르지 않으면 초기화). 추정이라 센서와 판정 수치는 바꾸지 않았다. 60fps에서 먼저 볼 것(`night/notes/TB4.md` 4절).
- **TB4:** 확대 중에 조준점을 숨기고 상호작용을 모두 막던 것을 유니티대로 풀었다.
- **TB4:** 놀람으로 태블릿이 숨으면 확대도 푼다(유니티는 연출 중일 때만 풂). 키는 다른 컨트롤러와 같이 `ContextActionService`로 받는다(Roblox는 새 Input Action System을 권한다).
- **TB3:** 줄바꿈은 띄어쓰기에서 한다(유니티 TMP는 한글 글자 사이에서도 끊음). Roblox 글상자로는 같은 방식이 되지 않았다. 그래서 줄 수가 유니티보다 조금 많을 수 있다.
- **TB3:** 태블릿을 카메라 쪽으로 0.4배로 줄여 들어 벽에 묻히지 않게 했다. 화면에 보이는 크기는 유니티 계산과 같다. 몸체는 검은 상자이고 유니티의 최소 밝기(0.12)는 옮기지 않았다.
- **TB3:** 유니티는 조우가 끝내 오지 않으면 관련 수칙을 태블릿에서 거둔다(`VoidEncounterRules`). Roblox 서버에는 이 처리가 없다(`src/server`에서 찾지 못함). 이번 단계 밖이라 만들지 않았다.
- **TB3:** 붙잡힘 연출이 Roblox에 없어, 붙잡힌 순간부터 재시작까지 숨긴다.
- **TB3:** 임시 스크립트 `night/tb3_edit.py`가 남아 있다(삭제 금지라 지우지 않음).
- **TB2:** 임시 목록의 문자 칸도 새 문자함을 따른다: 완료 답장 줄 대신 지시 줄에 취소선이 그어지고 정시 알림이 함께 보인다. 옛 목록을 따로 유지하지 않았다.
- **TB2:** 취소선은 `<s>` 글자가 아니라 줄마다 `done`으로 보낸다. 확인용으로 `NightService.TabletOf`를 더했다.
- **TB2:** `git log`를 한 번 불렀다가 권한에 막혔다(금지된 명령, 실행되지 않음). 임시 스크립트 `night/tb2_edit.py`가 남아 있다(삭제 금지라 지우지 않음).
- **TB1:** 덤프와 생성기를 한 파일로 만들었다: 유니티 저장소 `Builds/RobloxTest/tools/nightduty_rbx_tablet.cs` → `export/TabletData.luau`. `tools/README_tools.md`에 1줄 더했다(야간 커밋에는 들어가지 않는다).
- **TB1:** 단계 줄과 유니티 코드가 다른 5건은 유니티 코드를 따르는 것으로 노트에 적었다. 단계 줄은 고치지 않았다.
- **G4:** 덤프는 유니티 저장소 `Builds/RobloxTest/tools/nightduty_rbx_scareface.cs`, 출력은 `export/ScareFaceData.luau`·`ScareFaceGolden.luau`이고 `tools/README_tools.md`에 1줄 더했다(야간 커밋에는 들어가지 않는다). `ScareFace.Measure`는 편집 모드에서 못 쓰는 `Destroy`를 불러 같은 식으로 다시 썼고, 거리와 자세는 진짜 `ScareFace`를 불렀다.
- **G4:** 머무는 동안의 떨림도 `ScareFace.Pose`대로 위치(0.004m)가 아니라 회전(1.2°)으로 바꿨다.
- **M0:** 버튼 같은 UI를 누른 클릭도 「게임 화면 클릭」으로 센다. 그래야 계약서를 클릭으로 닫은 뒤 전처럼 바로 묶인다.
- **G2:** `boyGone`은 머리 박기를 시작한 조우에서 한 번만 받는다. 꾸며 보내면 C2 응시를 피할 수 있지만 그보다 강한 검사는 만들지 않는다. 유니티도 소년이 사라질 때 조우 창을 닫지 않는다(코드로 확인).
- **G3:** 유니티는 서기 전에 붙잡혔고 그 자리가 계속 보이면 재시작 뒤에 사람이 설 수 있다. 여기서는 전처럼 재시작 때 거둔다.

## 스크린샷
(`- <단계ID> night/shots/<파일> — 무엇이 보이는지`)
- RI4 night/shots/RI4_7_catalogC_wide.jpg — 위층 카드 서랍장(-106, 26.5, 56.3) 전체, 서랍 사이가 비어 있음(DevLight 켬)
- RI4 night/shots/RI4_9_catalogC_close.jpg — 같은 서랍장 가까이, 꼭대기 판 아래로 뒤의 벽이 보이고 손잡이가 조각남(DevLight 켬)
- RI2 night/shots/RI2_1_keybox_front.jpg — 교체 전 경비실 열쇠함 정면, 서랍 사이가 비고 선반판이 잘림(DevLight 켬, 아래도 모두 켬)
- RI2 night/shots/RI2_2_keybox_drawer.jpg — 교체 전 카드 넣는 서랍 가까이, 손잡이가 뭉개짐
- RI2 night/shots/RI2_3_locker_west.jpg — 교체 전 경비실 서쪽 사물함 3개, 문짝 위쪽 무늬가 번짐
- RI2 night/shots/RI2_4_sink_wide.jpg — 교체 전 과학실 싱크 2대, 싱크볼 옆면이 없음
- RI2 night/shots/RI2_5_shelving.jpg — 교체 전 경비실 철제 선반 2개, 무늬가 늘어나고 삼각형이 튀어나옴
- RI2 night/shots/RI2_6_planks_door.jpg — 교체 전 막힌 문 판자 2개(x -94.6), 오른쪽 끝이 빠짐
- RI2 night/shots/RI2_7_sink_close.jpg — 교체 전 싱크 가까이, 수도꼭지가 조각만 남음
- RI2 night/shots/RI2_8_locker_south.jpg — 교체 전 열쇠함 옆 사물함 3개, 같은 번짐
- RI2 night/shots/RI2_9_cellshelf_room.jpg — 교체 전 `CellShelves` 빈 책장(-63.7, 71.4), 안쪽 선반이 잘림
- G4 night/shots/G4_1_boy_face_center.jpg — 고친 뒤 소년 놀람 얼굴이 화면 가운데(멈춰 세운 대역, 거리 배율 1, 시야각 77°, DevLight 켬). 비교: B4s_3_boy_now.jpg
- G4 night/shots/G4_2_girl_face_center.jpg — 고친 뒤 소녀 놀람 얼굴이 화면 가운데(같은 조건). 비교: B4s_1_girl_now.jpg
- TB3 night/shots/TB3_4_messages_hall.jpg — 복도에서 손전등을 켜고 본 메시지 탭(2일차, DevLight 끔). 오른쪽은 TB6에서 없앨 임시 목록
- TB3 night/shots/TB3_5_rules_scroll.jpg — 5일차 수칙 탭을 2줄 굴린 모습과 스크롤바(DevLight 끔)
- TB4 night/shots/TB4_1_zoom_rules_hall.jpg — 2일차 복도에서 수칙 탭을 확대한 모습(DevLight 끔). 임시 목록이 겹쳐 보임(TB6에서 없앰)
- TB4 night/shots/TB4_4_zoom_messages.jpg — 2일차 경비실에서 메시지 탭을 확대한 모습(다른 HUD는 끔, DevLight 끔)
- TB5 night/shots/TB5_2_paradox_end_glitch.jpg — 2일차에 역설이 끝난 직후 확대한 수칙 탭. 밀린 줄, 깨진 글자, 잡음, 알람 「(2)」가 함께 보임(DevLight 끔). 오른쪽은 TB6에서 없앨 임시 목록. 찍은 뒤 화면 밖으로 삐져나온 잡음 조각을 잘라 냄
- TB6 night/shots/TB6_1_intro_callout.jpg — 1일차 시작 직후 확대된 태블릿과 오른쪽 안내(경비실, DevLight 끔, Play 초반이라 배경이 어두움)
- TB6 night/shots/TB6_2_glyph_glitch.jpg — 2일차 경비실에서 수칙 글자 몇 개가 다른 글자로 바뀐 순간(시험용으로 8글자, DevLight 끔)
- TB6 night/shots/TB6_3_hall_no_temp_list.jpg — 1일차 복도, 오른쪽 임시 목록이 없어진 화면과 태블릿 알람(DevLight 끔). 비교: TB3_4_messages_hall.jpg
- B4q night/shots/B4q_2_door07_on.jpg — 문 07을 닫고 복도에서 비췄을 때 과학실 안. 오른쪽 구석과 바닥에 흐린 빛(DevLight 끔, 맵 등 끔)
- B4q night/shots/B4q_8_door07_all_covered.jpg — 같은 조건에서 문과 둘레 벽을 시험용 판으로 다 가린 모습. 빛이 거의 없음
- B4q night/shots/B4q_5_door42_on.jpg — 문 42를 닫고 비췄을 때 문 너머 계단 앞(같은 조건)
- B4v night/shots/B4v_1_zoom_messages_day4.jpg — 4일차 03:07, 메시지 탭을 확대한 모습. 답장·지시·정시 문자와 취소선이 최신순으로 보임(DevLight 끔)
- B4w night/shots/B4w_1_unavoidable_message_day3.jpg — 3일차 00:00 재시작 뒤 경비실에서 메시지 탭을 확대한 모습. 회피 불가 문자(00:25)와 정시(01:00)가 남아 있음(DevLight 끔)
- PT1 night/shots/PT1_1_restart_card.jpg — 경비실 버티기로 붙잡힌 뒤의 재시작 카드(3일차, DevLight 끔)
- PT1 night/shots/PT1_2_absent_before.jpg — 고치기 전: 결근 요약 뒤에 지난 카드가 비쳐 보임(DevLight 끔)
- PT1 night/shots/PT1_3_absent_after.jpg — 고친 뒤: 암전 위에 결근 요약만 보임(4일차, DevLight 끔)
- PT2 night/shots/PT2_1_log_before.jpg — 고치기 전: 일지 글자가 커서 겹침(1일차)
- PT2 night/shots/PT2_2_log_after.jpg — 고친 뒤: 근무 일지와 빨간 줄 3개(2일차, 위반은 시험용으로 만듦)
- PT2 night/shots/PT2_3_contract_after_day5.jpg — 5일차 뒤 돌아온 계약서 방
- PT3 night/shots/PT3_1_plant_normal.jpg — 교실 화분 정상(창가 구석 바닥, DevLight 켬)
- PT3 night/shots/PT3_2_plant_ceiling.jpg — 화분 이상: 천장에 거꾸로 매달림(같은 자리에서, DevLight 켬)
- PT3 night/shots/PT3_3_torso_normal.jpg — 과학실 인체 모형 정상(DevLight 켬)
- PT3 night/shots/PT3_4_torso_band4.jpg — 인체 모형 이상, 구간 4: 등을 돌림(DevLight 켬)
- PT3 night/shots/PT3_5_chair_normal.jpg — 도서관 의자 정상(왼쪽 안쪽 책상 옆, DevLight 켬)
- PT3 night/shots/PT3_6_chair_moved.jpg — 의자 이상: 책장 옆 바닥으로 옮겨짐(DevLight 켬)
- PT4 night/shots/PT4_1_lamp_normal.jpg — 1-3 교실 책상 램프 정상(DevLight 끔)
- PT4 night/shots/PT4_2_lamp_glow.jpg — 램프 이상, 구간 2: 갓에 빛점, 둘레가 약하게 밝음(같은 자리, DevLight 끔)
- PT4 night/shots/PT4_3_mirror_tube.jpg — 화장실 거울 위 형광등 이상, 구간 2(DevLight 끔)
- PT4 night/shots/PT4_4_blind_moon.jpg — 도서관 블라인드 이상, 구간 2: 왼쪽 창은 말려 올라가고 달빛이 듦, 오른쪽 창은 정상 블라인드(DevLight 끔)
- PT4 night/shots/PT4_5_microscope_dot.jpg — 현미경 이상, 구간 2: 접안렌즈 빛점(DevLight 끔, 실험대 빛은 최종값의 4분의 1일 때)
- PT4 night/shots/PT4_6_extinguisher_dot.jpg — 복도 소화기 이상, 구간 2: 초록 빛점(DevLight 끔)
- PT5 night/shots/PT5_1_fountain_water.jpg — 복도 식수대 이상, 구간 3: 바닥과 물받이에 어두운 물(DevLight 켬)
- PT5 night/shots/PT5_2_fountain_red.jpg — 같은 식수대에 다가선 뒤: 검붉게 변함(DevLight 켬)
- PT5 night/shots/PT5_3_toilet_hair.jpg — 화장실 변기 이상: 핏물과 머리카락(DevLight 켬)
- PT5 night/shots/PT5_4_toilet_gush.jpg — 변기에서 핏물이 솟는 순간(DevLight 켬, 촬영용으로 파티클을 느리게 함)
- PT6 night/shots/PT6_2_start_view_cctv.jpg — 3일차 시작 자리에서 CCTV 모니터를 보는 시선(경비실, DevLight 켬)
- PT7 night/shots/PT7_1_model_day1.jpg — 1일차 인체 모형: 과학실 서쪽 문 옆 구석(DevLight 켬)
- PT7 night/shots/PT7_2_model_day2.jpg — 2일차: 칠판 앞에 서서 문을 봄. 바닥의 옛 토르소는 안 보임(DevLight 켬)
- PT7 night/shots/PT7_3_model_day3.jpg — 3일차: 동쪽 문 안쪽 통로(DevLight 켬)
- PT8 night/shots/PT8_2_duck_walking_in.jpg — 도서관 정문으로 걸어 들어오는 노란 얼굴(DevLight 켬)
- PT8 night/shots/PT8_3_duck_face.jpg — 붙잡혔을 때 덮치는 얼굴(DevLight 켬, 찍으려고 그 순간의 모델을 복제해 세워 둠)
- PT9 night/shots/PT9_1_shift_over.jpg — 강제 복귀 컷의 검은 화면과 문구(DevLight 끔)
- PT9 night/shots/PT9_2_window_man.jpg — 경비실 창밖에 선 남자와 괴이문자가 쌓이는 태블릿. 뒤에 보이는 것은 현관 나무(DevLight 끔)
- PT10 night/shots/PT10_1_credits_ending2.jpg — 전화로 퇴근한 뒤의 「엔딩 2」 크레딧. 그림과 로고 없이 글자만(DevLight 끔)
- PT10 night/shots/PT10_2_burst.jpg — 봤다 결말, 확대로 고정된 태블릿에 「확인됨」이 쌓이는 중. 손 떨림으로 조금 기울어 있음(DevLight 끔)
- PT10 night/shots/PT10_3_came_in_red.jpg — 봤다 결말, 붉은 「들어왔다」와 이어진 두 줄(DevLight 끔)
- PT11 night/shots/PT11_2_shelf_lure.jpg — 역설 문자 뒤 도서관 쓰러진 책장의 외곽선과 「[E 길게] 점검」(DevLight 켬)
- PT11 night/shots/PT11_3_toilet_lure.jpg — 물 내림 단서 동안 가까운 변기의 외곽선과 안내(DevLight 켬, 물은 아직 없음)
- A1231_3c1-1 night/shots/A1231_3c1-1_6_classroom_clock_chair_odd.jpg — 교실: 시계가 칠판 아래 바닥에 떨어지고 교사 의자가 돌아앉음(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_7_classroom_chair_normal.jpg — 같은 구도의 정상(교사 의자 원래 방향, 바닥에 시계 없음)(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_8_clock_normal.jpg — 시계가 벽에 걸린 정상(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_9_towel_normal.jpg — 화장실 칸 수건이 걸린 정상(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_2_towel_fallen.jpg — 수건이 바닥에 떨어짐(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_10_library_can_normal.jpg — 도서관 쓰레기통이 누운 정상(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_3_library_can_standing.jpg — 쓰레기통이 섬(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_11_plant_normal.jpg — 경비실 화분 정상(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_4_plant_fallen.jpg — 화분이 쓰러짐(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_12_folding_chairs_normal.jpg — 경비실 접이식 의자 둘 정상(DevLight 켬)
- A1231_3c1-1 night/shots/A1231_3c1-1_5_folding_chair_turned.jpg — 왼쪽 의자가 돌아앉음(구간 1)(DevLight 켬)
- A1231_3c1-2 night/shots/A1231_3c1-2_1_map_tilted_globe.jpg — 과학실: 지도가 기울고(구간 1) 오른쪽 지구본이 돎(DevLight 켬)
- A1231_3c1-2 night/shots/A1231_3c1-2_2_flasks_red.jpg — 과학실 선반의 플라스크 7개 중 보이는 것이 붉게 빛남(구간 1, DevLight 켬)
- A1231_3c1-2 night/shots/A1231_3c1-2_5_bench_out.jpg — 복도 벤치가 돌아 나옴(구간 4, DevLight 켬)
- A1231_3c1-2 night/shots/A1231_3c1-2_9_ladder_mark.jpg — 사다리가 사라진 바닥의 자국(DevLight 켬)

## 인스턴스 변경
- 2026-12-30 L2(메인 v183): `Workspace.LightBlockers` 폴더에 `Blocker` 파트 645개 추가. `PlaceSteps`의 `lightblockers` 단계로 만듦.
- 2026-12-31 PT11(메인 v206): `Workspace.RobloxTest_Map.Chunk4.F009_BooksHeap_combined01_BooksHeap_combined01`(40.77, 8.59, 84.75) 1개의 `CanCollide`·`CanQuery`를 true → false. 유니티의 같은 더미에는 콜라이더가 없고, 책장을 겨눌 수 없었다.
(src 밖, 플레이스에만 있는 변경: 경로와 이유. 실패해서 되돌렸으면 그 사실도)
- A1231_3c1-2: `RobloxTest_Map/GapCorridors/Q165_WallInterior_CornerOutside_WallInterior_CornerOutside` 1개의 `CanCollide`·`CanQuery`를 true → false(v208). 되돌리려면 둘 다 true.
