# PLAN(주기 1): NIGHT_STATE.md 정리와 새 단계 적기. 한 번 쓰고 끝난 스크립트(원본은 같은 폴더의 보관본).
import re

SRC = "night/archive/NIGHT_STATE_2026-12-31_3_c1.md"
OUT = "night/NIGHT_STATE.md"
raw = open(SRC, encoding="utf-8-sig", newline="").read()
nl = "\r\n" if "\r\n" in raw else "\n"
L = raw.replace("\r\n", "\n").split("\n")


def ln(n):  # 1부터 세는 줄 번호
    return L[n - 1]


def expect(n, text):
    assert text in ln(n), (n, text, ln(n)[:80])


# 줄 번호가 어긋나지 않았는지 확인
expect(14, "**의존:**"); expect(47, "정하지 않은 것"); expect(65, "정하지 않은 것")
expect(83, "## 보류 목록"); expect(142, "## 기준선"); expect(164, "메인 v204")
expect(169, "## 인계 메모"); expect(292, "(각 단계 끝에"); expect(360, "- Bash에서")
expect(362, "## 결과"); expect(459, "## 결정 기록"); expect(531, "## 스크린샷")

out = []
out += L[0:5]
out.append("> 2026-12-31 주기 1 정리 전 전체: `night/archive/NIGHT_STATE_2026-12-31_3_c1.md`(M0·L1~L2·G1~G4·TB1~TB6·B4q~B4y·PT1~PT12·RI1~RI4의 단계 줄, 결과, 옛 인계 메모, 옛 기준선).")
out += L[5:14]
out += ["", "(PT1~PT12는 모두 끝났다. 새 단계는 아래 「추가 작업」에 있다)", ""]
out += L[28:33]  # 재임포트 절 머리
out += ["", "(RI1~RI4는 모두 끝났다)", ""]
out += L[39:43]  # 낮에 이어서 할 일
out += ["", "### 끝난 묶음에서 남은 결정 (손전등 L·버그 G는 2026-12-24, 태블릿 TB는 2026-12-30)"]
out.append(ln(47) + " (놀람 얼굴·걷기)")
out.append(ln(65) + " (태블릿)")
out.append("")

