# 일회용: A1231_3c1-2 문서 갱신
import io
B = "G:/Instruction-Roblox/Instruction-Roblox/"
def load(p):
    raw = io.open(B + p, encoding="utf-8", newline="").read()
    return raw.replace("\r\n", "\n"), "\r\n" in raw
def save(p, s, crlf):
    io.open(B + p, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)
def rep(s, a, b):
    assert s.count(a) == 1, (s.count(a), a)
    return s.replace(a, b)

p = "night/NIGHT_STATE.md"
s, c = load(p)
s = rep(s, "- [ ] A1231_3c1-2 ", "- [x] A1231_3c1-2 ")
s = rep(s, "A1231_3c1-2(S-6·H-6·C-3·S-4·S-5) 할 일.", "A1231_3c1-2(S-6·H-6·C-3·S-4·S-5) 완료(v208).")
s = rep(s, "| 찾은 버그 | ", "| 찾은 버그 | A1231_3c1-2: ㄱ자 모서리 벽의 충돌이 안쪽을 비스듬히 메워 보이지 않는 벽이 됨. 벤치 H-6 앞의 하나는 고침(v208), 같은 이름의 벽 6개는 재지 않음(자리와 고친 방법은 `night/notes/A1231_3c1-2.md` 2절) · ")
s = rep(s, "\n## 기준선\n", "- A1231_3c1-2 | 점검 이상 S-6·H-6·C-3·S-4·S-5 | 정상·이상, 구간 1과 4, 응시, 재시작·새 밤, 소등과 겹침, C-3과 시체 낙하 | 새로 이식, 고침 1건(정상인 벤치도 응시가 안 잡히던 보이지 않는 벽). 실제 보고·여러 명은 안 봄\n\n## 기준선\n")
s = s.replace("시계가 기대 둔 칠판에 일부 파묻힘, 유니티도 같은 자리. 보고·여러 명·게임 조명은 안 봄)\n\n- A1231_3c1-2 |", "시계가 기대 둔 칠판에 일부 파묻힘, 유니티도 같은 자리. 보고·여러 명·게임 조명은 안 봄)\n- A1231_3c1-2 |")
s = rep(s, "- 저장하는 단계는 끝에 새 버전 한 줄을", "- **메인 v208(2026-12-31, A1231_3c1-2 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 21종 실패 0(Anomaly 155 → 240), 서버·클라 콘솔 오류 0.\n- 저장하는 단계는 끝에 새 버전 한 줄을")
s = rep(s, "\n## 인계 메모\n", """
## 인계 메모
- **A1231_3c1-2 → A1231_3c1-3:** 메인 v208, 편집 모드, 임시 인스턴스 없음. 점검 이상은 이제 [소리]와 CCTV 항목만 남았다.
- A1231_3c1-2: 응시가 이유 없이 안 잡히면 눈에서 대상까지 레이를 쏴 막는 파트를 본다. ㄱ자 모서리 벽(`WallInterior_CornerOutside`)이 보이지 않게 막는 곳이 있다.
- A1231_3c1-2: 클라 `NightHud` 「props」 항목은 `to`가 없으면 숨기기만, `mark`는 바닥 자국, `spin`은 제자리 돌기다. 「glows」의 `glass`는 맵 메시 위에 빛나는 막을 씌운다.
- A1231_3c1-2: SurfaceGui에서 정사각형이 아닌 고리를 `UIStroke`로 그리면 틈이 생긴다. 비율 크기의 `Frame` 띠를 쓴다.
- **사람 확인(A1231_3c1-2):** 게임 조명에서 붉은 플라스크가 너무 튀지 않는지, 사다리 자국을 알아볼 만한지, 벤치 앞을 걸어 지날 수 있는지.
""")
s = rep(s, "\n## 결정 기록\n", """- **A1231_3c1-2:** 점검 이상 5개(S-6·H-6·C-3·S-4·S-5)가 화면에 보인다. 정상인 벤치도 응시가 잡히지 않던 보이지 않는 벽 하나를 고쳤다.
  - rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0(Anomaly 240) · 콘솔 오류 0.
  - 메인 v208 저장. `night/notes/A1231_3c1-2.md`.

## 결정 기록
- **A1231_3c1-2:** 단계 줄에 없던 벽 충돌을 하나 껐다. 그대로 두면 벤치를 점검할 수 없었고, 유니티에는 그 자리에 막는 것이 없다. 같은 이름의 벽 6개는 이 단계의 구역이 아니라 「남은 포팅 과제」에 적었다.
- **A1231_3c1-2:** S-5의 유리 발광은 네온 막을 덧씌워 만들었다. 유리 무늬가 가려져 한 색으로 보인다.
- **A1231_3c1-2:** 유니티 쪽 `nightduty_rbx_anomaly.cs`·`README_tools.md`·`export/AnomalyData.luau`를 고쳤다(야간 커밋에는 들어가지 않는다). 일회용 스크립트 4개가 `night/notes`에 남아 있다(삭제 금지).
""")
s = s.replace("`night/notes/A1231_3c1-1.md`.\n\n- **A1231_3c1-2:** 점검", "`night/notes/A1231_3c1-1.md`.\n- **A1231_3c1-2:** 점검")
shots = [
 ("1_map_tilted_globe", "ak2uca", "과학실: 지도가 기울고(구간 1) 오른쪽 지구본이 돎(DevLight 켬)"),
 ("2_flasks_red", "1otjmk", "과학실 선반의 플라스크 7개 중 보이는 것이 붉게 빛남(구간 1, DevLight 켬)"),
 ("5_bench_out", "7pmukb", "복도 벤치가 돌아 나옴(구간 4, DevLight 켬)"),
 ("9_ladder_mark", "o0pkbw", "사다리가 사라진 바닥의 자국(DevLight 켬)"),
]
i = s.index("\n## 인스턴스 변경")
s = s[:i].rstrip("\n") + "\n" + "".join(f"- A1231_3c1-2 night/shots/A1231_3c1-2_{n}.jpg — {d}\n" for n, _, d in shots) + s[i:].rstrip("\n") + "\n- A1231_3c1-2: `RobloxTest_Map/GapCorridors/Q165_WallInterior_CornerOutside_WallInterior_CornerOutside` 1개의 `CanCollide`·`CanQuery`를 true → false(v208). 되돌리려면 둘 다 true.\n"
save(p, s, c)

