# OverLoad

CSC 211 HCI workout app. Swift, SwiftUI, SwiftData; iOS 17+. No third-party dependencies. Open `OverLoad.xcodeproj` and choose the shared `OverLoad` scheme. Use Xcode 27 for the committed project format and CI. The app deployment target is iOS 17, independently of the Xcode version.

## Structure

```text
OverLoad/
  App/OverLoadApp.swift             Persistent container and startup error handling
  App/RootTabView.swift             Four independent navigation tabs
  Models/WorkoutModels.swift       Shared SwiftData models and MuscleGroup
  Models/WorkoutTemplate.swift     Reusable workouts and ordered planned exercises
  Persistence/AppPersistence.swift Container creation and first-launch exercise seed
  Persistence/SampleData.swift     Exercise factory and isolated preview container
  Persistence/ExerciseLibrary.swift 82 built-ins, equipment metadata, additive upgrade seeding
  Features/Workout/
    WorkoutView.swift              Workout library, timed sessions, set logging, save feedback
    WorkoutTemplateCard.swift      Routine summary with text-only Start/Edit and an options menu
    TemplateEditorView.swift       Create/edit workout names, exercises, sets, rep targets
    TemplateEditorViewModel.swift  Template drafts, validation and persistence
    ExercisePickerView.swift       Search by name or muscle; mark already-added exercises
    WorkoutViewModel.swift         DraftSet, DraftExercise, search, validation and save
  Features/History/
    HistoryView.swift              Saved sessions
    SessionDetailView.swift        Exercise sets and total volume
    HistoryViewModel.swift         Grouping and volume calculation
  Features/LoadCoach/
    LoadCoachEngine.swift          Pure input/output structs, config, engine
    LoadCoachViewModel.swift       Model-to-engine adapter (completed sessions only)
    LoadCoachView.swift            Workout recaps, next-session plans, first-session empty states
    WorkoutCoachReview.swift       Plain workout summaries, priorities and action text
    WorkoutCoachReviewCard.swift   Recap, coaching narrative, key actions and expandable plan
  Features/TrainingPath/
    TrainingPathTypes.swift        Profile inputs, path/level/phase/workout value types
    TrainingPathConfig.swift       Tunable progression constants
    ExerciseCatalog.swift          Equipment and variation ladders for seeded exercises
    TrainingPathService.swift      Deterministic personalized path generation
    ProgressionService.swift       Phase weeks, completion rate, advance/repeat decision
    ExerciseUnlockService.swift    Success streaks and variation unlocks
    TrainingPathModels.swift       TrainingProfile, TrainingProgress, ExerciseProgress
    TrainingProgressRepository.swift  Persistence, idempotent sync, owned templates
    TrainingPathViewModel.swift    Setup draft and dashboard builder
    TrainingPathView.swift         Setup or dashboard; triggers sync
    TrainingSetupView.swift        Goal, experience, availability, equipment, focus
    TrainingDashboardView.swift    Level, phase, week, completion, streaks, unlocks
    TrainingPathPreviewData.swift  Isolated preview data
  Features/Settings/SettingsView.swift Appearance, units and about; toolbar gear entry point
  Shared/
    WeightUnit.swift              Conversion and unit-aware weight/volume/coaching text
    AppTheme.swift                Adaptive palette, navigation appearance and primary button style
    AppList.swift                 Themed list/form surfaces and in-memory previews
    SetRow.swift                   Reps/weight editor, previous-value shortcut, completion check
    StatCard.swift                 Summary metric
    CoachSuggestionView.swift     Inline suggestion and status
  Assets.xcassets/
OverLoadTests/LoadCoachEngineTests.swift
OverLoadTests/WorkoutPersistenceTests.swift
OverLoadTests/WorkoutTemplateTests.swift
OverLoadTests/WorkoutCompletionTests.swift
OverLoadTests/TrainingPathEngineTests.swift
OverLoadTests/TrainingPathPersistenceTests.swift
OverLoadTests/ExerciseLibraryTests.swift
OverLoadTests/WorkoutCoachReviewTests.swift
.github/workflows/ci.yml
```

