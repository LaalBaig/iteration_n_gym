import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback, rootBundle;
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:drift/drift.dart' hide Column;
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/services/notification_service.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/volume_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// What adding an exercise to the workout would change in the `Exercises`
/// catalog. Deferred until the workout is saved and applied only for
/// exercises that actually got logged sets, so browsing/adding/removing never
/// leaves unlogged rows behind (or destroys history, for [recreate]).
enum PendingCatalogKind {
  /// Not in the catalog yet — insert it with its muscle groups.
  create,

  /// Soft-deleted — bring the existing row (and its history) back.
  restore,

  /// Soft-deleted, user chose "Start New" — permanently delete the old row
  /// (relabelling its history "(Deleted)") then insert a fresh one.
  recreate,
}

class PendingCatalogEntry {
  final PendingCatalogKind kind;
  final String exerciseId;
  final List<String> muscles;

  /// For [PendingCatalogKind.recreate]: name of the row being replaced.
  final String? replacedName;

  const PendingCatalogEntry({
    required this.kind,
    required this.exerciseId,
    this.muscles = const [],
    this.replacedName,
  });

  Map<String, dynamic> toMap() => {
        'kind': kind.name,
        'exerciseId': exerciseId,
        'muscles': muscles,
        'replacedName': replacedName,
      };

  factory PendingCatalogEntry.fromMap(Map<String, dynamic> map) =>
      PendingCatalogEntry(
        kind: PendingCatalogKind.values.byName(map['kind'] as String),
        exerciseId: map['exerciseId'] as String,
        muscles: List<String>.from(map['muscles'] as List? ?? const []),
        replacedName: map['replacedName'] as String?,
      );
}

/// The set to do now, as the live notification shows it.
class WorkoutStep {
  final Exercise exercise;
  final int index;
  final int setCount;
  final LogSetCardVariant variant;
  final Map<String, dynamic> set;

  const WorkoutStep({
    required this.exercise,
    required this.index,
    required this.setCount,
    required this.variant,
    required this.set,
  });

  bool get isRunning => set['runningSinceMs'] != null;

  /// What the notification can do with this set. A set without values can't be
  /// ticked, as on the set card.
  List<WorkoutAction> get actions => [
        if (variant == LogSetCardVariant.timed)
          isRunning ? WorkoutAction.stop : WorkoutAction.start
        else if (setHasValues(variant, set))
          WorkoutAction.done,
        if (!isRunning) WorkoutAction.skip,
      ];
}

/// The names are also the action ids in the native code.
enum WorkoutAction { done, start, stop, skip }

class WorkoutManager extends ChangeNotifier {
  static final WorkoutManager _instance = WorkoutManager._internal();
  factory WorkoutManager() => _instance;
  WorkoutManager._internal();

  bool _isActive = false;
  bool _isMinimized = false;
  DateTime? _startTime;
  String _currentExerciseName = "No exercise";
  int _setsCount = 0;
  Timer? _timer;

  // Temporary storage for logs during an active workout
  final Map<String, List<Map<String, dynamic>>> _workoutLogs = {};

  /// Sets and notes being entered in "Log sets" on an exercise's own page.
  /// Apart from [_workoutLogs]: they never belong to the active workout, even
  /// when it has the same exercise. Kept until saved, so closing the sheet
  /// loses nothing and a running timer goes on.
  final Map<String, List<Map<String, dynamic>>> _looseLogs = {};
  final Map<String, String> _looseNotes = {};

  // Per-exercise notes for the current workout
  final Map<String, String> _exerciseNotes = {};
  
  // Persisted list of exercises in the active workout
  final List<Exercise> _activeExercises = [];

  // Track IDs of exercises added to database during the current workout session
  final List<String> _newlyCreatedExerciseIds = [];
  final List<String> _restoredExerciseIds = [];

  // Catalog changes for exercises added this session, keyed by exercise name.
  final Map<String, PendingCatalogEntry> _pendingCatalog = {};

  /// Exercise a set was last done in: [currentStep] continues from there, so
  /// the order the user really trains in wins over the order of the list.
  String? _focusExercise;

  Timer? _draftSaveDebounce;
  AppLifecycleListener? _lifecycleListener;

  bool get isActive => _isActive;
  bool get isMinimized => _isMinimized;
  DateTime? get startTime => _startTime;
  // Derived from the wall clock rather than counted per tick: iOS suspends
  // Dart timers while the app is backgrounded, so a counter would under-count.
  int get elapsedSeconds {
    if (!_isActive || _startTime == null) return 0;
    return DateTime.now().difference(_startTime!).inSeconds;
  }
  String get currentExerciseName => _currentExerciseName;
  int get setsCount => _setsCount;
  List<Exercise> get activeExercises => _activeExercises;
  List<String> get newlyCreatedExerciseIds => _newlyCreatedExerciseIds;
  List<String> get restoredExerciseIds => _restoredExerciseIds;

