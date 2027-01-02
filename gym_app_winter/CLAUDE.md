# CLAUDE.md

Flutter workout-tracking app (iPhone-only release target). Local-first: all data lives in a Drift/SQLite DB on device, no backend.

## Read these first

- **[PROJECT_STATE.md](PROJECT_STATE.md)** — what's built, in progress, known issues, backlog, DB schema reference. **Update it when work lands** (add a row to "Current Branch Work", bump "Last updated" + session number).
- **[CODEBASE_ROADMAP.md](CODEBASE_ROADMAP.md)** — architecture: `lib/` layout, route table, workout lifecycle, data flow.
- **`../design/DESIGN.md`** — decisions, colours, sizes and drawings for the visual overhaul (FT-28 to FT-30). Read it before any UI work; its status table says what is built.
- `../design.md` (outside this folder, next to the Figma mockups) — a reference design system. Not what the app currently implements; don't apply it unless asked.

The code is the source of truth. If a doc disagrees with the code, trust the code and fix the doc.

## Commands

```sh
flutter pub get
flutter analyze                    # baseline is 3 infos, 0 errors — don't add new ones
flutter test                       # test/ — one file per area; see PROJECT_STATE.md
dart run build_runner build --delete-conflicting-outputs   # after ANY change to lib/database/database.dart
```

Adding a native plugin (e.g. notifications) needs a full cold rebuild, not hot restart.

## Repo layout gotcha

The git root is the **parent** directory (`iteration_n_gym/`), not this folder. Commit paths look like `gym_app_winter/lib/...`.

## Architecture in one breath

- `lib/state/workout_manager.dart` — singleton `ChangeNotifier`, the brain of an active workout (start / log / minimize / finish → batch-writes to DB). Most workout-logic changes go here.
- `lib/database/database.dart` — Drift schema (currently **v15**) + all queries. `database_service.dart` exposes the singleton (`DatabaseService().db`). `database.g.dart` is generated — never hand-edit.
- `lib/navigation/app_router.dart` — every route. New screen = file in `lib/screens/` + route here.
- Screens read the DB directly via `StreamBuilder`/`FutureBuilder`; live session data comes from `WorkoutManager`.
- User prefs (theme, `userBodyweightKg`, `hasCompletedOnboarding`) live in `SharedPreferences`. Write bodyweight via `Bodyweight.set()` (`lib/state/bodyweight.dart`) and the name via `DisplayName.set()`, then listen to `.kg` / `.value`. The same for the weekly goal (`WeeklyGoal.set()` → `.goals`; each goal has its start week) and the theme (`Appearance.set()` → `.mode`). Tabs stay mounted (IndexedStack), so a one-off read in `initState` goes stale.

## Conventions

