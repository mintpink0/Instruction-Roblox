import io,re
B='G:/Instruction-Roblox/Instruction-Roblox/'
def ed(p,prs):
    s=io.open(p,encoding='utf-8',newline='').read(); cr='\r\n' in s
    s=s.replace('\r\n','\n')
    for a,b in prs:
        assert s.count(a)==1,(p,a,s.count(a)); s=s.replace(a,b)
    io.open(p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if cr else s)
N=B+'night/NIGHT_STATE.md'
ed(N,[
('- [ ] PT3 ','- [x] PT3 '),
('- 맵 조명 2부 — 1부','- PT3 — 소리로만 알 수 있는 점검(H-3 알림종·H-5 스피커·S-3 개수대)과 CCTV로만 알 수 있는 점검(K-1). 이상으로 뽑혀도 플레이어가 구별할 방법이 없다. 소리 에셋 업로드와 CCTV 결정이 필요하다. 권하는 답: 소리와 CCTV가 들어올 때까지 이 넷은 이상으로 뽑지 않게 한다(편성을 바꾸는 일이라 실행하지 않음).\n- 맵 조명 2부 — 1부'),
('| 점검 이상 연출 | PT3 · PT4 · PT5 |','| 점검 이상 연출 | PT3 완료(v196) · PT4 · PT5 |\n| 점검 이상 연출 — 맡은 단계가 없는 11개(C-3·C-4·C-5·H-6·S-4·S-5·S-6·T-5·L-5·K-2·K-3) | 단계 없음. 바탕은 PT3 것을 쓴다. 표는 `night/notes/PT3.md` 1절. 둘로 나누면 알맞다 |'),
('\n## 기준선\n','- PT3 | 점검 이상 S-1·C-1·L-1 | 정상·이상, 구간 1과 4, 새 밤·재시작·새 회차, 옮긴 자리에서 보고, 안 볼 때 옮기기 | 새로 이식, 문제 없음(여러 명·스트리밍은 안 봄)\n\n## 기준선\n'),
('\n## 인계 메모\n','''\n## 인계 메모
- **PT3(2026-12-31) → PT4·PT5:** 메인 v196으로 저장했다. 편집 모드이고 임시 인스턴스는 없다. 항목 표와 잰 값은 `night/notes/PT3.md`.
- PT3 → PT4·PT5: 새 항목은 서버 `InspectionAnomalyService`의 `onPlan`·`build`에 더한다. 지금은 `AnomalyData.Items`에 있는 항목만 세운다. 수치는 `nightduty_rbx_anomaly.cs`에 더해 다시 뽑는다(빛 세기·깜빡임·번짐은 아직 안 뽑음).
- PT3 → PT4: `InspectionAnomalies.cs`는 1,899줄이다. 빛은 442~477·602~627·899~1022행. 후광 링은 DT가 켜고 끈다(`HaloRing`, 값은 재지 않음).
- PT3 → PT5: T4 역보고 때 변기 머리카락은 `Update`의 265~276행이다. 편성이 아니라 `IsReverse`·`IsIssued`로 켜진다.
- PT3: 시험 때 `PivotTo` 직후의 `CameraOf`는 옛 자리일 수 있다. 1초 기다린 뒤 `FaceLook`을 준다. 1일차는 태블릿이 펼쳐져 응시가 잡히지 않는다.
'''),
('\n## 결정 기록\n','''- **PT3(2026-12-31):** 이상으로 뽑힌 인체 모형·교실 화분·도서관 의자가 그 플레이어의 화면에서 옮겨져 있음(`InspectionAnomalyService`, 클라 `MovedProps`). 점검 자리도 소품을 따라감. 새 밤에 되돌리고 재시작에서는 그대로.
  - 확인: 항목마다 정상·이상 사진, 새 밤 80번, 재시작, 새 회차, 옮긴 자리에서 이상 보고를 Play에서 봄. rbx_check 실패 0/경고 2 · RunAllTests 16종 실패 0. 여러 명과 실제 키(Z·X)는 보지 않음.
  - 저장: 메인 v196. 나머지 점검 11개는 아직 화면에 변화가 없음(「남은 포팅 과제」).

## 결정 기록
- **PT3:** 옮길 자리는 유니티 씬에서 미리 계산해 `Core/AnomalyData`로 뽑았다(`nightduty_rbx_anomaly.cs`, `README_tools.md`에 1줄. 야간 커밋에는 들어가지 않는다). 벽 화분은 가까운 벽부터 보게 정렬했다.
- **PT3:** 임시 스크립트 `night/pt3_edit.py`·`pt3_edit2.py`·`pt3_docs.py`가 남아 있다(삭제 금지라 지우지 않음).
'''),
('\n## 인스턴스 변경\n','''- PT3 night/shots/PT3_1_plant_normal.jpg — 교실 화분 정상(창가 구석 바닥, DevLight 켬)
- PT3 night/shots/PT3_2_plant_ceiling.jpg — 화분 이상: 천장에 거꾸로 매달림(같은 자리에서, DevLight 켬)
- PT3 night/shots/PT3_3_torso_normal.jpg — 과학실 인체 모형 정상(DevLight 켬)
- PT3 night/shots/PT3_4_torso_band4.jpg — 인체 모형 이상, 구간 4: 등을 돌림(DevLight 켬)
- PT3 night/shots/PT3_5_chair_normal.jpg — 도서관 의자 정상(왼쪽 안쪽 책상 옆, DevLight 켬)
- PT3 night/shots/PT3_6_chair_moved.jpg — 의자 이상: 책장 옆 바닥으로 옮겨짐(DevLight 켬)

## 인스턴스 변경
'''),
])
s=io.open(N,encoding='utf-8',newline='').read()
a='**메인 v195(2026-12-31, PT2 뒤):**'; i=s.index(a); j=s.index('\n',i)
nl='\r\n' if '\r\n' in s else '\n'
s=s[:j+1]+'- **메인 v196(2026-12-31, PT3 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 16종 실패 0(Core 203 → 205, 새 Anomaly 40, 나머지는 v195와 같음), 서버·클라 콘솔 오류 0.'+nl+s[j+1:]
io.open(N,'w',encoding='utf-8',newline='').write(s)
D=B+'docs/로블록스_맵포팅_변경기록.md'
ed(D,[('플레이스 **v195** (2026-12-31 야간 PT2','플레이스 **v196** (2026-12-31 야간 PT3: 점검 이상 [옮김] 인체 모형·교실 화분·도서관 의자. 편집 rbx_check 실패 0/경고 2 · RunAllTests 16종 실패 0. 되돌릴 버전 v195). 이전 v195 (2026-12-31 야간 PT2'),
('없음(2026-12-31 v195 저장 기준)','없음(2026-12-31 v196 저장 기준)')])
s=io.open(D,encoding='utf-8').read(); k=[l for l in s.split('\n') if l.startswith('- **다음 야간 실행(2026-12-30')][0]; print(k[-700:])
L=B+'docs/변경기록_로그_2026-12_P3.md'
s=io.open(L,encoding='utf-8',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'
if not s.endswith('\n'): s+=nl
s+=nl.join(['- 야간 PT3(2026-12-31): 원인 — 점검 항목이 이상이어도 화면에 변화가 없어 플레이어가 구별할 수 없었음.',
'- 조치 — 서버 `InspectionAnomalyService`·`Core/AnomalyPlaces`, 유니티에서 뽑은 `Core/AnomalyData`, 클라 `MovedProps`, `SensorService.SetHidden`·`Sees`, `AnomalyTests` 40개. 인체 모형·교실 화분·도서관 의자만 했고 나머지는 PT4·PT5와 「남은 포팅 과제」.',
'- 저장: 메인 v196(편집 rbx_check 실패 0/경고 2, RunAllTests 16종 실패 0). 자세한 것은 `night/notes/PT3.md`.'])+nl
io.open(L,'w',encoding='utf-8',newline='').write(s)
T='G:/NCAI_BrokenCompass/horror house/Builds/RobloxTest/tools/README_tools.md'
s=io.open(T,encoding='utf-8',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'
if not s.endswith('\n'): s+=nl
s+='- nightduty_rbx_anomaly.cs : 점검 이상 [옮김](S-1·C-1·L-1)의 옮길 자리와 회전 덤프(eval_file, 읽기 전용, PlayScene이 열려 있어야 함, 제한 시간 60000) → export/AnomalyData.luau(Roblox `src/server/Core/`로 복사). (12-31 야간 PT3)'+nl
io.open(T,'w',encoding='utf-8',newline='').write(s)
S=r'C:\Users\이성현\.claude\projects\G--Instruction-Roblox-Instruction-Roblox\07f74833-564f-47dd-ba64-864009aa465f\tool-results\mcp-Roblox_Studio-blob-'
rows=[('PT3_1_plant_normal','1798657711954-rvznzn'),('PT3_2_plant_ceiling','1798657716357-2phohj'),('PT3_3_torso_normal','1798657725354-sy0uez'),('PT3_4_torso_band4','1798657729754-85flzr'),('PT3_5_chair_normal','1798657733955-e3tpmr'),('PT3_6_chair_moved','1798657738155-431b9p')]
io.open(B+'night/shots/COPY.txt','w',encoding='utf-8',newline='\n').write(''.join(a+'.jpg|'+S+b+'.jpg\n' for a,b in rows))
io.open(B+'night/COMMIT_MSG.txt','w',encoding='utf-8',newline='\n').write('''[야간 PT3] 이상인 인체 모형·화분·의자가 옮겨져 보이게 함

- 서버: InspectionAnomalyService, Core/AnomalyPlaces·AnomalyData(생성), SensorService·InspectionSensor
- 클라: MovedProps
- 테스트: AnomalyTests 40개, RunAllTests·RbxCheck에 등록
''')
