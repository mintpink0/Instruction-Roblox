---
paths:
  - "src/**"
---
# Luau Architecture, Signals & Coding Rules

## 1. Strict One-Way Layers
- `ReplicatedStorage.Shared`: `Config`, `Remotes`, `ClientState`, `MapData`, `UnityFrame`, `Core/*` (pure data/catalogs/enums; generated `CoreData` is read-only).
- `ServerScriptService.Core`: Pure adjudication, stats, program/inspection/duty/paradox, `NightRun` (per-player). **MUST NOT reference UI, presentation, or Roblox services.** Emit events only.
- `ServerScriptService.Main` & `Services`: Drivers (`NightService`, `SensorService`, `DoorService`, `DutyService`, etc.).
- `StarterPlayerScripts.ClientMain` & `Controllers` + `StarterGui.HUD`: Input, camera, local visuals/UI.
- Place new files by role: **Select** (program/encounter) / **Judge** (rules/inspections) / **Score** (Stats) / **Present** (VFX/UI).

## 2. Core Signal & Sensing Flow
- Flow: `Sensors/Door/Cues -> NightRun.Send / Tick -> [Rule Judges -> Stats | TensionDirector -> Cues | InspectionBoard]` -> `BandResolver (ratchet, never decreases)` -> `BandChanged / BandProgress`.
- End: 04:00 unconditional end (no acceptance conditions; early shift-end via phone). Capture: `Captured(axis)` once -> restart (or `DayEnded` if absent).
- Time: Judge durations use real `Tick(dt)` seconds (never multiply by time-scale). Real<->game minute conversion uses that day's speed.
- Multi-player readiness: Attach target `player` to sensor, cue, and door signals. State reverted on restart must live in snapshots.
- Same-tick order: `Tick -> PassageCompleted -> ZoneExited -> InspectionCompleted -> SpaceExited`.
- Target IDs: lowercase, digits, dots matching data exactly (e.g., `toilet.stall.inner`, `inspect.K-3`).
- Sensing rules:
  - **Gaze:** First visible collider at camera center (no wall/closed-door penetration). Target change or occlusion resets streak to 0.
  - **Proximity:** Horizontal distance (feet to floor anchor).
  - **Units:** Convert meters <-> studs **only** in `Shared.UnityFrame` (`1 stud = 0.28 m`). Player is already scaled 0.65x—do not double-compensate.
  - **Space:** Follows `SpaceZones.cs` box order (first match; `OutOfScope` -> None; inside building -> Corridor; outside -> None; inclusive bounds). *Note: no "keep previous space on boundary" rule.*
  - **Doors:** Only `Openables` with `Kind` (`Storage`/`Openable`/`Sealed`). Locked/Sealed doors don't move and emit no signal. `DoorService` emits `Accepted` with `ActionSource` (`Player`/`Direction`). *Close-completed signal is deprecated—do not implement.* `DoorService` moves only BaseParts with `ClosedCFrame` attribute (never frames).

## 3. Implementation Pitfalls (Must Avoid)
1. **Disconnect all events** on night end, restart, and respawn (`Connection:Disconnect()`). Reset server module state on restart.
2. **Idempotent presentation:** `BandChanged` may fire with `from == to` (full rebroadcast).
3. **Lights:** Store original values (`Orig*` attribute) before multiplying intensity.
4. **Out-of-view checks:** Combine `WorldToViewportPoint` + occlusion raycast + N consecutive invisible frames (never rely on simple visibility events).
5. Separate identification timers from forbidden-gaze timers.
6. **0.1s fixed step:** Use accumulator (`acc += dt; while acc >= 0.1 do acc -= 0.1 ... end`). Never `os.clock()`/`tick()` gates (drift).
7. **Ray targets:** Small transparent `Part` (`CanQuery=true`, `CanCollide=false`) with `JudgeTarget` tag + `JudgeId` attribute. Empty models can't be hit.
8. **Flashlight:** Emit on every change AND once right after night start. Core owns grace timers.
9. **Runtime spawns:** Place in one container and clear on night end/restart; add `rbx_check` guard against Edit-mode leftovers.
10. **Space memory on restart:** Clear cached space on `NightRestarted` so same-space restarts still emit.
11. **Audio:** Counted cues use one-shot clips (no loops). Ambience never emits rule cues. Look up assets via key->ID table (no hardcoded IDs). External cues = 3D at source; 2D = tablet/body/stingers/ambience bed only.

## 4. Coding Principles (Karpathy-based)
- **Think first:** State assumptions and options before coding; challenge overcomplicated plans.
- **Minimal code:** Solve only the request. No speculative abstractions, extra config, or impossible-case error handling (keep intentional data-ID checks).
- **Surgical diffs:** Every changed line must trace directly to the request. Do not reformat/refactor untouched code. Remove unused requires/vars you created; only report unrelated dead code.
- **Verify first:** Write failing `CoreTests`/golden tests before fixing judge/math bugs; verify pre/post `rbx_check` parity on refactors. Always report verification method.
