import io


def load(p):
    s = io.open(p, encoding="utf-8", newline="").read()
    return s.replace("\r\n", "\n"), "\r\n" in s


def save(p, s, crlf):
    io.open(p, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)


def edit(p, pairs):
    s, crlf = load(p)
    for a, b in pairs:
        assert s.count(a) == 1, (p, s.count(a), a)
        s = s.replace(a, b)
    save(p, s, crlf)


edit("night/NIGHT_STATE.md", [
    ("- [ ] TB5 ", "- [x] TB5 "),
    ("- 저장하는 단계는 끝에 새 버전",
     "- **메인 v190(2026-12-30, TB5 뒤):** 편집 rbx_check 실패 0/경고 2(같은 2건) · Play `RunAllTests` 13종 실패 0(Tablet 35 → 53, 나머지는 v189와 같음), 서버·클라 콘솔 오류 0.\n- 저장하는 단계는 끝에 새 버전"),
    ("- **TB4(2026-12-30) → TB5:**",
     "- **TB5(2026-12-30) → TB6:** `TabletController`에서 화면 글은 모두 `setText(칸, 글)`로 쓴다(`clean`에 원래 글이 남아 깨진 뒤 되돌아온다). 글자 바꾸기(`TabletGlyphGlitch`)도 `clean`을 바탕으로 하고, 본문이 밀리는 동안은 `strips` 사본이 보이니 그쪽 글(`bodyText`)도 같이 바꾼다. 표는 `night/notes/TB5.md`.\n"
     "- TB5 → TB6: 새 `NightHud` \"tabletFx\"는 지지직과 소리 키다. 1일차 안내 중에 온 문자도 알람이 울린다(막지 않음, 유니티 `TabletIntroCallout`에서 확인할 것).\n"
     "- TB5 → B4v: 알람 소리는 콘솔의 `[소리] tablet.alarm` 줄로 센다. 한글이 든 글을 `[▓▒]` 같은 문자 묶음으로 찾으면 한글 바이트까지 걸리니 글자마다 `find(…, 1, true)`를 쓴다. Dev `order`는 연달아 부르면 안 나올 때가 있었다.\n"
     "- TB5: 편집 모드이고 임시 인스턴스는 없다.\n"
     "- **TB4(2026-12-30) → TB5:**"),
    ("  - 저장: 메인 v189.\n",
     "  - 저장: 메인 v189.\n"
     "- **TB5(2026-12-30):** 새 문자 알람(떨림·깜빡임·개수), 안 읽은 점과 읽음 처리, 역설 문자·안전한 읽기·역설 끝·변조된 밤의 첫 확대 때의 지지직을 넣음. 위반 때는 유니티처럼 아무것도 나지 않음.\n"
     "  - 확인: 사건마다 한 번씩만 나고, 보고로 본문만 고치면 알람 없음, 다음 날 새 밤과 재시작 뒤 지워진 문자의 알람 없음(안 읽은 문자가 남으면 이어짐). 변조된 밤은 시험용 편성으로만 봄. 떨림의 느낌은 사람 확인. rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0.\n"
     "  - 저장: 메인 v190.\n"),
    ("## 결정 기록\n",
     "## 결정 기록\n"
     "- **TB5:** 재시작으로 안 읽은 문자가 하나도 남지 않으면 알람을 끈다. 유니티는 메시지 탭을 볼 때까지 울리지만, 단계 줄의 「재시작 뒤 알람이 남지 않는지」를 따랐다.\n"
     "- **TB5:** 알람 소리 키는 새로 `tablet.alarm`으로 정했다(유니티는 컴포넌트에 직접 꽂혀 있음). 왼쪽 치우침은 소리를 올릴 때 정한다. 잡음은 조각으로 어림하고 주사선은 뺐다.\n"
     "- **TB5:** 유니티 저장소의 덤프 `Builds/RobloxTest/tools/nightduty_rbx_tablet.cs`에 `CorruptHoldSeconds` 한 줄을 더해 `TabletData`를 다시 만들었다(야간 커밋에는 들어가지 않는다).\n"
     "- **TB5:** 임시 스크립트 `night/tb5_*.py` 5개가 남아 있다(삭제 금지라 지우지 않음).\n"),
    ("\n## 인스턴스 변경\n",
     "- TB5 night/shots/TB5_2_paradox_end_glitch.jpg — 2일차에 역설이 끝난 직후 확대한 수칙 탭. 밀린 줄, 깨진 글자, 잡음, 알람 「(2)」가 함께 보임(DevLight 끔). 오른쪽은 TB6에서 없앨 임시 목록. 찍은 뒤 화면 밖으로 삐져나온 잡음 조각을 잘라 냄\n"
     "\n## 인스턴스 변경\n"),
])

edit("docs/로블록스_맵포팅_변경기록.md", [
    ("G4 위반은 60fps에서 실제로 걸어 볼 것) → TB5·TB6 →", "G4 위반은 60fps에서 실제로 걸어 볼 것) → TB5 알람과 지지직(**완료 v190**, `night/notes/TB5.md`) → TB6 →"),
    ("- **메인 마지막 저장:** 플레이스 **v189** (2026-12-30 야간 TB4:",
     "- **메인 마지막 저장:** 플레이스 **v190** (2026-12-30 야간 TB5: 태블릿 알람·안 읽은 점·지지직. 편집 rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0. 되돌릴 버전 v189). 이전 v189 (2026-12-30 야간 TB4:"),
    ("없음(2026-12-30 v189 저장 기준)", "없음(2026-12-30 v190 저장 기준)"),
])

p = "docs/변경기록_로그_2026-12_P3.md"
s, crlf = load(p)
s = s.rstrip("\n") + "\n" + (
    "- 야간 TB5(2026-12-30): 태블릿에 새 문자가 와도 알 길이 없었고, 역설 문자가 소리 없이 나타났다 사라졌음.\n"
    "- 조치: `TabletMessages.Effect`와 `NightHud` \"tabletFx\"를 더하고, `TabletController`에 알람·안 읽은 점·지지직을 만듦. 안전한 읽기 때 수칙을 다시 보냄. `TabletData`에 `CorruptHoldSeconds` 추가(`night/notes/TB5.md`).\n"
    "- 저장: 메인 v190. 편집 rbx_check 실패 0/경고 2 · RunAllTests 13종 실패 0.\n")
save(p, s, crlf)

io.open("night/shots/COPY.txt", "w", encoding="utf-8", newline="\n").write(
    "TB5_2_paradox_end_glitch.jpg|C:\\Users\\이성현\\.claude\\projects\\G--Instruction-Roblox-Instruction-Roblox\\7aec631a-40d4-41a7-b31e-2adebdb1a94e\\tool-results\\mcp-Roblox_Studio-blob-1798571361386-f8iuom.jpg\n")
io.open("night/COMMIT_MSG.txt", "w", encoding="utf-8", newline="\n").write(
    "[야간 TB5] 태블릿에 새 문자 알람과 지지직을 추가 (메인 v190)\n\n"
    "- TabletMessages·NightService: 지지직 신호(tabletFx), 안전한 읽기 때 수칙 다시 보냄\n"
    "- TabletController: 알람, 안 읽은 점, 화면 지지직과 글자 깨짐\n"
    "- TabletData(CorruptHoldSeconds), TabletTests 18건 추가, 문서\n")
print("ok")
