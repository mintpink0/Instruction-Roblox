# PT1에서 한 번 쓴 임시 스크립트: 상태 파일과 문서를 고친다.
import sys
from pathlib import Path

R = Path("G:/Instruction-Roblox/Instruction-Roblox")
IMG = r"C:\Users\이성현\.claude\projects\G--Instruction-Roblox-Instruction-Roblox\5778937f-232e-4b2c-bcc9-d0f3eeaeb2f9\tool-results"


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


note = """# PT1 붙잡힘 → 재시작 (2026-12-31, 메인 v194)

## 1. 흐름
서버 `Core/CaptureFlow`가 순서를 쥐고 `NightHud` "capture" {phase}로 알린다. 그림은 클라 `CaptureController`.

| 단계 | 하는 일 | 시간(`CaptureData`) |
|---|---|---|
| rise | 조작 막힘, HUD·태블릿 숨김, 카메라 흔들림 | 그 밤 그 축 처음 2.5초, 두 번째부터 1.2초 |
| black | 소리 끊김, 암전 | 0.5초. 끝에 `NightService.Restart`(시계·자리·배터리 되돌림) |
| card | 일차와 시각, YOU DIED, 마지막 서명 | 0.6초 나타남 + 최대 8초. 1.5초 뒤부터 넘기기를 한 번 받음 |
| cardOut · wake | 카드 걷힘 · 밝아짐 | 0.6초씩 |
| absent | 재시작 한도를 넘음: 카드 없이 암전을 하루 요약 뒤에 남김 | 새 밤까지 |

도는 동안 `run.CaptureScene`이 참이다. 밤 시계와 배터리가 멈추고, 경비실 버티기 시간이 쌓이지 않는다(`DirectionService.sampleCamp`의 「임시」를 고친 자리).

## 2. Play에서 잰 것
| 장면 | 결과 |
|---|---|
| 청각, 2일차 00:00 | 카드 「2일차 · 00:00」, 넘기지 않으면 저절로 걷힘, 붙잡힘부터 끝까지 약 13초 |
| 조도 | 흔들림 동안과 카드 초반의 넘기기는 무시, 그 뒤 연달아 두 번 보내도 재시작 1번 |
| 배치, 02:16 서명 뒤 200분 | 카드 「2일차 · 02:16」, 시계 136분 |
| 경비실 버티기 | 서버에서 체류 시간을 더해 붙잡힘. 카드에 「경비실에 오래 머물지 마십시오.」, 끝난 뒤 체류 0초·단계 0 |
| 한도 초과(재시작 5번 뒤) | 카드 없이 암전 위에 「결근」 요약 |
| 개발 명령 `restart` | 흔들림 중에 치면 바로 재시작되고 카드 없이 밝아짐. 붙잡히지 않은 밤에서는 전처럼 아무 일 없음 |
| 연출 중 `night 2` | 새 밤이 열리고 화면이 풀림(`restart` 뒤에 침) |
| 4일차 소년 조우 중 붙잡힘 | 재시작 뒤 소년과 판정 대상이 없음. 모형과 나무는 다시 서 있음(정상) |

카드가 투명한데도 화면에 남던 문제를 찾아 고쳤다: `CanvasGroup`은 완전히 투명해도 지난 그림이 남을 때가 있어 0이면 끈다.

## 3. 단계 줄·유니티와 다른 점
- 단계 줄의 「그 축을 올린 항목 이름」은 넣지 않았다. 지금 유니티 코드가 이 줄을 숨긴다(64차). 경비실 버티기일 때만 한 줄이 나온다(104차).
- 유니티는 카드가 걷히기 직전에 출근 자리로 옮긴다. 여기서는 암전 끝의 재시작 때 옮긴다(`NightService.Restart`가 원래 그렇다).
- 같은 축 세 번째부터 흔들림을 건너뛰는 것은 뺐다(넘기기는 한 번만 받기로 해서). 축별 처형 장면도 없다.
- 「YOU DIED」는 그림 대신 글자이고 배경 그림은 없다.

## 4. 남은 것
- 결근 뒤 새 밤을 걸면 밤이 바로 닫힌다(축이 100인 채). 유니티 `NightRun.EndAsAbsent`는 축을 낮추고(`RestartPolicy.AbsenceValue`) 신뢰·연출 도달값·경고를 밤 시작으로 되돌린 뒤 `NightRestarted`(Absent)와 `DayEnded`를 보낸다. Roblox `NightRun:RestartAfterCapture`의 결근은 밤만 닫는다. PT2에서 옮긴다.
- 사람 확인: 실제 키와 마우스로 카드가 넘어가는지(무인 실행에서는 `CaptureController.Skip`을 불러서만 봄), 흔들림의 느낌.
"""

