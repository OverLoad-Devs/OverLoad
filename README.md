# OverLoad

An iOS 17+ SwiftUI workout app for CSC 211, using SwiftData and no third-party dependencies.

## Run

1. Clone this repository and open `OverLoad.xcodeproj`.
2. Use Xcode 27 (matching the committed project format and CI). Install an iOS simulator runtime.
3. Select the shared **OverLoad** scheme and an iPhone simulator running iOS 17+.
4. Press **Command-R**. No API keys, environment files, or development team are needed for the simulator. Physical devices require your own signing team.

The app includes 82 exercises and adds missing built-ins to existing installs without replacing saved exercises or workouts. Start a workout, search exercises by name or muscle group, add sets, enter reps and pounds, and finish to save. Blank or invalid set fields show a message and cannot be checked complete. Remove draft exercises with the trash button, or swipe a set to delete it. Finishing shows a saved-workout summary. Saved sessions appear in History and inform Load Coach suggestions and Training Path progress. Cancel discards the draft; drafts do not survive app termination.

## Tests and collaboration

Press **Command-U** to run the Swift Testing suite in `OverLoadTests`. CI builds and tests on pushes to `dev` and pull requests into `main`. Build on a feature branch, then open a PR into `dev` when the work is ready. Promote reviewed work from `dev` to `main` through a separate passing PR. See [AGENTS.md](AGENTS.md) for model fields, folder ownership, validation commands, and the starter Load Coach rules.

## Create and run a reusable workout

1. Open **Workout → Create Workout**, name it (for example, **Pull**), and add exercises.
2. Choose each exercise’s planned set count and target reps. Use **Edit** to reorder exercises, then **Save**.
3. Tap **Start** on that workout. Its exercises and set rows are already laid out, and the elapsed timer starts.
4. Enter actual reps and pounds for each set. Previous logged reps/weights appear as a reference when available. Tap the checkmark after performing a set. Use **Use previous** to copy the last logged values, then check the set when done. Unchecked rows can remain, but will not be saved.
5. Tap **Finish Workout**. Confirm if any rows are still unchecked. History keeps the workout name, duration, every set’s weight/reps, and total volume.

Edit or delete a saved workout routine without changing past sessions. You can still start an empty workout. The timer includes time outside the app, but an unfinished session is lost if the app is terminated.


## Track workout progress

The active workout shows elapsed time, completed sets, a progress bar, and volume from checked sets only. Each exercise also shows its completed/planned count. The Finish button stays at the bottom while you scroll.

Changing reps or weight clears that row’s checkmark so you can confirm the edited values. You can undo a completed set by tapping its checkmark again. Finish saves only checked rows to History and Load Coach; it asks for confirmation before leaving unchecked rows behind.

## Follow a Training Path

1. Open **Training Path** and follow the three setup steps:
   - **Goal**: pick Build muscle, Improve strength, Increase endurance or Overall fitness, plus your experience and training focus.
   - **Weekly availability**: tap the days you can train (at least 2). Each day shows its suggested workout; beyond 5 days, the extras are flexible.
   - **Available equipment**: tap equipment in the 3D gym (drag to turn, pinch to zoom) or use the buttons below it, or choose **No equipment — bodyweight only**. The preview shows the exercises you'll get. Then tap **Finish Setup**.
2. Your current phase's workouts appear in the Workout tab as **Training Path · Day A**, **Day B** (or **Upper**/**Lower**). Start and finish them as usual.
3. Each phase lasts 4 weeks, followed by a recovery week. Average at least 80% of your planned weekly workouts to advance; otherwise the phase repeats.
4. Hit an exercise's target (planned sets at target reps) in 3 sessions in a row to unlock its harder variation, such as Leg Press → Squat. A miss resets the streak; unlocked variations stay unlocked.
5. Use **Change Plan** to update your choices; the setup opens with your saved answers. Phase timing restarts and unlocks are kept.

Missing equipment swaps in an alternative such as Goblet Squat or Push-up. Alternatives don't count toward unlock streaks. Treadmills and bikes are saved with your profile but don't change the strength plan yet.

## Exercise library

When adding an exercise, use **Equipment** to browse **Machines**, **Cables**, **Dumbbells**, **Barbells**, or **Bodyweight**. Search also matches names and muscle groups, and combines with the equipment filter.

Machine options include chest press, pec deck, shoulder press, machine rows, hack squat, leg press, leg extension, seated/lying leg curls, glute drive, calf raises, Smith machine variations, and ab crunch. All use the existing reps-and-pounds logging and Load Coach history.

The expanded library is available in both the workout-template editor and active workouts. Training Path keeps its existing curated exercise ladders.

## Workout coaching

**Load Coach** reviews your saved workouts rather than showing every exercise in the catalog. Each workout gets a last-session recap, a short coaching summary, and key changes for next time. Expand **Full plan and reasons** for all exercise targets and their explanations.

Targets are specific to each lift: a workout can include increases, steady loads, and lighter targets together. Reviews and inline workout hints use sessions saved under the same workout name. New routines ask you to log a session first; renaming a routine creates a new review group while keeping the old history.


## Appearance

The app defaults to Dark; Settings can follow your device’s light/dark setting, with warm white or charcoal backgrounds and a lime accent. Primary buttons have dark labels on lime; links and progress use a darker green in light mode for readability.

## Settings

Tap the gear in Workout or Load Coach to select **System**, **Light**, or **Dark** appearance and **Pounds** or **Kilograms**. Dark is the default; choices are remembered between launches. Units apply to set entry, previous weights, coaching targets, history, and volume. Switching units preserves saved weights and completed draft sets; editing a weight still requires rechecking the set. Converted targets may contain decimals.