## Shared models

- `MuscleGroup`: String, Codable, CaseIterable; chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, core.
- `Exercise`: unique UUID `id`, String `name`, MuscleGroup `primary`, [MuscleGroup] `secondary`.
- `WorkoutSession`: unique UUID `id`, Date `date` (start time), String `name` (default “Workout”), optional TimeInterval `duration` in seconds, [WorkoutSet] `sets`. Sets cascade-delete with the session, with inverse `WorkoutSet.session`.
- `WorkoutSet`: unique UUID `id`, Exercise `exercise`, Int `reps`, Double `weight` in pounds, Int `orderIndex`, optional WorkoutSession `session` inverse.

- `WorkoutTemplate`: unique UUID `id`, String `name`, [WorkoutTemplateExercise] `exercises` (cascade deletion with inverse `template`). Computed ordered exercises and planned-set count.
- `WorkoutTemplateExercise`: unique UUID `id`, Exercise `exercise`, Int `setCount`, Int `targetReps`, Int `orderIndex`, optional WorkoutTemplate `template`. Deleting a template never deletes library exercises or sessions.

Users log only reps and weight. Do not add RPE, effort, or rating fields. Zero pounds represents bodyweight; volume is external load × reps, so bodyweight sets contribute zero. Exercise deletion is not exposed.

Draft workouts live in an `@Observable` view model, not SwiftData. Finish validates and saves a complete session; cancel discards the draft. Unsaved drafts do not survive app termination. Draft set fields preserve raw text so invalid nonblank input blocks checking a set complete; blank fields can accept preview values with Done; reps and weight remain the only logged values. Removing an exercise only changes the draft, never the exercise library or history. Never put business rules in views. Every custom view has an in-memory-data preview.

## Load Coach rules

`LoadCoachConfig` centralizes starter constants: rep range 8–12, +5 lb progression, 3-session plateau window, 2 consecutive plateau checks, 2 low-rep sessions, 10% deload, nearest-5-lb rounding. These are placeholders for the Load Coach team to tune.

`LoadCoachEngine` imports Foundation only. Input is sessions for one exercise, oldest to newest. Empty sessions and invalid sets are ignored. The adapter excludes sessions without the selected exercise. Workout reviews, inline coaching for active workouts, and previous-set references use the same normalized saved workout name (trimmed and case-insensitive), so separate named routines do not overwrite each other’s targets. The global per-exercise adapter remains available for engine fixtures.

- No history: 0 lb, 8 reps, Hold, “Log your first session”.
- Every set reaches at least 12 reps: add 5 lb and target 8 reps.
- Otherwise hold the top-set weight and target one more rep, clamped to 8–12.
- Plateau: each session's best weight × reps fails to improve over its predecessor across the last 3 sessions.
- Two consecutive overlapping plateau windows (at least 4 sessions), or top sets below 8 reps twice: deload 10%, round to nearest 5 lb (ties away from zero), target 8 reps. The rounded target never exceeds the previous load. User-facing reasons state the actual reduction in pounds (after rounding), or explain when rounding gives no reduction; percentages stay in the configuration.
- Precedence: Deload → Plateau → Progress → Hold. Top set means heaviest weight, ties resolved by highest reps. Suggestions are advisory; they do not modify logged sets. No-history suggestions are starting placeholders, not personalized load prescriptions.

## Workout-focused coaching

Load Coach groups saved sessions by workout name and leads with one recap/review per workout, latest first, rather than listing the entire exercise catalog. Each review includes the last session’s sets, exercises, volume and duration; a narrative grounded in logged sets; a recap of two key lifts; targets for every exercise under “Your next workout”; and expandable reasons. The per-exercise engine rules remain unchanged. Mixed workouts get individual increases/holds/reductions, never a blanket change to every lift.

