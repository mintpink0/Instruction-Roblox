# PT2에서 한 번 쓴 임시 스크립트: 상태 파일과 문서를 고친다.
import sys
from pathlib import Path

R = Path("G:/Instruction-Roblox/Instruction-Roblox")
IMG = r"C:\Users\이성현\.claude\projects\G--Instruction-Roblox-Instruction-Roblox\95d2d8bd-7ca4-4b98-9532-b012d3d9b0b0\tool-results"


def edit(path, pairs, tail=""):
    p = R / path
    t = p.read_bytes().decode("utf-8")
    crlf = "\r\n" in t
    t = t.replace("\r\n", "\n")
    for a, b in pairs:
        if t.count(a) != 1:
            sys.exit(f"{path}: {t.count(a)}개 {a[:50]!r}")
        t = t.replace(a, b)
    if tail:
        t = t.rstrip("\n") + "\n" + tail
    if crlf:
        t = t.replace("\n", "\r\n")
    return p, t.encode("utf-8")


note = """# PT2 밤 끝 → 결과 → 다음 날 (2026-12-31, 메인 v195)

## 1. 흐름
서버 `Core/ResultFlow`가 순서를 쥐고 `NightHud` "result" {phase}로 알린다. 그림은 클라 `ResultController`(DisplayOrder 600).

| 단계 | 하는 일 |
|---|---|
| fade | 밤이 닫힘(정상·결근) → 암전 |
| log | 근무 일지: 수칙(어긴 것은 빨간 줄), 점검 결과 칸, 「n일차 / 5」와 잔여 일수. 수치는 없음 |
| intro | 확인 뒤 「Day n」 소개. 다음 밤은 이미 열려 있지만 시계·판정·1일차 안내는 소개가 끝날 때까지 멈춤 |
| clear | 화면을 걷음 |

- 넘기기는 클라 → 서버 "resultNext". 서버는 log 단계이고 나타나는 시간이 지난 뒤 한 번만 받는다.
- 5일차 뒤: `NightService.StartNewRun`으로 회차 기록을 비우고 계약서 방에서 다시 태어난다(메인 화면 대신).
- 결근: `NightRun:_endAsAbsent`가 축을 낮추고 신뢰·도달값·경고·집계를 밤 시작으로 되돌린 뒤 일지로 가고, 확인하면 다음 일차로 간다.
- 밤을 여는 함수: 소개까지 하려면 `NightService.BeginDay(player, day)`, 소개 없이 바로는 `Begin`(개발 명령 `night`).

## 2. Play에서 잰 것
| 장면 | 결과 |
|---|---|
| 계약서 출근 → 1일차 | 「Day 1」 소개 약 3.2초 뒤 밤 시작. 소개 중 `Cutscene`·`DayIntro` 참, 끝나면 거짓 |
| 1일차 04:00 자연 종료(`minute 239`로 건너뜀) | 암전 → 일지(1일차/5, 잔여 4일). 확인을 두 번 하고 신호를 직접 또 보내도 2일차 소개는 한 번 |
| 2일차 끝(`endnight`) | 시험용으로 어긴 수칙 3개에 빨간 줄이 위에서부터 차례로. 다 긋기 전의 확인은 무시, 그 뒤 확인은 3일차로 |
| 3일차 조도 축 붙잡힘 6번 | 재시작 5번 뒤 결근 일지. 조도 100 → 60, 청각 8과 경고 1/1은 그대로. 확인 뒤 4일차가 정상으로 열리고 암전과 `Caught`가 풀림 |
| 4 → 5일차 → 확인 | 계약서 방(-23,9.8,150), `NightDay` 1, 축·경고 0, 배터리 비움. 다시 출근하면 1일차가 배터리 0%로 시작 |

첫 사진에서 일지 글자가 너무 커 겹쳤다. `UITextSizeConstraint`의 한계는 `UIScale`을 따르지 않으므로 한계에 배율을 곱해 고쳤다.
함께 고친 것: 붙잡힘 재시작으로 되돌려진 점검 보고가 결과에는 남아 있었다. 이제 점검판의 상태로 적는다.

## 3. 유니티와 다른 점
- 배경·폴더·종이·빨간 줄·일차 로고는 그림 대신 색 판과 글자다. 빨간 줄은 두께 3(유니티는 8의 붓 그림).
- 유니티 `ResultScene`에 수치 결산 화면은 연결돼 있지 않아 옮기지 않았다.
- 편성기의 예약 상태는 Roblox 스냅샷에 이식돼 있지 않아, 결근 때 되돌릴 것이 없다.
- 자료는 유니티 저장소 `Builds/RobloxTest/tools/result_payload.py`가 `Shared/ResultData`로 만든다.

## 4. 남은 것
- 사람 확인: 실제 마우스로 확인 버튼 누르기, 아무 키로 빨간 줄 넘기기(무인 실행에서는 `Confirm`·`Skip` 함수로만 봄).
- 2일차에 `minute 239`를 보내면 03:59에 시계가 멈췄다. 남은 조우가 붙든 것으로 보이나(정상 동작) 따로 재지 않았고, 2일차부터는 `endnight`로 끝냈다. PT12에서 자연 종료를 볼 것.
- 5일차 결말별 갈림(피날레)은 PT9·PT10.
- 여러 명일 때는 재지 않았다. 코드로 보면 한 명만 회차가 끝나도 다시 출근하려면 서버의 모두가 승인해야 하고, 그때 모두의 밤이 새로 열린다(`ContractService`).
"""

