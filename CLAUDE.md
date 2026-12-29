# CLAUDE.md — Claude Code Entry Point (야간근무 Roblox 포팅)

@docs/CLAUDE.md

## Claude Code Runtime
- **Workspace:** Roblox project root (`G:\Instruction-Roblox\Instruction-Roblox`). Edit `src/` and `docs/` directly (changed lines only). Ignore remote-session file-transfer steps.
- **Unity repo** (`G:\NCAI_BrokenCompass\horror house`): read/export/dump only; outputs strictly under `Builds/RobloxTest/`. (`Assets`, `ProjectSettings`, `Packages`, `DesignData` writes are permission-blocked.)
- **MCP:** `Roblox_Studio`, `unity`. Verify with `/mcp` at session start; if missing, notify user and stop—never guess workarounds.
- **Rojo:** root `rojo.exe` + `default.project.json`. Check Rojo connection before editing `.luau`; if disconnected (`[Rojo-Warn]`), ask user to run `rojo serve`.
- **Git:** Run git only inside `/step-end` (user invoking it = approval): `status`/`diff`/`log` + `add -- <paths changed this task>` + `commit` on the current branch. Never push, never delete (`rm`/`clean`/`reset`/`restore`/`branch -d`/`stash drop`), never amend, switch, or skip hooks. Outside `/step-end`, never run git; ask user for git status. If user says "내가 커밋할게", provide the commit message only.
- **Cloud project sessions only** (Linux, no `G:` drive; user decision 2026-12-29) — overrides the MCP/Rojo/Git lines above; PC sessions keep them unchanged:
  - Git: create one work branch per task, `add -- <paths changed this task>`, commit, and push **that branch only**. Never push to `main`, force-push, amend, merge, delete branches, discard changes, or skip hooks.
  - Studio/Unity/Rojo are unavailable: continue without them, mark results 「Studio 검증 전」, and list the checks to run on the PC. Never edit files whose first line is `-- 생성 파일`.
