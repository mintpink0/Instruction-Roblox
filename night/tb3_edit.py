import io
def edit(p,reps,append=None):
    s=io.open(p,encoding='utf-8',newline='').read()
    crlf='\r\n' in s
    s=s.replace('\r\n','\n')
    for a,b in reps:
        assert s.count(a)==1,(p,s.count(a),a)
        s=s.replace(a,b)
    if append: s=s.rstrip('\n')+'\n'+append
    if crlf: s=s.replace('\n','\r\n')
    io.open(p,'w',encoding='utf-8',newline='').write(s)
edit('night/NIGHT_STATE.md',[
('- [ ] TB3 손에','- [x] TB3 손에'),
('- 저장하는 단계는 끝에 새 버전','''- **메인 v188(2026-12-30, TB3 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 13종 실패 0(개수는 v187과 같음), 서버·클라 콘솔 오류 0.
- 저장하는 단계는 끝에 새 버전'''),
('- **TB2(2026-12-30) → TB3:**','''- **TB3(2026-12-30) → TB4:** 화면은 클라 `TabletController`. `SetTab`·`SwitchTab`·`ScrollBy(줄)`가 있으니 키만 잇는다. 자세는 `update`의 `held`(줄이기 전 stud) → 시야각 보정 → `VIEW_SCALE` 순서다. 확대 목표도 같은 순서로 넣고 `fitCanvas`에 그때의 거리를 넘긴다. 값은 `night/notes/TB3.md`.
- TB3 → TB4: 숨었다 나타나면(놀람·계약서·붙잡힘 뒤) 수칙 탭 맨 위로 돌아간다. 확대도 그때 풀어야 한다. 태블릿이 보이는 조건은 `wantShown`.
- TB3 → TB5: 안 읽은 점과 「메시지」 강조는 `render`의 탭 줄에, 알람 글은 `TabletData.Layout.Alarm`으로 더한다(아직 만들지 않음). 떨림은 `offset`·`offsetShift`에 더한다.
- TB3 → TB6: `NightHud` "night" {day, minute, live}가 새로 생겼다. 임시 목록을 없애도 "rules"·"tablet"·"night"는 태블릿이 쓴다.
- TB3: 임시 LocalScript에서 `ContractController.Open`을 부른 뒤 닫지 않으면 `DocumentOpen`이 남아 태블릿이 계속 숨는다. 편집 모드이고 임시 인스턴스는 없다.
- **TB2(2026-12-30) → TB3:**'''),
('\n## 결정 기록\n','''- **TB3(2026-12-30):** 밤 동안 손에 태블릿을 들고(`TabletController`), 수칙·메시지 탭을 유니티 자리·크기·서식으로 그림. 시계와 일차는 서버가 `NightHud` "night"으로 보냄.
  - 확인: 1~5일차에 태블릿 1개, 놀람·계약서·붙잡힘·밤 종료 때 숨고 재시작·새 밤에 다시 1개. 한글 깨짐 없음, 긴 수칙 줄바꿈과 스크롤(5일차) 정상, 벽 앞 13곳에서 가려진 곳 0. rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0.
  - 저장: 메인 v188.

## 결정 기록
- **TB3:** 줄바꿈은 띄어쓰기에서 한다(유니티 TMP는 한글 글자 사이에서도 끊음). Roblox 글상자로는 같은 방식이 되지 않았다. 그래서 줄 수가 유니티보다 조금 많을 수 있다.
- **TB3:** 태블릿을 카메라 쪽으로 0.4배로 줄여 들어 벽에 묻히지 않게 했다. 화면에 보이는 크기는 유니티 계산과 같다. 몸체는 검은 상자이고 유니티의 최소 밝기(0.12)는 옮기지 않았다.
- **TB3:** 유니티는 조우가 끝내 오지 않으면 관련 수칙을 태블릿에서 거둔다(`VoidEncounterRules`). Roblox 서버에는 이 처리가 없다(`src/server`에서 찾지 못함). 이번 단계 밖이라 만들지 않았다.
- **TB3:** 붙잡힘 연출이 Roblox에 없어, 붙잡힌 순간부터 재시작까지 숨긴다.
- **TB3:** 임시 스크립트 `night/tb3_edit.py`가 남아 있다(삭제 금지라 지우지 않음).
'''),
('\n## 인스턴스 변경\n','''- TB3 night/shots/TB3_4_messages_hall.jpg — 복도에서 손전등을 켜고 본 메시지 탭(2일차, DevLight 끔). 오른쪽은 TB6에서 없앨 임시 목록
- TB3 night/shots/TB3_5_rules_scroll.jpg — 5일차 수칙 탭을 2줄 굴린 모습과 스크롤바(DevLight 끔)

## 인스턴스 변경
'''),
])
edit('docs/변경기록_로그_2026-12_P3.md',[],'''- 야간 TB3(2026-12-30): 서버가 보내는 문자함과 수칙을 보여 줄 태블릿 화면이 없었음(오른쪽 임시 목록뿐).
- 조치: 클라 `TabletController`(든 자세·흔들림·수칙/메시지 탭·스크롤바)를 추가하고, `NightService`가 `NightHud` "night"으로 일차·시계·표시 여부를 보냄. 시야각 차이와 벽 묻힘은 자리와 크기를 함께 줄여 맞춤(`night/notes/TB3.md`).
- 저장: 메인 v188. 편집 rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0.
''')
edit('docs/로블록스_맵포팅_변경기록.md',[
('TB2 문자함(**완료 v187**) → TB3~TB6','TB2 문자함(**완료 v187**) → TB3 손에 든 화면(**완료 v188**, `night/notes/TB3.md`) → TB4~TB6'),
('플레이스 **v187** (2026-12-30 야간 TB2:','플레이스 **v188** (2026-12-30 야간 TB3: 손에 든 태블릿과 수칙·메시지 화면. 편집 rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0. 되돌릴 버전 v187). 이전 v187 (2026-12-30 야간 TB2:'),
('없음(2026-12-30 v187 저장 기준)','없음(2026-12-30 v188 저장 기준)'),
])
def new(p,t): io.open(p,'w',encoding='utf-8',newline='\n').write(t)
new('night/notes/TB3.md','''# TB3 손에 든 태블릿과 화면 (2026-12-30, 메인 v188)

## 1. 만든 것
- `src/client/Controllers/TabletController.luau`: 상자 몸체 + 투명한 판의 `SurfaceGui`. `ClientMain`에서 시작한다.
- `NightService`: `NightHud` "night" {day, minute, live}. 값이 바뀔 때만 보낸다. live = 밤이 열려 있고 붙잡히지 않음.
- 자리·크기·색·문구는 모두 `TabletData`에서 읽는다. 수칙 ID나 가짜 여부는 받지 않는다.

## 2. 보이는 때
| 때 | 유니티 | Roblox |
|---|---|---|
| 밤이 아닐 때, 하루 요약 | 다른 씬이라 없음 | 숨김(live = false) |
| 계약서 | 다른 씬이라 없음 | 숨김(`DocumentOpen`) |
| 놀람·넘어짐 | `ViolationScare`가 끔 | 숨김(`Cutscene`) |
| 붙잡힘 | 사망 컷신이 끔 | 재시작까지 숨김 |

- 다시 나타나거나 새 밤이 시작하면 수칙 탭의 맨 위로 돌아간다(`TabletDocument.OnEnable`).
- 일시정지 중에는 흔들림이 멈춘다.

## 3. Roblox에 맞춘 것
- **시야각:** 카메라까지의 거리에 `tan 25° ÷ tan(지금 시야각 ÷ 2)`를 곱한다. 화면 판 높이가 0.523~0.933에 왔다(유니티 계산 0.535~0.933).
- **벽 묻힘:** 카메라를 중심으로 자리와 크기를 0.4배로 줄였다. 화면 판까지 0.31~0.35 stud이고 카메라가 그리기 시작하는 거리는 0.1이다. 복도와 교실의 벽 앞 13곳에 세워 보니 몸체 꼭짓점이 벽 뒤로 간 곳은 없었다. 벽에 가장 가까웠던 자리는 1.01 stud이다.
- **글자:** 글꼴은 BuilderSans(한글은 Roblox 대체 글꼴). 한글 한 자 폭이 글자 크기의 0.626배라, `FullWidth`에서 글자 크기를 거꾸로 구한다.
- **캔버스 크기:** 750×1250 그대로 그리면 든 상태에서 글자가 자글거린다. 화면에 보이는 높이의 두 배까지만 키우고, 본문 글자 크기가 정수로 떨어지는 배율만 쓴다. 그러지 않으면 배율에 따라 줄바꿈이 달라진다(2일차 수칙이 13줄과 14줄로 갈렸다).
- **줄바꿈:** 띄어쓰기에서 끊는다. TMP는 한글 글자 사이에서도 끊는다. 폭 없는 공백을 넣어 봤지만 줄이 끊기는 자리는 그대로였다.

## 4. 옮기지 않은 것
- 주사선: 든 상태의 밝기 차가 0.01 이하라 보이지 않는다. 지지직과 함께 TB5에서 본다.
- 몸체 최소 밝기(`ViewmodelLighting`)와 손 모델.
- 탭 줄과 안내 줄이 겹칠 때 스크롤 안내를 빼는 처리: 한국어에서는 겹치지 않는다.
- 본문을 다시 읽게 하는 신호(`TabletTextChanged`): 지금 Roblox에서 수칙 글이 바뀌는 때는 새 밤과 재시작뿐이다.

## 5. 못 본 것(사람 확인)
- 실제 큰 화면에서 든 상태의 글이 읽히는지. 시험 화면은 767×365로 작았다.
- 실제로 걸을 때의 흔들림. 임시 스크립트로는 캐릭터가 거의 움직이지 않아, 서 있을 때의 호흡(위아래 0.012 stud)과 일시정지 때 멈추는 것만 쟀다.
- 벽에 완전히 밀어붙였을 때의 묻힘. 벽 앞에 옮겨 세워서만 쟀다.
''')
b='C:/Users/이성현/.claude/projects/G--Instruction-Roblox-Instruction-Roblox/8b1828fc-14fe-4a78-b3fc-845df4cc53ce/tool-results/'.replace('/',chr(92))
new('night/shots/COPY.txt','TB3_4_messages_hall.jpg|'+b+'mcp-Roblox_Studio-blob-1798568149247-7e7i2x.jpg\nTB3_5_rules_scroll.jpg|'+b+'mcp-Roblox_Studio-blob-1798568183047-bn9bhq.jpg\n')
new('night/COMMIT_MSG.txt','''[야간 TB3] 손에 든 태블릿에 수칙과 메시지 화면을 표시 (메인 v188)

- src/client/Controllers/TabletController.luau(새 파일), ClientMain: 든 자세·흔들림·두 탭·스크롤바
- src/server/Services/NightService.luau: 일차·시계·표시 여부를 NightHud "night"으로 보냄
- docs, night: 기록과 노트(TB3.md)
''')
