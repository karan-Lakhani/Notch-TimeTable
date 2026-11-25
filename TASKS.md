# Shared task list

Only the lead edits this file; teammates report status to the lead.
Status: `todo` · `doing` · `review` (written, not yet build-verified) · `done` · `blocked`

## Phase 0 — Scaffold
Done when: the app runs, shows a menu bar icon and has no Dock icon.

| # | Task | Owner | Status |
|---|---|---|---|
| 0.1 | Xcode project, shared scheme, SPM dependencies | lead | done |
| 0.2 | Menu bar agent shell (`App/`) | lead | review (menu not yet seen or clicked) |
| 0.3 | DesignSystem tokens and empty state | lead | review (not yet seen on screen) |
| 0.4 | `Models/` + `Services/` placeholders, palette/contrast tests | data | done (10/10 tests pass) |
| 0.5 | `Island/` stub, DynamicNotchKit API notes | island | done |
| 0.6 | Planner window shell (sidebar + empty states) | planner | review (not yet seen on screen) |
| 0.7 | `Review/` placeholder, static QA of scaffold, Phase 0 checklist | review | done |
| 0.8 | Accept Xcode license | owner | done |
| 0.9 | Build, test, launch, verify no Dock icon | lead | done (build, tests, `UIElement`, no window at launch) |
| 0.10 | Visual check: menu bar icon, menu, Planner window, Light/Dark | the owner or lead with Screen Recording | todo |
| 0.11 | First commit | lead | blocked on 0.10 |

## Open items
- Open Planner must come to the front over another app; a second click must not open a second window.
- Quit with the Planner open, relaunch: check the window is not restored.
- XcodeBuildMCP is not configured; Phase 0 was verified with `xcodebuild` and `DEVELOPER_DIR`.
- Phase 1: tests are hosted in the app, so under test it must not open the real data store.

## Decisions needed before Phase 2 (from `island`, read from DynamicNotchKit 1.1.0 source, not run)
- Non-notch fallback: the floating style has no compact state and is not a black capsule.
  Recommended: stay `.expanded` there and draw our own compact capsule.
- Category inner glow: no library hook. Only an approximate glow inside the content is possible without a fork.
- Corner shape: quad curves with fixed compact radii, not a continuous corner radius.
- Spring (0.38 / 0.78) may settle slightly past the 450 ms limit; measure it.
- Hover-to-expand, click and click-outside dismiss are not provided; we build them ourselves.

## Later phases (not started; each needs the owner's go-ahead)
- Phase 1 — Data + CRUD
- Phase 2 — Island
- Phase 3 — Timetable + Routines + Goals
- Phase 4 — Reviews + Notifications
- Phase 5 — Polish
