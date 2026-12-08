# CLAUDE.md — Claude Code Entry Point (야간근무 Roblox 포팅)

@docs/CLAUDE.md

## Claude Code Runtime
- **Workspace:** Roblox project root (`G:\Instruction-Roblox\Instruction-Roblox`). Edit `src/` and `docs/` directly (changed lines only). Ignore remote-session file-transfer steps.
- **Unity repo** (`G:\NCAI_BrokenCompass\horror house`): read/export/dump only; outputs strictly under `Builds/RobloxTest/`. (`Assets`, `ProjectSettings`, `Packages`, `DesignData` writes are permission-blocked.)
- **MCP:** `Roblox_Studio`, `unity`. Verify with `/mcp` at session start; if missing, notify user and stop—never guess workarounds.
- **Rojo:** root `rojo.exe` + `default.project.json`. Check Rojo connection before editing `.luau`; if disconnected (`[Rojo-Warn]`), ask user to run `rojo serve`.
- **Git:** permission-blocked. Never run git commands; ask user for git status. Provide commit message only when user says "내가 커밋할게".
