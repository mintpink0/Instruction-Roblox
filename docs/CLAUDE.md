# CLAUDE.md — 야간근무 (Night Duty) Roblox Porting Rules

**Respond, document, and comment in Korean.**
**User:** 이성현(Lee) / "민" (same person). Never refer to user in 3rd person ("민이 ~한다"). Note requester in log if requested by 김진선(Kim). Never edit 김진선's Unity files (read-only).

## 1. Project & Source of Truth (Conflict Priority: Top Wins)
1. **야간근무 최종 기획서 (2026-09-30)** (Claude Docs `ebc9e369-d2e8-491c-ba8a-7b071e56a19e`) — top authority for rules/copy. Later user decisions in Unity `CHANGELOG_야간근무.md` override it.
2. **다인 서버 기획** (TBD) — multiplayer-only rules. Until it exists, **never invent or guess shared-world multiplayer rules**; port 1:1 with per-player `NightRun` instances.
3. Unity `HANDOFF_야간근무_인수인계.md` / `CHANGELOG_야간근무.md` / `horror house/CLAUDE.md`.
4. This file (`docs/CLAUDE.md`) & `.claude/rules/*.md`.
5. `docs/로블록스_맵포팅_변경기록.md` (current state, v85+, next tasks — **read at session start**).
6. `docs/유니티_시스템_포팅_계획.md` (porting phases) & `docs/레퍼런스_맵_시스템_명세.md` (asset IDs, coords, map rules, API specs — **read on demand only**).
- **Never copy rule texts, deltas, or threshold numbers into docs or hand-edit them in Luau.** Reference the Unity source of truth; data flows strictly via Unity dump -> generator -> Luau module.
- **Do not re-litigate decided items.** Ask user before changing any prior decision.
- When Unity work reports `Roblox 포팅 영향: 있음`, follow Unity CHANGELOG top entry diff-by-diff.

## 2. Session Start & End Workflow
- **Start:** Read `docs/로블록스_맵포팅_변경기록.md` -> check MCP (`list_roblox_studios` + `get_studio_state`; if Unity needed, `editor_status` ready + `console_status` 0 errors) -> compare `rbx_check` with last saved baseline -> ask user for git status -> confirm scope before starting.
- **End sequence:** Work -> `rbx_check` (Edit) + `RunAllTests` (Play Server) -> confirm save with user -> `DevLight.Off()` -> `save_place` -> update docs (changed lines only, once at phase end).
- **Doc updates:**
  - Every phase: append <=3 lines (cause / fix / asset ID or version) to bottom of `docs/변경기록_로그_YYYY-MM.md` + update save status/next task in `docs/로블록스_맵포팅_변경기록.md`.
  - Update `docs/CLAUDE.md` only on rule changes; `유니티_시스템_포팅_계획.md` only on phase transitions; stale docs (`진행과정_정리`, `불변조건_검사_rbx_check`) only when actively used.
- **Never state unmeasured facts.** Verify counts/states from Studio/Unity and include measurement date.

## 3. Token & Execution Discipline
- **Front-load questions:** Before large tasks, batch scope/exclusions/costly decisions into 1 message (max 4 questions). Once started, execute to completion; stop only on newly discovered ambiguity or destructive actions.
- **Destructive ops require confirmation:** `save_place`, bulk deletes, service structure replacement, Open Cloud upload/publish, Unity `switch_build_target`/`clear_baked_lighting`/`delete_asset`/`package_add|remove`/`set_*_settings`.
- **Edit `.luau` only in local `src/`.** Use Studio MCP only for Play, tests, scene/UI/Remote instances, and `save_place`.
- **Keep tool outputs tiny:** Filter/summarize inside scripts (counts, top N, anomalies only; integer coords). Never dump full lists or re-read unchanged files. Use Grep (`-C 2`) or line ranges for large files; use `diff` for comparisons.
- **Reusable scripts:** Put in `Builds/RobloxTest/tools/` (see `README_tools.md`). Add mode flags to existing scripts instead of copying.
- **Batch calls & minimal diffs:** Combine similar queries/edits. Run targeted unit tests during dev; run full suite + `rbx_check` once before phase end.
- **Screenshots:** Only to confirm a visual bug and verify its fix. Prefer coords/raycasts. If blank once, stop capturing and inform user.
- **Concise reporting:** Output only changed files, key diffs, test/failure summaries, and verification method. Never repeat background already in docs.
- **Session hygiene:** 1 topic per session -> suggest `/clear` after updating state doc. Don't suggest mid-session model swaps (breaks cache). Subagents only on user request (share exact type signatures; apply Studio writes from main session only).
- **`/advisor` (Opus) — STRICT COST CONTROL:**
  - **Default = 0 calls.** Hard cap: **max 1 call per session.**
  - **Allowed ONLY at session start** (short context, before heavy file reads/tool outputs) for genuinely ambiguous architecture or cross-system design trade-offs.
  - **NEVER call** for 1:1 Unity porting, routine edits, clear-repro bugs, doc updates, or verification—use `rbx_check` and golden tests instead.
  - **NEVER call mid-task or before final reports** (each call re-reads the entire session uncached on Opus).
  - If stuck after 2–3 queries, ask the user directly instead of calling `/advisor`.

## 4. Detailed Rules (Load via `.claude/rules/` when relevant)
- `src/**` -> `.claude/rules/luau-coding.md` (architecture, signals, pitfalls, coding style)
- `src/**/Core/**` -> `.claude/rules/game-design.md` (1:1 porting rules, design taboos)
- Studio/Unity MCP ops -> `.claude/rules/mcp-ops.md`