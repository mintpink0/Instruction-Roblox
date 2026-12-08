# Studio & Unity MCP Operations

## 1. Studio MCP (`Roblox_Studio`)
- `studio_id` changes every session—always call `list_roblox_studios` first. If multiple instances exist, ask user which one. Check Edit/Play via `get_studio_state`.
- `execute_luau` requires `datamodel_type` (`Edit`/`Client`/`Server`) and runs on main thread:
  - Chunk heavy loops (~1,000 items) with `task.wait()`.
  - **Never call `:sub()` on Korean strings** (hangs response).
  - Studio `time()` is slow—use Heartbeat `dt` for accumulators, `os.clock()` for elapsed timing.
- **`require` cache traps:**
  - In Play mode, `execute_luau`'s `require` loads a **separate module instance** from live game -> test by firing Remotes from Client and inspecting Server console/attributes.
  - In Edit mode, `require` caches old module source -> `Clone` test modules with a new name before requiring. If a cached dependency (e.g., `CoreData`) gained new keys, Edit-mode Clone won't see them until Studio restarts -> run `require(ServerStorage.DevTools.<Test>).run()` on Play Server instead.
- `multi_edit` is Edit-mode only. Long console logs truncate from the top (`get_console_output` returns tail). Key tests use `user_keyboard_input` (Client).
- **Open Cloud uploads:** creator `userId 7158639061`. Upload **one at a time**; wait 20–30s and poll `/assets/v1/operations/<id>` 1–2 times max. Never repeat a failed method.

## 2. Unity MCP (`unity`)
- Verify `editor_status == ready` first. If closed, ask user to open via Unity Hub. If open but unreachable, suspect Safe Mode (compile error). Never trigger modal dialogs.
- **Never print or share `Library/Pipeline/.unity-pipeline-port`** (contains auth token).
- `eval` / `run_script`: allowed for read/export/dump within user's task; ask confirmation for anything else. Pass `timeout` on large searches (avoid full `C:\` scans).
- **Scene safety:** Unity scenes are read-only here. Never hand-edit `.unity`/`.prefab`/`.asset` YAML. If a Unity scene/prefab edit is ever requested, ask user to check LFS lock first.
- **Unity verification (if Unity scripts edited):** `recompile` -> `recompile_status` -> `console_status` (0 errors) -> save scene before EditMode tests (unsaved scene modals freeze editor) -> run EditMode tests (`async_tests: true`) and compare with baseline (`723/723`).

## 3. Roblox Verification Commands
- `rbx_check`: `pcall(require(game.ServerStorage.DevTools.RbxCheck))`
- Unit tests: `require(game.ServerStorage.DevTools.<CoreTests|SensorTests|InspectionTests|ProgramTests|FinalRuleTests|DutyTests>).run()`
- DevLight: `require(game.ServerStorage.DevTools.DevLight).On()` / `.Off()` (flag: Lighting `DevLight_On`). **Always `Off()` before `save_place`.**
