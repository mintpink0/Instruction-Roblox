# F1 기록용 일회 스크립트
def edit(p, pairs=(), tail=""):
    s = open(p, encoding="utf-8", newline="").read()
    crlf = "\r\n" in s
    s = s.replace("\r\n", "\n")
    for a, b in pairs:
        assert s.count(a) == 1, (p, s.count(a), a)
        s = s.replace(a, b)
    if tail:
        s = s.rstrip("\n") + "\n" + tail
    open(p, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)


edit("night/NIGHT_STATE.md", [
    ("- [ ] F1 ", "- [x] F1 "),
    ("F1·F2는 이 줄과 비교한다.\n",
     "F1·F2는 이 줄과 비교한다.\n- **복사본 v24(2026-12-24, F1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 12종 실패 0(DirectionFx 125, Battery 376), 콘솔 오류 0. F2는 이 줄과 비교한다.\n"),
    ("(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)\n",
     "(각 단계 끝에 다음 단계용 5줄 이내. 다음 실행은 이것부터 읽는다)\n"
     "- **F1(2026-12-24) → F2:** 비교할 기준선은 v24다. `StandInModels`는 8개 그대로다.\n"
     "- F1: 원거리 힐끗은 이제 `active.feet`(발 자리)로 계산하고 모델에는 `lift`를 더해 넣는다. 콘솔에 `[Glimpse] 사각지대로 …`가 찍히고, 자리가 없으면 `(없음 — 반대쪽)`이 붙는다.\n"
     "- F1: 숨을 자리가 없을 때(10번 중 3번)는 3초 동안 달아나다 보이는 채로 사라진다. 유니티 코드도 자리가 없으면 이렇게 한다.\n"
     "- F1: `night/_f1.py`·`night/_f1_docs.py`는 기록용 일회 스크립트다. 삭제가 금지라 남겼다.\n"),
    ("  - 저장: 복사본 v23.\n",
     "  - 저장: 복사본 v23.\n"
     "- **F1:** 원거리 힐끗이 몸 가운데 대신 발 자리로 숨을 곳을 찾게 고쳤다. 같은 자리에서 10번씩: 숨을 자리로 간 것 0 → 7번, 사라질 때 몸·머리가 모두 가려진 것 0 → 7번. 나머지 3번은 자리를 못 찾아 반대쪽으로 달아났다.\n"
     "  - 편집 rbx_check 실패 0/경고 2(같은 2건) · RunAllTests 12종 실패 0(DirectionFx 119 → 125) · 콘솔 오류 0.\n"
     "  - 저장: 복사본 v24.\n"),
    ("\n## 스크린샷\n",
     "- F1: 고치기 전 장면은 사진 대신 같은 측정 10번으로 남겼다. 달아나는 순간은 1초 미만이라 사진으로 비교하기 어렵다.\n\n## 스크린샷\n"),
    ("\n## 인스턴스 변경\n",
     "- F1 night/shots/F1_1_glimpse_standing.jpg — 복도 끝에 선 노란 얼굴(18.6m), (20,7.9,47)에서 yaw 105, 고친 뒤, DevLight 켬\n\n## 인스턴스 변경\n"),
])
edit("docs/변경기록_로그_2026-12_P3.md", tail=(
    "- 야간 F1 원거리 힐끗이 숨을 자리(2026-12-24): `DistantGlimpse`가 모델 피벗(몸 가운데)을 발 자리로 써서 바닥 높이 검사에서 후보를 거의 다 버렸다.\n"
    "- 조치: 발 자리를 따로 들고 자리 찾기·가림·트인 거리를 그것으로 계산, 모델에는 몸 높이를 더해 넣음. 같은 자리 10번 중 가려져 사라진 것 0 → 7번, DirectionFx 125(+6).\n"
    "- 저장: 복사본 v24.\n"))
edit("docs/로블록스_맵포팅_변경기록.md", [
    ("고칠 버그: 원거리 힐끗이 숨을 자리를 못 찾고 늘 반대쪽으로 달아남(야간 B4j, `night/notes/B4j.md`), 소등 중",
     "원거리 힐끗이 숨을 자리를 못 찾던 버그는 고침(야간 F1, v24). 고칠 버그: 소등 중"),
    ("- **복사본 마지막 저장:** **v23** (",
     "- **복사본 마지막 저장:** **v24** (2026-12-24 야간 F1: 원거리 힐끗이 발 자리로 숨을 곳을 찾음. 편집 rbx_check 실패 0/경고 2 · RunAllTests 12종 실패 0). 이전 v23 ("),
])
open("night/shots/COPY.txt", "w", encoding="utf-8", newline="\n").write(
    "F1_1_glimpse_standing.jpg|C:\\Users\\이성현\\.claude\\projects\\G--Instruction-Roblox-Instruction-Roblox\\e08b3c1e-05f5-4483-8a4a-d9eebecc55a6\\tool-results\\mcp-Roblox_Studio-blob-1798074100372-pkdrv6.jpg\n")
open("night/COMMIT_MSG.txt", "w", encoding="utf-8", newline="\n").write(
    "[야간 F1] 원거리 힐끗이 발 자리 기준으로 숨을 곳을 찾게 고침(v24)\n\n"
    "- src/client/Controllers/DistantGlimpse.luau: 발 자리와 몸 높이를 나눠 계산\n"
    "- src/tests/DirectionFxTests.luau: 숨을 자리·가림 테스트 6개\n"
    "- docs·night: 결과와 기준선(v24) 기록\n")
