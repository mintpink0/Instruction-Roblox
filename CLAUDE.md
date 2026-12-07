# CLAUDE.md — Claude Code 진입점 (야간근무 Roblox 포팅)

Claude Code가 이 폴더에서 자동으로 읽는 진입점입니다. **규약의 정본은 `docs\CLAUDE.md`**이며 아래에서 불러옵니다. 이 파일에는 Claude Code에서만 필요한 것만 둡니다.

@docs/CLAUDE.md
@docs/토큰_절약_작업규칙.md

## Claude Code에서 (2026-12-07)

- **작업 폴더 = Roblox 프로젝트 루트.** `docs\`·`src\` 파일은 직접 읽고 바뀐 줄만 고칩니다. `docs\CLAUDE.md` §9.2의 「기기 파일 전송」은 원격 세션용이라 쓰지 않습니다.
- **Unity 프로젝트**(`G:\NCAI_BrokenCompass\horror house`)는 추가 작업 폴더로 열려 있습니다. 읽기·내보내기·덤프에만 쓰고(`docs\CLAUDE.md` §3.2) 출력은 `Builds/RobloxTest/` 아래에만 둡니다. `Assets`·`ProjectSettings`·`Packages`·`DesignData` 수정은 권한 설정으로 막혀 있습니다.
- **MCP:** `Roblox_Studio`, `unity`. 세션 시작 때 `/mcp`로 연결을 확인하고, 필요한 서버가 없으면 추측해서 우회하지 말고 사용자에게 알리고 멈춥니다.
- **Rojo:** 루트의 `rojo.exe`와 `default.project.json`. 연결 확인은 토큰 규칙 20번대로 합니다.
- **git:** 권한 설정으로 막혀 있습니다(`docs\CLAUDE.md` §7). git 상태가 필요하면 사용자에게 묻습니다.
- **세션 시작:** `docs\CLAUDE.md` §9.1 그대로. 변경기록(핵심)은 자동으로 불러오지 않으므로 시작할 때 읽습니다.
- **유니티 쪽과 오갈 때:** 게임 규칙의 정본은 유니티입니다. 유니티 쪽 작업 보고에 「Roblox 포팅 영향: 있음」이 있으면 유니티 CHANGELOG 맨 위 항목을 보고 diff 단위로 따라갑니다(`docs\CLAUDE.md` §2.1).