handoff = """- **PT1(2026-12-31) → PT2:** 메인 v194로 저장했다. 편집 모드이고 임시 인스턴스는 없다. 흐름과 잰 값은 `night/notes/PT1.md`.
- PT1 → PT2: 결근 뒤에는 축이 100인 채라 새 밤이 바로 닫힌다. 유니티 `NightRun.EndAsAbsent`(축 낮추기·신뢰와 경고 되돌리기·`NightRestarted` Absent)를 옮겨야 다음 날로 갈 수 있다(노트 4절).
- PT1 → PT2: 결근의 암전은 클라 `CaptureCard`(DisplayOrder 10)로 남고 `ClientState.Caught`도 켜져 있다. `NightService.Begin`이 `e.capture:Cancel()`로 걷는다. 하루 요약(19)은 그 위에 보인다.
- PT1 → PT9: 붙잡힘 연출 중인지는 서버 `run.CaptureScene`으로 본다. 피날레 위반은 유니티처럼 재시작과 카드가 없는 길(`PlayFinaleCapture`)이 따로 필요하다.
- PT1: `CanvasGroup`은 완전히 투명해도 지난 그림이 남을 때가 있다. `Visible`도 같이 끈다.
"""

result = """- **PT1(2026-12-31):** 붙잡히면 흔들림 → 소리 끊김·암전 → 재시작 → 카드 → 출근 자리로 저절로 이어짐(`Core/CaptureFlow`, 클라 `CaptureController`). 한도를 넘으면 암전 위에 결근 요약. 연출 중에는 시계·배터리·경비실 체류 시간이 멈춤.
  - 확인: 세 축, 02:16 앞뒤, 경비실 버티기, 한도 초과, 개발 명령 `restart`, 소년 조우 중 붙잡힘을 Play에서 봄. rbx_check 실패 0/경고 2 · RunAllTests 14종 실패 0. 실제 키로 카드를 넘기는 것은 사람 확인.
  - 저장: 메인 v194.
"""

decisions = """- **PT1:** 카드에 「축을 올린 항목 이름」을 넣지 않았다. 지금 유니티 코드가 숨기고(64차), 경비실 버티기일 때만 한 줄을 띄운다(104차).
- **PT1:** 같은 축 세 번째부터 흔들림을 건너뛰는 유니티 동작은 뺐다(단계 줄의 「넘기기는 한 번만」을 따름).
- **PT1:** 카드 자료는 유니티 저장소의 새 스크립트 `Builds/RobloxTest/tools/capture_payload.py`가 소스에서 뽑아 `Shared/CaptureData`로 만든다. `README_tools.md`에 1줄 더했다(야간 커밋에는 들어가지 않는다).
- **PT1:** 임시 스크립트 `night/pt1_edit.py`·`pt1_fix.py`·`pt1_docs.py`가 남아 있다(삭제 금지라 지우지 않음).
"""

shots = """- PT1 night/shots/PT1_1_restart_card.jpg — 경비실 버티기로 붙잡힌 뒤의 재시작 카드(3일차, DevLight 끔)
- PT1 night/shots/PT1_2_absent_before.jpg — 고치기 전: 결근 요약 뒤에 지난 카드가 비쳐 보임(DevLight 끔)
- PT1 night/shots/PT1_3_absent_after.jpg — 고친 뒤: 암전 위에 결근 요약만 보임(4일차, DevLight 끔)
"""

