import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/pop_in.dart';
import 'package:gym_app_winter/widgets/rest_controls.dart';
import 'package:gym_app_winter/widgets/swipe_to_remove.dart';
import 'package:gym_app_winter/widgets/wheel_sheets.dart';

enum LogSetCardVariant {
  weighted,
  bodyweight,
  timed,
}

class LogSetCard extends StatefulWidget {
  final String exerciseName;
  final VoidCallback onAddSet;
  final FutureOr<void> Function(List<Map<String, dynamic>>) onFinish;

  /// The "Log sets" sheet of the exercise page: sets that belong to no
  /// workout, kept in the manager's loose logs until [onFinish] saves them.
  final bool isLogSheet;
  final LogSetCardVariant variant;

  final String? headerTitle;

  /// A quiet line under [headerTitle].
  final String? subtitle;
  final VoidCallback? onRemove;
  final VoidCallback? onReplace;
  final VoidCallback? onReorder;

  final List<Map<String, dynamic>>? initialSets;
  final ValueChanged<List<Map<String, dynamic>>>? onChanged;
  final bool showCheckmark;

  /// Just added: the first field gets the keyboard.
  final bool isHighlighted;

  /// From the bottom of the page to messages, to keep clear of a fixed bar.
  final double messageBottom;

  /// Editing outside an active workout (with [onChanged]): the exercise note
  /// to start from, and where edits to it go. Without [onNoteChanged] the
  /// note row is hidden in that mode.
  final String? note;
  final ValueChanged<String>? onNoteChanged;

  const LogSetCard({
    super.key,
    required this.exerciseName,
    required this.onAddSet,
    required this.onFinish,
    this.isLogSheet = false,
    this.variant = LogSetCardVariant.weighted,
    this.headerTitle,
    this.subtitle,
    this.onRemove,
    this.onReplace,
    this.onReorder,
    this.initialSets,
    this.onChanged,
    this.showCheckmark = true,
    this.isHighlighted = false,
    this.messageBottom = AppSize.margin,
    this.note,
    this.onNoteChanged,
  });

  @override
  State<LogSetCard> createState() => _LogSetCardState();
}

class _SetData {
  double weight;
  int reps;
  bool isCompleted;

  /// Values copied in from a routine and not yet touched: shown greyed out,
  /// and not saved unless the set is ticked. Any edit clears it.
  bool isPrefilled = false;
  bool get isSuggestion => (isPrefilled || isSkipped) && !isCompleted;

  /// Skipped from the live notification. Ticking or editing undoes it.
  bool isSkipped = false;

  /// Typed in but not ticked: it counts all the same.
  bool get isTyped => !isCompleted && !isSuggestion && !isRunning && (reps > 0 || durationMs >= 1000);

  void markTouched() {
    isPrefilled = false;
    isSkipped = false;
  }

  final TextEditingController weightTextController;
  final TextEditingController repsTextController;
  final FocusNode weightFocusNode;
  final FocusNode repsFocusNode;

  // Stopwatch state properties
  int durationMs; // Time done so far, in milliseconds
  int targetMs = 0; // Time to stop at; 0 = count up until stopped
  bool isRunning;
  Timer? stopwatchTimer;
  DateTime? timerStartTime;
  int timeBeforeStartMs;
  final VoidCallback? onTimerTick;

  _SetData({
    this.weight = 0,
    this.reps = 0,
    this.onTimerTick,
  })  : isCompleted = false,
        durationMs = 0,
        isRunning = false,
        timeBeforeStartMs = 0,
        weightTextController = TextEditingController(text: weight > 0 ? formatWeight(weight) : ''),
        repsTextController = TextEditingController(text: reps > 0 ? reps.toString() : ''),
        weightFocusNode = FocusNode(),
        repsFocusNode = FocusNode();

  void startTimer(VoidCallback onTick) {
    if (isRunning) return;
    if (targetMs > 0 && durationMs >= targetMs) {
      durationMs = 0;
      timeBeforeStartMs = 0;
    }
    isRunning = true;
    timerStartTime = DateTime.now();
    stopwatchTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      final now = DateTime.now();
      final elapsed = now.difference(timerStartTime!).inMilliseconds;
      durationMs = timeBeforeStartMs + elapsed;
      // WorkoutManager ends the set at the target; never show more than that.
      if (targetMs > 0 && durationMs > targetMs) durationMs = targetMs;
      onTick();
    });
  }

  void stopTimer() {
    if (!isRunning) return;
    isRunning = false;
    stopwatchTimer?.cancel();
    stopwatchTimer = null;
    timeBeforeStartMs = durationMs;
  }

  void dispose() {
    weightTextController.dispose();
    repsTextController.dispose();
    weightFocusNode.dispose();
    repsFocusNode.dispose();
    stopwatchTimer?.cancel();
  }
}

class _LogSetCardState extends State<LogSetCard> {
  final List<_SetData> _sets = [];
  List<ExerciseLog> _previousLogs = [];
  String _exerciseNote = '';

  /// Live workout only: the last note left on this exercise, shown greyed
  /// out while this session's note is empty.
  String? _lastNote;

  /// The row whose "Remove" shows.
  _SetData? _openRow;

  /// Removed sets, kept for Undo.
  final List<_SetData> _removed = [];

  /// Every saved set of this exercise; null until loaded, so no badge
  /// flashes up before there is something to compare with.
  PrTracker? _savedPrs;

