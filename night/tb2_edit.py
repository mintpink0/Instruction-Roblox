# TB2 문서 갱신에 쓴 임시 스크립트(다시 돌릴 필요 없음)
def edit(p,reps):
    s=open(p,encoding='utf-8',newline='').read()
    nl='\r\n' if '\r\n' in s else '\n'
    s=s.replace('\r\n','\n')
    for a,b in reps:
        assert s.count(a)==1,(s.count(a),a)
        s=s.replace(a,b)
    open(p,'w',encoding='utf-8',newline='').write(s.replace('\n',nl))
edit('night/NIGHT_STATE.md',[
('- [ ] TB2 ','- [x] TB2 '),
('- 저장하는 단계는 끝에 새 버전 한 줄을','''- **메인 v187(2026-12-30, TB2 뒤):** 편집 rbx_check 실패 0/경고 2 · Play `RunAllTests` 13종 실패 0(새 Tablet 35, Core 195: 새 Core 모듈의 순수성 검사 +2, 나머지는 v185와 같음), 서버·클라 콘솔 오류 0. 첫 Play에서 DirectionFx 1건이 실패했고(이름은 못 봄) 새 Play에서는 실패 0, 이어서 20번 더 돌려도 0.
- 저장하는 단계는 끝에 새 버전 한 줄을'''),
('- **TB1(2026-12-30) → TB2~TB6:**','''- **TB2(2026-12-30) → TB3:** 클라는 `NightHud` "tablet"으로 목록 전체를 최신순으로 받는다: `{n = 일련번호, t = 받은 분, lines = {{text, done}}}`. `done`인 줄에 취소선을 긋고 줄마다 글자를 이스케이프한다. 수칙 본문은 지금처럼 "rules"로 온다.
- TB2 → TB5: 처음 보는 `n`만 새 문자다. 본문만 고치면 `n`이 같고, 새 밤에도 `n`은 되감기지 않는다. 역설 문자는 `ParadoxEnded` 0.45초 뒤에 목록에서 빠진다. 지지직을 시작하라는 신호는 아직 보내지 않는다.
- TB2 → TB4~TB6·B4v: 서버 목록은 `NightService.TabletOf(player):View()`. 정시는 `minute 59`를 보내고 기다리면 온다(`minute 60`으로 건너뛰면 유니티처럼 울리지 않음).
- TB2 → TB6: 없앨 것은 `TabletMessages:LogLines`, `NightService`의 "log" 전송과 `pushOrders`, `InspectionController`의 임시 목록. 편집 모드이고 임시 인스턴스는 없다.
- **TB1(2026-12-30) → TB2~TB6:**'''),
('\n## 결정 기록\n','''- **TB2(2026-12-30):** 문자함 `Core/TabletMessages`를 만들고 `NightService`가 `entry.log` 대신 써서 `NightHud` "tablet"으로 보냄. 정시 알림(`NightClockTracker`)을 처음 연결함. 임시 목록은 같은 문자함에서 그림.
  - 확인: 1·2·4일차에 지시·보고·근무 지시·역설·정시·재시작·새 밤을 돌려 클라 목록이 서버와 같음(19번 중 1번 다름 → 30초 동안 42번 다시 비교하니 1번 어긋났다가 바로 같아져, 전송 도중에 읽은 것으로 봄). rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0(첫 Play의 DirectionFx 1건은 기준선 참고).
  - 저장: 메인 v187.

## 결정 기록
- **TB2:** 임시 목록의 문자 칸도 새 문자함을 따른다: 완료 답장 줄 대신 지시 줄에 취소선이 그어지고 정시 알림이 함께 보인다. 옛 목록을 따로 유지하지 않았다.
- **TB2:** 취소선은 `<s>` 글자가 아니라 줄마다 `done`으로 보낸다. 확인용으로 `NightService.TabletOf`를 더했다.
- **TB2:** `git log`를 한 번 불렀다가 권한에 막혔다(금지된 명령, 실행되지 않음). 임시 스크립트 `night/tb2_edit.py`가 남아 있다(삭제 금지라 지우지 않음).
'''),
])
edit('docs/로블록스_맵포팅_변경기록.md',[
('`night/notes/TB1.md`) → TB2~TB6 →','`night/notes/TB1.md`) → TB2 문자함(**완료 v187**) → TB3~TB6 →'),
('플레이스 **v186** (2026-12-30 야간 TB1:','플레이스 **v187** (2026-12-30 야간 TB2: 태블릿 문자함(서버)과 정시 알림. 편집 rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0. 되돌릴 버전 v186). 이전 v186 (2026-12-30 야간 TB1:'),
('RunAllTests 12종 실패 0. 되돌릴 버전 v185)','RunAllTests 12종 실패 0)'),
('없음(2026-12-30 v186 저장 기준)','없음(2026-12-30 v187 저장 기준)'),
])
p='docs/변경기록_로그_2026-12_P3.md'
s=open(p,encoding='utf-8',newline='').read()
nl='\r\n' if '\r\n' in s else '\n'
t='''- 야간 TB2(2026-12-30): 받은 문자가 임시 목록(`entry.log`)뿐이라 받은 시각·취소선·정시 알림이 없었음.
- 조치: `Core/TabletMessages`(유니티 `TabletMessageList` + `TabletBridge`의 문자 처리)를 만들어 `NightHud` "tablet"으로 보내고, `NightClockTracker`로 정시 알림을 연결. `TabletTests` 35건 추가.
- 저장: 메인 v187. 편집 rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0.
'''.replace('\n',nl)
open(p,'w',encoding='utf-8',newline='').write(s+('' if s.endswith('\n') else nl)+t)
open('night/COMMIT_MSG.txt','w',encoding='utf-8',newline='\n').write('''[야간 TB2] 태블릿 문자함을 서버에 만들고 정시 알림을 연결 (메인 v187)

src/server/Core/TabletMessages.luau(새 파일), Services/NightService.luau: 문자함과 정시 알림, NightHud "tablet" 전송
src/client/Controllers/InspectionController.luau: 임시 목록에 취소선 표시
src/tests/TabletTests.luau(새 파일), RunAllTests.luau: 테스트 35건

Co-Authored-By: Claude Code <noreply@anthropic.com>
''')
