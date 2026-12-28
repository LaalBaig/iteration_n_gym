# Project State — gym_app_winter

> Last updated: 2026-12-28 (session 22)
> Branch: `main` | Version: `1.1.0+7` | DB schema: v14
> Live in stores: `1.0.1+5` (schema v12, commit 4ad1d21) — assumed, not confirmed in the consoles

---

## What this file is

A living tracker of what's been built, what's in progress, and what's planned. Update it as work lands. It is not an architecture reference — see `CODEBASE_ROADMAP.md` for that.

---

## Current Branch Work (merged to `main`)

| Area | Status | Notes |
|---|---|---|
| Stats dashboard — modular insight widgets | ✅ Done | `personal_records_card`, `top_exercises_card`, `muscle_group_focus_card`, `muscle_volume_heatmap`, `progress_chart` |
| Time column in `ExerciseLogs` schema (v11 migration) | ✅ Done | Migration moves timed exercise data from `weight` to `time` column |
| `shared_preferences` plugin registered | ✅ Done | Used for theme persistence in `main.dart` |
| Custom exercise creation — bug fixes | ✅ Done | 7 bugs fixed: dead route (`/add` → `/add_exercise`), stale `exerciseType` on Time-based toggle, `_isSaving` not reset on success, `maxLength: 50` on name field, soft-deleted name bypass warning, ID collision (`ms + random`), perf (targeted query + cached JSON) |
| Custom exercise creation — soft-delete collision fix | ✅ Done | `isSoftDeleted` check was matching `isDeleted=true, isTracked=false` (hidden limbo state) — fixed to require `isTracked=true` to match what's actually visible in Recently Deleted |
| Custom exercise delete — two-step choice dialog | ✅ Done | Replaces generic "Are you sure?" for custom exercises. First dialog: "Remove from catalogue" (soft-delete → Recently Deleted, history intact) or "Delete permanently". Permanent path shows a second dialog explaining logs will be relabelled `"[Name] (Deleted)"`. `ExerciseTile` gained `onSoftDelete` callback; `add_exercise_screen` wires both paths. |
| Responsive sizing system | ✅ Done | `ResponsiveHelper` applied across UI; theme constants updated |
| Auto-scroll for newly added exercises | ✅ Done | Active workout + routine screens |
| UI colour consistency pass | ✅ Done | "Add Exercise" button aligned to `WorkoutButtonTop` style (`primary`/`onPrimary`, `elevation: 0`, `cornerRadius: 12`). Routine tile play button switched to tonal `primaryContainer`/`primary` to match icon badges. Dark mode backgrounds made OLED black: `AppColors.backgroundGrey` → `0xFF000000`; `workout_page.dart` scaffold fixed from `surfaceWhite` to `scaffoldBackgroundColor`. |
| Haptic feedback — Start New Workout | ✅ Done | `HapticFeedback.mediumImpact()` on the main `WorkoutButtonTop` tap and the "Start new workout" button inside the active-workout conflict dialog (`workout_button_top.dart`). |
| Splash screen logo + animation polish | ✅ Done | Replaced generic icon with `app_icon_nobg.png` (light) / `app_icon_nobg_white.png` (dark). Removed title text, tagline, and pulse dots. Added mirrored exit animation: `easeInBack` scale-down + fade-out before navigating. |
| Active workout Settings button — Coming Soon placeholder | ✅ Done | Both Settings button instances in `active_workout_screen.dart` now open a modal bottom sheet with a "Coming Soon" message instead of doing nothing. |
| Onboarding flow — name + bodyweight + welcome | ✅ Done | 3-step PageView (`onboarding_screen.dart`): name (with shake+red-border error on empty) → bodyweight in kg (with back button) → animated welcome screen (staggered icon/glow/text entrance, pulsing glow ring, "Start Training" CTA). Shown once on first launch (`hasCompletedOnboarding` pref). Splash routes to `/onboarding` or `/`. Profile tab gains Bodyweight row (`userBodyweightKg` double pref, editable). Profile Danger Zone gains "Reset Onboarding" row for testing. |
| Bodyweight exercise volume calc | ✅ Done | `calcSetVolume()` utility in `lib/utils/volume_utils.dart`. Formula: `(bodyweightKg + additionalWeight) × reps` for bodyweight exercises. Applied to `WorkoutManager.totalVolume` (loads bw from prefs on `startWorkout`), `WorkoutSummaryCard`, `TopExercisesCard`, `MuscleVolumeHeatmap`, and Weekly Volume Trend bars in `StatsTab` (converted to `StatefulWidget`, loads bw in `initState`). |
| Exercise notes (per exercise, per session) | ✅ Done | `notes` nullable TEXT column in `ExerciseLogs` (schema v12). One note per exercise per workout (not per set). Tappable "Add note..." row in `LogSetCard` header (active workout only); opens bottom sheet (200-char, Save/Clear). `WorkoutManager` stores notes in `_exerciseNotes: Map<String, String>` — cleared on start/discard/finish, transferred on replace. Note written to set 1's `notes` column in DB. Displayed in: workout history screen (inline under each exercise's sets line) and exercise history `HistoryTile` (italic + notes icon below sets, capped at 2 lines). History tile height bumped to 280. Set data maps changed from `Map<String, int>` to `Map<String, dynamic>` throughout. |
| Rest timer notification | ✅ Done | `flutter_local_notifications ^22.0.1` added. `NotificationService` singleton (`lib/services/notification_service.dart`) initialized in `main()`. Fires local push notification on timer completion alongside existing haptic + snackbar. Android: `POST_NOTIFICATIONS` permission in manifest + runtime request for API 33+. iOS: permission requested on first launch via `DarwinInitializationSettings`. Requires full cold build (not hot restart) after adding the plugin. Finetuned in roadmap groups 1–2 (below). |
| Rest timer button UI wobble | ✅ Done | Label wrapped in `SizedBox(width: 36)` with `FontFeature.tabularFigures()` and `textAlign: center`. Button no longer resizes when switching between "Rest" and time display, and digit widths are stable as the countdown changes. |
| Workout history — minimized-by-default cards | ✅ Done | `workout_history_screen.dart` refactored: per-item `Container` extracted into a new `_WorkoutHistoryCard` `StatefulWidget` with local `_expanded` state, defaulting to `false`. Header (date/time/duration) is always visible and tappable to toggle; a rotating chevron indicates state. Full exercise/set breakdown (previously always rendered) now lives inside an `AnimatedSize` that only builds when expanded. Delete icon still works independently via its own `GestureDetector`. |
| Export workout history (CSV/JSON) | ✅ Done | New "DATA" section in `profile_tab.dart` → "Export Workout History" row → `/export_history` route (`export_history_screen.dart`). Flow: scope (All Workouts vs. Specific Exercise, with a searchable bottom-sheet exercise picker) → format (CSV/JSON) → "Export & Share" triggers `lib/services/export_service.dart`, which builds the file from `watchAllLogsWithWorkoutAndExercise()` and hands it to the native share sheet via `share_plus`. CSV uses the `csv` package (`Csv().encode(...)`, `\r\n` line endings) for correct quoting/escaping of notes; JSON nests sets under exercises under workouts. File written to a temp dir via `path_provider` before sharing. New deps: `path_provider`, `share_plus`, `csv`. |
| `LogSetCard` set-row delete affordance | ✅ Done | Swipe-to-delete on a set row wasn't discoverable, so a visible delete control was added. Landed in two iterations: first a three-dot menu (mark complete/incomplete + delete), then simplified per feedback — weighted/bodyweight rows now show a plain `remove_circle_outline` icon in `colorScheme.primary` (trailing column, sets after the first only) that deletes on tap; manual "mark as complete" toggle was removed entirely for these variants (`_SetData.isCompleted` no longer has a UI control — `WorkoutManager._isSetLogged` already falls back to checking weight/reps/time > 0, so nothing downstream broke). Timed rows keep their play/stop button (drives the stopwatch, couldn't be replaced) and get the same minus button placed under the set number instead. Leading number/PR column factored into shared `_buildSetNumberColumn`; delete button factored into `_buildRemoveSetButton`. |
| Bodyweight exercises missing from weekly volume — bug fix | ✅ Done | Root cause: `WorkoutManager.finishWorkout()` re-saved an existing exercise's DB row using its *own* stored `exerciseType`/`trackingType` instead of the active session's — so any exercise first logged before that metadata existed (or otherwise saved null) stayed `null` forever, making `calcSetVolume` treat it as a plain weighted exercise (volume = 0 for sets with no added weight). Fixed in two parts: (1) `finishWorkout()` now backfills from the active session's exercise when the existing value is null. (2) `AppDatabase.backfillExerciseMetadata()` (new, `database.dart`) does a one-time repair pass over all `Exercises` rows with null `exerciseType`/`trackingType`, matching by name against `assets/exercises.json`; run once at startup via `main.dart` (fire-and-forget, same pattern as notification init) so already-logged exercises self-correct without needing to be re-logged. |
| Stats tab — dynamic font sizing for large numbers | ✅ Done | `WorkoutSummaryCard`'s `_StatItem` value text (Volume/Heaviest/Average/etc.) wrapped in a `FittedBox(fit: BoxFit.scaleDown)` so the font shrinks to fit instead of clipping/overflowing when weight/volume numbers grow more digits. |
| Exercise page progress chart — dark mode contrast fixes | ✅ Done | `progress_chart.dart`: (1) Metric/timeframe dropdown chevrons were hardcoded to `brandPrimary` (pure black), invisible against the dark card — now `iconEnabledColor` switches to `0xFF9F92EC` (the existing dark-mode dropdown text purple) when `isDark`. (2) Tap-to-view datapoint tooltip used fl_chart's default `Colors.blueGrey.darken(15)` background with brand-purple text — both mid/dark tones, poor contrast in both themes. Now sets explicit `getTooltipColor` (near-black `0xFF3A3A3A` in dark mode, white in light mode) with white/near-black (`0xFF111111`) text respectively. |
| Exercise page progress chart — bodyweight volume bug + irrelevant "Time" metric | ✅ Done | `ProgressChart` previously computed Volume as raw `reps * weight` with no knowledge of exercise type, so bodyweight exercises (whose logged `weight` is just *added* weight) showed ~0 volume. `ProgressChart` now takes `variant: LogSetCardVariant` and `bodyweightKg` params (passed from `exercise_page.dart`, which loads `userBodyweightKg` via `SharedPreferences` the same way `stats_tab.dart` does) and uses `calcSetVolume()` from `lib/utils/volume_utils.dart` for the Volume metric. Metric dropdown (`Volume`/`Max Weight`/`Reps`/`Time`) was unconditional — now gated by variant via `_availableMetrics` (timed exercises only see `Time`; all others only see `Volume`/`Max Weight`/`Reps`), with `_selectedMetric` reset if it falls outside the available set. |
| Timed sets — prevent zero/null time entries | ✅ Done | `log_set_card.dart`: stopping a timer (`_toggleTimer`), the manual time-adjustment sheet, and "copy previous" all set `isCompleted = true` unconditionally, even at 0 seconds — this bypassed `WorkoutManager._isSetLogged`'s empty-set filter (which short-circuits `true` on `isCompleted`) and let 0-duration rows reach the DB. Now `isCompleted` is only set true when duration ≥ 1000ms. Also added a timed-variant branch to the pre-submit validation on the standalone "Log Exercise" button (mirrors existing weighted/bodyweight checks), rejecting sets with `durationMs < 1000` with a snackbar instead of silently allowing them through — this closes the equivalent hole in the standalone per-exercise flow (`exercise_page.dart`), which has no `_isSetLogged`-style filter of its own. |
| Timed sets — paused-state button + row highlight | ✅ Done | `log_set_card.dart`: the paused/stopped state of a timed set previously showed a green checkmark button that only toggled `isCompleted` back to `false` without resetting the recorded duration (so resuming continued from the old time). Swapped for a restart icon (`Icons.restart_alt`) wired to the pre-existing but previously-unused `_SetData.resetTimer()`, which zeroes `durationMs`/`timeBeforeStartMs` and returns the row to its play-ready state. Also removed the whole-row green highlight (`rowColor`) for timed sets specifically — it's still used for completed weighted/bodyweight sets, but for timed rows it read as misleading "success" styling on a merely-paused timer. |
| App Store release prep (iOS) | ✅ Done | Replaced default `com.example` bundle identifier; iOS deployment target raised to 15.0 (Podfile.lock updated); export-compliance exemption declared in `Info.plist`; device family restricted to iPhone only. Build number bumped 2 → 5 across these commits. |
| Dead code removal | ✅ Done | Deleted unreferenced `log_set_card_bonus.dart`, `exercise_tab_copy_landing.dart`, `compile_check.dart`, `datamodel/ExerciseModel.dart`, plus one-shot codemod scripts and stray dev artifacts. |
| Test suite repaired | ✅ Done | All widget tests were failing with `LateInitializationError` in `ResponsiveHelper`. Design size is now `static const` and screen size defaults to it, so `w()`/`h()`/`sp()` are identity functions before `init()` — leaf widgets can be pumped directly in tests. `flutter test` passes. |
| `CLAUDE.md` added | ✅ Done | Session-start context for Claude Code: points to this file and `CODEBASE_ROADMAP.md`, lists commands, conventions, and known traps. |
| Roadmap group 1 — warm-ups | ✅ Done | (1) Bottom-nav tabs switch instantly: `MainScreen` uses `IndexedStack` instead of a cross-fading `Stack` of `AnimatedOpacity` (tab state still kept). (2) Removed `RestTimerNotifier().cancel()` on leaving the Exercises tab — it killed an active workout's rest timer. (3) Rest notification no longer presents in the foreground (`presentAlert/Banner/List/Sound: false`, `sound: ''` so background still gets the default sound); copy is now "Rest over" / "Time for your next set." |
| Roadmap group 2 — timers that survive screen-off | ✅ Done | (1) `WorkoutManager.elapsedSeconds` is derived from `startTime` (`now - start`); the 1 s ticker only repaints, so duration stays correct after the app is suspended. (2) `RestTimerNotifier` anchors to a wall-clock `_endAt`; `remainingTime` is computed from it, polled every 250 ms. The OS notification is scheduled at `start()` via `NotificationService.scheduleRestComplete()` (`zonedSchedule`, UTC `TZDateTime`; new direct dep `timezone`), rescheduled on ±15 s, cancelled on close. If the deadline passed while suspended, in-app haptics/snackbar are skipped (the notification already alerted). (3) Rest popup is laid out against the screen edges (16 pt gutter, right-aligned, `FittedBox` scale-down) instead of a fixed `Offset(-200, 50)`; button label width is responsive and scales down instead of clipping. Tests: `test/rest_timer_notifier_test.dart`. |
| Rest timer — restart after it finishes | ✅ Done | A finished timer left the popup at 0:00 where +15s was ignored and tapping the button just closed it, so you had to close and reopen to rest again. Now `adjust(+n)` on a stopped timer starts an n-second countdown (`start({seconds})`), and tapping the button with the popup open and timer stopped starts a fresh 90 s rest. |
| Roadmap group 3 — active workout survives app kill | ✅ Done | New `WorkoutDraftStore` (`lib/services/workout_draft_store.dart`) keeps one `active_workout.json` in the documents dir (temp-file + rename writes, serialized queue). `WorkoutManager` routes every mutation through `_changed()` → 300 ms debounced save, flushed immediately on `AppLifecycleListener` inactive/pause; the 1 s tick does not save. Finish/discard delete the draft (`_endSession()`). `toDraftJson()` / `restoreFromDraft()` (versioned) cover start time, exercises, set maps, notes, tracked new/restored exercise IDs. Splash screen restores the draft (as a minimized workout — the minimized bar is the resume affordance) and the rest timer (`RestTimerNotifier.restore()`, deadline in SharedPreferences) just before navigating home — not in `main()`, so the global bar doesn't overlay the splash. Running timed-set stopwatches carry `runningSinceMs` in their set map so they keep running across restore *and* minimize/maximize (which previously reset a running stopwatch). `Exercise.fromMap` added. Tests: `workout_draft_store_test.dart`, draft group in `workout_manager_test.dart`, restore cases in `rest_timer_notifier_test.dart`. |
| Roadmap 4a — no catalog rows for unlogged exercises | ✅ Done | `add_exercise_screen` no longer writes `Exercises` in workout/routine mode. Workout mode registers a `PendingCatalogEntry` (`create` / `restore` / `recreate`, with muscles) on `WorkoutManager` (persisted in the draft, dropped on remove/discard); `finishWorkout` applies it only for exercises with logged sets, **before** inserting that exercise's logs (a `recreate` relabels every log under the name to "(Deleted)"). Routine mode writes nothing (previously it wrote rows and tracked them into whatever workout was active). Fixes "Start New" permanently deleting history at add-time. New catalog rows created at finish without a pending entry (e.g. routine-started) now get muscle groups from `assets/exercises.json`. Exercises-tab "add to my exercises" unchanged (deliberate). `custom_exercise_screen` still uses `trackNewlyCreatedExercise`. |
| Roadmap 4b — tick button returns | ✅ Done | Live active-workout card only (`LogSetCard._isLiveWorkout`): weighted/bodyweight rows get a trailing tick (needs weight+reps / reps, else snackbar); ticking completes the set, light haptic, and (re)starts the rest timer. Stopping a timed set at ≥1 s does the same. Remove-set moved under the set number (as timed rows already had). Saving does **not** depend on the tick: `WorkoutManager._isSetLogged` = valid values for the type, so filled-but-unticked sets are saved and counted (user decision after device test); empty rows and ticked-then-cleared rows are not. Sets counters on the live summary and save screen now count only filled sets (were counting every row, including empty ones). |
| Roadmap 4c — start / end / duration | ✅ Done | Live summary: tap Duration to correct the start time (`WorkoutManager.setStartTime`, clamped to now; a later-than-now time means before midnight). Durations ≥1 h read `1h 5m`. Save screen: Start and End fields; end is fixed when the screen opens. Editing Start shifts the session (keeps length), End or Duration changes the length; an end before the start rolls to the next day. |
| Roadmap 4d — full-width set card | ✅ Done | `LogSetCard(fullWidth: true)` in the active workout: no radius/side borders (top+bottom hairline), 16 pt row inset instead of 24, list has no side margin. Routine builder and standalone exercise page keep the rounded card. ⚠️ Not yet checked on device in light/dark. |
| Roadmap group 5 — logs linked by exercise ID (schema v13) | ✅ Done | New nullable `ExerciseLogs.exerciseId` (+ index `idx_exercise_logs_exercise_id`, created in `onCreate` and after every upgrade). v13 migration backfills it by name, preferring the live row, then tracked, then lowest id; `"(Deleted)"` logs stay null. `exerciseName` is kept as a display snapshot. `finishWorkout` now writes the catalog row first (`_upsertCatalogRow` returns its id), then inserts logs with that id; the exercise page's standalone log sets it too. Reads go by id: `resolveExerciseId(name)` → `getLogsForExercise` / `watchLogsWithWorkoutForExercise` (unlinked-by-name fallback when no row exists); `watchAllLogsWithWorkoutAndExercise` joins on id (in-memory dedupe removed). Permanent delete / template delete use `_detachLogs`: null the id + relabel `"[Name] (Deleted)"`. Routes and `RoutineExercises` still key by name. Test hooks: `AppDatabase.forTesting(executor)`, `DatabaseService().db` setter. Tests: `test/database_exercise_id_test.dart` (real v12 → v13 migration, delete/recreate, duplicate-name rows, `finishWorkout` linking). |
| Roadmap group 6 — history: home entry, search/filter, edit past workouts | ✅ Done (home + history checked on device) | (1) Home (`workout_tab.dart`): "History" section between Start Workout and Routines — header + "See all ›" + one-row tile for the latest workout (opens it); header clock icon removed. One row on purpose so My Routines keeps room on small screens. (2) `workout_history_screen.dart` rewritten: search (every word must match an exercise name or the description), period chips (All / 7 days / 30 days / This year), month headers; cards are the shared `WorkoutHistoryCard` (`lib/widgets/workout_history_card.dart`, tap → detail; inline expand removed). Delete-with-undo is now the top-level `confirmAndDeleteWorkout()`. (3) New `WorkoutDetailScreen` at `/workout/:workoutId` (replaces the deleted `workout_page.dart` stub): read-only view + Edit mode (start/end pickers with the save screen's rules, description, `LogSetCard` in `onChanged` mode per exercise, remove exercise; discard-changes guard). Save = `AppDatabase.updateWorkoutWithLogs()` (one transaction: workout row + logs replaced, `exerciseId`/name/set-1 note kept, sets renumbered, empty sets dropped). Adding exercises and editing notes landed later (group 8). DB: `watchWorkoutsWithLogs()`, `watchWorkoutWithLogs(id)`, `WorkoutWithLogs`. Shared helpers in `lib/utils/history_utils.dart` (`variantFor`, `setHasValues` — now also used by `WorkoutManager` — `formatLoggedSet`, `filterHistory`, …). Fix: history showed timed sets as "0kg x 0" (ignored the v11 `time` column). Fix (device feedback): Exercises tab kept stale "last logged" dates after workouts were deleted — `AppDatabase.refreshLastLogs()` now recomputes `Exercises.lastLog` from remaining history (latest `endTime ?? startTime` per `exerciseId`, writes only changed rows) after delete / undo / edit / clear-all, plus once at startup (`main.dart`) to repair existing data; `formatLastLog()` is the one formatter. History cards got a pencil → `/workout/:id?edit=1` (`startEditing`), where ✕ returns to the list. Tests: `history_test.dart`, `workout_detail_screen_test.dart` (light + dark smoke). |
| Roadmap 7a — bigger exercise catalog | ✅ Done (checked on device) | `assets/exercises.json` 50 → 115 entries, still grouped by category in display order. Every entry now has `exerciseType` (`Weighted`/`Bodyweight`) and `trackingType` (`Reps`/`Time Based`), so `backfillExerciseMetadata()` also fills older user rows on next launch. Catch-all muscle names (`Legs`, `Back`) replaced with real muscles. Existing ids/names unchanged. New entries only use the 8 existing categories (stats group by `category`). Bodyweight rows have no added-weight field, so loadable moves stay `Weighted` with separate bodyweight variants (e.g. Bodyweight Squat, Glute Bridge). Add-exercise list hides a catalog entry when a custom exercise has the same name (case-insensitive). Generator: none checked in; `test/exercise_catalog_test.dart` guards uniqueness, schema limits, allowed values, cardio = timed, and legacy ids. |
| Roadmap 7b — Stats tab pass | ✅ Done (checked on device) | One period selector (This week / This month / This year / All time, same chips as History) drives every card except Personal Records (all time, labelled). Aggregation moved out of widgets into `lib/utils/stats_utils.dart` (tested); cards take precomputed data and all use `InsightCard` (new `trailing` slot; `AppCard` deleted). Fixes: Top Exercises and the heatmap added seconds to kg (a 30-min run ranked as 1,800) — Top Exercises now ranks lifts by kg only, Summary has a separate Timed total, and the heatmap counts sets; heatmap rows are the 8 catalog categories (no phantom Bodyweight/Timed rows, Shoulders/Core/Full Body always shown); Muscle Focus % is now share of all sets in the period (was share of the top 5); stats ignored bodyweight changes until restart (tab stays mounted) — new `Bodyweight` notifier. Volume trend follows the period (days / weeks / months / years) with value labels. One empty state when there's no data. Long category names truncate (overflowed at SE width). Tests: `stats_utils_test.dart`, `stats_tab_test.dart` (every period, light + dark, 320 pt wide). |
| Roadmap 7c — distinctive front page | ✅ Done (checked on device) | Home is now: a plain "Workout" title (a greeting + date was tried and dropped), then `HomeStartPanel` (`lib/widgets/home_start_panel.dart`): a slim Mon–Sun week bar ("N days trained"; trained = solid segment, today = tinted + bold letter) sitting on a primary Start button ("Workout in progress" while one runs; same action via `WorkoutButtonTop.start`). Then the History row, then "My Routines" with lean one-line **Create** / **Explore** buttons above the list (the separate "Routines" heading was dropped). A first pass had a purple hero card with week totals and a streak chip; the user found it too heavy, so it and `weekStreak` were removed. The tab is one `CustomScrollView`; with no routines, "No routines yet" sits in a `SliverFillRemaining`, centred between the buttons and the nav bar. New `stats_utils.daysTrainedThisWeek`; new `DisplayName` notifier, same reason as `Bodyweight` (Profile/onboarding write it; home no longer shows the name). **Stats overflow fixed:** the Volume Trend bars computed their height from a guessed label height and overflowed 2–6 px on an SE / with larger text; the bar is now a `Flexible` + `FractionallySizedBox`. Tests: `home_tab_test.dart` and `stats_tab_test.dart` now set `ResponsiveHelper` to SE size (tests otherwise lay out at 390×844, which hid the bug) and add a 1.3× text-scale case; home asserts the first routine clears the nav bar on an SE and the button labels don't truncate. |
| Roadmap group 8 — more past-workout editing | ✅ Done (checked on device) | Edit mode on `WorkoutDetailScreen` gains (1) **Add exercise**: pushes `/add_exercise?mode=routine` (pick-only: no catalog write, never touches the active workout's pending entries), refuses duplicates, starts the card with an explicit empty set (an empty `initialSets` makes `LogSetCard` pull the *active* workout's sets). On save, an added exercise that got sets gets its catalog row via new `AppDatabase.ensureExerciseRow()` (active row by name → reuse; deleted row by name → restore with history; else create with muscles; a different-named row holding the id is never overwritten). Added-then-empty exercises write nothing. (2) **Exercise notes**: `LogSetCard` takes `note` + `onNoteChanged`; with them the note row shows in `onChanged` mode too, and the note saves on set 1. Tests: `ensureExerciseRow` cases in `database_exercise_id_test.dart`; add / add-left-empty / edit-note flows in `workout_detail_screen_test.dart` (test `GoRouter` stands in for the picker). |
| Roadmap group 9 — exercise notes after logging | ✅ Done (checked on device) | (1) **Greyed preview:** in a live workout (`LogSetCard` with no `onChanged`), an empty note row shows "Last: <note>" (history icon) from new `AppDatabase.latestNoteForExercise()` (newest non-blank note by workout `startTime`); the note sheet uses it as its hint. Not shown in the past-workout editor, where "last" could be a later workout. (2) **See all:** the exercise page gets a "Notes" section under History (latest 3, tap → `/workout/:id`), "See All (N)" past 3 → new `ExerciseNotesScreen` at `/exercise_notes/:exerciseName`. Shared `ExerciseNoteTile`; `history_utils.exerciseNotes()` collapses logs to one note per workout. Tests: `exercise_notes_test.dart` (preview / no-preview, notes screen light+dark + empty), helper + query cases in `history_test.dart`. |
| Backlog FT-03 + FT-05 — honest finish | ✅ Merged to `main`; greyed values checked by user | **FT-03:** starting a routine marks its copied sets `isPrefilled`; they show greyed out with no PR badge and `WorkoutManager._isSetLogged` skips them until ticked or edited (edits clear the flag; Add Set copies it from an untouched set). Self-typed sets still count without a tick. **FT-05:** Finish calls `WorkoutManager.stopSetTimers()`, which stores the time of every running timed set (before, a running set was stored as 0 s and dropped) and signals visible cards via `setTimersStopped`; saving or discarding a workout cancels the rest timer and its scheduled notification (`_endSession()`). Tests: `log_set_card_test.dart`, `workout_manager_test.dart`. |
| Backlog FT-21 — bodyweight changes no longer rewrite history (schema v14) | ✅ Merged to `main`; ⚠️ update from the store version not yet tried on a real phone | New nullable `Workouts.bodyweightKg`, recorded by `finishWorkout` and the standalone log. Stats, trend, Top Exercises and the exercise-page chart (via `HistoryTile.bodyweightKg`) use it instead of the current weight. Earlier weights were never stored, so existing workouts get the weight in Profile at upgrade (`fillMissingBodyweight`, run from `main()` and only touching nulls). `Bodyweight.set` fills nulls with the old weight before saving a new one; the first weight ever entered covers all earlier workouts. Tests: `bodyweight_history_test.dart` (v13 → v14, incl. interrupted). |
| Backlog FT-01 + FT-06 — target time for timed sets | ✅ Merged to `main`; sound checked by user | Entering a time on an unfinished set now sets a **target** (`targetTime`); it used to be stored as time already done, so the timer continued from it. The sheet offers "Set target" or "Log as done"; finished sets and the routine / past-workout editors still edit the recorded time. At the target `WorkoutManager` stores exactly the target time, vibrates, plays the notification sound, and starts the rest timer in a live workout; a scheduled notification covers a suspended app, and a late resume shortens the rest accordingly. No target = counts up as before. One set runs at a time across exercises. PR badge on timed sets only once finished. Starting a routine turns its saved durations into targets (they were dropped before). Add set copies the target; tapping "previous" sets it as target; "previous" now reads `time` instead of `weight`. **Fix after device test:** no sound at the target with the app open, because `AppDelegate.swift` never set the `UNUserNotificationCenter` delegate; now set (needs a full rebuild). The rest timer was silent in-app too (`SystemSoundType.alert`); it now uses `NotificationService.playRestComplete`. |
| Backlog FT-10 — one PR rule | ✅ Merged to `main`; tests only | `lib/utils/pr_utils.dart` replaces separate logic in `LogSetCard` and `exercise_page` (a max per rep count, so any new rep count was a "PR"). A set is a PR if no earlier set was at least as good; earlier sets of the same workout count. History badges mark sets that were a PR when done, not only today's best. See All History now shows badges too, and the time of timed sets. No badges in the routine builder or past-workout editor. The Stats card (heaviest set per exercise) is unchanged. |
| Backlog FT-07 + FT-08 — edit routines, confirm before leaving | ✅ Merged to `main`; checked by user | **FT-07:** "Edit Routine" in the routine's options sheet opens `CreateRoutineScreen(routine:)` (route `extra`); saving calls new `AppDatabase.updateRoutine` (title + exercises replaced in one transaction). **FT-08:** `PopScope` asks Save / Discard / Continue Editing when the state differs from what the screen opened with; back while reordering only ends reordering. The builder now refuses the same exercise twice (sets are keyed by name) and drops sets when replacing with another type. |
| Backlog FT-15 + FT-19 + FT-02 — copied duration, fractional weights, scroll test | ✅ Merged to `main`; fractional weights checked by user, the rest by tests | **FT-15:** Add set copies the previous duration; in a live workout it becomes the new set's target, since that set isn't done yet. **FT-19:** `weight` in set maps may be a double; `lib/utils/weight_utils.dart` reads, parses (point or comma, two decimals) and formats it. No schema change (column was already REAL). **FT-02:** no bug left; `test/set_timer_scroll_test.dart` proves the timer survives its card being scrolled away. |
| Release 1.1.0+7 (groups 1–9) | 🚧 In progress | Version bumped from `1.0.1+5`; branch merged to `main` and release builds cut from it. First release with schema v13 (v12 → v13 migration). Steps and traps: "Releasing" in `CLAUDE.md`. Build 6 reached TestFlight but is not to ship: its v13 step bricked the DB if a first launch was interrupted (column added, `user_version` still 12 → `duplicate column` on every open; seen on the simulator). Build 7 makes the step re-runnable (`_hasColumn()` guard, backfill only fills null ids); regression test in `database_exercise_id_test.dart`. Still to do: v12 → v13 upgrade test on device (store build → TestFlight / Play internal build), then submit both stores (Play as staged rollout, iOS phased release). |

---

## What's Been Shipped (merged to `main`)

### Core Workout Flow
- [x] Active workout session with live timer (`WorkoutManager` singleton)
- [x] Minimize/maximize workout — global `MinimizedWorkoutBar` persists across navigation
- [x] Set logging — weight/reps/time variants (`log_set_card.dart`)
- [x] Rest timer with interactive overlay (`RestTimerNotifier`, `rest_timer_button.dart`)
- [x] Bodyweight and timed exercise tracking (separate input UI per type)
- [x] Copy previous session's logs into a new set row
- [x] PR (personal record) badge detection and display on set cards
- [x] Reorder exercises within an active workout
- [x] Discard workout confirmation dialog
- [x] Resume/discard dialog when returning to an in-progress workout

### Saving & History
- [x] Save workout screen (rename, adjust date/duration manually)
- [x] Workout summary screen (post-session review)
- [x] Workout history screen with delete + undo
- [x] Clear all workout history
- [x] Preserve exercise log history when deleting a custom exercise template (renames to `"(Deleted)"`)

### Exercises
- [x] Exercise catalog (loaded from `assets/exercises.json`)
- [x] Custom exercise creation (name, type, tracking type, muscle group selection)
- [x] Soft-delete custom exercises → "Recently Deleted" screen
- [x] Restore or permanently delete from Recently Deleted
- [x] `isTracked` + `isDeleted` flags to distinguish hidden vs. truly gone exercises
- [x] Per-exercise detail page with progress chart and history (`exercise_page.dart`)
- [x] "See All History" screen for a specific exercise
- [x] Duplicate validation (asset catalog + DB, active + soft-deleted, with correct `isTracked` guard)
- [x] Two-step delete dialog for custom exercises — "Remove from catalogue" vs "Delete permanently" with explicit history warning

### Muscle Group System
- [x] `MuscleGroups` + `ExerciseMuscleGroups` junction table (schema v3+)
- [x] Multi-muscle selection with role (Primary = first selected, Secondary = rest)
- [x] Muscle group focus card in stats

### Routines
- [x] Create routine screen (build + save)
- [x] Explore routines screen (browse + load)
- [x] Pre-built default routines seeded on `beforeOpen`
- [x] Start a workout from a saved routine

### Stats Tab
- [x] Modular insight card shell (`insight_card.dart`)
- [x] Personal records card
- [x] Top exercises card (by volume)
- [x] Muscle group focus card
- [x] Muscle volume heatmap
- [x] Progress chart (line/bar via `fl_chart`)

### UI / UX
- [x] Dark / light mode with `SharedPreferences` persistence
- [x] Material 3 with custom `ThemeExtension` for `RestTimerTheme`
- [x] DM Sans font via `google_fonts`
- [x] `ResponsiveHelper` for adaptive sizing
- [x] `BouncingButton` animation on interactive elements
- [x] Auto-scroll to newly added exercises
- [x] App icon (Android + iOS via `flutter_launcher_icons`)

---

## Known Issues / Tech Debt

| Area | Issue | Severity |
|---|---|---|
| `MuscleGroup` ID generation | Uses `ms_hashCode` — not guaranteed unique across concurrent inserts in `addExerciseWithMuscles` | Low |
| Schema migration v8/v9 | Both migrations drop + recreate routines tables identically — one is redundant | Low |
| Thin test coverage | `test/` covers `WorkoutManager` tracking lists + draft persistence, DB exercise-id linking + v13 migration + `finishWorkout` (in-memory `NativeDatabase`), `RestTimerNotifier`, `WorkoutDraftStore`, `HistoryTile`, and `CustomBottomNavigationBar`. Still no coverage of `finishWorkout` (needs a test DB), DB queries, or volume calc | High |
| Name-keyed routes / routines | `/exercise_page/:exerciseName`, `/see_all_history/:exerciseName` and `RoutineExercises.exerciseName` still identify exercises by name (resolved to an id via `resolveExerciseId`). Fine while live names are unique; a rename feature would need routes by id | Low |

---

## Roadmap — fixes & features list (planned session 16)

Worked in this order; each group builds on the one before. Decisions already made are noted inline.

| Group | Item | Finding / decision |
|---|---|---|
| 1. Warm-ups | Remove bottom-nav tab transition | `MainScreen` cross-fades tabs with `AnimatedOpacity` (180 ms) → switch instantly, keep tab state |
| | Rest-timer notification: no in-app banner, better copy/sound | `presentAlert: true` shows a banner in the foreground. Foreground already has haptic + snackbar + `SystemSound` |
| | Rest timer killed by tab switch (bug) | `MainScreen._onTabSelected` cancels the global rest timer whenever you leave the Exercises tab — kills an active workout's timer too |
| 2. Trustworthy timers | Rest + workout timers survive screen-off / background | Both count by adding one per tick (`_elapsedSeconds++`, `_remainingTime--`); iOS suspends Dart timers so they drift and the notification only fires on resume. Fix: compute from wall clock (`startTime`, `endAt`) + schedule the notification up front (`zonedSchedule`) |
| | Rest timer padding on small screens | Fixed `SizedBox(width: 36)` + hardcoded popup `Offset(-200, 50)` in `rest_timer_button.dart`. Fixed in code; ⚠️ not yet verified on a small-screen device |
| 3. Persistence | Active workout survives app kill | `WorkoutManager` is in-memory only. Decision: snapshot to a JSON file in the app documents dir on each change; restore on launch with Resume/Discard. `LogSetCard` already re-hydrates from `getLogsForExercise()`. Add start→finish/discard tests here |
| 4. Active workout UI | Full-width `LogSetCard` overhaul | Same pass as below items — all live in `log_set_card.dart` / `active_workout_screen.dart` |
| | Tick button returns | Decision: tick = mark set complete **and** auto-start rest timer; filled sets are saved whether ticked or not |
| | Workout duration UX | Decision: show start time, end time and duration; all editable. Start is set on start, end is set when you reach the save screen |
| | Don't create catalog rows for unlogged exercises | `add_exercise_screen` writes `Exercises` rows (and restores / *permanently deletes* on "Start New") at add-time. Routine mode never cleans up; app-kill skips workout cleanup; "Start New" relabels history before the workout is saved. Fix: defer all catalog writes until logs are saved |
| 5. Data model | `ExerciseLogs` → `exerciseId` FK (schema v13) | Done before history editing so edit code is written once against IDs |
| 6. History ✅ | More accessible history | Only entry point today is a small icon on the Workouts tab |
| | Search / filter history | By exercise, description, date range, muscle group |
| | Edit past workouts | New detail/edit screen. `workout_page.dart` is a dead mock-data stub (not a detail view) — replace it |
| 7. Polish | More exercises | 50 in `assets/exercises.json`; only 15 have `trackingType`, 9 `exerciseType` — expand and fill metadata |
| | Stats tab formatting | Design pass |
| | More unique front page | Design pass; will host recent history from group 6 |

## Planned / Backlog

> Add items here as they come up. No priority order implied.

- [ ] Weekly volume targets / goal setting
- [x] Exercise notes per session
- [ ] Superset / circuit support in the workout flow
- [ ] Workout templates (distinct from routines — pre-filled sets/reps)
- [x] Export workout history (CSV / JSON)
- [x] Notification for rest timer completion
- [x] Minimized card layout for workout history
- [x] Search/filter on workout history screen
- [ ] Pagination or lazy loading for long exercise history lists
- [ ] Tests for `WorkoutManager` state transitions (start → log → finish/discard) — only tracking-list tests exist so far
- [x] Consolidate `exercises_tab_landing` and `exercise_tab_copy_landing` (copy deleted as dead code)
- [x] Migrate `ExerciseLogs.exerciseName` join to use `exerciseId` (v13)
- [ ] Custom rest-timer chime (deferred, session 20): needs a <30 s `.caf`/`.aiff`/`.wav` bundled in the iOS Runner and set as the notification sound; full cold rebuild to test

---

## DB Schema Quick Reference

| Table | Version added | Key columns |
|---|---|---|
| `Exercises` | v1 | `id`, `name`, `category`, `isDeleted`, `isTracked`, `exerciseType`, `trackingType` |
| `MuscleGroups` | v3 | `id`, `name (unique)` |
| `ExerciseMuscleGroups` | v3 | `(exerciseId, muscleGroupId)` PK, `role` (1=Primary, 2=Secondary) |
| `Workouts` | v1 | `id`, `startTime`, `endTime`, `isStandalone`, `description`, `bodyweightKg` (v14, nullable) |
| `ExerciseLogs` | v1 | `id`, `workoutId`, `exerciseId` (v13, nullable, indexed), `exerciseName` (display snapshot), `setNumber`, `weight`, `reps`, `time` (v11), `notes` (v12) |
| `Routines` | v7 | `id`, `title` |
| `RoutineExercises` | v7 | `routineId`, `exerciseName`, `category`, `exerciseType`, `trackingType`, `exerciseOrder`, `sets` |

---

## Key Files to Know When Picking Up Work

| Task type | Start here |
|---|---|
| Workout logic / state | `lib/state/workout_manager.dart` |
| Adding a screen | `lib/navigation/app_router.dart` + new file in `lib/screens/` |
| DB schema change | `lib/database/database.dart` → bump `schemaVersion` → `dart run build_runner build` |
| New stats widget | Extend `lib/widgets/insight_card.dart`, add to `lib/screens/stats_tab.dart` |
| Theming / colours | `lib/palette/color_scheme.dart`, `lib/theme/app_theme.dart`, `main.dart` (RestTimerTheme) |
| Responsive sizing | `lib/utils/responsive_helper.dart` |
| Data export | `lib/services/export_service.dart` (CSV/JSON building + share), `lib/screens/export_history_screen.dart` (UI) |