handoff = """- **PT2(2026-12-31) → PT3:** 메인 v195로 저장했다. 편집 모드이고 임시 인스턴스는 없다. 흐름과 잰 값은 `night/notes/PT2.md`.
- PT2: 소개까지 하며 밤을 열려면 `NightService.BeginDay`, 바로 열려면 `Begin`(개발 명령 `night`), 회차를 비우려면 `StartNewRun`. 소개 동안은 `e.result:Holding()`이 참이라 시계와 판정이 멈춘다.
- PT2 → PT6: 일차가 바뀔 때 자리만 옮기고 시선은 그대로다.
- PT2 → PT9·PT10: `ResultFlow`에는 결말별 갈림이 없다. 유니티는 `LastFinaleEnding`으로 나눈다(창을 봄 → 메인, 안 봄 → 성공 엔딩, 일지는 건너뜀).
- PT2 → PT12: 2일차에 `minute 239`를 보내니 03:59에 멈췄다(남은 조우로 추정, 재지 않음). 2일차부터의 04:00 자연 종료는 아직 못 봤다.
"""

result = """- **PT2(2026-12-31):** 밤이 끝나면 암전 → 근무 일지(말만) → 확인 → 「Day n」 소개 → 다음 밤으로 저절로 이어짐(`Core/ResultFlow`, 클라 `ResultController`). 결근은 다음 일차로, 5일차 뒤는 회차를 비우고 계약서 방으로 감. 임시 하루 요약은 없앰.
  - 확인: 1 → 5일차 → 새 회차 1일차를 Play에서 이어 봄(1일차는 `minute 239` 뒤 자연 종료, 2일차부터는 `endnight`나 붙잡힘으로 끝냄). rbx_check 실패 0/경고 2 · RunAllTests 15종 실패 0. 실제 마우스·키와 여러 명은 보지 않음.
  - 저장: 메인 v195.
"""

decisions = """- **PT2:** 메인 화면이 없어 5일차 뒤에는 회차를 비우고 계약서 방에서 다시 태어나게 했다. 개발 명령 `night`에는 일차 소개가 없다.
- **PT2:** 유니티 `ResultScene`에 연결돼 있지 않은 수치 결산 화면은 옮기지 않았다. 빨간 줄은 그림이 없어 두께 3의 선으로 했다(유니티 8).
- **PT2:** 붙잡힘 재시작으로 되돌려진 점검 보고가 결과에 남던 것을 점검판 상태를 따르게 고쳤다.
- **PT2:** 결과 자료는 유니티 저장소의 새 스크립트 `Builds/RobloxTest/tools/result_payload.py`가 `Shared/ResultData`로 만든다. `README_tools.md`에 1줄 더했다(야간 커밋에는 들어가지 않는다).
- **PT2:** 임시 스크립트 `night/pt2_dump.py`·`pt2_edit.py`·`pt2_fix.py`·`pt2_docs.py`가 남아 있다(삭제 금지라 지우지 않음).
"""

shots = """- PT2 night/shots/PT2_1_log_before.jpg — 고치기 전: 일지 글자가 커서 겹침(1일차)
- PT2 night/shots/PT2_2_log_after.jpg — 고친 뒤: 근무 일지와 빨간 줄 3개(2일차, 위반은 시험용으로 만듦)
- PT2 night/shots/PT2_3_contract_after_day5.jpg — 5일차 뒤 돌아온 계약서 방
"""

hold = """- PT2 — 결과창 그림(배경·폴더·종이·빨간 줄)과 일차 로고 5장을 올릴지. 업로드 승인이 필요하다. 권하는 답: PT1의 화면 그림과 함께 올린다. 지금은 색 판과 글자로 대신한다.
- PT2 — 여럿일 때 한 명만 회차가 끝나면 어떻게 다시 출근할지. 지금은 모두가 다시 승인해야 하고 그때 모두의 밤이 새로 열린다(코드로만 봄). 다인 규칙이라 결정이 필요하다. 권하는 답: 다인 서버 기획에서 정하고 그때까지 그대로 둔다.
"""

