# Gym App Winter - Codebase Roadmap

Welcome to the `gym_app_winter` codebase roadmap! This document provides a comprehensive overview of the `lib` folder architecture, patterns, and conventions to help AI agents or orchestrators effectively navigate, understand, and modify the application.

## 📌 Project Overview
This project is a fitness tracking Flutter application. It allows users to track workouts, log exercises (sets, reps, weight, time), explore and create routines, browse exercises, and view workout history and stats. It features an active workout tracker that can be minimized while navigating the app, alongside custom exercise creation and rest timers.

### 🛠 Core Technologies
- **Framework:** Flutter (Dart)
- **Local Database:** [Drift](https://drift.simonbinder.eu/) (SQLite wrapper)
- **Routing:** `go_router`
- **State Management:** Singleton-based `ChangeNotifier` (`WorkoutManager`, `RestTimerNotifier`)
- **Theming:** Material 3 (with custom ThemeExtensions for components like RestTimer)

---

## 📂 Directory Structure (`lib/`)

### 1. `main.dart`
The entry point of the application. It initializes the app, configures responsive text scaling, handles theme switching via `SharedPreferences`, and sets up the `MaterialApp.router` using `go_router`. It wraps the app in a `Stack` to display the globally accessible `MinimizedWorkoutBar`.

### 2. `database/`
Handles all local persistence.
- **`database.dart` & `database.g.dart`**: Contains the Drift database configuration, schema definitions, and generated code. The schema has **7 tables**: `Exercises`, `MuscleGroups`, `ExerciseMuscleGroups`, `Workouts`, `ExerciseLogs`, `Routines`, `RoutineExercises`. Also defines helper result classes (`ExerciseLogWithWorkout`, `LogWithWorkoutAndExercise`, `MuscleTarget`, `RoutineWithExercises`).
- **`database_service.dart`**: A singleton wrapper around `AppDatabase` to provide global access to database operations.

### 3. `datamodel/`
Contains plain Dart classes representing core in-memory business entities (independent of Drift schema classes).
- **`exercise.dart`**: Exercise data (name, muscle group, etc.) used in-session and in UI state.
- **`ExerciseLog.dart`**: Represents a logged exercise in a session.
- **`ExerciseLogEntry.dart`**: Represents a single set entry within an exercise log.
- **`Workout.dart`**: Represents an active or completed workout session.
- **`enums.dart`**: Shared enums (e.g. muscle groups, set types).

### 4. `models/`
An additional models layer separate from `datamodel/`.
- **`catalog_exercise.dart`**: `CatalogExercise` — represents an exercise from the browseable exercise catalog (distinct from in-session or DB exercise representations).

### 5. `state/`
Centralized state management using Singletons extending `ChangeNotifier`.
- **`workout_manager.dart`**: The core engine during a workout. Manages the active session (time elapsed, sets completed, volume), minimize/maximize logic, and commits the final session to the database via `DatabaseService`. Key methods: `startWorkout()`, `addLogsForExercise()`, `finishWorkout()`.
- **`rest_timer_notifier.dart`**: Manages the rest countdowns between sets.
- **`bodyweight.dart`**, **`display_name.dart`**, **`weekly_goal.dart`**, **`appearance.dart`**: user settings in `SharedPreferences`, each with a notifier to listen to.

### 6. `navigation/`
Handles all routing logic.
- **`app_router.dart`**: Configures `GoRouter`. All named routes:

| Path | Screen |
|---|---|
| `/splash` | `SplashScreen` (initial location; routes to `/onboarding` or `/`) |
| `/onboarding` | `OnboardingScreen` (first launch only) |
| `/` | `MainScreen` |
| `/active_workout` | `ActiveWorkoutScreen` (slides up) |
| `/add_exercise` | `AddExerciseScreen` (`extra`: `ExercisePick`; pops a `List<CatalogExercise>`) |
| `/workout/:workoutId` | `WorkoutDetailScreen` |
| `/workout_summary` | `WorkoutSummaryScreen` |
| `/workout_history` | `WorkoutHistoryScreen` |
| `/save_workout` | `SaveWorkoutScreen` |
| `/create_routine` | `CreateRoutineScreen` |
| `/explore_routines` | `ExploreRoutinesScreen` |
| `/custom` | `CustomExerciseScreen` (`extra`: exercise to edit; `?name=`; `?for=workout`: removed again if the workout ends without it) |
| `/recently_deleted` | `RecentlyDeletedScreen` |
| `/exercise_page/:exerciseName` | `ExercisePage` |
| `/see_all_history/:exerciseName` | `SeeAllHistoryScreen` |
| `/exercise_notes/:exerciseName` | `ExerciseNotesScreen` |
| `/export_history` | `ExportHistoryScreen` |

### 7. `screens/`
Top-level UI pages, one per route. Full list:
- **`splash_screen.dart`**: The icon while the app starts, in the same place as on the iOS launch screen (`LaunchScreen.storyboard`, `LaunchImage`, `LaunchBackground`); decides between onboarding and the main shell.
- **`onboarding_screen.dart`**: First launch: name and body weight (can be skipped), weekly goal, then the empty week. Saved after the goal.
- **`main_screen.dart`**: Root shell with bottom nav; hosts the tab layout.
- **`workout_tab.dart`**: Home tab: "Workout" title, `HomeStartPanel` (week bar + Start), History row, My Routines (Create / Explore + list). The whole tab is one `CustomScrollView`.
- **`exercises_tab_landing.dart`**: The Exercises tab: the user's exercises by last use, with search, muscle filter and swipe to delete.
- **`stats_tab.dart`**: Stats tab — one rolling period (7 days, 4 weeks, 12 months, all time) drives its three cards. Aggregation lives in `lib/utils/stats_utils.dart`; cards take precomputed data.
- **`profile_tab.dart`**: Profile tab: name and totals, weekly goal, body weight, appearance, export, clear history, credits. Its sheets are in `widgets/profile_sheets.dart`.
- **`active_workout_screen.dart`**: The live workout session view: header with the running time, all exercise cards, and a bottom bar that follows the moment (exercises + rest, running rest, running timed set).
- **`add_exercise_screen.dart`**: Choose one or more exercises for a workout, a routine, a past workout or the Exercises tab (`PickFor`), or a replacement. Only the Exercises tab writes rows at once; a workout gets `PendingCatalogEntry`s.
- **`workout_summary_screen.dart`**: After saving: records, this week, what was better, totals. Rules in `utils/workout_summary.dart`.
- **`save_workout_screen.dart`**: What will be saved, start, end and duration, and a description.
- **`workout_history_screen.dart`**: Every past workout by month, with search and `HistoryCalendar` ("Find a day"). Its maths is in `utils/workout_history.dart`.
- **`exercise_notes_screen.dart`**: `/exercise_notes/:exerciseName`, every note on one exercise, newest first (tiles open the workout).
- **`workout_detail_screen.dart`**: One past workout; view with records and volume, delete with Undo, plus Edit mode (times, description, sets, exercise notes, add exercises via `/add_exercise` with `PickFor.pastWorkout`), saved via `ensureExerciseRow()` for added exercises then `updateWorkoutWithLogs()`.
- **`see_all_history_screen.dart`**: Full history for a specific exercise.
- **`exercise_page.dart`**: One exercise: best, last time, progress, earlier sessions, notes, and "Log sets".
- **`explore_routines_screen.dart`**: The ready-made routines in groups (`constants/ready_made_routines.dart`), to add one or a whole group.
- **`create_routine_screen.dart`**: New or edit routine; added exercises start with the sets of the last time.
- **`custom_exercise_screen.dart`**: Create a custom exercise, or edit one (route `extra`: the `Exercise` row; name, muscles and type; a type change warns first).
- **`recently_deleted_screen.dart`**: Deleted exercises: bring back (with Undo) or delete for good.
- **`export_history_screen.dart`**: Choose scope (all / one exercise) and format (CSV / JSON), then share.

### 8. `widgets/`
Reusable UI components. Organized by concern:

**Active Workout / Logging**
- `log_set_card.dart`: Set-logging form with weighted / bodyweight / timed variants (`LogSetCardVariant`).
- `bottom_action_bar.dart`: Fixed bar for a page's main button, and `ActionPage` (page with that bar).
- `pop_in.dart`: The small jump of a reward; still with "reduce motion".
- `swipe_to_remove.dart`: Set row that slides left to show "Remove".
- `wheel_sheets.dart`: Sheets with wheels: target / time of a timed set, start time of the workout.
- `minimized_workout_bar.dart`: Floating bar shown when a workout is minimized.
- `discard_workout_dialog.dart`: Confirmation dialog for discarding an active workout.

**Stats / Insights**
- `stats_volume_card.dart`: Volume, comparison with the time before, a bar per part of the period, totals, and the sheet that explains the numbers.
- `stats_muscles_card.dart`: **Sets** per muscle (1 for the main muscle, 0.5 for the others): body, balance, over time.
- `stats_exercises_card.dart`: Exercises by volume, or by heaviest set.
- `body_figure.dart` (shapes in `constants/body_shapes.dart`), `balance_chart.dart`: the body picture and the radar.
- `history_row.dart`, `history_calendar.dart`: a workout in History, and its calendar. `week_card.dart`: this week and the goal (summary, onboarding). `workout_parts.dart`: totals, times and description, shared by Save workout, the summary and a past workout.
- `exercise_progress_card.dart`: Progress chart of the exercise page; its maths is in `utils/exercise_progress.dart`.
- `log_sets_sheet.dart`: "Log sets" on the exercise page, around `LogSetCard(isLogSheet: true)`.
- `rest_controls.dart`: `RestButton` and `RestPill`. `entry_row.dart`, `entry_list_page.dart`: rows of sessions and notes, and the pages that list them all.

**Lists / Tiles**

**Layout / Shared**
- `bottom_navigation_bar.dart`: Custom bottom nav bar widget.
- `app_button.dart`, `app_card.dart`, `app_sheet.dart`: shared parts of the new design (buttons, cards, list cards, bottom sheets, Undo message).
- `exercise_list_parts.dart` (muscle filter, list section, empty card), `app_name_field.dart` (name of a routine or exercise), `app_search_field.dart` (History, Add exercises, Exercises tab), `app_reorder_list.dart` (order by handles, in a sheet).
- `app_segments.dart` (switch between views), `start_workout_dock.dart` ("Start workout" above the tab bar; Workout tab and empty Stats tab).
- `home_history_tile.dart`, `training_heatmap.dart`: Home top: 9 weeks of training, the weekly streak (`utils/streak_utils.dart`) and the records this month.
- `bouncing_button.dart`: Button with a bounce animation.

### 9. `theme/` & `constants/`
Manages visual identity.
- **`theme/`**: `app_palette.dart` (colours, `context.palette`), `app_text.dart` (text styles, distances), `app_theme.dart` (the Material theme made from them). DM Sans is in `assets/fonts/`.
- **`constants/app_info.dart`**: version shown in Profile, privacy policy address, credit of the body picture.
- **`constants/muscles.dart`**: `muscleRegions` and `allMuscles`, the one list of muscles (picker, catalog test, row order in Stats).

### 10. `utils/`
- **`responsive_helper.dart`**: Scales sizes against a 390×844 design base (`w()`, `h()`, `sp()`). Safe to call before `init()` — returns values unscaled, which keeps widget tests working.
- **`exercise_choices.dart`**: the exercises to choose from (app list and own), their muscle group, and search.
- **`volume_utils.dart`**: `calcSetVolume()` — the single source of truth for set volume (adds user bodyweight for bodyweight exercises).

### 11. `services/`
- **`notification_service.dart`**: Singleton wrapping `flutter_local_notifications`; fires the rest-timer-complete notification. Initialized in `main()`.
- **`live_workout.dart`**: The live workout notification: builds its content from `WorkoutManager` and `RestTimerNotifier`, and passes button presses back. Drawn by `ios/LiveWorkout/` (widget extension) + `ios/Runner/LiveWorkoutController.swift`, and `LiveWorkoutService.kt` on Android. Attached by the splash screen after a draft is restored.
- **`export_service.dart`**: Builds CSV/JSON from workout history and hands it to the native share sheet.

### 12. `test/`
- `workout_manager_test.dart`, `widget_test.dart` (bottom nav). Run with `flutter test`. Coverage is thin — see Known Issues in `PROJECT_STATE.md`.

---

## 🧠 Architectural Patterns & Workflows

### The "Active Workout" Lifecycle
1. **Start:** User initiates a workout. `WorkoutManager().startWorkout()` is called. The timer begins.
2. **Minimize/Maximize:** The user can minimize the workout. `ActiveWorkoutScreen` pops, but `WorkoutManager` keeps running. The global `MinimizedWorkoutBar` in `main.dart` detects `WorkoutManager().isActive` and appears.
3. **Logging Sets:** As the user logs a set in `log_set_card.dart`, it updates local state in `WorkoutManager` via `addLogsForExercise()`.
4. **Finish:** User finishes. `WorkoutManager().finishWorkout()` writes the `Workout`, `Exercises`, and `ExerciseLogs` to the Drift database in a batch operation.

### Data Flow (UI -> State -> DB)
1. **Read:** Screens query the Drift database directly (via `FutureBuilder` or `StreamBuilder`) for history and catalog data, or read from `WorkoutManager` for live active-session data.
2. **Write:** UI interacts with `WorkoutManager` for temporary session data. Persistent changes (deleting history, saving routines, custom exercises) go through `DatabaseService().db.<method>`.

### Routines
Routines are stored in the `Routines` and `RoutineExercises` tables. Users can create them via `CreateRoutineScreen` or browse pre-built ones via `ExploreRoutinesScreen`. Loading a routine pre-populates the active workout session.

---

## 🤖 Agent Navigation Guide
- **Adding a new UI screen:** Create it in `/screens`, add its route to `app_router.dart`, navigate with `GoRouter.of(context).push('/your_route')`.
- **Altering the database schema:** Update table definitions in `database.dart`, then run `dart run build_runner build` to regenerate `database.g.dart`.
- **Adding a new workout metric or rule:** Modify `workout_manager.dart` — it is the centralized brain for all active workout logic.
- **Adding a stat:** Put the maths in `stats_utils.dart` (tested) and show it in one of the three Stats cards. Never add kg and seconds together.
- **Styling new components:** Always use `Theme.of(context).colorScheme` to support dark/light mode seamlessly.