- **New design (branch `visual-overhaul`):** colours from `context.palette` (`lib/theme/app_palette.dart`), text from `AppText`, distances from `AppSize` (`lib/theme/app_text.dart`), parts from `app_button.dart`, `app_card.dart`, `app_sheet.dart`, `app_segments.dart`. These sizes are fixed points, not `ResponsiveHelper`. DM Sans is bundled; don't add `google_fonts` back. To look at screens without a device: `tool/screenshots.dart`.
- **Colours (screens not redesigned yet):** use `Theme.of(context).colorScheme` (and `lib/palette/color_scheme.dart`). Every UI change must look right in **both light and dark mode** (dark is OLED black).
- **Sizing:** use `ResponsiveHelper` (`.w()`, `.h()`, `.sp()`) — design base is 390×844. It's safe to call without `init()` (returns identity), so widget tests can pump leaf widgets directly. But that means tests lay out at 390×844 even when the view is SE-sized; overflow tests must also set `ResponsiveHelper.screenWidth/Height` to 320×568 (see `stats_tab_test.dart`), since `h()` shrinks faster than `sp()` there.
- **Volume:** always compute via `calcSetVolume()` in `lib/utils/volume_utils.dart` — bodyweight exercises add the user's bodyweight. Raw `reps * weight` is a known past bug. For saved workouts pass the workout's own `Workouts.bodyweightKg` (v14), never the current `Bodyweight.kg`; set that column when inserting a workout.
- **PRs:** only `PrTracker` / `prLogIds` in `lib/utils/pr_utils.dart` decide what a record is: no earlier set had the same or more weight for the same or more reps (reps for bodyweight, time for timed). User decision, session 22; don't re-derive it in a widget.
- **Muscles:** names come only from `allMuscles` (`lib/constants/muscles.dart`). Stats count a set as 1 for the main (first) muscle and 0.5 for each other one via `muscleSets()`; user decision, session 23.
- **Weights** can be fractional: read `weight` from a set map with `setWeight()`, show it with `formatWeight()` (`lib/utils/weight_utils.dart`). Never `as int` / `toInt()`.
- **Exercise variants:** weighted / bodyweight / timed (`LogSetCardVariant`). Features touching sets usually need a branch for each — check all three.
- **Set data maps** are `Map<String, dynamic>` (they carry notes), not `Map<String, int>`.
- **Schema change:** edit tables → bump `schemaVersion` → add a migration step in `onUpgrade` → run build_runner → update the schema table in PROJECT_STATE.md.
- Commits use conventional prefixes (`feat:`, `fix:`, `chore:`) with a body explaining the why.

## Releasing (App Store + Play Store)

Both listings exist; this is an update flow. IDs: iOS `com.laalbaig.fitnesstracker` (team 4HP25MYW82, iPhone only, iOS 15+); Android `com.amaan.fitness_tracker_gym_logbook`.

1. Merge the release branch into `main` (`--no-ff`) and build from `main`.
2. Bump `version:` in `pubspec.yaml`, and the version name in `lib/constants/app_info.dart` (shown in Profile; a test compares them). iOS (`FLUTTER_BUILD_NAME/NUMBER`) and Android (`flutter.versionCode`) both read `pubspec.yaml`. The build number must exceed **every** build ever uploaded to either store (Play counts uploads that never went live — check App bundle explorer). The version name must be higher than the last one Apple approved, or the upload is refused.
3. `flutter analyze` (baseline 3 infos, 0 errors) and `flutter test`.
4. `flutter clean && flutter pub get` (always, if native plugins changed since the last release), then `flutter build ipa --release` and `flutter build appbundle --release`.
5. iOS: Xcode → Window → Organizer → `build/ios/archive/Runner.xcarchive` → Distribute → App Store Connect. Then TestFlight → + Version → attach build → Submit for Review.
6. Android: upload `build/app/outputs/bundle/release/app-release.aab` to Internal testing, then promote to Production as a staged rollout.
7. After submitting, tag the release commit: `git tag v1.1.0+7` (format `vX.Y.Z+N`).

Traps:
- **Live workout notification:** the iOS extension `com.laalbaig.fitnesstracker.LiveWorkout` needs its own App ID and profile (automatic signing makes them on the first archive). Its version comes from `pubspec.yaml` too. Play Console asks for a declaration for the "health" foreground service (App content → Foreground service permissions) before the first release with it.
- **Debug-signed AAB:** `android/app/build.gradle.kts` silently falls back to debug signing when `android/key.properties` (git-ignored → `~/upload-keystore.jks`) is missing; Play rejects it. Verify with `keytool -printcert -jarfile app-release.aab` — the owner must not be `CN=Android Debug`.
- **Schema change = data-loss risk.** No backend, so a broken migration destroys user data for good. Before going wide: install the live store build, log data, install the new build over it (TestFlight / Play internal), and check history, stats and exercises. Keep a migration test from the previous shipped schema (see `test/database_exercise_id_test.dart`).
- Adding a native plugin needs a cold build; a hot restart won't load it.

## Known traps