T = "C:\\Users\\이성현\\.claude\\projects\\G--Instruction-Roblox-Instruction-Roblox\\1cae2d56-d53e-420a-b81f-f981181cfdff\\tool-results\\mcp-Roblox_Studio-blob-"
stamp = {"ak2uca": "1798714162310", "1otjmk": "1798714184107", "7pmukb": "1798714219108", "o0pkbw": "1798714816777"}
io.open(B + "night/shots/COPY.txt", "w", encoding="utf-8", newline="").write("".join(f"A1231_3c1-2_{n}.jpg|{T}{stamp[k]}-{k}.jpg\n" for n, k, _ in shots))

p = "docs/변경기록_로그_2026-12_P3.md"
s, c = load(p)
s = s.rstrip("\n") + """
- 야간 A1231_3c1-2(2026-12-31): 점검 이상 5개(S-6 지도·H-6 벤치·C-3 사다리·S-4 지구본·S-5 플라스크)가 이상이어도 화면에 변화가 없었음. 벤치는 모서리 벽의 충돌이 앞을 비스듬히 메워 정상일 때도 응시가 안 잡혔음.
- 조치: 유니티에서 값을 뽑아 `AnomalyData`에 더하고, 숨기기·바닥 자국·돌기·유리 발광을 클라에 더함. 벽 `Q165_WallInterior_CornerOutside` 1개의 충돌을 끔(같은 이름의 벽 6개는 재지 않음). `AnomalyTests` 240.
- 메인 v208 저장. rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0. 자세한 것은 `night/notes/A1231_3c1-2.md`.
"""
save(p, s, c)

p = "docs/로블록스_맵포팅_변경기록.md"
s, c = load(p)
s = rep(s, "→ 다음은 A1231_3c1-2 점검 이상 연출 ⑤, RI1", "→ A1231_3c1-2 점검 이상 연출 ⑤ 나머지 5개(**완료 v208**, `night/notes/A1231_3c1-2.md`) → 다음은 A1231_3c1-3 변기의 맑은 물과 물 내림, RI1")
s = rep(s, "- **메인 마지막 저장:** 플레이스 **v207** (", "- **메인 마지막 저장:** 플레이스 **v208** (2026-12-31 야간 A1231_3c1-2: 점검 이상 지도·벤치·사다리·지구본·플라스크, 벤치 앞 모서리 벽 1개의 충돌 끔. 편집 rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0. 되돌릴 버전 v207). 이전 v207 (")
s = rep(s, "없음(2026-12-31 v207 저장 기준). **야간 실행의 다음 단계: A1231_3c1-2**", "없음(2026-12-31 v208 저장 기준). **야간 실행의 다음 단계: A1231_3c1-3**")
save(p, s, c)

io.open(B + "night/COMMIT_MSG.txt", "w", encoding="utf-8", newline="").write("""[야간 A1231_3c1-2] 점검 이상 5개(지도·벤치·사다리·지구본·플라스크)가 화면에 보이게 함

src/server: Core/AnomalyData·AnomalyPlaces·AnomalyLights, Services/InspectionAnomalyService
src/client: Controllers/MovedProps(숨김·바닥 자국·돌기)·OddLights(유리 발광), src/tests/AnomalyTests
플레이스 v208: 벤치 앞 모서리 벽 1개의 충돌을 끔. docs·night 기록 갱신
""")
print("ok")