jobs = [
    edit("night/NIGHT_STATE.md", [
        ("- [ ] PT1 ", "- [x] PT1 "),
        ("| PT1 · PT2 |", "| PT1 완료(v194) · PT2 |"),
        ("- 맵 조명 2부 — 1부", "- PT1 — 재시작 카드의 「YOU DIED」 로고와 배경 그림(유니티 `HUD_Death_Design`의 `Txt_Death`·`Backgrond`)을 올릴지. 업로드 승인이 필요하다. 권하는 답: 다른 화면 그림을 올릴 때 함께 올린다. 지금은 글자로 대신한다.\n- 맵 조명 2부 — 1부"),
        ("## 기준선\n", "## 기준선\n"),
        ("- 저장하는 단계는 끝에 새 버전 한 줄을 여기에 더하고",
         "- **메인 v194(2026-12-31, PT1 뒤, v193 위에 저장):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 14종 실패 0(Sensor 63, Core 201, Inspection 238, Program 380, FinalRule 169, Duty 99, Tension 2566, DirectionFx 820, Camp 85, Body 45, Paradox 529, Battery 378, Tablet 77, 새 Capture 67), 서버·클라 콘솔 오류 0.\n- 저장하는 단계는 끝에 새 버전 한 줄을 여기에 더하고"),
        ("## 인계 메모\n", "## 인계 메모\n" + handoff),
        ("\n## 결정 기록\n", result + "\n## 결정 기록\n" + decisions),
        ("\n## 인스턴스 변경\n", shots + "\n## 인스턴스 변경\n"),
        ("\n## 기준선\n", "- PT1 | 붙잡힘 → 재시작·결근 | 세 축, 02:16 앞뒤, 버티기, 한도 초과, Dev `restart`, 조우 중 붙잡힘 | 고침 1건(결근 화면에 카드가 남음)\n\n## 기준선\n"),
    ]),
    edit("docs/변경기록_로그_2026-12_P3.md", [], """- 야간 PT1(2026-12-31): 원인 — 붙잡히면 개발 명령 `restart`로만 다시 시작됐고, 서버가 연출 중인지 몰라 경비실 체류 시간이 쌓일 수 있었음.
- 조치 — 서버 `Core/CaptureFlow`(순서)와 클라 `CaptureController`(암전·카드), 유니티 소스에서 뽑은 `Shared/CaptureData`, `run.CaptureScene`으로 시계·배터리·체류 시간 멈춤, `CaptureTests` 67개. 축별 처형 장면은 없음.
- 저장: 메인 v194(편집 rbx_check 실패 0/경고 2, RunAllTests 14종 실패 0). 자세한 것은 `night/notes/PT1.md`.
"""),
    edit("docs/로블록스_맵포팅_변경기록.md", [
        ("피날레는 태블릿 뒤. 내용은 `night/NIGHT_STATE.md` 「단계」.",
         "피날레는 태블릿 뒤. 내용은 `night/NIGHT_STATE.md` 「단계」. **남은 포팅(2026-12-31~):** PT1 붙잡힘 → 재시작(**완료 v194**, `night/notes/PT1.md`) → 다음은 PT2 밤 끝 → 결과 → 다음 날."),
        ("- **메인 마지막 저장:** 플레이스 **v193** (",
         "- **메인 마지막 저장:** 플레이스 **v194** (2026-12-31 야간 PT1: 붙잡힘 → 암전 → 재시작 카드 → 출근 자리, 한도를 넘으면 결근 요약. 편집 rbx_check 실패 0/경고 2 · RunAllTests 14종 실패 0. 되돌릴 버전 v193). 이전 v193 ("),
        ("없음(2026-12-31 v193 저장 기준)", "없음(2026-12-31 v194 저장 기준)"),
    ]),
    (R / "night/notes/PT1.md", note.encode("utf-8")),
    (R / "night/shots/COPY.txt", "\n".join([
        "PT1_1_restart_card.jpg|" + IMG + r"\mcp-Roblox_Studio-blob-1798655931136-4zipa5.jpg",
        "PT1_2_absent_before.jpg|" + IMG + r"\mcp-Roblox_Studio-blob-1798655943136-wiajs9.jpg",
        "PT1_3_absent_after.jpg|" + IMG + r"\mcp-Roblox_Studio-blob-1798656032169-utw4ky.jpg",
    ]).encode("utf-8") + b"\n"),
    (R / "night/COMMIT_MSG.txt", """[야간 PT1] 붙잡힘에서 재시작 카드까지 저절로 이어지게 함

- 추가: Core/CaptureFlow, CaptureController, Shared/CaptureData(생성), CaptureTests
- 연결: NightService, NightRun, DirectionService, BatteryService, ClientMain, RunAllTests
- 문서: 변경기록, 로그 P3, night 상태와 노트(메인 v194)
""".encode("utf-8")),
]
for p, data in jobs:
    p.write_bytes(data)
print("ok", len(jobs))
