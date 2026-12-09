---
name: step-end
description: 단계 끝 절차 — rbx_check·테스트 → 저장 확인 → save_place → 저장 상태 기록 → 현재 브랜치에 커밋(푸시 없음)
disable-model-invocation: true
---

# 단계 끝 (작업 → 검사 → 저장 → 기록)

`docs\로블록스_맵포팅_변경기록.md`(핵심)의 「저장 상태」·「불변조건 검사」를 직전 결과로 삼는다. ID·기대값은 거기서 읽고 이 파일에 적지 않는다.

## 1. 준비
- `list_roblox_studios`로 `studio_id`를 얻는다. 여러 개면 어느 것인지 묻는다. `get_studio_state`로 모드를 확인한다.
- 이번 단계에서 `src\`를 고쳤으면 Rojo 연결을 먼저 확인한다(토큰 규칙 20).

## 2. 검사
`execute_luau`에는 `studio_id`와 `datamodel_type`이 필요하다.

1. **Edit:** rbx_check(맵·구조만, 단위 테스트는 안 돌림 → Studio 재시작 불필요)
   ```lua
   local m = game.ServerStorage.DevTools.RbxCheck:Clone(); m.Parent = game.ServerStorage.DevTools
   local ok, r = pcall(require(m)); m:Destroy(); return r
   ```
2. `start_stop_play`로 Play를 시작한다. **Play 서버(`datamodel_type` = Server):** `require(game.ServerStorage.DevTools.RunAllTests).start()` → 다른 호출로 `.read()`를 「테스트: 실패 n (8/8종)」이 나올 때까지(한 호출에서 기다리면 「Target is not reachable」). `src\tests\`에 테스트 모듈이 늘었으면 `RunAllTests`의 `SUITES`에 넣는다.
3. Play를 끝낸다.

직전 결과와 비교해 보고한다. **실패가 있으면 저장하지 않고 멈춘다.**

## 3. 저장
1. DevLight가 꺼져 있는지 확인한다(Lighting 속성 `DevLight_On`). 켜져 있으면 `require(game.ServerStorage.DevTools.DevLight).Off()`.
2. **저장할지 묻는다.** 승인받은 뒤에만 `save_place`.

## 4. 기록 (바뀐 줄만)
- 핵심 변경기록: 「저장 상태」(버전, 저장 안 된 변경)와 마지막 rbx_check 결과 줄.
- 이번 달 로그(분리본이 있으면 최신 분리본)는 **세션 끝에 한 번만** 맨 아래에 원인 한 줄 / 조치 한 줄 / ID·버전을 붙인다. 세션이 끝나는지 모르면 묻는다.
- 저장하지 않았으면 「저장 안 된 변경」에 적는다.

## 5. 커밋 (이 스킬을 사용자가 입력한 것이 커밋 승인이다)
- 2단계 검사에서 실패로 멈췄으면 커밋하지 않는다.
- `git status --short`로 바뀐 파일을 보고, **이번 작업에서 바꾼 파일만** 경로를 지정해 `git add -- <경로…>`. `git add -A`·`git add .`은 쓰지 않는다. 이번 작업과 상관없는 변경이 있으면 빼고 보고한다.
- 메시지: 첫 줄 `feat|fix|chore|docs: 요약`(한국어 약 50자), 빈 줄, 왜·주의점 1~3줄(버전 `vNNN`·테스트 결과 포함), 맨 끝에 시스템이 알려 준 Co-Authored-By 줄. 여러 줄은 임시 파일 없이 `git commit -F -`(heredoc)로 넘긴다.
- **현재 브랜치에 커밋만** 한다. 브랜치 전환·새로 만들기도 하지 않는다.
- **금지:** `push`, 지우기(`git rm`·`clean`·`reset`·`restore`·`checkout -- `·`branch -d/-D`·`stash drop/clear`·`tag -d`), `--amend`, `--no-verify`, 훅 우회. 훅이 실패하면 원인을 보고하고 멈춘다.
- 커밋 뒤 `git log --oneline -1`로 해시를 확인해 보고한다.
