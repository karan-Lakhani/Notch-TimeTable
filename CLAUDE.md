# Island Planner — CLAUDE.md

A native macOS app that turns the MacBook notch into a Dynamic Island for my daily timetable,
weekly schedule, project deadlines, and weekly/monthly goals — with a full planner window for editing
and automatic week/month summaries.

Owner: solo developer (notched display). Personal use first; no App Store yet.

---

## 1. Product spec (source of truth)

### The Island (notch)
| State | Trigger | Shows |
|---|---|---|
| Compact | default | category colour dot · current block title · time-left ring |
| Expanded | hover | **Now** + **Next** · today's progress ring · ✓ complete button |
| Panel | click | tabs: **Today** · **This Week** · **Goals** — tasks can be checked off here |
| Alert | deadline < 48h | countdown chip, pulses in red; tap opens the project |
| Celebrate | task completed | short spring "bounce" + category-coloured check |

Falls back to a floating capsule on displays without a notch (DynamicNotchKit floating style).

### The Planner window
- **Today** — timeline of today's blocks + loose tasks, drag to reorder.
- **Week** — Mon–Sun time grid. Drag empty space to create a block, drag edges to resize,
  drag to move, right-click → edit/duplicate/delete.
- **Routines** — recurring blocks assigned to weekdays; each new week auto-generates from them.
- **Projects** — name, colour, deadline, milestones, linked tasks, progress bar.
- **Goals** — weekly and monthly targets with numeric progress (e.g. "Send 15 cold emails: 9/15").
- **Categories** — user-defined name, colour, SF Symbol icon. Seed defaults:
  Coursework, Job Hunt, LinkedIn Content, Client Work, Health, Personal.
- **Review** — Week and Month summaries (see §4).
- **Settings** — launch at login, global hotkey, week start day, notification times.

Everything must be addable, editable and deletable in ≤ 2 clicks. Undo (⌘Z) for deletes.

---

## 2. Tech stack (do not change without asking)

- Swift 6, SwiftUI, macOS 14+ deployment target
- **SwiftData** for persistence (local only in v1)
- **DynamicNotchKit** — https://github.com/MrKai77/DynamicNotchKit (Island shell)
- **KeyboardShortcuts** — https://github.com/sindresorhus/KeyboardShortcuts (global hotkey)
- **LaunchAtLogin-Modern** — https://github.com/sindresorhus/LaunchAtLogin-Modern
- UserNotifications for Sunday/month-end review reminders
- App is a menu-bar agent: `LSUIElement = YES` (no Dock icon). Planner window opens from menu bar,
  the Island panel, or the hotkey.
- No other third-party dependencies without asking me first.

Reference code (read for ideas, do not copy wholesale):
- boring.notch — https://github.com/TheBoredTeam/boring.notch (notch calendar, hover behaviour)
- DynamicNotch — https://github.com/jackson-storm/DynamicNotch (spring/morph animations)

---

## 3. Architecture

```
IslandPlanner/
├── App/                 IslandPlannerApp.swift, AppDelegate, MenuBarController
├── Models/              SwiftData @Model types + seed data
├── Services/            ScheduleEngine, SummaryEngine, NotificationService, HotkeyService
├── Island/              IslandController (DynamicNotchKit), Compact/Expanded/Panel views
├── Planner/             Window root, Today, Week grid, Routines, Projects, Goals, Categories
├── Review/              WeekSummaryView, MonthSummaryView, MarkdownExporter
├── DesignSystem/        Colors, Typography, Spacing, Motion, reusable components
└── IslandPlannerTests/  unit tests for engines + models
```

Rules:
- Views never query SwiftData directly for business logic — go through `ScheduleEngine` /
  `SummaryEngine` (pure, testable functions over model arrays).
- Use `@Observable` for view models, not `ObservableObject`.
- Shared state between Island and Planner lives in one `AppState` (`@Observable`, injected via environment).
- All dates via a single injected `Calendar` (week start configurable). Time zone: system.

### Data model
```swift
@Model Category   { id, name, colorHex, symbol, sortOrder }
@Model RoutineBlock { id, title, category, weekdays: [Int], startMinutes, endMinutes, isActive }
@Model Project    { id, name, colorHex, deadline: Date?, notes, milestones: [Milestone], tasks: [TaskItem] }
@Model Milestone  { id, title, dueDate: Date?, isDone }
@Model TaskItem   { id, title, category, project?, scheduledStart: Date?, scheduledEnd: Date?,
                    deadline: Date?, isDone, completedAt: Date?, sourceRoutine: RoutineBlock?, createdAt }
@Model Goal       { id, title, period: .week | .month, periodStart: Date, target: Int, progress: Int,
                    category?, linkedTasks: [TaskItem] }
```
- Name the task type `TaskItem` (avoid clashing with Swift Concurrency `Task`).
- Routines materialise into `TaskItem`s for a given week via `ScheduleEngine.generateWeek(from:)`;
  generation must be idempotent (never duplicate).