  void trackNewlyCreatedExercise(String id) {
    if (!_newlyCreatedExerciseIds.contains(id)) {
      _newlyCreatedExerciseIds.add(id);
      _scheduleDraftSave();
    }
  }

  void trackRestoredExercise(String id) {
    if (!_restoredExerciseIds.contains(id)) {
      _restoredExerciseIds.add(id);
      _scheduleDraftSave();
    }
  }

  void registerPendingCatalogEntry(String exerciseName, PendingCatalogEntry entry) {
    _pendingCatalog[exerciseName] = entry;
    _scheduleDraftSave();
  }

  PendingCatalogEntry? pendingCatalogEntryFor(String exerciseName) =>
      _pendingCatalog[exerciseName];

  /// A set is saved when it holds valid values for its exercise type,
  /// ticked or not — the tick marks progress and starts the rest timer, but
  /// filled-in sets the user forgot to tick still count. Empty rows (or a
  /// ticked set that was later cleared) never write zeros. Values a routine
  /// filled in ('isPrefilled') are only a suggestion: they count once the set
  /// is ticked, or edited (which clears the flag). A set skipped from the
  /// notification ('isSkipped') doesn't count until it is ticked or edited.
  bool _isSetLogged(String exerciseName, Map<String, dynamic> set) {
    if (set['isPrefilled'] == 1 && set['isCompleted'] != 1) return false;
    if (set['isSkipped'] == 1) return false;
    return _hasSetValues(exerciseName, set);
  }

  bool _hasSetValues(String exerciseName, Map<String, dynamic> set) {
    final exercise = _activeExercises.where((e) => e.name == exerciseName).firstOrNull;
    return setHasValues(exercise == null ? LogSetCardVariant.weighted : _variantOf(exercise), set);
  }

  static LogSetCardVariant _variantOf(Exercise exercise) => variantFor(
        trackingType: exercise.trackingType,
        exerciseType: exercise.exerciseType,
        category: exercise.category,
      );

  /// An exercise whose card was never on screen has no sets yet; the card
  /// would start with one empty set.
  List<Map<String, dynamic>> _setsOf(String exerciseName) {
    final sets = _workoutLogs[exerciseName];
    return sets == null || sets.isEmpty ? const [{'weight': 0, 'reps': 0, 'isCompleted': 0}] : sets;
  }

  /// The running set, else the next one neither ticked nor skipped, starting
  /// at the exercise last worked on and wrapping round. Null when none is left.
  WorkoutStep? get currentStep {
    if (!_isActive || _activeExercises.isEmpty) return null;
    WorkoutStep? find(Exercise exercise, bool Function(Map<String, dynamic>) where) {
      final sets = _setsOf(exercise.name);
      final index = sets.indexWhere(where);
      if (index == -1) return null;
      return WorkoutStep(
        exercise: exercise,
        index: index,
        setCount: sets.length,
        variant: _variantOf(exercise),
        set: sets[index],
      );
    }

    for (final exercise in _activeExercises) {
      final running = find(exercise, (s) => s['runningSinceMs'] != null);
      if (running != null) return running;
    }
    final focus = _activeExercises.indexWhere((e) => e.name == _focusExercise);
    final first = focus == -1 ? 0 : focus;
    for (var i = 0; i < _activeExercises.length; i++) {
      final step = find(
        _activeExercises[(first + i) % _activeExercises.length],
        (s) => s['isCompleted'] != 1 && s['isSkipped'] != 1,
      );
      if (step != null) return step;
    }
    return null;
  }

  /// Bumped after [perform] changed sets, so cards on screen can follow.
  final ValueNotifier<int> setsChangedOutside = ValueNotifier<int>(0);

