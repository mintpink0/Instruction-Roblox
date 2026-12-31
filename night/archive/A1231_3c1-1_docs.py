import io
def rd(p): return io.open(p,encoding='utf-8',newline='').read()
def wr(p,s): io.open(p,'w',encoding='utf-8',newline='').write(s)
def edit(p,reps):
    s=rd(p); nl='\r\n' if '\r\n' in s else '\n'; s=s.replace('\r\n','\n')
    for a,b in reps:
        assert s.count(a)==1,(p,s.count(a),a); s=s.replace(a,b)
    wr(p,s.replace('\n',nl))
I='A1231_3c1-1'
wr('night/notes/A1231_3c1-1.md','''# A1231_3c1-1 점검 이상 [옮김] 떨어짐·쓰러짐·돌아앉음 6개 (2026-12-31, 메인 v207)

## 1. 무엇을 옮겼나
| 항목 | 이상 모습 | 자리 정하기 |
|---|---|---|
| C-4 교실 시계 | 벽 아래 바닥에 누움 | 한 자리(구간 무관) |
| T-5 화장실 수건 | 벽 아래 바닥에 누움 | 한 자리(구간 무관) |
| L-5 도서관 쓰레기통 | 누워 있던 것이 섬 | 한 자리(구간 무관) |
| K-3 경비실 화분 | 쓰러짐 | 트인 쪽 2곳 중 그날 하나(유니티 레이캐스트로 뽑음) |
| C-5 교사 의자 | 돌아앉음 | 구간 1과 2~4의 각도가 다름 |
| K-2 접이식 의자 | 둘 중 그날 하나가 돌아앉음 | 구간 1과 2~4의 각도가 다름. 점검 기준점은 그대로 |

- 자료는 `nightduty_rbx_anomaly.cs`가 뽑은 `Core/AnomalyData`의 `Place`·`Falls`·`Chairs`·`Turn`. 기존 항목의 자료는 바뀌지 않았다(diff로 확인, 더해진 줄만 있음).
- 시계는 맵에서 메시 2개라, 가운데가 0.3 stud 안인 같은 이름의 메시를 함께 옮긴다.
- 클라는 그대로다(`MovedProps`가 목록대로 세움). 점검 ID와 이상 여부는 보내지 않는다.

## 2. Play에서 잰 것
| 볼 것 | 결과 |
|---|---|
| 바닥 높이 5.36에서 소품 상자의 밑 | 수건 5.37 · 화분 5.37 · 교사 의자 5.35 · 쓰레기통 5.26(원래 누운 높이가 바닥보다 조금 낮고, 유니티 코드가 그 높이에 세움) · 시계 5.60(아래 3절). 화분은 두 쪽 중 하나만 화면에서 쟀고, 다른 쪽은 테스트로 셈함 |
| 응시(구간 1과 4) | 6개 모두 새 자리에서 잡힘(K-2는 원래 상자). 시계·수건의 원래 자리에서는 잡히지 않음 |
| 붙잡힘 → 재시작 | 기준점 자리 같음, 클라의 소품 7개(메시)도 같은 자리 |
| 새 밤 | 이번 6개의 이상은 걷힘. 클라의 원본은 바로 다음 밤에 이상으로 뽑힌 의자 말고는 모두 다시 보임 |
| 2~5일차 새 밤 150번 | 이상으로 뽑힌 횟수: C-4 24 · C-5 24 · L-5 4 · K-2 2 · T-5 1 · K-3 1 |
| 늦은 L-5·T-5 | 지시 전, 가까이서 볼 때, 가까이서 돌아섰을 때는 그대로. 4.5 m와 5.2 m 떨어져 안 볼 때 바뀜. 편성과 「지시됨」은 시험용으로 바꿔 넣음 |
| 콘솔 | 검사용 새 Play에서 서버·클라 오류 0 |

## 3. 알아 둘 것
- 시계는 벽에 기대 둔 작은 칠판(`BlackboardSmall`)의 아래 턱 위에 떨어져 일부가 칠판에 파묻힌다. 유니티 레이캐스트도 같은 칠판에 닿아 그 높이에 놓는다. 옆에서 보면 시계인 것을 알 수 있다(사진 6).
- K-2 왼쪽 의자가 돌면 다리 하나가 옆의 책 위에 걸친다. 자리는 유니티 값이다.
- 보고(정상·이상 고르기)까지는 하지 않았다. 여러 명, 실제 키, 게임 조명(DevLight 끔)에서의 모습은 안 봤다.
- 일회용 편집 스크립트 `night/notes/A1231_3c1-1_edit.py`·`_edit2.py`와 `night/archive/A1231_3c1-1_docs.py`가 남아 있다(삭제 금지라 지우지 않음).
''')
s=rd('night/NIGHT_STATE.md'); nl='\r\n' if '\r\n' in s else '\n'; s=s.replace('\r\n','\n')
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r('- [ ] A1231_3c1-1 ','- [x] A1231_3c1-1 ')
r('| A1231_3c1-1(C-4·T-5·L-5·K-3·C-5·K-2) · A1231_3c1-2','| A1231_3c1-1(C-4·T-5·L-5·K-3·C-5·K-2) 완료(v207) · A1231_3c1-2')
r('\n## 기준선\n','- A1231_3c1-1 | 점검 이상 C-4·T-5·L-5·K-3·C-5·K-2 | 정상·이상, 구간 1과 4, 새 자리 응시, 재시작·새 밤, 늦은 L-5·T-5 | 새로 이식, 문제 없음(시계가 기대 둔 칠판에 일부 파묻힘, 유니티도 같은 자리. 보고·여러 명·게임 조명은 안 봄)\n\n## 기준선\n')
r('- 저장하는 단계는 끝에 새 버전','- **메인 v207(2026-12-31, A1231_3c1-1 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 21종 실패 0(Anomaly 155, 나머지는 v206 기준선에 적힌 값과 같음), 서버·클라 콘솔 오류 0.\n- 저장하는 단계는 끝에 새 버전')
r('## 인계 메모\n','''## 인계 메모
- **A1231_3c1-1 → A1231_3c1-2:** 메인 v207, 편집 모드. 새 [옮김]은 `nightduty_rbx_anomaly.cs`의 「C-4·T-5 떨어짐」 블록에 더하면 된다(`Settled`·`BoundsAt`·`TurnRow` 도우미). 소품은 `RuntimeInspectTargets.Prop(id, 번호)`로 찾는다.
- A1231_3c1-1: 서버 look은 이제 `moved`(옮길 메시들)와 `move`(왼쪽에서 곱할 CFrame)이다. `to`는 블라인드와 쓰레기통만 쓴다. 숨기기만 하는 소품(C-3·S-6의 두 번째 지도)은 클라 `props`에 `to` 없이 보내면 `MovedProps`가 숨기기만 한다(코드로만 봄).
- A1231_3c1-1: `AnomalyData.Items`에 넣은 항목은 `findProps`가 찾고 `AnomalyPlaces:Pick`이 자리를 준다. `Pick`은 모르는 모양이면 화분으로 넘어가 오류가 난다.
- A1231_3c1-1: 밤을 여러 번 여는 시험 뒤에는 `get_console_output`이 매우 길다. 오류는 `LogService:GetLogHistory()`에서 `MessageError`만 센다.
- **사람 확인(A1231_3c1-1):** 어두운 교실에서 떨어진 시계를 알아볼 만한지(칠판에 일부 가려짐).
''')
r('(지난 결과는 모두 보관본에 있다)\n','''(지난 결과는 모두 보관본에 있다)
- **A1231_3c1-1:** 점검 이상 6개(C-4·T-5·L-5·K-3·C-5·K-2)가 화면에 보이고, 기준점이 유니티처럼 따라간다(K-2는 그대로).
  - rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0(Anomaly 155) · 콘솔 오류 0.
  - 메인 v207 저장. `night/notes/A1231_3c1-1.md`.
''')
r('## 결정 기록\n','''## 결정 기록
- **A1231_3c1-1:** 떨어진 시계가 기대 둔 칠판에 일부 파묻히지만, 유니티의 자리와 같아 옮기지 않았다.
- **A1231_3c1-1:** 유니티 쪽 `nightduty_rbx_anomaly.cs`·`README_tools.md`·`export/AnomalyData.luau`를 고쳤다(야간 커밋에는 들어가지 않는다). 일회용 스크립트 3개가 `night/notes`와 `night/archive`에 남아 있다(삭제 금지라 지우지 않음).
''')
B=r'C:\Users\이성현\.claude\projects\G--Instruction-Roblox-Instruction-Roblox\fe649032-fab1-4de7-bfdb-cfa80b29fd52\tool-results\mcp-Roblox_Studio-blob-'
shots=[(6,'classroom_clock_chair_odd','1798713504632-hlgq5n','교실: 시계가 칠판 아래 바닥에 떨어지고 교사 의자가 돌아앉음'),
(7,'classroom_chair_normal','1798713508139-01a7iw','같은 구도의 정상(교사 의자 원래 방향, 바닥에 시계 없음)'),
(8,'clock_normal','1798713512716-8kvt0a','시계가 벽에 걸린 정상'),
(9,'towel_normal','1798713517283-ao6hor','화장실 칸 수건이 걸린 정상'),
(2,'towel_fallen','1798713479801-fl2tzh','수건이 바닥에 떨어짐'),
(10,'library_can_normal','1798713521817-spskmq','도서관 쓰레기통이 누운 정상'),
(3,'library_can_standing','1798713484334-8matfd','쓰레기통이 섬'),
(11,'plant_normal','1798713526333-8fwefo','경비실 화분 정상'),
(4,'plant_fallen','1798713488894-x7bj8z','화분이 쓰러짐'),
(12,'folding_chairs_normal','1798713530818-1z7t2x','경비실 접이식 의자 둘 정상'),
(5,'folding_chair_turned','1798713493425-qv2yd6','왼쪽 의자가 돌아앉음(구간 1)')]
lines='\n'.join(f'- {I} night/shots/{I}_{n}_{d}.jpg — {t}(DevLight 켬)' for n,d,_,t in shots)
i=s.index('\n## 인스턴스 변경')
s=s[:i].rstrip('\n')+'\n'+lines+'\n'+s[i:]
wr('night/NIGHT_STATE.md',s.replace('\n',nl))
wr('night/shots/COPY.txt','\n'.join(f'{I}_{n}_{d}.jpg|{B}{f}.jpg' for n,d,f,_ in shots)+'\n')
p='docs/변경기록_로그_2026-12_P3.md'; t=rd(p); nl2='\r\n' if '\r\n' in t else '\n'
t=t.rstrip('\r\n')+nl2+nl2.join(['- 야간 A1231_3c1-1(2026-12-31): 점검 이상 [옮김] 6개(C-4 시계·T-5 수건·L-5 쓰레기통·K-3 화분·C-5 교사 의자·K-2 접이식 의자)가 이상이어도 화면에 변화가 없었음.',
'- 조치: 유니티에서 옮길 자리를 뽑아 `AnomalyData`에 더하고, 서버가 메시 여러 개인 소품(시계)과 기준점이 제자리인 소품(K-2)도 옮기게 함. `AnomalyTests` 155.',
'- 메인 v207 저장. rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0. 자세한 것은 `night/notes/A1231_3c1-1.md`.'])+nl2
wr(p,t)
edit('docs/로블록스_맵포팅_변경기록.md',[
('깨져 보이는 것은 위층 카드 서랍장 1종) → 다음은','깨져 보이는 것은 위층 카드 서랍장 1종) → A1231_3c1-1 점검 이상 연출 ④ [옮김] 6개(**완료 v207**, `night/notes/A1231_3c1-1.md`) → 다음은 A1231_3c1-2 점검 이상 연출 ⑤,'),
('- **메인 마지막 저장:** 플레이스 **v206** (','- **메인 마지막 저장:** 플레이스 **v207** (2026-12-31 야간 A1231_3c1-1: 점검 이상 [옮김] 시계·수건·쓰레기통·화분·의자 2종. 편집 rbx_check 실패 0/경고 2 · RunAllTests 21종 실패 0. 되돌릴 버전 v206). 이전 v206 ('),
('없음(2026-12-31 v206 저장 기준)','없음(2026-12-31 v207 저장 기준)'),
('**야간 실행의 다음 단계: 「남은 포팅 과제」에서 PLAN이 고름**','**야간 실행의 다음 단계: A1231_3c1-2**')])
edit('G:/NCAI_BrokenCompass/horror house/Builds/RobloxTest/tools/README_tools.md',[('점검 이상 [옮김](S-1·C-1·L-1)의 옮길 자리와 회전,','점검 이상 [옮김](S-1·C-1·L-1, 12-31 A1231_3c1-1에서 C-4·T-5·L-5·K-3·C-5·K-2)의 옮길 자리와 회전,')])
wr('night/COMMIT_MSG.txt','''[야간 A1231_3c1-1] 점검 이상 6개(시계·수건·쓰레기통·화분·의자 2종)가 화면에서 옮겨지게 함

- src/server: Core/AnomalyData(생성)·Core/AnomalyPlaces·Services/InspectionAnomalyService
- src/tests/AnomalyTests
- docs 변경기록 2개, night 상태·노트·스크린샷
''')
