import io
B="G:/Instruction-Roblox/Instruction-Roblox/"
def rd(p): return io.open(B+p,encoding="utf-8",newline="").read()
def wr(p,s): io.open(B+p,"w",encoding="utf-8",newline="").write(s)
def sub(p,pairs):
    s=rd(p); crlf="\r\n" in s; s=s.replace("\r\n","\n")
    for a,b in pairs:
        assert s.count(a)==1,(p,s.count(a),a[:50]); s=s.replace(a,b)
    wr(p,s.replace("\n","\r\n") if crlf else s)
T="C:/Users/이성현/.claude/projects/G--Instruction-Roblox-Instruction-Roblox/808a1191-3811-4e2f-829a-8a04c7724f25/tool-results/mcp-Roblox_Studio-blob-"
wr("night/shots/COPY.txt","\n".join([
"PT5_1_fountain_water.jpg|"+T+"1798691113852-4zec41.jpg",
"PT5_2_fountain_red.jpg|"+T+"1798691154853-jtqkiz.jpg",
"PT5_3_toilet_hair.jpg|"+T+"1798691161652-9tvu3p.jpg",
"PT5_4_toilet_gush.jpg|"+T+"1798691172481-vwhab4.jpg"])+"\n")
wr("night/COMMIT_MSG.txt","""[야간 PT5] 이상인 식수대·변기에 물과 핏물이 보이고 쓰레기통이 걷어차이게 함

- 서버: InspectionAnomalyService, 새 TrashCanKick·AnomalyWaters·KickAim, AnomalyData(유니티에서 다시 뽑음)
- 클라: 새 OddWater, MovedProps(굴러가는 사본), ClientMain
- 테스트: AnomalyTests 97 → 123, RbxCheck에 OddWater 남음 검사
""")
wr("night/notes/PT5.md","""# PT5 점검 이상 연출 ③ [켬] 물과 쓰레기통 (2026-12-31, 메인 v200)

## 1. 옮긴 것
| 항목 | 유니티 지금 코드 | Roblox |
|---|---|---|
| H-2 식수대 | `HorrorEvent_BloodyFountain`: 물이 고이고 떨어짐, 앞에 다가서면 5초에 걸쳐 검붉어지고 천장에서도 떨어짐, 끝난 뒤 안 보면 처음 물로 한 번 되돌아감 | 같음. 웅덩이 길이는 구간별 |
| T-1 변기 | `prop.toilet.bloodhair`: 핏물·머리카락, 0.8 m 안에 가면 핏물이 한 번 솟음 | 같음. 역보고(T4) 지시가 나가면 정상이어도 구간 2로 쌓임 |
| H-4 쓰레기통 | 복도에서 7 m 안에 0.25초 보이면 트인 쪽으로 걷어차임. 점검 자리는 떨어진 곳을 따라감 | 같음. 정상이면 아무 일 없음 |

## 2. 구조
- 자료: `nightduty_rbx_anomaly.cs`가 프리팹·타임라인·`TrashCanKick` 상수를 읽어 `AnomalyData.Waters`·`Kick`을 뽑는다. 기존 자료는 바뀌지 않았다(diff로 확인).
- 물: 서버가 `NightHud` 「waters」로 전체 목록을 보내고 클라 `OddWater`가 세운다. 다가섬·되돌아감은 클라가 잰다(판정과 무관). `Key`가 같으면 다시 세우지 않아 재시작 뒤 또 솟지 않는다.
- 쓰레기통: 걸어만 둔 동안에는 클라에 보내지 않는다. 서버 `TrashCanKick`이 보이지 않는 캡슐을 굴리고 클라 `MovedProps`가 사본을 붙여 그린다. 멈추면 캡슐을 없앤다. 다른 플레이어에게는 원본이 그대로다.

## 3. 유니티와 다른 점
- 물 무늬·머리카락 그림은 올리지 않아 얇은 면과 가는 곡선(Beam)으로 대신했다. 물의 투명도(0.3, 핏물 0.12)는 사진을 보고 정했다. 유니티 화면과 나란히 비교하지 않았다.
- 떨어진 물방울이 바닥에서 튀는 것, 바닥에 남는 젖은 자국과 핏자국은 뺐다.
- 모든 변기에 늘 있는 맑은 물(`ToiletBowls`)은 옮기지 않았다. 정상 변기는 물이 없는 채로 보인다. 「남은 포팅 과제」에 더했다.
- 솟는 핏물은 기본 연기 그림을 써서 방울보다 안개에 가깝게 보인다.
- 플레이어와 거리가 아주 가까울 때 차는 방향은 카메라 대신 몸이 보는 쪽을 쓴다.
- 소리는 `inspect.H-4.kick` 키만 부른다. 물방울·솟음 소리는 유니티에 키가 없어 부르지 않는다.

## 4. Play에서 잰 것
| 볼 것 | 결과 |
|---|---|
| H-4: 등 돌리고 2초 → 돌아봄 | 등 돌린 동안 그대로, 돌아본 뒤 1초쯤 안에 걷어차여 약 20 stud 굴러감 |
| H-4: 6번 더 | 모두 복도 쪽(x 4~11, z 47~51)에 멈춤 |
| H-4: 걸지 않고 3.5초 봄 | 아무 일 없음 |
| H-4: 떨어진 자리 응시 | `inspect.H-4`로 잡힘. 원래 자리에서는 안 잡힘 |
| H-4: 재시작 · 새 밤 · 날아가는 중 거둠 | 떨어진 자리 그대로 · 원본이 제자리로 돌아오고 사본과 상자 없음 · 몸통과 상자 없음 |
| H-2: 앞에 섬 | 5초에 걸쳐 검붉어짐, 천장 얼룩과 방울 켜짐. 돌아서면 처음 물로, 다시 다가가도 변하지 않음 |
| T-1: 다가감 → 재시작 → 새 밤 | 한 번 솟음 · 다시 솟지 않고 그대로 · 사라짐 |
| T-1: 역보고와 지시(시험용으로 켬) | 구간 2로 쌓임 |

## 5. 안 본 것
- 재시작은 개발 명령 `restart`로 봤다(실제 붙잡힘은 아님).
- 사진 8장을 다 써서 쓰레기통 사진과 정상 상태 사진이 없다. 쓰레기통은 위치 값으로만 봤다.
- 사진은 모두 DevLight를 켠 것이다. 어두운 복도에서 물이 보이는지, 구간 1·4의 웅덩이 모습은 보지 않았다. 천장 얼룩은 값으로만 봤다.
- T4 조우를 실제로 겪어 역보고가 켜지는 흐름, 여러 명, 이상 보고 접수까지는 보지 않았다.
""")
s=rd("night/NIGHT_STATE.md"); crlf="\r\n" in s; s=s.replace("\r\n","\n")
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:50]); s=s.replace(a,b)
r("- [ ] PT5 ","- [x] PT5 ")
r("PT4 완료(v197) · PT5 |","PT4 완료(v197) · PT5 완료(v200) |")
r("| 출근 시선 · 저절로 열리는 문 | PT6 |","| 변기마다 늘 있는 맑은 물(`ToiletBowls.Awake`) | 단계 없음. `OddWater`의 물 면을 다시 쓰면 작은 일이다. 변기 목록은 유니티에서 뽑는다 |\n| 출근 시선 · 저절로 열리는 문 | PT6 |")
a="- PT4 | 점검 이상 H-1·C-2·S-2·T-3·L-2"; i=s.index(a); j=s.index("\n",i)+1
s=s[:j]+"- PT5 | 점검 이상 H-2·T-1·H-4 | 물·핏물·걷어차임, 정상, 재시작·새 밤, 역보고 | 새로 이식, 문제 없음(어두운 화면·여러 명은 안 봄)\n"+s[j:]
a="- **메인 v197(2026-12-31, PT4 뒤):**"; i=s.index(a); j=s.index("\n",i)+1
s=s[:j]+"- **메인 v200(2026-12-31, PT5 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 16종 실패 0(Core 207 → 209, Anomaly 97 → 123, 나머지는 v197과 같음), 서버·클라 콘솔 오류 0(에셋 불러오기 실패 메시지는 빼고 셈).\n"+s[j:]
r("## 인계 메모\n","""## 인계 메모
- **PT5(2026-12-31) → PT6:** 메인 v200으로 저장했다. 편집 모드이고 임시 인스턴스는 없다. 구조와 잰 값은 `night/notes/PT5.md`.
- PT5: `FaceLook`은 방향 벡터가 아니라 (yaw°, pitch°, 매번 다른 번호)이다. yaw 0 = −Z, −90 = +X.
- PT5: Play를 끄자마자 켜면 「Game Started」라고 답하고도 편집 모드로 남은 적이 있다. `get_studio_state`로 확인한다.
- PT5 → PT11: 변기 핏물·머리카락은 클라 `OddWater`가 그린다. 맑은 물은 아직 없다.
- **사람 확인(PT5):** 어두운 복도에서 식수대 물이 보이는지, 걷어차인 쓰레기통이 굴러가는 모습, 솟는 핏물이 자연스러운지.
""")
r("\n## 결정 기록\n","""- **PT5(2026-12-31):** 이상인 식수대에 물이 고여 다가서면 검붉게 변하고, 이상인 변기에는 핏물과 머리카락이 있고, 이상인 복도 쓰레기통은 다가가 보면 걷어차여 굴러감(클라 `OddWater`, 서버 `TrashCanKick`).
  - 확인: 정상·이상, 재시작(개발 명령), 새 밤, 떨어진 자리 응시를 Play에서 봄. rbx_check 실패 0/경고 2 · RunAllTests 16종 실패 0. 쓰레기통 사진과 정상 사진은 없음(값으로만 확인).
  - 저장: 메인 v200. 물 무늬·머리카락 그림, 바닥에 튀는 물과 자국, 변기의 맑은 물은 뺌.

## 결정 기록
- **PT5:** 직전 저장은 v197인데 이번 저장이 v200이다. v198·v199는 이 실행이 만들지 않았고 무엇인지 확인하지 않았다.
- **PT5:** 유니티의 물·머리카락 그림을 올리지 않고 얇은 면과 Beam으로 대신했다. 투명도는 사진으로 정했다.
- **PT5:** 유니티 쪽 `nightduty_rbx_anomaly.cs`와 `README_tools.md`를 고쳤다(야간 커밋에는 들어가지 않는다). 임시 스크립트 `night/pt5_*.py`가 남아 있다(삭제 금지라 지우지 않음).
""")
r("\n## 인스턴스 변경\n","""- PT5 night/shots/PT5_1_fountain_water.jpg — 복도 식수대 이상, 구간 3: 바닥과 물받이에 어두운 물(DevLight 켬)
- PT5 night/shots/PT5_2_fountain_red.jpg — 같은 식수대에 다가선 뒤: 검붉게 변함(DevLight 켬)
- PT5 night/shots/PT5_3_toilet_hair.jpg — 화장실 변기 이상: 핏물과 머리카락(DevLight 켬)
- PT5 night/shots/PT5_4_toilet_gush.jpg — 변기에서 핏물이 솟는 순간(DevLight 켬, 촬영용으로 파티클을 느리게 함)

## 인스턴스 변경
""")
wr("night/NIGHT_STATE.md",s.replace("\n","\r\n") if crlf else s)
sub("docs/로블록스_맵포팅_변경기록.md",[
("→ 다음은 PT5 점검 이상 연출 ③.","→ PT5 점검 이상 연출 ③ [켬](**완료 v200**, `night/notes/PT5.md`) → 다음은 PT6 출근 시선과 저절로 열리는 문."),
("- **메인 마지막 저장:** 플레이스 **v197** (","- **메인 마지막 저장:** 플레이스 **v200** (2026-12-31 야간 PT5: 점검 이상 [켬] 식수대 물·변기 핏물·쓰레기통. 편집 rbx_check 실패 0/경고 2 · RunAllTests 16종 실패 0. v198·v199는 야간 실행이 만든 것이 아니고 내용은 확인하지 않음. 되돌릴 버전 v197). 이전 v197 ("),
("없음(2026-12-31 v197 저장 기준)","없음(2026-12-31 v200 저장 기준)"),
])
p="docs/변경기록_로그_2026-12_P3.md"; s=rd(p); nl="\r\n" if "\r\n" in s else "\n"
if not s.endswith("\n"): s+=nl
s+=nl.join(["- 야간 PT5(2026-12-31): 원인 — [켬] 점검 세 개(H-2 식수대·T-1 변기·H-4 쓰레기통)가 이상이어도 화면에 변화가 없었음.",
"- 조치 — 클라 `OddWater`(물·핏물·머리카락), 서버 `TrashCanKick`·`Core/AnomalyWaters`·`Core/KickAim`, `MovedProps`에 굴러가는 사본, `AnomalyData.Waters`·`Kick`(유니티에서 뽑음), `AnomalyTests` 97 → 123개. 변기의 맑은 물과 튀는 물·자국은 뺌.",
"- 저장: 메인 v200(편집 rbx_check 실패 0/경고 2, RunAllTests 16종 실패 0). 자세한 것은 `night/notes/PT5.md`.",""])
wr(p,s)