  /// Does what the user pressed in the notification. [exerciseName] and
  /// [index] name the set that was shown; a press on a set that has moved on
  /// since (e.g. a double tap) is ignored. Returns whether it was done.
  bool perform(WorkoutAction action, String exerciseName, int index) {
    // The app may only just have been woken, after the set's target time.
    final alarmAt = _setAlarmAtMs;
    if (alarmAt != null && alarmAt <= DateTime.now().millisecondsSinceEpoch) _onSetAlarm();

    final step = currentStep;
    if (step == null || step.exercise.name != exerciseName || step.index != index) return false;
    if (!step.actions.contains(action)) return false;

    var startsRest = false;
    void write(Map<String, dynamic> set) {
      final sets = [..._setsOf(exerciseName)];
      sets[index] = set;
      _workoutLogs[exerciseName] = sets;
    }

    switch (action) {
      case WorkoutAction.done:
        write({...step.set, 'isCompleted': 1});
        startsRest = true;
      case WorkoutAction.skip:
        write({...step.set, 'isCompleted': 0, 'isSkipped': 1});
      case WorkoutAction.start:
        final done = (step.set['time'] as int?) ?? 0;
        final target = (step.set['targetTime'] as int?) ?? 0;
        // As on the card: go on from the time done, or again from zero.
        final from = target > 0 && done >= target ? 0 : done;
        write({
          ...step.set,
          'time': from,
          'runningSinceMs': DateTime.now().millisecondsSinceEpoch - from * 1000,
        }..remove('isPrefilled'));
      case WorkoutAction.stop:
        _stopRunningSets((s) => identical(s, step.set));
        startsRest = _workoutLogs[exerciseName]![index]['isCompleted'] == 1;
    }
    _focusExercise = exerciseName;
    if (startsRest) RestTimerNotifier().start();
    setsChangedOutside.value++;
    _changed();
    return true;
  }

  int get completedSetsCount {
    int count = 0;
    _workoutLogs.forEach((exerciseName, sets) {
      count += sets.where((set) => _isSetLogged(exerciseName, set)).length;
    });
    return count;
  }

  /// Sets that would not be saved now: not done, or without numbers.
  int get openSetsCount =>
      _activeExercises.fold(0, (sum, e) => sum + _setsOf(e.name).length) - completedSetsCount;

  /// Sets that count because their numbers were typed, without a tick.
  int get untickedSetsCount => _workoutLogs.entries.fold(
      0, (sum, e) => sum + e.value.where((s) => s['isCompleted'] != 1 && _isSetLogged(e.key, s)).length);

  List<String> get completedExerciseNames {
    final list = <String>[];
    for (var entry in _workoutLogs.entries) {
      if (entry.value.any((set) => _isSetLogged(entry.key, set))) {
        list.add(entry.key);
      }
    }
    return list;
  }

  double get totalVolume {
    double volume = 0.0;
    _workoutLogs.forEach((exerciseName, sets) {
      final exercise = _activeExercises.firstWhere(
        (e) => e.name == exerciseName,
        orElse: () => Exercise(id: '', name: '', lastLog: '', category: ''),
      );
      for (var set in sets) {
        if (_isSetLogged(exerciseName, set)) {
          volume += calcSetVolume(
            weight: setWeight(set),
            reps: (set['reps'] as int?) ?? 0,
            trackingType: exercise.trackingType,
            category: exercise.category,
            exerciseType: exercise.exerciseType,
            bodyweightKg: Bodyweight.kg.value,
          );
        }
      }
    });
    return volume;
  }

  /// "24:18", "1:05:12".
  String get formattedDuration => formatClock(elapsedSeconds);

  /// Corrects when the session started (e.g. the user forgot to start it).
  /// Clamped to now so the duration can't go negative.
  void setStartTime(DateTime start) {
    if (!_isActive) return;
    final now = DateTime.now();
    _startTime = start.isAfter(now) ? now : start;
    _changed();
  }

  // ---------------------------------------------------------------------------
  // Draft persistence — the session lives in memory, so it is mirrored to a
  // JSON file on every change and restored on launch if the app was killed.
  // ---------------------------------------------------------------------------

  static const _draftVersion = 1;

  /// Persist + notify. Used by every state mutation; the 1 s duration tick
  /// calls notifyListeners() directly since elapsed time derives from
  /// [_startTime] and needs no saving.
  void _changed() {
    _armSetAlarm();
    _scheduleDraftSave();
    notifyListeners();
  }

  void _scheduleDraftSave() {
    if (!_isActive) return;
    _ensureLifecycleListener();
    _draftSaveDebounce?.cancel();
    _draftSaveDebounce = Timer(const Duration(milliseconds: 300), flushDraft);
  }

  void _ensureLifecycleListener() {
    // Flush immediately when backgrounded: iOS may kill a suspended app
    // without warning, so a pending debounce might never fire.
    _lifecycleListener ??= AppLifecycleListener(
      onInactive: flushDraft,
      onPause: flushDraft,
    );
  }

  /// Writes the current session to disk now, cancelling any pending debounce.
  Future<void> flushDraft() {
    _draftSaveDebounce?.cancel();
    _draftSaveDebounce = null;
    if (!_isActive) return Future.value();
    return WorkoutDraftStore().save(toDraftJson());
  }

  /// Called once a session is finished or discarded: drops the draft and
  /// notifies without re-saving.
  void _endSession() {
    _draftSaveDebounce?.cancel();
    _draftSaveDebounce = null;
    WorkoutDraftStore().clear();
    _armSetAlarm();
    // Also cancels the scheduled "Rest over" notification.
    if (RestTimerNotifier().isRunning) RestTimerNotifier().cancel();
    notifyListeners();
  }