- Completing a task sets `completedAt`; summaries are computed from `completedAt` ranges.

---

## 4. Summaries
Week (shown Sunday 21:00 notification) and Month (last day 21:00):
- Completion rate overall + per category (horizontal bars in category colours)
- Done list, missed list, rolled-over list
- Goals hit / missed with final progress
- Streaks (days with ≥ 1 completed task per category)
- Best day / busiest category
- "Export as Markdown" → saves to ~/Documents/IslandPlanner/Reviews/YYYY-Www.md
Missed tasks offer "Roll to next week" in one click.

---

## 5. Design system (the app must look premium)

- Island: pure black capsule that merges with the notch, continuous corner radius, subtle inner glow
  in the current category colour. Morph between states with `.spring(response: 0.38, dampingFraction: 0.78)`.
- Planner: native macOS look — `NavigationSplitView`, sidebar material, SF Pro, SF Symbols.
  Use system materials (`.regularMaterial`) and respect Light/Dark mode.
- Category colours are vivid but readable on black and white; check contrast ≥ 4.5:1 for text.
  Default palette: Coursework `#5E5CE6`, Job Hunt `#30D158`, LinkedIn `#0A84FF`,
  Client Work `#FF9F0A`, Health `#FF375F`, Personal `#BF5AF2`.
- Spacing scale 4/8/12/16/24/32. Corner radius 10 (cards), 6 (chips).
- Every interactive element has hover state, keyboard focus, and VoiceOver label.
- Motion is purposeful: completing a task = check + small scale bounce; no animation > 450 ms.
- Empty states have an icon, one line of copy, and a primary action.

Use the SwiftUI skill(s) installed in this project for all UI work and review.

---

## 6. Agent team

Agent teams are enabled for this project. The **lead** plans, assigns tasks on the shared task list,
reviews merges, and owns `App/` and `DesignSystem/`. Teammates own folders — **never edit another
teammate's folder**; message its owner instead.

| Teammate | Owns | Responsibilities |
|---|---|---|
| `data` | `Models/`, `Services/`, `IslandPlannerTests/` | SwiftData models, seed data, ScheduleEngine, SummaryEngine, NotificationService, HotkeyService, unit tests |
| `island` | `Island/` | DynamicNotchKit integration, compact/expanded/panel/alert states, animations, hover/click handling |
| `planner` | `Planner/` | Window, sidebar, Today, Week grid (drag create/resize/move), Routines, Projects, Goals, Categories, Settings |
| `review` | `Review/` + QA | Summary views, Markdown export, then acts as QA: builds, runs, screenshots, files bugs to owners |

Coordination rules:
- `data` ships model + engine interfaces first (protocols + stub data) so others can build against them.
- Interface changes to `Models/` or `Services/` must be announced to all teammates before merging.
- Each teammate builds with XcodeBuildMCP before marking a task done. A task is not done if the build
  has errors or new warnings.
- Keep tasks small (≤ ~1 hour of work each). Update the shared task list as you go.
- If two teammates need the same file, the lead decides the owner.

---

## 7. Build phases (do in order; lead confirms each phase with me before starting the next)

**Phase 0 — Scaffold**: Xcode project, menu-bar agent, SPM deps added, folder structure, DesignSystem tokens,
app launches with menu bar icon. *Done when:* app runs, no Dock icon.

**Phase 1 — Data + CRUD**: all models, seed categories, Planner window with full add/edit/delete for
Categories, Projects, Tasks, Goals. *Done when:* I can create a colour-coded task with a deadline and it persists after relaunch.

**Phase 2 — Island**: compact/expanded/panel states, Now/Next, ✓ from notch syncs to Planner.
*Done when:* checking a task in the notch updates the Planner instantly.

**Phase 3 — Timetable + Routines + Goals**: week grid with drag interactions, routine templates,
idempotent week generation, goal progress. *Done when:* next week auto-fills from routines with no duplicates.

**Phase 4 — Reviews + Notifications**: week/month summaries, roll-over, Markdown export, scheduled notifications.
*Done when:* summary numbers match a hand count on seeded test data (unit-tested).

**Phase 5 — Polish**: deadline alert pulse, celebrate animation, hotkey, launch at login, empty states,
accessibility pass, dark/light QA. Optional later: sync with Apple Reminders/Calendar via EventKit.

---

## 8. Commands & verification

- Build/run/test through **XcodeBuildMCP** (scheme: `IslandPlanner`, platform: macOS).
- After any UI change: build, launch, take a screenshot, and check it against §5 before reporting done.
- Run unit tests for `Services/` on every change to them.
- Never commit with failing tests. Commit per completed task with a clear message.

## 9. Don'ts
- Don't add dependencies, analytics, network calls, or cloud sync without asking.
- Don't use `ObservableObject`/`@Published` in new code, or `AnyView` unless unavoidable.
- Don't hardcode colours or spacing outside `DesignSystem/`.
- Don't block the main thread; keep notch animations at 60/120 fps.
- Don't delete user data without an undo path.