Only valid saved sets enter reviews. Exercises skipped in the latest session do not receive a failure recommendation. Unlogged templates show a first-session prompt without fabricated starting weights. Renaming a routine starts a new name-based review group; old sessions remain under their saved names. Same-named routines share a group. No new fields or schema migration are needed.

`WorkoutCoachReview` and `WorkoutExerciseAdvice` are plain values with no SwiftUI/SwiftData imports. The model adapter builds them from saved sessions; views only display them. Suggestions never alter logged sets or templates.

## Training Path rules

`TrainingPathConfig` centralizes starter constants: 4-week phases, 1 recovery week, 80% advance threshold, 3-hit unlock streak, 2–5 days per week, levels Foundation/Development/Performance, 2 phases per level for beginners and 1 for intermediates, sets × reps by goal (strength 4×6, muscle 3×10, general 3×12; level 1 uses one set fewer and each later level adds one). These are placeholders for the Training Path team to tune.

The pure services import Foundation only. Training Path reads saved `WorkoutSession`s (the same records Load Coach reads) and never modifies sessions, sets or library exercises. Shared models gain no fields; the three Training Path models are separate schema entities.

- Profile: goal, experience, days per week, equipment and focus. Bodyweight is always available. Sessions saved before the profile's creation date are ignored.
- Path: full-body Day A/B under 4 days per week, Upper/Lower at 4+. Movement slots whose exercises need missing equipment are left out.
- Completion: each training week's rate is min(1, sessions saved ÷ days per week); the phase rate is the average of its 4 weeks. Recovery-week sessions don't count. At least 80% advances, otherwise the phase repeats. The decision takes effect after the recovery week, and ended phases are caught up in order. After the last phase the path is complete.
- Unlocks: variation ladders use only the original 15 curated exercises (Leg Press → Squat, Hip Thrust → Romanian Deadlift → Deadlift, Lat Pulldown → Pull-up; the rest are single-tier). A target is met when at least the planned set count reaches the target reps; weight is left to Load Coach. A hit adds one to the streak and a miss resets it. Three hits unlock the next tier the user's equipment allows and restart the streak. Unlocks never decrease. An exercise missing from a session doesn't count as a hit or a miss.
- Idempotency: `TrainingProgressRepository.sync` records each processed session ID, so repeated syncs never inflate streaks.
- Templates: Training Path creates and owns “Training Path · …” workout templates for the current phase. It rewrites them only when the plan changes (new level or unlock). Changing the plan restarts at Level 1 and keeps unlocks.

## Validation

```sh
xcodebuild build -project OverLoad.xcodeproj -scheme OverLoad \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
xcodebuild test -project OverLoad.xcodeproj -scheme OverLoad \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' CODE_SIGNING_ALLOWED=NO
```

Use an installed iPhone simulator (iOS 17+); substitute its name if needed. CI selects an available iPhone automatically and runs the Swift Testing target under the required `build` job. Keep that check enabled.

## Exercise library

`ExerciseLibrary.definitions` contains 82 strength exercises across machines, cables, dumbbells, barbells and bodyweight. Equipment is catalog metadata matched by normalized name; the shared SwiftData Exercise model is unchanged. The picker combines equipment filters with name/muscle/equipment search. Original exercise names stay stable so Training Path ladders and saved references continue to work.

`seedMissing(in:)` runs on container setup, inserting missing catalog names without replacing existing IDs, names, muscles, custom exercises, sessions or templates. Name matching is case-insensitive and trims whitespace; repeated launches do not add duplicates. Catalog expansion applies to existing stores as well as fresh installs. Training Path continues using its curated ladder subset; manual workout templates can use the full library.

## Reusable workouts and timing

Workout → Create Workout builds a reusable named routine such as Pull. The editor manages exercise order, planned sets (1–10), and target reps (1–100) without mutating saved models until Save. Cancel leaves the template unchanged.

Start copies the template into a session draft. Planned rows have blank reps/weight; the target is a placeholder and the last saved session for each exercise supplies a previous-set reference. Users enter reps/weight or accept preview values with Done and explicitly check performed sets. Finish requires at least one completed set and saves only checked rows; finishing with unchecked rows requires confirmation. Actual logging never modifies the template. Empty workouts remain available.