- An `Exercises` row does not always have the catalog's id: rows first logged from a routine have `<time>_<hash>`. When comparing a catalog entry with stored rows, match by id **or** name.
- `ExerciseLogs` link to exercises by **`exerciseId`** (v13; nullable, not a declared FK). Always set it when inserting logs. `exerciseName` is only a display snapshot. Permanent delete nulls the id and relabels logs `"[Name] (Deleted)"` (`_detachLogs`). Routes still pass names; resolve with `resolveExerciseId()`.
- Exercise visibility uses two flags: `isDeleted` + `isTracked`. "Recently Deleted" = `isDeleted && isTracked`; `isDeleted && !isTracked` is a hidden limbo state. Get this wrong and duplicate-name checks misfire.
- Timed sets: only mark `isCompleted` when duration ≥ 1000 ms, or zero-length sets leak into the DB.
- Timed set maps: `time` = seconds done, `targetTime` = seconds to stop at (never counts as done), `runningSinceMs` = running. `WorkoutManager` owns the stopping (`_armSetAlarm` / `_onSetAlarm`); `LogSetCard` only displays it, because the page with the cards may be closed.
- `SystemSound.play(SystemSoundType.alert)` is silent on iOS and Android. For an audible alert use a notification with `presentSound: true` (`NotificationService.playSetComplete` / `playRestComplete`). This works in the foreground only because `AppDelegate.swift` sets `UNUserNotificationCenter.current().delegate`; without it iOS drops the sound.
- A set is saved when it has valid values for its type (`WorkoutManager._isSetLogged` → `_hasSetValues`), ticked or not. The tick is progress + rest timer only; don't make saving depend on it (user decision, session 16). Exception: values a routine or "Add set" filled in (`isPrefilled: 1` in the set map) are a greyed-out suggestion and count only once ticked or edited (user decision, session 22).
- `Exercises.category` is not just a label: `Cardio` makes an exercise timed (`variantFor`). When muscles change, pick the category with `categoryForType()`.
- A custom exercise's type can change, so never read a saved set with the exercise's own type: use `loggedVariant(log, currentVariant)`. Sets from before the change carry `ExerciseLogs.loggedAs`; keep it when rewriting logs.
- Renaming an exercise must update `ExerciseLogs`, `RoutineExercises` and the active workout: use `updateCustomExercise()` plus `WorkoutManager.renameExercise()`.
- Live workout notification: Dart decides everything (`LiveWorkout.content()`, `WorkoutManager.perform()`); Swift and Kotlin only draw. A new content key must be added in `LiveWorkoutShared.swift` and `LiveWorkoutService.kt` too. Code that changes sets outside `LogSetCard` must bump `setsChangedOutside`, or the card on screen writes its old rows back.
- `LiveWorkoutIntent` runs in the app's process, which iOS may start without a window and so without Dart. Such presses wait in `UserDefaults` until `LiveWorkout.attach()`.
- Sets entered in "Log sets" on the exercise page are **loose** (`WorkoutManager.looseLogsOf`), apart from the active workout's own sets even for the same exercise. Code that goes over all running or timed sets must cover both maps.
- Adding an exercise to a workout must not write `Exercises` rows. Register a `PendingCatalogEntry`; `finishWorkout` applies it only if the exercise was logged.
- Widget tests that touch the DB: use `AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true))` and do DB work inside `tester.runAsync`, or `db.close()` hangs the test forever.
- Migration steps must be safe to re-run. drift_sqflite runs `onUpgrade` without a transaction and writes `user_version` only after the whole open succeeds, so an interrupted first launch leaves new columns in place under the old version. A bare `addColumn` then throws on every launch and the DB never opens. Guard with `_hasColumn()`, and keep backfills from overwriting data (see the v13 step).
- Exercise metadata (`exerciseType`/`trackingType`) can be null on old rows; `backfillExerciseMetadata()` repairs at startup — preserve that path.
