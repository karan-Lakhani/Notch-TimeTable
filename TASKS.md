# Shared task list

Only the lead edits this file; teammates report status to the lead.
Status: `todo` · `doing` · `review` (written, not yet build-verified) · `done` · `blocked`

## Phase 0 — Scaffold
Done when: the app runs, shows a menu bar icon and has no Dock icon.

| # | Task | Owner | Status |
|---|---|---|---|
| 0.1 | Xcode project, shared scheme, SPM dependencies | lead | done |
| 0.2 | Menu bar agent shell (`App/`) | lead | done (approved) |
| 0.3 | DesignSystem tokens and empty state | lead | done (approved) |
| 0.4 | `Models/` + `Services/` placeholders, palette/contrast tests | data | done (10/10 tests pass) |
| 0.5 | `Island/` stub, DynamicNotchKit API notes | island | done |
| 0.6 | Planner window shell (sidebar + empty states) | planner | done (approved) |
| 0.7 | `Review/` placeholder, static QA of scaffold, Phase 0 checklist | review | done |
| 0.8 | Accept Xcode license | owner | done |
| 0.9 | Build, test, launch, verify no Dock icon | lead | done (build, tests, `UIElement`, no window at launch) |
| 0.10 | Visual check: menu bar icon, menu, Planner window, Light/Dark | owner | done (Phase 0 approved) |
| 0.11 | First commit | owner | done |

## Phase 1 — Data + CRUD
Done when: the user can create a colour-coded task with a deadline and it persists after relaunch.
`data` ships first; `planner` builds against it. Every task: XcodeBuildMCP build, no errors or new warnings.

| # | Task | Owner | Status |
|---|---|---|---|
| 1.1 | All SwiftData models (CLAUDE.md §3) + model tests | data | done |
| 1.2 | Store container (own file, in-memory for tests) + idempotent category seeding + tests | data | done |
| 1.3 | Delete with undo, including relationships + tests | data | done (Cmd-Z in the running app: see 1.10) |
| 1.4 | Pure query/progress functions the Phase 1 screens need + tests | data | done |
| 1.5 | Wire container, calendar, undo and ⌘Z into `App/` | lead | done (undo uses the window's manager) |
| 1.6 | Categories add/edit/delete | planner | done (approved Phase 1) |
| 1.7 | Tasks add/edit/delete/complete (in Today) | planner | done (approved Phase 1) |
| 1.8 | Projects add/edit/delete, milestones, linked tasks | planner | done (approved Phase 1) |
| 1.9 | Goals add/edit/delete, numeric progress | planner | done (approved Phase 1) |
| 1.10 | QA: build, test, launch, persistence across relaunch | review + lead | done (approved Phase 1) |
| 1.11 | `/swiftui-pro` review and fixes | lead | done |

## Phase 2 — Island
Done when: checking a task in the notch updates the Planner instantly.

| # | Task | Owner | Status |
|---|---|---|---|
| 2.1 | Now / Next / time left / today's progress as pure functions + tests | data | done (84 tests) |
| 2.2 | Decide DynamicNotchKit limits (below) | owner | done |
| 2.3 | Share one AppState and store with the Island; start it at launch | lead | done |
| 2.4 | Island controller: compact, expanded on hover, panel on click, screen changes | island | done (approved Phase 2) |
| 2.5 | Compact, Expanded and Panel views (Today / This Week / Goals), check-off | island | done (approved Phase 2) |
| 2.6 | QA on the notch + `/swiftui-pro` | review + lead | done (approved Phase 2) |

Deadline alert and celebrate animation are Phase 5.

## Phase 3 — Timetable + Routines + Goals
Done when: next week auto-fills from routines with no duplicates.
`data` ships first; `planner` and `island` build against it.

| # | Task | Owner | Status |
|---|---|---|---|
| 3.1 | Idempotent week generation from routines + tests | data | done (145 tests pass) |
| 3.2 | Routine edit/deactivate/delete rules, delete with undo + tests | data | done |
| 3.3 | Week grid maths: layout, overlaps, snapping, move/resize + tests | data | done |
| 3.4 | Linked tasks count toward goal progress + tests | data | done |
| 3.5 | Run generation at launch, new day, wake, time zone change | lead | review (built; real midnight/wake not seen) |
| 3.6 | Routines screen | planner | review (builds; not checked by hand) |
| 3.7 | Week grid: drag create/move/resize, right-click edit/duplicate/delete | planner | review (builds; not checked by hand) |
| 3.8 | Link tasks to goals | planner | review (builds; not checked by hand) |
| 3.9 | Island shows the new goal progress | island | review (145 tests pass; not seen on the notch) |
| 3.10 | QA: build, test, migration of a copy of the real store, `/swiftui-pro` | review + lead | review (QA passed, findings fixed; awaiting the owner's check) |
| 3.11 | Missed routine blocks leave Overdue and the other open lists + tests | data, island check | done (224 tests pass) |
| 3.12 | Typed goal progress saves as typed + tests | planner, data | done (224 tests pass) |
| 3.13 | Reported: show deadline-only tasks in Week (due row) and on the notch hover (due today) | data, planner, island | review (230 tests pass; awaiting the owner's check) |

Decided: a missed routine block leaves Overdue (it stays on its day in Week; counts as missed in Phase 4).
Do not run a Phase 3 build on the real store and then go back to the Phase 2 app: the old app drops the
record of generated blocks. Back up first and replace the /Applications copy.
Decided: a typed goal progress saves as typed, even when done tasks are linked in the same save.
Known: Cmd-Z does not undo a drag or resize (it restores the last deleted item); pausing a routine removes
its running block; routine blocks exist for this week and next only.
Not in this phase unless the owner asks: drag-to-reorder in Today, category reordering.
The owner runs the installed copy in /Applications on real data: tests and QA use in-memory stores only,
and the store is backed up before any new build opens it.

## Open items
- Open Planner must come to the front over another app; a second click must not open a second window.
- Quit with the Planner open, relaunch: check the window is not restored.
- XcodeBuildMCP is used through its CLI (`npx -y xcodebuildmcp@2.7.0`, telemetry off); no MCP server is registered.
- Not built: category reordering.
- QA: delete, undo and redo while the item is on screen, to catch crashes from views holding a deleted model.
- Check by hand: quick-add a task, delete another row, press Cmd-Z (the field still has focus).
- A real Cmd-Z keypress in the app is unverified (the responder-chain `undo:` path was probed and works).
- Drag-to-reorder in Today (CLAUDE.md §1) is not built: TaskItem has no order field. Needs a phase.
- Cmd-Z covers deletes only, not edits. Routine delete with undo is left for Phase 3.
- Overdue = past deadline, or no deadline and scheduled before today (to confirm).
- Project progress counts each task and each milestone as one unit (to confirm).

## Island decisions (Phase 2)
- Notch screen only. No Island on screens without a notch; this overrides the floating-capsule fallback in CLAUDE.md §1.
- Glow: approximate it inside the Island; use the library's corners. No fork of DynamicNotchKit.
- Full-screen apps: the Island hides (library default).

Library limits that still apply: hover-to-expand, click and click-outside dismiss are ours to build;
the spring may settle slightly past 450 ms (measure it).

## Phase 2 checks only a person can do
Hover open/close; pause then click; typing in another app after closing; Escape; click outside;
full screen; lid closed or external display; sleep/wake; rollover when a block ends; VoiceOver.

## Later phases (not started; each needs the owner's go-ahead)
- Phase 4 — Reviews + Notifications
- Phase 5 — Polish