  /// A new record is celebrated once per exercise in a workout.
  bool _celebrated = false;

  /// The set that just became a record: gold for a few seconds.
  _SetData? _celebrating;
  Timer? _celebration;

  /// The live active-workout card (not the routine builder or the "Log sets"
  /// sheet). Only here is a set's completion tracked per row —
  /// a tick (or stopping a timed set) completes it and starts the rest timer,
  /// and only completed sets are saved.
  bool get _isLiveWorkout =>
      widget.showCheckmark && !widget.isLogSheet && widget.onChanged == null;

  /// Sets are done here, now: a time has a target and a stopwatch, and the sets
  /// of last time stand beside them. The editors only hold values.
  bool get _timesSets => widget.showCheckmark || widget.isLogSheet;

  bool get _hasTicks => widget.showCheckmark && !widget.isLogSheet;

  /// Where the sets are kept when there is no [LogSetCard.onChanged].
  List<Map<String, dynamic>>? _stored() => widget.isLogSheet
      ? WorkoutManager().looseLogsOf(widget.exerciseName)
      : WorkoutManager().getLogsForExercise(widget.exerciseName);

  _SetData _createSetData({double weight = 0, int reps = 0}) {
    return _SetData(
      weight: weight,
      reps: reps,
      onTimerTick: () {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _loadPreviousLogs();
    if (widget.onChanged == null) {
      WorkoutManager().setTimersStopped.addListener(_onSetTimersStopped);
      WorkoutManager().setsChangedOutside.addListener(_onSetsChangedOutside);
    }

    if (widget.onChanged == null) {
      _exerciseNote = widget.isLogSheet
          ? WorkoutManager().looseNoteOf(widget.exerciseName)
          : WorkoutManager().getNoteForExercise(widget.exerciseName);
      _loadLastNote();
    } else {
      _exerciseNote = widget.note ?? '';
    }

    if (widget.isLogSheet) {
      _sets.addAll((_stored() ?? widget.initialSets ?? const []).map(_fromMap));
      if (_sets.isEmpty) _sets.add(_createSetData());
    } else if (widget.initialSets != null && widget.initialSets!.isNotEmpty) {
      for (var setMap in widget.initialSets!) {
        double w = setWeight(setMap);
        int r = (setMap['reps'] as int?) ?? 0;
        bool completed = ((setMap['isCompleted'] as int?) ?? 0) == 1;

        final setData = _createSetData(weight: w, reps: r);
        setData.isCompleted = completed;
        if (widget.variant == LogSetCardVariant.timed) {
          int w = (setMap['time'] as int?) ?? setWeight(setMap).toInt();
          setData.durationMs = w * 1000;
          setData.timeBeforeStartMs = w * 1000;
        }
        _sets.add(setData);
      }
    } else {
      // Check if there are existing active workout sets for this exercise
      final activeSets = _stored();
      if (activeSets != null && activeSets.isNotEmpty) {
        _sets.addAll(activeSets.map(_fromMap));
      } else {
        // Add initial set
        _sets.add(_createSetData());

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (widget.onChanged == null) {
            WorkoutManager().incrementSet();
          }
          _notifyChanges();
        });
      }
    }

    for (var set in _sets) {
      set.weightFocusNode.addListener(_onFocusChanged);
      set.repsFocusNode.addListener(_onFocusChanged);
    }

    if (widget.isHighlighted && _sets.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (widget.variant == LogSetCardVariant.timed) {
          // Timed variant has no input fields to focus
        } else if (widget.variant == LogSetCardVariant.bodyweight) {
          _sets.first.repsFocusNode.requestFocus();
        } else {
          _sets.first.weightFocusNode.requestFocus();
        }
      });
    }
  }

  _SetData _fromMap(Map<String, dynamic> map) {
    final set = _createSetData(weight: setWeight(map), reps: (map['reps'] as int?) ?? 0)
      ..isCompleted = map['isCompleted'] == 1
      ..isPrefilled = map['isPrefilled'] == 1
      ..isSkipped = map['isSkipped'] == 1;
    if (widget.variant == LogSetCardVariant.timed) {
      final since = map['runningSinceMs'] as int?;
      final ms = since == null
          ? ((map['time'] as int?) ?? setWeight(map).toInt()) * 1000
          : DateTime.now().millisecondsSinceEpoch - since;
      set
        ..durationMs = ms
        ..timeBeforeStartMs = ms
        ..targetMs = ((map['targetTime'] as int?) ?? 0) * 1000;
      if (since != null) {
        set.startTimer(() {
          if (mounted) setState(() {});
        });
      }
    }
    return set;
  }

  /// The manager stopped set timers (target reached, Finish pressed, or
  /// another set started) and stored the times; show the same values here.
  void _onSetTimersStopped() {
    if (!mounted || !_sets.any((s) => s.isRunning)) return;
    final stored = _stored();
    setState(() {
      for (var i = 0; i < _sets.length; i++) {
        final set = _sets[i];
        if (!set.isRunning) continue;
        if (stored == null || i >= stored.length) continue;
        if (stored[i]['runningSinceMs'] != null) continue; // still going
        set.stopTimer();
        final ms = ((stored[i]['time'] as int?) ?? 0) * 1000;
        set.durationMs = ms;
        set.timeBeforeStartMs = ms;
        set.isCompleted = stored[i]['isCompleted'] == 1;
      }
    });
    _celebrateRecord();
  }

  /// A set was ticked, skipped, started or stopped from the notification.
  void _onSetsChangedOutside() {
    final stored = _stored();
    if (!mounted || stored == null) return;
    if (stored.length != _sets.length) {
      // A removed set came back through Undo.
      setState(() {
        for (final set in _sets) {
          set.stopTimer();
        }
        _removed.addAll(_sets);
        _sets
          ..clear()
          ..addAll(stored.map(_fromMap));
        for (final set in _sets) {
          set.weightFocusNode.addListener(_onFocusChanged);
          set.repsFocusNode.addListener(_onFocusChanged);
        }
      });
      return;
    }
    setState(() {
      for (var i = 0; i < _sets.length && i < stored.length; i++) {
        final set = _sets[i];
        final map = stored[i];
        set.isCompleted = map['isCompleted'] == 1;
        set.isPrefilled = map['isPrefilled'] == 1;
        set.isSkipped = map['isSkipped'] == 1;
        if (widget.variant != LogSetCardVariant.timed) continue;
        final since = map['runningSinceMs'] as int?;
        if (since != null && set.isRunning) continue;
        set.stopTimer();
        final ms = since == null
            ? ((map['time'] as int?) ?? 0) * 1000
            : DateTime.now().millisecondsSinceEpoch - since;
        set.durationMs = ms;
        set.timeBeforeStartMs = ms;
        if (since != null) {
          set.startTimer(() {
            if (mounted) setState(() {});
          });
        }
      }
    });
    _celebrateRecord();
  }

  @override
  void dispose() {
    WorkoutManager().setTimersStopped.removeListener(_onSetTimersStopped);
    WorkoutManager().setsChangedOutside.removeListener(_onSetsChangedOutside);
    _celebration?.cancel();
    for (final set in [..._sets, ..._removed]) {
      set.dispose();
    }
    super.dispose();
  }

  Future<void> _loadLastNote() async {
    try {
      final note = await DatabaseService().db.latestNoteForExercise(widget.exerciseName);
      if (mounted && note != null) setState(() => _lastNote = note);
    } catch (e) {
      debugPrint('Loading last note failed: $e');
    }
  }

  void _loadPreviousLogs() async {
    final db = DatabaseService().db;
    try {
      // Sets from before a change of type can't be compared or copied.
      final logs = (await db.getLogsForExercise(widget.exerciseName))
          .where((l) => loggedVariant(l, widget.variant) == widget.variant)
          .toList();
      final savedPrs = PrTracker(widget.variant);
      logs.forEach(savedPrs.addLog);
      if (mounted) {
        setState(() => _savedPrs = savedPrs);
        // Records from before this page was opened were celebrated then.
        if (_prRows().isNotEmpty) _celebrated = true;
      }
      if (logs.isNotEmpty) {
        // The latest workout by its date: one entered afterwards for an
        // earlier day is not "previous".
        final latest = logs.where((l) => l.workoutId == logs.first.workoutId).toList();
        if (mounted) setState(() => _previousLogs = latest);
      }
    } catch (e) {
      // Handle or ignore gracefully
    }
  }

  /// Which rows are a PR, against saved sets and the rows above. Only where
  /// sets are being done: a routine is a plan, and the past-workout editor's
  /// own sets are already among the saved ones.
  Set<int> _prRows() {
    // Nothing to beat the first time an exercise is logged.
    if (!_hasTicks || _savedPrs == null || _savedPrs!.isEmpty) return const {};
    final tracker = _savedPrs!.copy();
    final rows = <int>{};
    for (var i = 0; i < _sets.length; i++) {
      final set = _sets[i];
      if (!set.isCompleted || set.isRunning) continue;
      if (tracker.add(weight: set.weight, reps: set.reps, seconds: set.durationMs ~/ 1000)) rows.add(i);
    }
    return rows;
  }

  void _addSet() {
    setState(() {
      double initialWeight = 0;
      int initialReps = 0;
      
      if (_sets.isNotEmpty) {
        initialWeight = _sets.last.weight;
        initialReps = _sets.last.reps;
      }
      
      final newSet = _createSetData(weight: initialWeight, reps: initialReps);
      // In a workout the copied values are only a suggestion: the set isn't
      // done yet, so it must not be saved by itself.
      newSet.isPrefilled = _isLiveWorkout ? initialReps > 0 : _sets.isNotEmpty && _sets.last.isSuggestion;
      if (_sets.isNotEmpty) {
        final last = _sets.last;
        final doneMs = last.isRunning ? 0 : last.durationMs ~/ 1000 * 1000;
        newSet.targetMs = last.targetMs;
        if (widget.onChanged != null) {
          // Routine builder / past-workout editor: the time is just a value.
          newSet.durationMs = doneMs;
          newSet.timeBeforeStartMs = doneMs;
          if (widget.variant == LogSetCardVariant.timed) newSet.isCompleted = doneMs > 0;
        } else if (newSet.targetMs == 0) {
          // The new set isn't done yet, so aim for the same time.
          newSet.targetMs = doneMs;
        }
      }
      newSet.weightFocusNode.addListener(_onFocusChanged);
      newSet.repsFocusNode.addListener(_onFocusChanged);
      _sets.add(newSet);
      if (widget.onChanged == null && !widget.isLogSheet) {
        WorkoutManager().incrementSet();
      }
      _notifyChanges();
    });
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  /// Takes a set out and offers to put it back. The last one stays.
  void _removeSet(_SetData set) {
    final index = _sets.indexOf(set);
    if (index == -1 || _sets.length < 2) return;
    set.stopTimer();
    setState(() {
      _openRow = null;
      _sets.removeAt(index);
      _removed.add(set);
    });
    final live = widget.onChanged == null && !widget.isLogSheet;
    if (live) WorkoutManager().decrementSet();
    _notifyChanges();

    final name = widget.exerciseName;
    showAppMessage(
      context,
      '$name: set ${index + 1} removed',
      bottom: widget.messageBottom,
      onUndo: () {
        if (mounted) {
          setState(() {
            _removed.remove(set);
            _sets.insert(index.clamp(0, _sets.length), set);
          });
          if (live) WorkoutManager().incrementSet();
          _notifyChanges();
        } else if (live) {
          // The page was left meanwhile; the workout itself still has the sets.
          final sets = WorkoutManager().getLogsForExercise(name);
          if (sets == null) return;
          WorkoutManager().addLogsForExercise(name, [...sets]..insert(index.clamp(0, sets.length), _toMap(set)));
          WorkoutManager().incrementSet();
          WorkoutManager().setsChangedOutside.value++;
        }
      },
    );
  }

  void _toggleTimer(int index) {
    final setData = _sets[index];
    // One set runs at a time, across all exercises.
    if (!setData.isRunning && widget.onChanged == null) WorkoutManager().stopSetTimers();
    setState(() {
      if (setData.isRunning) {
        setData.stopTimer();
        setData.isCompleted = setData.durationMs >= 1000;
        if (setData.isCompleted && _isLiveWorkout) _onSetCompleted();
      } else {
        setData.markTouched();
        setData.startTimer(() {
          if (mounted) setState(() {});
        });
      }
      _notifyChanges();
    });
  }

  void _toggleSetComplete(int index) {
    final setData = _sets[index];
    if (setData.isCompleted) {
      setState(() {
        setData.isCompleted = false;
        _notifyChanges();
      });
      return;
    }

    final hasValues = switch (widget.variant) {
      LogSetCardVariant.timed => setData.durationMs >= 1000,
      LogSetCardVariant.bodyweight => setData.reps > 0,
      LogSetCardVariant.weighted => setData.weight > 0 && setData.reps > 0,
    };
    if (!hasValues) {
      final what = widget.variant == LogSetCardVariant.bodyweight ? 'the reps' : 'the weight and reps';
      showAppMessage(context, 'Enter $what for set ${index + 1} first', bottom: widget.messageBottom);
      return;
    }

    setData.weightFocusNode.unfocus();
    setData.repsFocusNode.unfocus();
    setState(() {
      setData.isCompleted = true;
      setData.isSkipped = false;
      _openRow = null;
      _notifyChanges();
    });
    if (_isLiveWorkout) _onSetCompleted();
  }

  void _onSetCompleted() {
    if (!_celebrateRecord()) HapticFeedback.lightImpact();
    RestTimerNotifier().start();
  }

  /// Shows a record that was set just now. Returns whether there was one.
  bool _celebrateRecord() {
    if (!_isLiveWorkout || _celebrated) return false;
    final row = _prRows().firstOrNull;
    if (row == null) return false;
    _celebrated = true;
    HapticFeedback.heavyImpact();
    final set = _sets[row];
    final seconds = set.durationMs ~/ 1000;
    final done = switch (widget.variant) {
      LogSetCardVariant.weighted => '${formatWeight(set.weight)} kg × ${set.reps}',
      LogSetCardVariant.bodyweight => '${set.reps} ${set.reps == 1 ? 'rep' : 'reps'}',
      LogSetCardVariant.timed => formatClock(seconds),
    };
    showRecordMessage(
      context,
      title: 'New record: $done',
      text: _savedPrs!.recordText(weight: set.weight, reps: set.reps, seconds: seconds),
      bottom: widget.messageBottom,
    );
    setState(() => _celebrating = set);
    _celebration = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _celebrating = null);
    });
    return true;
  }

  Future<void> _editTime(int index) async {
    final setData = _sets[index];
    // A set that can still be timed gets a target; a finished one (or one in
    // the routine builder / past-workout editor) has its time corrected.
    final asksTarget = _timesSets && !setData.isCompleted;
    final result = await showSetTimeSheet(
      context,
      exercise: widget.exerciseName,
      setNumber: index + 1,
      seconds: (asksTarget && setData.targetMs > 0 ? setData.targetMs : setData.durationMs) ~/ 1000,
      asksTarget: asksTarget,
    );
    // The set may have been removed, or the page left, meanwhile.
    if (result == null || !mounted || !_sets.contains(setData)) return;
    final ms = result.seconds * 1000;
    final finishes = !result.isTarget && !setData.isCompleted && ms >= 1000;
    setState(() {
      setData.markTouched();
      if (result.isTarget) {
        setData.targetMs = ms;
        if (!setData.isRunning) {
          // Timed again from zero.
          setData.durationMs = 0;
          setData.timeBeforeStartMs = 0;
        }
      } else {
        setData.stopTimer();
        setData.durationMs = ms;
        setData.timeBeforeStartMs = ms;
        setData.isCompleted = ms >= 1000;
      }
      _notifyChanges();
    });
    if (finishes && _isLiveWorkout) _onSetCompleted();
  }

  Map<String, dynamic> _toMap(_SetData s) => {
        'weight': widget.variant == LogSetCardVariant.weighted ? s.weight : 0,
        'reps': widget.variant == LogSetCardVariant.timed ? 0 : s.reps,
        'isCompleted': s.isCompleted ? 1 : 0,
        if (s.isPrefilled) 'isPrefilled': 1,
        if (s.isSkipped) 'isSkipped': 1,
        if (widget.variant == LogSetCardVariant.timed) ...{
          'time': s.durationMs ~/ 1000,
          if (s.targetMs > 0) 'targetTime': s.targetMs ~/ 1000,
          // Epoch ms the stopwatch would have started from zero. Lets a
          // running timer keep going when this card is rebuilt (minimize /
          // maximize) or the workout is restored after the app was killed.
          if (s.isRunning && s.timerStartTime != null)
            'runningSinceMs': s.timerStartTime!.millisecondsSinceEpoch - s.timeBeforeStartMs,
        },
      };

  void _notifyChanges() {
    final setsData = [for (final s in _sets) _toMap(s)];
    if (widget.onChanged != null) {
      widget.onChanged!(setsData);
    } else if (widget.isLogSheet) {
      WorkoutManager().setLooseLogs(widget.exerciseName, setsData);
    } else {
      WorkoutManager().addLogsForExercise(widget.exerciseName, setsData);
    }
  }

  void _copyPreviousToCurrent(int index) {
    if (index < _previousLogs.length) {
      final log = _previousLogs[index];
      final setData = _sets[index];
      setState(() {
        setData.markTouched();
        if (widget.variant == LogSetCardVariant.timed) {
          final seconds = log.time ?? log.weight.toInt();
          // Last time's result is something to aim for, not time done.
          if (!setData.isCompleted) setData.targetMs = seconds * 1000;
        } else if (widget.variant == LogSetCardVariant.bodyweight) {
          setData.reps = log.reps;
          setData.repsTextController.text = log.reps > 0 ? log.reps.toString() : '';
        } else {
          setData.weight = log.weight;
          setData.reps = log.reps;
          setData.weightTextController.text = log.weight > 0 ? formatWeight(log.weight) : '';
          setData.repsTextController.text = log.reps > 0 ? log.reps.toString() : '';
        }
        _notifyChanges();
      });
    }
  }

  void _showOptions() => showAppSheet<void>(
        context,
        title: widget.exerciseName,
        children: (sheetContext) {
          VoidCallback then(VoidCallback action) => () {
                Navigator.pop(sheetContext);
                action();
              };
          return [
            if (widget.onReorder != null)
              AppSheetRow(
                icon: Icons.swap_vert_rounded,
                label: 'Reorder exercises',
                onTap: then(widget.onReorder!),
              ),
            if (widget.onReplace != null)
              AppSheetRow(
                icon: Icons.swap_horiz_rounded,
                label: 'Replace exercise',
                onTap: then(widget.onReplace!),
              ),
            if (widget.onRemove != null)
              AppSheetRow(
                icon: Icons.delete_outline_rounded,
                label: 'Remove exercise',
                danger: true,
                onTap: then(widget.onRemove!),
              ),
          ];
        },
      );

  Future<void> _editNote() async {
    final note = await showAppSheet<String>(
      context,
      title: 'Note for ${widget.exerciseName}',
      text: _lastNote != null ? 'Last time: $_lastNote' : null,
      children: (_) => [_NoteEditor(initial: _exerciseNote)],
    );
    if (note == null || !mounted) return;
    setState(() => _exerciseNote = note);
    if (widget.isLogSheet) {
      WorkoutManager().setLooseNote(widget.exerciseName, note);
    } else if (widget.onChanged == null) {
      WorkoutManager().setNoteForExercise(widget.exerciseName, note);
    }
    widget.onNoteChanged?.call(note);
  }

  /// A row nobody filled in; "Save" leaves it out.
  static bool _isEmptyRow(_SetData s) => s.weight <= 0 && s.reps <= 0 && s.durationMs < 1000;

  int get _filledSets => _sets.where((s) => !_isEmptyRow(s)).length;

  bool _isSaving = false;

  /// "Save 3 sets" in the sheet. A half-filled row is asked about, an empty
  /// one left out.
  Future<void> _save() async {
    if (_isSaving) return;
    for (final (i, set) in _sets.indexed) {
      if (set.isRunning) _toggleTimer(i);
    }
    final filled = <_SetData>[];
    for (final (i, set) in _sets.indexed) {
      if (_isEmptyRow(set) && (_filledSets > 0)) continue;
      final missing = switch (widget.variant) {
        LogSetCardVariant.weighted when set.weight <= 0 || set.reps <= 0 =>
          'Enter the weight and reps for set ${i + 1} first',
        LogSetCardVariant.bodyweight when set.reps <= 0 => 'Enter the reps for set ${i + 1} first',
        LogSetCardVariant.timed when set.durationMs < 1000 => 'Record a time for set ${i + 1} first',
        _ => null,
      };
      if (missing != null) {
        showAppMessage(context, missing, bottom: widget.messageBottom);
        return;
      }
      filled.add(set);
    }
    _isSaving = true;
    try {
      await widget.onFinish([
        for (final set in filled)
          {
            'weight': widget.variant == LogSetCardVariant.weighted ? set.weight : 0,
            'reps': widget.variant == LogSetCardVariant.timed ? 0 : set.reps,
            if (widget.variant == LogSetCardVariant.timed) 'time': set.durationMs ~/ 1000,
          },
      ]);
    } finally {
      _isSaving = false;
    }
  }

  // ---------------------------------------------------------------- drawing

  static double get _numberWidth => AppText.scaled(32);
  static const _tickWidth = AppSize.touch;
  static double get _gap => AppText.scaled(8);

  /// Weight and reps, or one field as wide as both.
  static double get _weightWidth => AppText.scaled(72);
  static double get _repsWidth => AppText.scaled(64);
  static double get _valueWidth => _weightWidth + _gap + _repsWidth;

  /// One row of the table, for the headings and the sets alike.
  Widget _columns({required Widget number, required Widget previous, required List<Widget> values, Widget? action}) {
    return Row(
      children: [
        SizedBox(width: _numberWidth, child: number),
        if (_timesSets) ...[SizedBox(width: _gap), Expanded(child: previous)],
        for (final (i, value) in values.indexed) ...[
          SizedBox(width: _gap),
          // An editor has no "Previous"; the fields share its room.
          if (!_timesSets)
            Expanded(child: value)
          else
            SizedBox(width: values.length == 1 ? _valueWidth : (i == 0 ? _weightWidth : _repsWidth), child: value),
        ],
        SizedBox(width: _gap),
        SizedBox(width: _tickWidth, child: action),
      ],
    );
  }

  Widget _heading(String text) => Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        style: AppText.label.copyWith(fontWeight: FontWeight.w600, color: context.palette.secondary),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasOptions = widget.headerTitle != null &&
        (widget.onReplace != null || widget.onReorder != null);
    // The only option needs no menu.
    final onlyRemoves = widget.headerTitle != null && !hasOptions && widget.onRemove != null;
    // The next set to do stands out a little, in every exercise alike.
    final next = _sets.any((s) => s.isRunning)
        ? null
        : _sets.where((s) => !s.isCompleted && !s.isTyped && !s.isSkipped && !s.isRunning).firstOrNull;
    final records = _prRows();

    final table = [
      // A workout's own note, or an editor that saves notes.
      if (widget.onChanged == null || widget.onNoteChanged != null) _buildNote(),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSize.margin, 4, AppSize.margin, 0),
        child: ExcludeSemantics(
          child: SizedBox(
            height: 24,
            child: _columns(
              number: _heading('Set'),
              previous: _heading('Previous'),
              values: switch (widget.variant) {
                LogSetCardVariant.weighted => [_heading('kg'), _heading('Reps')],
                LogSetCardVariant.bodyweight => [_heading('Reps')],
                LogSetCardVariant.timed => [_heading('Time')],
              },
            ),
          ),
        ),
      ),
      for (final (i, set) in _sets.indexed)
        set.isRunning
            ? _buildRunningSet(i, set)
            : SwipeToRemove(
                key: ObjectKey(set),
                enabled: _sets.length > 1,
                isOpen: _openRow == set,
                onOpenChanged: (open) => setState(() => _openRow = open ? set : null),
                semanticLabel: 'Remove set ${i + 1}',
                onRemove: () => _removeSet(set),
                child: _buildSet(i, set, isNext: set == next, isRecord: records.contains(i)),
              ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSize.margin, 4, AppSize.margin, AppSize.margin),
        child: Row(
          children: [
            // Editors and the sheet have a minus in every row instead.
            if (_hasTicks) ...[
              AppIconButton(
                icon: Icons.remove_rounded,
                semanticLabel: 'Remove the last set of ${widget.exerciseName}',
                fill: p.raised,
                onTap: _sets.length > 1 && !_sets.last.isCompleted && !_sets.last.isRunning
                    ? () => _removeSet(_sets.last)
                    : null,
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: AppButton(label: 'Add set', icon: Icons.add_rounded, expand: true, onTap: _addSet),
            ),
          ],
        ),
      ),
    ];

    if (widget.isLogSheet) return _buildSheet(table);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(AppSize.margin, 4, hasOptions ? 4 : AppSize.margin, 0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touch),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(widget.headerTitle ?? widget.exerciseName, style: AppText.section),
                          ),
                          if (widget.subtitle != null)
                            Text(
                              widget.subtitle!,
                              style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (hasOptions)
                    AppIconButton(
                      icon: Icons.more_horiz_rounded,
                      semanticLabel: '${widget.exerciseName} options',
                      color: p.secondary,
                      onTap: _showOptions,
                    ),
                  if (onlyRemoves)
                    BouncingButton(
                      onTap: widget.onRemove,
                      semanticLabel: 'Remove ${widget.exerciseName}',
                      child: Container(
                        height: AppSize.touch,
                        padding: const EdgeInsets.only(left: 12),
                        alignment: Alignment.center,
                        child: Text('Remove', style: AppText.link.copyWith(color: p.red)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          ...table,
        ],
      ),
    );
  }

  /// Title and buttons stay in view; the sets scroll between them.
  Widget _buildSheet(List<Widget> table) {
    final count = _filledSets;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSize.margin, 8, 4, 4),
          child: Row(
            children: [
              Expanded(child: Semantics(header: true, child: Text('Log sets', style: AppText.section))),
              AppIconButton(
                icon: Icons.close_rounded,
                semanticLabel: 'Close',
                color: context.palette.secondary,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: table),
          ),
        ),
        Padding(
          // The gap stays when the sets scroll.
          padding: const EdgeInsets.fromLTRB(AppSize.margin, 8, AppSize.margin, 0),
          child: Row(
            children: [
              const RestButton(),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton(
                  label: switch (count) { 0 => 'Save sets', 1 => 'Save 1 set', _ => 'Save $count sets' },
                  kind: AppButtonKind.main,
                  expand: true,
                  height: AppSize.mainButton,
                  onTap: _save,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNote() {
    final p = context.palette;
    final own = _exerciseNote.isNotEmpty;
    final text = own ? _exerciseNote : (_lastNote != null ? 'Last time: ${_lastNote!.replaceAll('\n', ' ')}' : 'No note yet');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin),
      child: BouncingButton(
        onTap: _editNote,
        semanticLabel: '$text. ${own ? 'Edit' : 'Add'} note for ${widget.exerciseName}',
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSize.touch),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: ShapeDecoration(
            color: p.field,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
          ),
          child: Row(
            children: [
              Icon(Icons.notes_rounded, size: 20, color: p.secondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  maxLines: own ? null : 1,
                  overflow: own ? null : TextOverflow.ellipsis,
                  style: AppText.link.copyWith(
                    fontWeight: FontWeight.w400,
                    color: own ? p.text : p.secondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(own ? 'Edit' : 'Add note', style: AppText.link.copyWith(color: p.purple)),
            ],
          ),
        ),
      ),
    );
  }

  String _previousText(int index) {
    if (index >= _previousLogs.length) return '–';
    final log = _previousLogs[index];
    return switch (widget.variant) {
      LogSetCardVariant.timed => formatClock(log.time ?? log.weight.toInt()),
      LogSetCardVariant.bodyweight => '${log.reps}',
      LogSetCardVariant.weighted => '${formatWeight(log.weight)} × ${log.reps}',
    };
  }

  Widget _buildSet(int index, _SetData set, {required bool isNext, required bool isRecord}) {
    final p = context.palette;
    final ticks = _hasTicks;
    final done = ticks && set.isCompleted;
    // Full strength: done, typed, or next. In an editor every set is typed.
    final celebrates = done && _celebrating == set;
    final ink = celebrates
        ? p.gold
        : !ticks || done || set.isTyped || isNext
            ? p.text
            : p.secondary;
    final fill = done ? Colors.transparent : (!ticks || isNext ? p.raised : p.field);
    final hasPrevious = index < _previousLogs.length;

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 4),
      color: p.card,
      child: _columns(
        number: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _sets.length > 1 ? () => setState(() => _openRow = _openRow == set ? null : set) : null,
          child: SizedBox(
            height: AppSize.touch,
            child: Semantics(
              button: true,
              label: 'Set ${index + 1}${isRecord ? ', record' : ''}, show remove',
              excludeSemantics: true,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${index + 1}', style: AppText.button.copyWith(height: 20 / 17, color: celebrates ? p.text : ink)),
                  if (isRecord && !celebrates) Icon(Icons.star_rounded, size: 16, color: p.gold),
                ],
              ),
            ),
          ),
        ),
        previous: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: hasPrevious && !done ? () => _copyPreviousToCurrent(index) : null,
          child: Semantics(
            label: hasPrevious ? 'Previous ${_previousText(index)}, use it' : 'No previous set',
            button: hasPrevious && !done,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touch),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _previousText(index),
                      style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary),
                    ),
                  ),
                  if (set.isSkipped && !done)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Skipped',
                        style: AppText.label.copyWith(fontWeight: FontWeight.w600, color: p.secondary),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        values: [
          if (widget.variant == LogSetCardVariant.timed)
            _buildTimeField(index, set, ink: ink, fill: fill)
          else ...[
            if (widget.variant == LogSetCardVariant.weighted)
              _SetField(
                controller: set.weightTextController,
                focusNode: set.weightFocusNode,
                label: 'Weight in kg, set ${index + 1}',
                decimal: true,
                ink: ink,
                fill: fill,
                onChanged: (text) => _onTyped(set, text, () => set.weight = parseWeight(text)),
              ),
            _SetField(
              controller: set.repsTextController,
              focusNode: set.repsFocusNode,
              label: 'Reps, set ${index + 1}',
              ink: ink,
              fill: fill,
              onChanged: (text) => _onTyped(set, text, () => set.reps = int.tryParse(text) ?? 0),
            ),
          ],
        ],
        // In the sheet a set without a time can be timed; the others only go.
        action: ticks || (widget.isLogSheet && widget.variant == LogSetCardVariant.timed && set.durationMs < 1000)
            ? _buildTick(index, set, isNext: isNext || !ticks)
            : _buildMinus(index, set),
      ),
    );
  }

  void _onTyped(_SetData set, String text, VoidCallback store) {
    setState(() {
      set.markTouched();
      store();
      if (text.trim().isEmpty) set.isCompleted = false;
      _notifyChanges();
    });
  }

  Widget _buildTimeField(int index, _SetData set, {required Color ink, required Color fill}) {
    final seconds = (set.durationMs >= 1000 ? set.durationMs : set.targetMs) ~/ 1000;
    final text = seconds > 0 ? formatClock(seconds) : '–';
    final kind = set.durationMs >= 1000 ? 'Time' : 'Target';
    return BouncingButton(
      onTap: () => _editTime(index),
      semanticLabel: '$kind $text, edit, set ${index + 1}',
      child: Container(
        height: AppSize.touch,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: fill,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
        ),
        child: Text(text, maxLines: 1, style: _SetField.style.copyWith(color: ink)),
      ),
    );
  }

  /// The square at the end of a row: a tick, or "play" for a set to be timed.
  Widget _buildTick(int index, _SetData set, {required bool isNext}) {
    final p = context.palette;
    final done = set.isCompleted;
    final plays = widget.variant == LogSetCardVariant.timed && !done && set.durationMs < 1000;
    final celebrates = done && _celebrating == set;
    final (fill, color) = celebrates
        ? (p.gold, p.page)
        : done
            ? (p.purple, p.onPurple)
            : set.isTyped
                ? (p.field, p.purple)
                : isNext
                    ? (p.raised, p.text)
                    : (p.field, p.secondary);
    final state = done
        ? 'done'
        : plays
            ? 'start'
            : set.isTyped
                ? 'is logged, mark as done'
                : 'mark as done';
    return BouncingButton(
      onTap: () => plays ? _toggleTimer(index) : _toggleSetComplete(index),
      semanticLabel: 'Set ${index + 1} $state',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: AppSize.touch,
        decoration: ShapeDecoration(
          color: fill,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
        ),
        child: celebrates
            ? PopIn(child: Icon(Icons.star_rounded, size: 28, color: color))
            : Icon(plays ? Icons.play_arrow_rounded : Icons.check_rounded, size: 24, color: color),
      ),
    );
  }

  Widget _buildMinus(int index, _SetData set) => AppIconButton(
        icon: Icons.remove_rounded,
        semanticLabel: 'Remove set ${index + 1}',
        color: context.palette.secondary,
        onTap: _sets.length > 1 ? () => _removeSet(set) : null,
      );

  /// A timed set while it runs. In a workout the bar at the bottom stops it.
  Widget _buildRunningSet(int index, _SetData set) {
    final p = context.palette;
    final target = set.targetMs;
    return Padding(
      key: ObjectKey(set),
      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(AppSize.margin, 12, AppSize.margin, AppSize.margin),
        decoration: ShapeDecoration(
          color: p.raised,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Set ${index + 1}', style: AppText.link)),
                Text('Previous ${_previousText(index)}', style: AppText.secondary.copyWith(color: p.secondary)),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: BouncingButton(
                    onTap: () => _editTime(index),
                    semanticLabel: 'Time ${formatClock(set.durationMs ~/ 1000)}, change target',
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          text: formatClock(set.durationMs ~/ 1000),
                          style: AppText.largeNumber.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                          children: [
                            if (target > 0)
                              TextSpan(
                                text: ' of ${formatClock(target ~/ 1000)}',
                                style: AppText.row.copyWith(letterSpacing: 0, color: p.secondary),
                              ),
                          ],
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
                if (!_isLiveWorkout)
                  AppIconButton(
                    icon: Icons.stop_rounded,
                    semanticLabel: 'Stop set ${index + 1}',
                    fill: p.main,
                    color: p.onMain,
                    onTap: () => _toggleTimer(index),
                  ),
              ],
            ),
            if (target > 0) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: set.durationMs / target,
                  minHeight: 8,
                  color: p.purple,
                  backgroundColor: p.card,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A number in a set row. Without a fill once the set is done, but it can
/// still be corrected.
class _SetField extends StatelessWidget {
  const _SetField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.ink,
    required this.fill,
    required this.onChanged,
    this.decimal = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final Color ink;
  final Color fill;
  final ValueChanged<String> onChanged;
  final bool decimal;

  static TextStyle get style => AppText.section.copyWith(
        height: 24 / 20,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSize.fieldRadius),
          borderSide: BorderSide(color: color, width: 2),
        );
    final lineHeight = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    // Until it is tapped the field lets touches through, so that a swipe that
    // starts on a number still moves the row.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focusNode.hasFocus ? null : focusNode.requestFocus,
      child: Semantics(
        label: label,
        child: SizedBox(
          height: AppSize.touch,
          child: IgnorePointer(
            ignoring: !focusNode.hasFocus,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.numberWithOptions(decimal: decimal),
              textAlign: TextAlign.center,
              // Typing replaces the suggested number.
              selectAllOnFocus: true,
              cursorColor: p.purple,
              style: style.copyWith(color: ink),
              decoration: InputDecoration(
                filled: true,
                fillColor: fill,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: max(0, (AppSize.touch - lineHeight) / 2)),
                hintText: '–',
                hintStyle: style.copyWith(color: p.secondary),
                enabledBorder: border(Colors.transparent),
                focusedBorder: border(p.purple),
              ),
              inputFormatters: [decimal ? weightInputFormatter : FilteringTextInputFormatter.digitsOnly],
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );
  }
}

/// The field and buttons of the note sheet; pops the text to keep.
class _NoteEditor extends StatefulWidget {
  const _NoteEditor({required this.initial});

  final String initial;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 200,
          minLines: 3,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          cursorColor: p.purple,
          style: AppText.row.copyWith(fontWeight: FontWeight.w400, color: p.text),
          decoration: InputDecoration(
            hintText: 'For example: wide grip, paused reps',
            hintStyle: AppText.row.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
            counterStyle: AppText.label.copyWith(color: p.secondary),
            filled: true,
            fillColor: p.raised,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSize.fieldRadius),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: AppButton(label: 'Clear', expand: true, height: 56, onTap: () => Navigator.pop(context, '')),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: AppButton(
                label: 'Save note',
                kind: AppButtonKind.main,
                expand: true,
                height: 56,
                onTap: () => Navigator.pop(context, _controller.text.trim()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