out.append(ln(75))
P = "A1231_3c1-"
out += [
    "> 네 단계는 서로 기대지 않는다. 위 「남은 포팅 과제」의 **공통 규칙·에셋·확인**을 그대로 따른다. 앞의 두 단계는 같은 파일(`InspectionAnomalyService`·`AnomalyData`)에 더하므로, 앞 단계가 막혀도 뒤 단계는 v206의 바탕만으로 할 수 있다.",
    f"- [ ] {P}1 점검 이상 연출 ④ [옮김] 떨어짐·쓰러짐·돌아앉음 6개 — C-4 교실 시계와 T-5 화장실 수건(벽 아래 바닥에 떨어짐), L-5 도서관 쓰레기통(누워 있던 것이 섬), K-3 경비실 화분(트인 쪽으로 쓰러짐), C-5 교사 의자(돌아앉음), K-2 경비실 접이식 의자(둘 중 그날 하나가 돌아앉음). 정본 `_Game/Flow/Presentation/InspectionAnomalies.cs`의 `Build` 531~558행과 `FallToFloor`·`StandUp`·`TipOver`·`TurnAboutUp`·`TurnOneChair`(642~772행), 소품 찾기는 `RuntimeInspectTargets`. 바탕은 PT3 것을 그대로 쓴다(`night/notes/PT3.md` 2절: 서버 `InspectionAnomalyService`·`Core/AnomalyPlaces`, 클라 `MovedProps`). 벽 방향·바닥 높이·트인 쪽처럼 레이캐스트가 필요한 자리는 유니티에서 셈해 `nightduty_rbx_anomaly.cs`로 뽑고, 손으로 옮기지 않는다. 점검 기준점이 소품을 따라가는지는 항목마다 유니티 코드대로(K-2는 의자만 돌고 기준점은 그대로). 확인: 항목마다 정상·이상, 구간 1과 4, 재시작 때 그대로, 새 밤에 원래 자리, 바닥·벽에 묻히거나 뜨지 않는지(값), 옮긴 자리에서 응시가 잡히는지, 늦게 열리는 도서관·화장실 항목은 안 볼 때 바뀌는지. `AnomalyTests`에 더한다. 사진 최대 12장(항목마다 정상·이상). 끝난 상태: 6개가 화면에 보이고 저장됨. 노트 `night/notes/{P}1.md`.",
    f"- [ ] {P}2 점검 이상 연출 ⑤ 나머지 5개 — S-6 세계 지도(벽에서 기울거나 거꾸로, 겹친 두 번째 지도는 숨김), H-6 복도 벤치(한쪽 끝이 복도로 돌아 나옴), C-3 사다리(사라지고 바닥에 자국), S-4 지구본(혼자 천천히 돎), S-5 플라스크(유리가 붉게 빛나며 깜빡임). 정본 `InspectionAnomalies.cs`의 `Build` 515~518·534~549·559~561행과 `TiltOnWall`·`HideTwin`·`BenchOut`·`HideProp`·`EmptyMark`·`SpinGlobe`·`GlowFlasks`(577~930행), 도는 것은 `Update`·`LateUpdate`의 `look.Spin`. 바탕은 PT3(`MovedProps`)과 PT4(`Core/AnomalyLights`·클라 `OddLights`)를 쓴다. 도는 것은 클라에서 매 프레임 돌린다. 자국 그림은 올리지 않고 얇은 파트로 대신하고, 유리 발광이 메시 재질로 안 되면 붉은 빛만 두고 노트에 적는다. **C-3은 시체 낙하 조우의 응시 대상(`inspect.C-3`)이기도 하다:** 사다리가 사라진 밤에 그 조우가 어떻게 되는지 유니티 코드로 확인해 맞추고, 두 연출이 겹치지 않는지 본다. 확인: 항목마다 정상·이상, 구간 1과 4, 재시작·새 밤 뒤 원래 모습(두 번째 지도와 유리 재질 포함), 벤치가 길을 다 막지 않는지, 소등과 겹칠 때 S-5의 빛, 콘솔 오류. `AnomalyTests`에 더한다. 사진 최대 10장. 끝난 상태: 5개가 화면에 보이고 저장됨. 노트 `night/notes/{P}2.md`.",
    f"- [ ] {P}3 변기의 맑은 물과 물 내림 — 지금은 변기가 늘 비어 있고, 수칙 T1의 물 내림 단서는 소리 키와 미끼만 있다(`DirectionService` 1232행 주석). 정본 `_Game/Flow/Presentation/ToiletBowls.cs`(변기마다 맑은 물, ToiletC는 조금 낮게, 핏물 변기에서는 맑은 물을 감추고 걷히면 되돌림)와 `_Game/Flow/Direction/ToiletFlushCue.cs`(가장 가까운 변기에서 소용돌이·물방울, 단서 길이 동안 맑은 물을 감췄다가 되돌림). 물 면의 크기·높이·색과 소용돌이·물방울 값은 `Assets/_Game/Resources/StandIns/prop.toilet.water`·`prop.toilet.flush` 프리팹에서 읽기 전용으로 뽑는다. 변기 자리는 `Shared/LureData`의 4곳이 유니티 목록과 같은지 먼저 견준다. 화면은 클라 `OddWater`의 물 면을 다시 쓰고 소용돌이는 도는 얇은 면과 파티클로 만든다(그림은 올리지 않음). 물 내림은 이미 있는 단서 신호에 잇고, 단서 시간·판정·미끼는 바꾸지 않는다. 확인: 변기 4개의 물 높이(변기 밖으로 새지 않는지), T-1 핏물과 T4 역보고 때 맑은 물이 겹치지 않고 새 밤에 돌아오는지, 물 내림이 가까운 변기 하나에서만 돌고 끝나면 돌아오는지, 도중 붙잡힘·재시작·새 밤, 핏물 변기는 빼는지. 사진 최대 8장. 끝난 상태: 저장됨. 노트 `night/notes/{P}3.md`.",
    f"- [ ] {P}4 엔딩 2의 성공 엔딩(전화 퇴근과 크레딧 사이) — 지금은 전화 퇴근 뒤 바로 크레딧이다(`Core/ResultFlow` 5행 주석). 정본 `Assets/1. Design/01 Scene/SuccessEnding/SuccessEndingSequence.cs`의 `Run`(655~749행)·`DepartureTail`·`HeadcountGlitch`·`PlayLine`·`BreakLine`·`SpawnCopies`·`SpawnFlood`·`SustainFlood`·`HardCut`, 잇는 곳은 `GameFlow/SuccessEndingFlow.cs`. 값은 코드 기본값이 아니라 `Assets/0. Main/01 Scene/SuccessEnding.unity`에 저장된 것을 쓴다(씬을 열지 말고 YAML을 글로 읽는다. 문구는 유니코드 이스케이프). 그 씬은 `useDepartureTail: 1`이라 751행 뒤(끊김·알림·`DeathEnding`)는 돌지 않으니 옮기지 않는다. 줄 길이가 음성 길이를 따르므로(`extendToVoice`) 클립 길이도 에셋에서 읽어 자료에 넣는다. 순서: 생성기와 `Shared` 자료 → 시간표를 셈하는 순수 모듈과 테스트(`RunAllTests`에 넣음) → 클라 검은 화면·글자(타자, 무작위 자리, 가득 채움, 깨짐, 흔들림) → `ResultFlow`에서 엔딩 2의 `credits` 앞에 끼움. 소리는 키만 부르고 글꼴은 Roblox에 있는 것을 쓴다. 넘기기는 유니티에 없으면 넣지 않는다. 한 번에 다 못 하면 게임에 잇지 않은 데까지 검사·저장하고 남은 것을 「남은 포팅 과제」에 적는다. 확인: 전화 퇴근 → 성공 엔딩 → 「엔딩 2」 크레딧 → 계약서 방을 처음부터 끝까지, 단계별 시각을 자료와 비교, 「엔딩 1」 길은 전과 같은지, 도중에 새 밤을 걸면 글자가 남지 않는지, 클라가 소식을 보내지 않아도 서버가 크레딧으로 넘어가는지. 사진 최대 8장. 노트 `night/notes/{P}4.md`.",
    "",
]

