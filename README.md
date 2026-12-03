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

1. Open **Training Path**, choose your goal, experience, training days per week, equipment and focus, then tap **Create Training Path**.
2. Your current phase's workouts appear in the Workout tab as **Training Path · Day A**, **Day B** (or **Upper**/**Lower**). Start and finish them as usual.
3. Each phase lasts 4 weeks, followed by a recovery week. Average at least 80% of your planned weekly workouts to advance; otherwise the phase repeats.
4. Hit an exercise's target (planned sets at target reps) in 3 sessions in a row to unlock its harder variation, such as Leg Press → Squat. A miss resets the streak; unlocked variations stay unlocked.
5. Use **Change Plan** to update your inputs. Phase timing restarts and unlocks are kept.

## Exercise library

When adding an exercise, use **Equipment** to browse **Machines**, **Cables**, **Dumbbells**, **Barbells**, or **Bodyweight**. Search also matches names and muscle groups, and combines with the equipment filter.

Machine options include chest press, pec deck, shoulder press, machine rows, hack squat, leg press, leg extension, seated/lying leg curls, glute drive, calf raises, Smith machine variations, and ab crunch. All use the existing reps-and-pounds logging and Load Coach history.

The expanded library is available in both the workout-template editor and active workouts. Training Path keeps its existing curated exercise ladders.