  Map<String, dynamic> toDraftJson() => {
        'version': _draftVersion,
        'startTime': _startTime?.millisecondsSinceEpoch,
        'currentExerciseName': _currentExerciseName,
        'setsCount': _setsCount,
        'activeExercises': _activeExercises.map((e) => e.toMap()).toList(),
        'workoutLogs': _workoutLogs,
        'focusExercise': _focusExercise,
        'exerciseNotes': _exerciseNotes,
        'newlyCreatedExerciseIds': _newlyCreatedExerciseIds,
        'restoredExerciseIds': _restoredExerciseIds,
        'pendingCatalog':
            _pendingCatalog.map((name, entry) => MapEntry(name, entry.toMap())),
      };

  /// Rebuilds a session from [toDraftJson] output. The restored workout comes
  /// back minimized, so the minimized bar acts as the "resume" affordance.
  /// Returns false (leaving state untouched) if the draft is unusable.
  bool restoreFromDraft(Map<String, dynamic> draft) {
    if (_isActive) return false;
    final startMs = draft['startTime'] as int?;
    if (draft['version'] != _draftVersion || startMs == null) return false;

    try {
      final exercises = (draft['activeExercises'] as List)
          .map((e) => Exercise.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      final logs = (draft['workoutLogs'] as Map).map(
        (name, sets) => MapEntry(
          name as String,
          (sets as List).map((s) => Map<String, dynamic>.from(s as Map)).toList(),
        ),
      );

      _activeExercises
        ..clear()
        ..addAll(exercises);
      _workoutLogs
        ..clear()
        ..addAll(logs);
      _exerciseNotes
        ..clear()
        ..addAll(Map<String, String>.from(draft['exerciseNotes'] as Map));
      _newlyCreatedExerciseIds
        ..clear()
        ..addAll(List<String>.from(draft['newlyCreatedExerciseIds'] as List));
      _restoredExerciseIds
        ..clear()
        ..addAll(List<String>.from(draft['restoredExerciseIds'] as List));
      _pendingCatalog
        ..clear()
        ..addAll(((draft['pendingCatalog'] as Map?) ?? const {}).map(
          (name, entry) => MapEntry(
            name as String,
            PendingCatalogEntry.fromMap(Map<String, dynamic>.from(entry as Map)),
          ),
        ));
    } catch (e) {
      debugPrint('Workout draft malformed, ignoring: $e');
      return false;
    }

    _startTime = DateTime.fromMillisecondsSinceEpoch(startMs);
    _currentExerciseName = (draft['currentExerciseName'] as String?) ?? "No exercise";
    _setsCount = (draft['setsCount'] as int?) ?? 0;
    _focusExercise = draft['focusExercise'] as String?;
    _isActive = true;
    _isMinimized = true;
    _beginSessionTimers();
    _armSetAlarm();
    notifyListeners();
    return true;
  }

  /// Restores a draft left behind by a killed app, if there is one.
  Future<bool> restoreDraft() async {
    final draft = await WorkoutDraftStore().load();
    if (draft == null) return false;
    final restored = restoreFromDraft(draft);
    if (!restored) await WorkoutDraftStore().clear();
    return restored;
  }

  void _beginSessionTimers() {
    _timer?.cancel();
    // Ticks only to repaint the duration display.
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      notifyListeners();
    });
  }

  void startWorkout() {
    if (_isActive) return;
    _isActive = true;
    _isMinimized = false;
    _startTime = DateTime.now();
    _currentExerciseName = "No exercise";
    _setsCount = 0;
    _focusExercise = null;
    _workoutLogs.clear();
    _exerciseNotes.clear();
    _activeExercises.clear();
    _newlyCreatedExerciseIds.clear();
    _restoredExerciseIds.clear();
    _pendingCatalog.clear();

    _beginSessionTimers();
    _changed();
  }

  void addExercise(Exercise exercise) {
    if (!_activeExercises.any((e) => e.name == exercise.name)) {
      _activeExercises.add(exercise);
      _currentExerciseName = exercise.name;
      _changed();
    }
  }

  void addLogsForExercise(String exerciseName, List<Map<String, dynamic>> sets) {
    final old = _workoutLogs[exerciseName] ?? const [];
    for (var i = 0; i < sets.length; i++) {
      bool active(Map<String, dynamic> s) => s['isCompleted'] == 1 || s['runningSinceMs'] != null;
      if (active(sets[i]) && (i >= old.length || !active(old[i]))) _focusExercise = exerciseName;
    }
    _workoutLogs[exerciseName] = sets;
    _changed();
  }

  List<Map<String, dynamic>>? getLogsForExercise(String exerciseName) {
    return _workoutLogs[exerciseName];
  }

  void setLooseLogs(String exerciseName, List<Map<String, dynamic>> sets) {
    _looseLogs[exerciseName] = sets;
    _changed();
  }

  List<Map<String, dynamic>>? looseLogsOf(String exerciseName) => _looseLogs[exerciseName];

  void setLooseNote(String exerciseName, String note) => _looseNotes[exerciseName] = note;

  String looseNoteOf(String exerciseName) => _looseNotes[exerciseName] ?? '';

  void clearLoose(String exerciseName) {
    _looseLogs.remove(exerciseName);
    _looseNotes.remove(exerciseName);
    _changed();
  }

  // Timed sets. A running set's map holds 'runningSinceMs' (epoch ms it would
  // have started from zero) and optionally 'targetTime' (seconds). Stopping
  // happens here, not in the card: cards scrolled off screen don't exist.

  /// Bumped after running sets were stopped and their times stored, so cards
  /// on screen can stop their own stopwatch display.
  final ValueNotifier<int> setTimersStopped = ValueNotifier<int>(0);

  /// Stops every running timed set and stores the time it reached. A running
  /// set is otherwise stored with the time it had when started (0 s), and
  /// would be dropped as empty on finish.
  void stopSetTimers() {
    if (_stopRunningSets((_) => true).count == 0) return;
    setTimersStopped.value++;
    _changed();
  }

  /// Stops the running sets [where] matches and stores the time each reached,
  /// at most its target. Returns how many, and the exercises of those in the
  /// workout.
  ({int count, Set<String> inWorkout}) _stopRunningSets(bool Function(Map<String, dynamic> set) where) {
    final now = DateTime.now().millisecondsSinceEpoch;
    var count = 0;
    final inWorkout = <String>{};
    for (final (logs, name) in [
      for (final name in _workoutLogs.keys) (_workoutLogs, name),
      for (final name in _looseLogs.keys) (_looseLogs, name),
    ]) {
      logs[name] = logs[name]!.map((set) {
        final since = set['runningSinceMs'] as int?;
        if (since == null || !where(set)) return set;
        count++;
        if (identical(logs, _workoutLogs)) inWorkout.add(name);
        var seconds = (now - since) ~/ 1000;
        final target = (set['targetTime'] as int?) ?? 0;
        if (target > 0 && seconds > target) seconds = target;
        return {...set, 'time': seconds, 'isCompleted': seconds >= 1 ? 1 : 0}
          ..remove('runningSinceMs');
      }).toList();
    }
    return (count: count, inWorkout: inWorkout);
  }

  Timer? _setAlarm;
  int? _setAlarmAtMs;

  /// When a running set reaches its target, or null without a target.
  static int? _setDeadlineMs(Map<String, dynamic> set) {
    final since = set['runningSinceMs'] as int?;
    final target = (set['targetTime'] as int?) ?? 0;
    return since == null || target <= 0 ? null : since + target * 1000;
  }

  /// Points the alarm (and the OS notification that covers a suspended app)
  /// at the next set to reach its target. Called on every change.
  void _armSetAlarm() {
    int? next;
    for (final set in [..._workoutLogs.values, ..._looseLogs.values].expand((sets) => sets)) {
      final at = _setDeadlineMs(set);
      if (at != null && (next == null || at < next)) next = at;
    }
    if (next == _setAlarmAtMs) return;
    _setAlarmAtMs = next;
    _setAlarm?.cancel();
    _setAlarm = null;
    if (next == null) {
      NotificationService().cancelSetComplete().catchError((e) {
        debugPrint('Cancelling set notification failed: $e');
      });
      return;
    }
    final at = DateTime.fromMillisecondsSinceEpoch(next);
    final wait = at.difference(DateTime.now());
    _setAlarm = Timer(wait.isNegative ? Duration.zero : wait, _onSetAlarm);
    if (!wait.isNegative) {
      NotificationService().scheduleSetComplete(at).catchError((e) {
        debugPrint('Scheduling set notification failed: $e');
      });
    }
  }

  /// A running set reached its target: store exactly the target time, alert,
  /// and in a live workout start the rest timer.
  void _onSetAlarm() {
    final deadline = _setAlarmAtMs;
    _setAlarmAtMs = null;
    if (deadline == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final finished = _stopRunningSets((set) => (_setDeadlineMs(set) ?? now + 1) <= now);
    if (finished.count == 0) {
      _armSetAlarm(); // fired a moment early
      return;
    }

    // iOS suspends timers with the screen off, so this can run late. The
    // scheduled notification has alerted by then; don't do it again.
    final lateMs = now - deadline;
    final inBackground = defaultTargetPlatform == TargetPlatform.iOS &&
        (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) != AppLifecycleState.resumed;
    if (lateMs <= 2000 && !inBackground) {
      HapticFeedback.vibrate();
      NotificationService().playSetComplete().catchError((e) {
        debugPrint('Set complete sound failed: $e');
      });
    }

    // Rest began when the set ended, even if we only find out now.
    if (_isActive && _activeExercises.any((e) => finished.inWorkout.contains(e.name))) {
      final rest = RestTimerNotifier.defaultSeconds - lateMs ~/ 1000;
      if (rest > 0) RestTimerNotifier().start(seconds: rest);
    }
    setTimersStopped.value++;
    _changed();
  }

  void setNoteForExercise(String exerciseName, String note) {
    _exerciseNotes[exerciseName] = note;
    _scheduleDraftSave();
  }

  String getNoteForExercise(String exerciseName) {
    return _exerciseNotes[exerciseName] ?? '';
  }

  void minimize() {
    _isMinimized = true;
    _changed();
  }

  void maximize() {
    _isMinimized = false;
    _changed();
  }

  void updateExercise(String name) {
    _currentExerciseName = name;
    _changed();
  }

  void updateSets(int count) {
    _setsCount = count;
    _changed();
  }

  void incrementSet() {
    _setsCount++;
    _changed();
  }

  void decrementSet() {
    if (_setsCount > 0) _setsCount--;
    _changed();
  }

  /// Takes the exercise out with its sets and note. Returns how to put it back.
  VoidCallback removeExercise(String exerciseName) {
    final index = _activeExercises.indexWhere((e) => e.name == exerciseName);
    final exercise = index == -1 ? null : _activeExercises.removeAt(index);
    final sets = _workoutLogs.remove(exerciseName);
    final note = _exerciseNotes.remove(exerciseName);
    final pending = _pendingCatalog.remove(exerciseName);
    final wasCurrent = _currentExerciseName == exerciseName;
    _setsCount = max(0, _setsCount - (sets?.length ?? 0));
    if (wasCurrent) {
      _currentExerciseName = _activeExercises.isNotEmpty ? _activeExercises.last.name : "No exercise";
    }
    final session = _startTime;
    _changed();

    return () {
      // Another workout by now, or added again meanwhile.
      if (!_isActive || _startTime != session || exercise == null) return;
      if (_activeExercises.any((e) => e.name == exerciseName)) return;
      _activeExercises.insert(min(index, _activeExercises.length), exercise);
      if (sets != null) _workoutLogs[exerciseName] = sets;
      if (note != null) _exerciseNotes[exerciseName] = note;
      if (pending != null) _pendingCatalog[exerciseName] = pending;
      if (wasCurrent) _currentExerciseName = exerciseName;
      _setsCount += sets?.length ?? 0;
      _changed();
    };
  }

  /// "3 sets planned", "2 of 3 sets done".
  String progressOf(String exerciseName) {
    final sets = _setsOf(exerciseName);
    final done = sets.where((s) => s['isCompleted'] == 1).length;
    final total = sets.length == 1 ? '1 set' : '${sets.length} sets';
    return done == 0 ? '$total planned' : '$done of $total done';
  }

  void replaceExercise(String oldName, Exercise newExercise) {
    final index = _activeExercises.indexWhere((e) => e.name == oldName);
    if (index != -1) {
      _activeExercises[index] = newExercise;
    }
    if (_workoutLogs.containsKey(oldName)) {
      _workoutLogs[newExercise.name] = _workoutLogs.remove(oldName)!;
    }
    if (_exerciseNotes.containsKey(oldName)) {
      _exerciseNotes[newExercise.name] = _exerciseNotes.remove(oldName)!;
    }
    _pendingCatalog.remove(oldName);
    if (_focusExercise == oldName) _focusExercise = newExercise.name;
    if (_currentExerciseName == oldName) {
      _currentExerciseName = newExercise.name;
    }
    _changed();
  }

  /// Follows a custom exercise that was renamed in the catalog, keeping its
  /// place, sets (a running timer too), note and pending catalog change.
  /// Matches by name: exercises started from a routine have an id of their own.
  void renameExercise(String oldName, String newName, {required String category}) {
    void rename<T>(Map<String, T> map) {
      if (!map.containsKey(oldName)) return;
      // Rebuilt rather than re-added, so the exercise keeps its place.
      final copy = {for (final e in map.entries) (e.key == oldName ? newName : e.key): e.value};
      map
        ..clear()
        ..addAll(copy);
    }

    final index = _activeExercises.indexWhere((e) => e.name == oldName);
    if (index != -1) {
      final old = _activeExercises[index];
      _activeExercises[index] = Exercise(
        id: old.id,
        name: newName,
        lastLog: old.lastLog,
        category: category,
        exerciseType: old.exerciseType,
        trackingType: old.trackingType,
      );
    }
    rename(_workoutLogs);
    rename(_exerciseNotes);
    rename(_looseLogs);
    rename(_looseNotes);
    rename(_pendingCatalog);
    if (_currentExerciseName == oldName) _currentExerciseName = newName;
    if (_focusExercise == oldName) _focusExercise = newName;
    _changed();
  }

  /// [newIndex] is the place in the list without the moved exercise, as
  /// `onReorderItem` gives it.
  void reorderExercises(int oldIndex, int newIndex) {
    final Exercise exercise = _activeExercises.removeAt(oldIndex);
    _activeExercises.insert(newIndex, exercise);
    _changed();
  }

  Future<String> finishWorkout({
    List<String>? exerciseOrder,
    DateTime? customStartTime,
    DateTime? customEndTime,
    String? description,
  }) async {
    stopSetTimers();
    final workoutId = DateTime.now().millisecondsSinceEpoch.toString();
    final db = DatabaseService().db;
    
    final start = customStartTime ?? _startTime ?? DateTime.now();
    final end = customEndTime ?? DateTime.now();

    // Save workout session
    await db.insertWorkout(
      WorkoutsCompanion.insert(
        id: workoutId,
        startTime: start,
        endTime: Value(end),
        isStandalone: const Value(false),
        description: Value(description),
        bodyweightKg: Value(Bodyweight.kg.value),
      ),
    );

    final formattedDate = AppDatabase.formatLastLog(end);

    // Save all logs
    final keys = exerciseOrder ?? _workoutLogs.keys.toList();
    for (var exerciseName in keys) {
      final sets = _workoutLogs[exerciseName];
      if (sets == null) continue;

      final completedSets = sets.where((s) => _isSetLogged(exerciseName, s)).toList();
      if (completedSets.isEmpty) continue;

      // Catalog first, so the logs can be linked to the row's id. A
      // "recreate" detaches the old row's history before its new row exists.
      final pending = _pendingCatalog[exerciseName];
      if (pending != null) {
        await _applyPendingCatalogEntry(exerciseName, pending);
      }
      final exerciseId = await _upsertCatalogRow(exerciseName, formattedDate);

      final exerciseNote = _exerciseNotes[exerciseName];
      for (int i = 0; i < completedSets.length; i++) {
        await db.insertExerciseLog(
          ExerciseLogsCompanion.insert(
            workoutId: workoutId,
            exerciseId: Value(exerciseId),
            exerciseName: exerciseName,
            setNumber: i + 1,
            weight: setWeight(completedSets[i]),
            reps: (completedSets[i]['reps'] as int?) ?? 0,
            time: completedSets[i].containsKey('time') ? Value(completedSets[i]['time'] as int?) : const Value.absent(),
            notes: i == 0 ? Value(exerciseNote?.isNotEmpty == true ? exerciseNote : null) : const Value.absent(),
          ),
        );
      }
    }

    // Cleanup unused newly created/restored exercises
    final completedNames = completedExerciseNames;
    for (final id in _newlyCreatedExerciseIds) {
      try {
        final exerciseList = await (db.select(db.exercises)..where((t) => t.id.equals(id))).get();
        if (exerciseList.isNotEmpty) {
          final exercise = exerciseList.first;
          if (!completedNames.contains(exercise.name)) {
            await db.deleteExercisePermanently(exercise.id, exercise.name);
          }
        }
      } catch (e) {
        debugPrint("Error cleaning up newly created exercise: $e");
      }
    }

    for (final id in _restoredExerciseIds) {
      try {
        final exerciseList = await (db.select(db.exercises)..where((t) => t.id.equals(id))).get();
        if (exerciseList.isNotEmpty) {
          final exercise = exerciseList.first;
          if (!completedNames.contains(exercise.name)) {
            await db.softDeleteExercise(exercise.id);
          }
        }
      } catch (e) {
        debugPrint("Error cleaning up restored exercise: $e");
      }
    }

    _isActive = false;
    _isMinimized = false;
    _setsCount = 0;
    _currentExerciseName = "No exercise";
    _workoutLogs.clear();
    _exerciseNotes.clear();
    _activeExercises.clear();
    _newlyCreatedExerciseIds.clear();
    _restoredExerciseIds.clear();
    _pendingCatalog.clear();
    _timer?.cancel();
    _endSession();

    return workoutId;
  }

  /// Records [exerciseName] as logged in the catalog (creating its row if
  /// none exists) and returns the row id its logs should link to.
  Future<String> _upsertCatalogRow(String exerciseName, String formattedDate) async {
    final db = DatabaseService().db;
    final existingList = await (db.select(db.exercises)..where((t) => t.name.equals(exerciseName))).get();
    final existing = existingList.isEmpty 
        ? null 
        : existingList.firstWhere((e) => !e.isDeleted, orElse: () => existingList.first);
    if (existing != null) {
      // Backfill exerciseType/trackingType from the active session's exercise
      // if the stored row predates that metadata (e.g. logged before the
      // bodyweight-volume feature existed and never updated since).
      final activeEx = _activeExercises.firstWhere(
        (e) => e.name == exerciseName,
        orElse: () => Exercise(id: '', name: '', lastLog: '', category: ''),
      );
      await db.addExercise(
        ExercisesCompanion(
          id: Value(existing.id),
          name: Value(existing.name),
          category: Value(existing.category),
          lastLog: Value(formattedDate),
          exerciseType: Value(existing.exerciseType ?? activeEx.exerciseType),
          trackingType: Value(existing.trackingType ?? activeEx.trackingType),
          isDeleted: Value(existing.isDeleted),
        ),
      );
      return existing.id;
    } else {
      // Get active exercise metadata
      final activeEx = _activeExercises.firstWhere(
        (e) => e.name == exerciseName,
        orElse: () => Exercise(
          id: '${DateTime.now().millisecondsSinceEpoch}_${exerciseName.hashCode}',
          name: exerciseName,
          category: 'Other',
          lastLog: '',
        ),
      );
      // e.g. started from a routine: fill muscle groups from the catalog
      // so the exercise counts toward muscle stats.
      final muscles = (await _catalogMusclesByName())[exerciseName] ?? const [];
      await db.addExerciseWithMuscles(
        ExercisesCompanion(
          id: Value(activeEx.id),
          name: Value(activeEx.name),
          category: Value(activeEx.category),
          lastLog: Value(formattedDate),
          exerciseType: Value(activeEx.exerciseType),
          trackingType: Value(activeEx.trackingType),
          isDeleted: const Value(false),
        ),
        muscles,
      );
      return activeEx.id;
    }
  }

  Future<void> _applyPendingCatalogEntry(String exerciseName, PendingCatalogEntry entry) async {
    final db = DatabaseService().db;
    switch (entry.kind) {
      case PendingCatalogKind.restore:
        await db.restoreExercise(entry.exerciseId);
        return;
      case PendingCatalogKind.recreate:
        await db.deleteExercisePermanently(entry.exerciseId, entry.replacedName ?? exerciseName);
        break;
      case PendingCatalogKind.create:
        break;
    }
    final activeEx = _activeExercises.firstWhere(
      (e) => e.name == exerciseName,
      orElse: () => Exercise(id: entry.exerciseId, name: exerciseName, lastLog: '', category: 'Other'),
    );
    await db.addExerciseWithMuscles(
      ExercisesCompanion(
        id: Value(entry.exerciseId),
        name: Value(exerciseName),
        category: Value(activeEx.category),
        lastLog: const Value(''),
        exerciseType: Value(activeEx.exerciseType),
        trackingType: Value(activeEx.trackingType),
      ),
      entry.muscles,
    );
  }

  static Map<String, List<String>>? _catalogMusclesCache;

  static Future<Map<String, List<String>>> _catalogMusclesByName() async {
    if (_catalogMusclesCache != null) return _catalogMusclesCache!;
    try {
      final List<dynamic> jsonList =
          jsonDecode(await rootBundle.loadString('assets/exercises.json'));
      _catalogMusclesCache = {
        for (final e in jsonList)
          e['name'] as String: List<String>.from(e['muscles'] ?? const []),
      };
    } catch (e) {
      debugPrint('Loading catalog muscles failed: $e');
      _catalogMusclesCache = {};
    }
    return _catalogMusclesCache!;
  }

  Future<void> discardWorkout() async {
    final db = DatabaseService().db;

    // 1. Delete newly created exercises permanently
    for (final id in _newlyCreatedExerciseIds) {
      try {
        final exerciseList = await (db.select(db.exercises)..where((t) => t.id.equals(id))).get();
        if (exerciseList.isNotEmpty) {
          final exercise = exerciseList.first;
          await db.deleteExercisePermanently(exercise.id, exercise.name);
        }
      } catch (e) {
        debugPrint("Error deleting newly created exercise during discard: $e");
      }
    }

    // 2. Soft-delete restored exercises back to deleted state
    for (final id in _restoredExerciseIds) {
      try {
        await db.softDeleteExercise(id);
      } catch (e) {
        debugPrint("Error soft-deleting restored exercise during discard: $e");
      }
    }

    _isActive = false;
    _isMinimized = false;
    _setsCount = 0;
    _currentExerciseName = "No exercise";
    _workoutLogs.clear();
    _exerciseNotes.clear();
    _activeExercises.clear();
    _newlyCreatedExerciseIds.clear();
    _restoredExerciseIds.clear();
    _pendingCatalog.clear();
    _timer?.cancel();
    _endSession();
  }
}