base = """- **메인 v195(2026-12-31, PT2 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 15종 실패 0(Core 201 → 203, 새 Result 106, 나머지는 v194와 같음), 서버·클라 콘솔 오류 0.
"""

jobs = [
    edit("night/NIGHT_STATE.md", [
        ("- [ ] PT2 ", "- [x] PT2 "),
        ("| PT1 완료(v194) · PT2 |", "| PT1 완료(v194) · PT2 완료(v195) |"),
        ("- 맵 조명 2부 — 1부", hold + "- 맵 조명 2부 — 1부"),
        ("- 저장하는 단계는 끝에 새 버전 한 줄을 여기에 더하고", base + "- 저장하는 단계는 끝에 새 버전 한 줄을 여기에 더하고"),
        ("## 인계 메모\n", "## 인계 메모\n" + handoff),
        ("\n## 결정 기록\n", result + "\n## 결정 기록\n" + decisions),
        ("\n## 인스턴스 변경\n", shots + "\n## 인스턴스 변경\n"),
        ("\n## 기준선\n", "- PT2 | 밤 끝 → 결과 → 다음 날 | 1~5일차 이어 넘기기, 결근, 5일차 뒤 새 회차, 넘기기 중복 | 고침 2건(일지 글자 겹침, 되돌려진 점검 보고가 결과에 남음)\n\n## 기준선\n"),
    ]),
    edit("docs/변경기록_로그_2026-12_P3.md", [], """- 야간 PT2(2026-12-31): 원인 — 밤이 끝나면 임시 요약만 뜨고 다음 날로 가지 않았고, 결근 뒤에는 축이 100인 채라 새 밤이 바로 닫혔음.
- 조치 — 서버 `Core/ResultFlow`(순서)와 클라 `ResultController`(근무 일지·일차 소개), 유니티에서 뽑은 `Shared/ResultData`, `NightRun:_endAsAbsent`·`StartNewRun`, `NightService.BeginDay`, `ResultTests` 106개. 임시 하루 요약은 없앰.
- 저장: 메인 v195(편집 rbx_check 실패 0/경고 2, RunAllTests 15종 실패 0). 자세한 것은 `night/notes/PT2.md`.
"""),
    edit("docs/로블록스_맵포팅_변경기록.md", [
        ("다음은 PT2 밤 끝 → 결과 → 다음 날.", "PT2 밤 끝 → 결과 → 다음 날(**완료 v195**, `night/notes/PT2.md`) → 다음은 PT3 점검 이상 연출 ①."),
        ("- **메인 마지막 저장:** 플레이스 **v194** (",
         "- **메인 마지막 저장:** 플레이스 **v195** (2026-12-31 야간 PT2: 밤 끝 → 근무 일지 → 일차 소개 → 다음 밤, 결근과 5일차 뒤 포함. 편집 rbx_check 실패 0/경고 2 · RunAllTests 15종 실패 0. 되돌릴 버전 v194). 이전 v194 ("),
        ("없음(2026-12-31 v194 저장 기준)", "없음(2026-12-31 v195 저장 기준)"),
    ]),
    (R / "night/notes/PT2.md", note.encode("utf-8")),
    (R / "night/shots/COPY.txt", "\n".join([
        "PT2_1_log_before.jpg|" + IMG + r"\mcp-Roblox_Studio-blob-1798656655354-wast5l.jpg",
        "PT2_2_log_after.jpg|" + IMG + r"\mcp-Roblox_Studio-blob-1798656777720-o8hgoj.jpg",
        "PT2_3_contract_after_day5.jpg|" + IMG + r"\mcp-Roblox_Studio-blob-1798656908724-7f99iz.jpg",
    ]).encode("utf-8") + b"\n"),
    (R / "night/COMMIT_MSG.txt", """[야간 PT2] 밤이 끝나면 근무 일지를 거쳐 다음 날로 이어지게 함

- 추가: Core/ResultFlow, ResultController, Shared/ResultData(생성), ResultTests
- 연결: NightService, NightRun, NightRunBattery, ContractService, Inspection·CaptureController, ClientState, ClientMain, RunAllTests
- 문서: 변경기록, 로그 P3, night 상태와 노트(메인 v195)

Co-Authored-By: Claude Code <noreply@anthropic.com>
""".encode("utf-8")),
]
for p, data in jobs:
    p.write_bytes(data)
print("ok", len(jobs))