Elapsed time uses the difference between start and current Date, so backgrounding does not pause the clock. Finish snapshots the name, actual sets, and elapsed seconds into history. Existing sessions retain “Workout” and an unknown duration (shown as “Not recorded”); new schema fields have defaults or are optional. Saved names and duration survive template edits/deletion. Drafts/timers do not survive process termination.

## Active workout completion

`DraftSet.isCompleted` is draft-only UI state, not a persisted rating or a change to the shared schema. Only valid reps/weight can be checked; Done fills blank fields from the preview before validating. Editing either field clears completion; copying previous values also leaves the row unchecked. Previous values are stored as typed draft metadata alongside the display reference.

The view model derives completed-set count, pending sets, and completed volume. The active layout groups timer/progress into one panel and shows Set/Reps/Weight/Done column labels once per exercise. Completed rows keep their checkmark and green set number without repeating status text. Template and exercise deletion live in options menus to keep primary actions clear. The screen shows overall/per-exercise progress and a pinned Finish action. Unchecked rows, even with valid numbers, never enter History or Load Coach. The Finish confirmation explains skipped rows; users can return to logging instead. New sets start unchecked even when values are copied from the last set.

## Collaboration

Work toward `dev` on a feature branch. Keep building and committing; open a PR only when the user says the work is ready. Then let CI pass before merging into `dev`, and use a separate PR to promote to `main`. Load Coach and Training Path teams own their feature folders; coordinate changes to shared models, persistence, workout and history. Training Path logic stays in `Features/TrainingPath/` and follows the rules above.

Commit sources, assets, project configuration, and shared schemes. Keep build output, personal Xcode settings, and secrets out of Git. Preserve unrelated user changes.

## Appearance

The app defaults to Dark; users can choose System or Light in Settings. Named color assets centralize the palette: dark background #121212, surface #1E1E1E, text #F5F5F5 and secondary #9A9A9A; light background #F4F5F0, surface #FFFFFF, text #121212 and secondary #5F6358. Primary buttons use #C6F432 with #121212 labels in both appearances. Links/progress use #C6F432 in dark mode and #4D7C0F in light mode. Warning/plateau uses #FF9F1C dark and #C26A00 light; deload retains blue. Use AppTheme, AppList/AppForm and AccentButtonStyle for new UI.

## Settings and units

Settings gear is available from Workout and Load Coach. AppStorage remembers System/Light/Dark appearance and pounds/kilograms. Apply preferredColorScheme at the window content and settings sheet. SwiftData, coach rules and draft weight calculations always use pounds. DraftSet converts editable text to/from the selected unit, retaining original numeric weight through display-only conversions so switching units does not round saved weights or clear completion. Editing text clears that retained value and completion. Previous values, coach copy, history and volume display use WeightUnit. Converted display values use at most two decimals; coach increments remain the configured pound-based rules. No schema change or destructive settings actions.

Active set rows use ID-resolved bindings through WorkoutViewModel.draftSet/updateSet/removeSets. Late text-field updates after Finish, Cancel or removal are ignored once their set is gone. High positive rep counts such as 100 remain valid.

## Quick set completion

Tapping a set’s Done checkmark fills only blank fields from the visible preview, then completes the set. Preview values use the latest earlier completed valid set in that exercise; otherwise planned reps (or previous reps/8) and previous-session weight (or zero/bodyweight). Invalid nonblank values block completion and are never overwritten. DraftSet.complete/canComplete and WorkoutViewModel.defaults own these rules. Defaults always carry pounds and convert into the selected input unit. Keyboard Done only dismisses the keyboard.

Recap observations describe recorded top sets, repeated top-set results, rep drops at the same weight, or uniform sets reaching the progression target. They never infer fatigue, form, injury, or recovery. Lead with a low-rep deload when present; otherwise recognize a progression and then explain the highest-priority remaining adjustment. All weight amounts in recap copy pass through the selected-unit formatter.
