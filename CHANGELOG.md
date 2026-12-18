# Changelog

## v0.22.0

Release date: 2026-12-18

### Highlights

- Create a new day from an existing schedule.
- Find a person as either client or companion and collapse group sessions in the main schedule.
- Hide procedure columns that are empty for the selected people, day and mode.
- Print participants and assistants separately in the accompaniment DOCX report.

### Details

- #289 Copy a workday and its assignments.
- #291 Filter by either role and show group summaries with conflicts.
- #292 Respect the people filter when hiding empty statistics columns.
- #293 Start each role and four-day block on a new page in the DOCX report.

## v0.21.1

Release date: 2026-12-15

### Highlights

- Fixed saving a day after using day permutations, avoiding a misleading
  error and repeated day creation.
- Added copyable diagnostic details for unexpected day creation and editing
  errors.

### Details

- `fix: save workdays after day permutations (#287)`

## v0.21.0

Release date: 2026-12-15

### Highlights

- Added day-wide permutations of participants and trainers, with immediate
  swaps, cyclic shifts and a preview of newly introduced schedule conflicts.
- Save both permutations together and retry project-file writes safely after
  an error. Reusable desktop windows retain their standard lifecycle.

### Details

- `feat: add day schedule permutations (#284)`

## v0.20.0

Release date: 2026-12-13

### Highlights

- Added configurable procedure totals and participation and accompaniment
  statistics for DOCX reports.
- Improved participant filtering and free-time intervals in the schedule.
- Refined report settings, document export errors, and desktop window lifecycle.

### Details

- `feat: improve schedule filters and procedure statistics (#271)`
- `feat: configure accompaniment statistics report (#274)`
- `fix: improve statistics settings and report errors (#278)`
- `fix(desktop): close report windows through lifecycle (#281)`

## v0.19.0

Release date: 2026-11-03

### Highlights

- Added a concise summary of participants in grouped procedure assignments.
- Completed the shared-content architecture for directory and procedure windows,
  keeping native desktop windows and test dialogs on one UI path.
- Improved deletion-confirmation wording, directory refresh behavior, and
  validation feedback in procedure-kind forms.

### Details

- `feat(procedure-sessions): summarize grouped participants (#256)`
- `fix(desktop-windows): handle directory notifications (#257)`
- `fix(procedure-kinds): preserve IPC validation errors (#258)`
- `fix(ui): clarify deletion confirmations (#259)`

## v0.18.3

Release date: 2026-10-25

### Highlights

- Prevented a closed reusable child window from immediately reopening when its
  parent receives focus on Windows.

### Details

- `fix(desktop): avoid reopening child windows on close (#242)`

## v0.18.2

Release date: 2026-10-25

### Highlights

- Completed the participants and assistants directory refinements in native
  child windows.
- Kept focus on the deepest visible window in a nested desktop window chain.

### Details

- `fix(directories): complete assistant and close button UI (#226, #235)`
- `fix(desktop): focus deepest visible child window (#242)`

## v0.18.1

Release date: 2026-10-22

### Highlights

- Refined the procedure directory interface for a clearer, safer editing flow.

### Details

- `fix(ui): refine procedure directory (#236-#239)`

## v0.18.0

Release date: 2026-10-22

### Highlights

- Added persistent interface settings and pair-count options.
- Made procedure capacity restrictions optional.
- Improved procedure and assistant directories, including safer saving of inline edits.
- Added conflict markers to procedure-session columns.

### Details

- `feat: persist UI settings and pair-count options`
- `feat: make procedure capacity restriction optional`
- `feat(directories): refine procedure and assistant lists`
- `fix(directory): save inline edits before closing`
- `feat(procedure-sessions): mark conflict columns (#198)`

## v0.17.1

Release date: 2026-10-03

### Highlights

- Fixed opening a new assigned-procedure record from procedure statistics.

### Details

- `fix(statistics): open blank record draft (#220)`

## v0.17.0

Release date: 2026-10-03

### Highlights

- Refined the procedure-statistics table and its navigation with assigned procedures.

### Details

- `feat(ui): refine procedure statistics (#217)`

## v0.16.1

Release date: 2026-10-01

### Highlights

- Unified all application tooltips into a readable light visual style.

### Details

- `feat(ui): unify tooltip styles (#213)`

## v0.16.0

Release date: 2026-10-01

### Highlights

- Added person schedule, assignment-information, and assistant-history tooltips.
- Added visual markers for conflicting assignments.
- Refined the procedure-kind editor form and reset behavior.

### Details

- `feat(procedure-sessions): add daily person schedule tooltips (#209)`
- `feat(procedure-sessions): show assistant history counts (#207)`
- `feat(procedure-sessions): add schedule info tooltips (#206)`
- `feat(procedure-sessions): mark conflicting assignments (#205)`
- `fix(procedure-kinds): reset and compact editor form (#203, #204)`
- `fix(procedure-sessions): support pinned Flutter tooltip API`