out += L[82:94]  # 보류 목록
# 남은 포팅 과제 표: 새 단계 ID를 적는다
table = "\n".join(L[94:119])


def sub(old, new):
    global table
    assert table.count(old) == 1, (old, table.count(old))
    table = table.replace(old, new)


sub("| 단계 없음. 바탕은 PT3 것을 쓴다. 표는 `night/notes/PT3.md` 1절. 둘로 나누면 알맞다 |",
    f"| {P}1(C-4·T-5·L-5·K-3·C-5·K-2) · {P}2(S-6·H-6·C-3·S-4·S-5) 할 일. 표는 `night/notes/PT3.md` 1절 |")
sub("| 단계 없음. `OddWater`의 물 면을 다시 쓰면 작은 일이다. 변기 목록은 유니티에서 뽑는다 |", f"| {P}3 할 일 |")
sub("| 단계 없음. 1,774줄이고 값은 `SuccessEnding` 씬에 저장돼 있어 열지 않고 읽을 수 있는지 먼저 본다. 통화 음성과 소리는 에셋이 없어 글과 시간만 옮길 수 있다. 끼울 곳은 `ResultFlow`의 `credits` 앞 |",
    f"| {P}4 할 일. 값은 씬 YAML을 글로 읽을 수 있음(2026-12-31 확인). 통화 음성과 소리는 에셋이 없어 글과 시간만 옮긴다 |")
sub("| 단계 없음. 위의 「변기마다 늘 있는 맑은 물」과 묶는다. 소리 자리와 미끼는 PT11에서 옮김 |",
    f"| {P}3 할 일. 소리 자리와 미끼는 PT11에서 옮김 |")
out += table.split("\n")
out += L[119:141]  # 점검한 구간
out.append(ln(142))
out += L[163:168]  # v204~v206과 안내 줄, 빈 줄

out.append(ln(169))
out.append("- **PLAN 주기 1(2026-12-31) → 다음:** 메인 v206 그대로이고 편집 모드다(RI4가 끝난 때 기준, PLAN은 Studio를 보지 않음). 아래는 앞으로 쓸모 있는 것만 남긴 것이고, 메모 안의 화살표는 지난 단계를 가리킨다.")
keep = [172, 174, 175, 177, 178, 181, 182, 184, 185, 186, 189, 190, 192, 194, 195, 200, 202, 203, 204, 205,
        207, 208, 209, 210, 212, 213, 214, 215, 217, 219, 220, 222, 223, 224, 225, 227, 228, 230, 232, 240,
        244, 246, 249, 252, 257, 260, 262, 265, 287, 288, 290, 292, 295, 304, 305, 318, 322, 326, 328, 329, 330,
        333, 334, 336, 339, 340, 341, 346, 347, 348, 349, 350, 351, 353, 354, 355, 356, 358, 359, 360]
out += [ln(n) for n in keep]
out.append("")
out += [ln(362), ln(363), "(지난 결과는 모두 보관본에 있다)", ""]
out.append(ln(459))
out.append("- **PLAN(주기 1):** 「남은 포팅 과제」 표를 위에서부터 골라 4단계를 세웠다. 점검 이상 11개는 둘로, 맑은 물과 물 내림은 하나로 묶었다. 성공 엔딩은 두 단계로 나누면 뒤가 앞에 기대게 되어 한 단계로 두고, 다 못 하면 멈출 자리를 줄 안에 적었다.")
out.append("- **PLAN(주기 1):** 「결정 기록」과 「스크린샷」은 아침 보고서에 실리므로 줄이지 않았다. 정리에 쓴 `night/archive/plan_c1.py`가 남아 있다(삭제 금지라 지우지 않음).")
out += L[459:]

text = "\n".join(out)
for h in re.findall(r"(?m)^## [^\n(]+", "\n".join(L)):
    assert h.strip() in text, h
ids = re.findall(r"(?m)^- \[([ x!])\] (\S+)", text)
print(ids, len(raw), len(text))
open(OUT, "w", encoding="utf-8", newline="").write(text.replace("\n", nl))
