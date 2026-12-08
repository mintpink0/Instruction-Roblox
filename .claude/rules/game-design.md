---
paths:
  - "src/server/Core/**"
  - "src/shared/Shared/Core/**"
---
# Porting & Design Taboos (야간근무)

## 1. Porting Principles
- **1:1 port, no redesign.** Mirror Unity's exact structure.
- **Golden-trace verification:** Feed identical signal sequences to Unity Core and Luau Core and assert identical outputs.
- **Do not port deprecated systems:** Skip all deprecated/compat items listed in Unity `CLAUDE.md` §4.6 (old 24-card builder, `DayDirector`, old `RuleBook`/`RuleWatcher`/`JudgeWorld`, old `EncounterDirector`/`ParadoxDirector`, `AnomalyCueDirector`, `ProximityProbe`, `BandTableSO`, `DayBriefText`, runtime harness, F3 console).
- **Controls:** Canonical controls are Mouse Look + WASD, `E` interact, LMB flashlight, RMB tablet, `Tab` switch messages/rules, `R` battery, `Esc` pause. Reject any feature requiring new controls.

## 2. Hard Design Taboos
- **Never show axis values, deltas, violation popups, or gauges during play.** Results screen shows wording only (e.g., 「어김 / 지시를 따름」), no numbers. (DevMode F7 panel is the sole exception; disabled in release.)
- **Tablet shows rule body only**—never adjudication details.
- **Grade only actions explicitly required by rule text**—lore/reasons are not conditions.
- **Never add forced gaze or stay-death** to counter look-away play. (`FaceLook` is strictly for system cinematics, never rule judging.)
- **No mirrors or player reflections in restrooms.**
- **Never force cues just to satisfy a rule.** If a cue was not presented, do not start judging (unjudged, delta 0).
- **Never invent or alter rule/duty/message copy or destinations.** User owns all text.
- **Do not distort tablet font/UI by trust** (scrapped).
- **Presentation bands never decrease** (ratchet, no hysteresis). Presentation reads `BandResolver` output, not raw bands.
- **Layout/ordinal changes** (e.g., "세 번째 칸") alter rule semantics—always notify system owner (이성현).