## v0.15.0

Release date: 2026-09-16

### Highlights

- Added schedule interface scaling for all desktop windows.
- Improved schedule interface settings and desktop child-window reuse.

### Details

- `feat(ui): apply scale to all desktop windows`
- `feat(ui): update schedule interface settings (#199)`
- `feat(desktop): reuse child windows on ordinary close (#196)`
- `fix(desktop): centralize child window method dispatch (#195)`

## v0.14.1

Release date: 2026-09-04

### Highlights

- Stabilized desktop child-window creation and lifecycle handling on macOS and
  Windows.
- Updated multi-window compatibility for Flutter 3.24.

### Details

- `fix(windows): adapt multi-window 0.3.1 to Flutter 3.24 (#188)`
- `refactor(desktop): route child creation through platform adapter (#188)`

## v0.13.5

Release date: 2026-09-01

### Highlights

- New assigned procedures reuse the values from the last successfully saved
  assignment during the current application run.

### Details

- `feat(procedure-sessions): reuse last saved values (#165)`

## v0.13.4

Release date: 2026-09-01

### Highlights

- Fixed the Windows child-window lifecycle to prevent Vsync errors and
  intermittent crashes after closing desktop windows.

### Details

- `fix(windows): clean up child Flutter engines after native close (#164)`

## v0.13.3

Release date: 2026-08-31

### Highlights

- Moved creation and editing of assigned procedures into a dedicated desktop window.

### Details

- `fix(procedure-sessions): use desktop window for editing (#162)`

## v0.13.2

Release date: 2026-08-26

### Highlights

- Stabilized desktop child-window behavior during close and initialization.

### Details

- `fix(windows): use localized child content context (#147)`
- `fix: prevent child window close race (#149)`
- `fix(windows): route close events to the correct window (#150)`

## v0.13.1

Release date: 2026-08-25

### Highlights

- Unified shared statistics content between the fallback dialog and desktop window.
- Completed the workday-directory delete confirmation and reference protection flow.

### Details

- `refactor(directory): share desktop directory behavior (#144)`
- `fix(workdays): align desktop directory UX (#142)`

## v0.13.0

Release date: 2026-08-25

### Highlights

- Improved the procedure-kind form and unified procedure roles for people.
- Refined schedule reassignment, template loading, free-time results, and workday date selection.
- Updated DOCX schedule exports to match the established print layout.

### Details

- `feat(print): match legacy DOCX layout (#139)`
- `feat: improve procedure kind form (#131)`
- `feat(domain): unify human procedure roles (#122)`
- `fix(directories): clear procedure references on person deletion (#120)`
- `fix(workdays): select calendar dates (#123)`
- `fix(procedure-kinds): block deletion with assignments`
- `fix(free-time): fit filters and scroll results`
- `fix: handle cancelled template loads and stale quick assignments`
- `fix: stabilize nested desktop windows (#138)`
- `fix(ci): fail workspace tests on package errors (#136)`

## v0.12.0

Release date: 2026-08-24

### Highlights

- Added an action to clear the schedule.
- Added separate desktop windows for directory management and active-record counts in the Directories menu.
- Added minute-level precision to program time limits.

### Details

- `feat(schedule): add schedule clearing (#114)`
- `feat(directories): open CRUD in desktop windows (#113)`
- `feat(directories): show active record counts in menu (#111)`
- `feat: add minute precision to program time limits (#115)`
- `fix(directories): restore people table CRUD (#117)`
- `fix(directories): refresh menu counts after mutations (#119)`
- `fix(templates): rebuild runtime after loading (#110)`
- `fix(schedule): retain confirmation state through dialog close`

## v0.11.0

Release date: 2026-08-15

### Highlights

- Added saved schedule templates for reusing common scheduling setups.
- Added quick reassignment actions and a free-time report.
- Added desktop windows and documents for procedure tools and statistics.

### Details

- `feat: add saved schedule templates (#102)`
- `feat: add quick reassignment dialog (#101)`
- `feat(reports): add free time report (#100)`
- `feat(app): open procedure tools in desktop windows (#97)`
- `feat(app): add procedure statistics dialog (#95)`
- `feat(reports): render accompaniment statistics cells`
- `fix(schedule): allow assistants as procedure participants`
- `fix(directory): save inline edits when confirming dialog`

## v0.10.0

Release date: 2026-07-21

### Highlights

- Added procedure-assignment summary tooltips for participants and assistants.
- Made the Directories menu appear and close instantly.

### Details

- `feat(schedule): add person summary tooltips (#76)`
- `fix(ui): show directories menu instantly (#77)`

## v0.9.0

Release date: 2026-07-21

### Highlights

- Made the procedure sessions table more compact for a clearer scheduling workflow.

### Details

- `feat(ui): compact procedure sessions table (#75)`

## v0.8.0

Release date: 2026-07-21

### Highlights

- Added a startup diagnostics screen with a clear recovery path for initialization problems.
- Refined the procedure-session filters layout for a more usable scheduling workflow.

### Details

- `feat(app): add startup diagnostics screen (#73)`
- `feat(ui): refine procedure session filters layout (#71)`

## v0.7.1

Release date: 2026-07-20

### Highlights

- Fixed macOS startup in the sandboxed application environment.
- Added a user-facing startup error screen for recoverable initialization failures.

### Details

- `fix(app): support sandboxed macOS startup`

## v0.7.0

Release date: 2026-07-20

### Highlights

- Added print preset configuration for schedule exports.
- Added DOCX export for print schedules.
- Added desktop flows for saving and opening exported schedule documents.

### Details

- `feat(app): add print preset dialog`
- `feat(app): export print schedules to docx (#66)`

## v0.6.0

Release date: 2026-07-15

### Highlights

- Added editable program settings in the desktop app.
- Applied program settings to procedure session scheduling logic.
- Added procedure session conflict detection and improved row selection responsiveness.

### Details

- `feat(app): add editable program settings`
- `fix(procedure-sessions): apply program settings to schedule logic`
- `fix(app): make procedure session row selection instant`
- `feat: add procedure session conflict detection (#62)`

## v0.5.0

Release date: 2026-07-11

### Highlights

- Added the procedure sessions workflow in the desktop app, including create, edit, and filtering flows.
- Unified assistants and participants under shared human storage in the project document.
- Renamed the trainer terminology to assistants across the product and tests.

### Details

- `feat(app): add procedure sessions workflow`
- `feat(app): unify participant and assistant storage`
- `refactor: rename trainers to assistants`

## v0.4.0

Release date: 2026-07-10

### Highlights

- Added CRUD for the `Workday` directory in the desktop app.
- Added project document persistence and test coverage for workdays.
- Refined the procedure kind form layout and corrected default capacity behavior.

### Details

- `feat(app): add workday directory CRUD (#47)`
- `fix(app): default procedure kind capacity to 1 (#45)`
- `fix(ui): update procedure kinds table headers`
- `feat(app): refine procedure kind form layout`

## v0.3.0

Release date: 2026-07-08

### Highlights

- Added CRUD for the `ProcedureKind` directory in the desktop app.
- Introduced `ProcedureKindPattern` variants with pattern-aware validation and UI behavior.
- Persisted procedure kinds in the project document and covered the new flows with tests.

### Details

- `feat(app): add procedure kinds CRUD`

## v0.2.4

Release date: 2026-07-05

### Highlights

- Split macOS release publishing into Intel and Apple Silicon artifacts.
- Kept macOS release artifact generation on release triggers only.

### Details

- `ci: split macOS release artifacts by architecture`

## v0.2.3

Release date: 2026-07-05

### Highlights

- Made project data portable by storing `project.json` and `logs/app.log` beside the launched desktop binary by default.
- Added `--app-data-dir` for CI and local smoke runs that need an explicit temp directory.

### Details

- `fix: store project data beside launch binary`

## v0.2.2

Release date: 2026-07-05

### Highlights

- Fixed macOS startup by not awaiting `windowManager.waitUntilReadyToShow` before `runApp`.
- Kept the new GitHub Release asset publishing flow in CI.

### Details

- `fix(app): do not await macos window readiness before runApp`

## v0.2.1

Release date: 2026-07-05

### Highlights

- Published the macOS release archive directly to the GitHub Release page.
- Added a manual `workflow_dispatch` path to backfill release assets for a specific tag.
- Kept the existing CI checks for PRs and `main` pushes unchanged.

### Details

- `ci: publish macos release assets`

## v0.2.0

Release date: 2026-07-05

### Highlights

- Added the assistants directory scaffold and aligned it with the shared directory UI.
- Introduced asynchronous project document persistence.
- Reworked participants editing flows, including the table state machine and UX fixes.
- Added Windows release packaging support and startup instructions.
- Stabilized desktop integration tests and dialog assertions.

### Details

- `feat: add participants directory dialog (#16)`
- `refactor: introduce participants use case and repository (#18)`
- `refactor(participants): layer participants CRUD architecture (#19)`
- `feat(app): redesign participants dialog editing UI (#20)`
- `feat(app): improve participants grid editing ux`
- `fix(app): polish participants dialog ux`
- `feat(participants): model table interactions as state machine`
- `fix(app): make participant row selection instant`
- `feat(app): async project document persistence (#30)`
- `feat(app): add assistants directory on shared scaffold`
- `style(app): format shared directory changes`
- `fix(app): stabilize desktop integration menu opening`
- `fix(app): scope desktop integration dialog assertion`
- `docs: add Windows startup instructions (#32)`
- `feat: add windows release artifact (#14)`

## v0.1.0

Initial release baseline.
