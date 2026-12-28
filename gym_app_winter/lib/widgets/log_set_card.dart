import 'dart:async';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/widgets/confirm_log.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/pr_utils.dart';

enum LogSetCardVariant {
  weighted,
  bodyweight,
  timed,
}

class LogSetCard extends StatefulWidget {
  final String exerciseName;
  final VoidCallback onAddSet;
  final FutureOr<void> Function(List<Map<String, dynamic>>) onFinish;
  final bool showLogButton;
  final LogSetCardVariant variant;

  final String? headerTitle;
  final VoidCallback? onRemove;
  final VoidCallback? onReplace;
  final VoidCallback? onReorder;

  final List<Map<String, dynamic>>? initialSets;
  final ValueChanged<List<Map<String, dynamic>>>? onChanged;
  final bool showCheckmark;
  final bool isHighlighted;

  /// Edge-to-edge layout: no rounded corners or side borders, tighter side
  /// padding, so set rows get the full screen width.
  final bool fullWidth;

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
    this.showLogButton = true,
    this.variant = LogSetCardVariant.weighted,
    this.headerTitle,
    this.onRemove,
    this.onReplace,
    this.onReorder,
    this.initialSets,
    this.onChanged,
    this.showCheckmark = true,
    this.isHighlighted = false,
    this.fullWidth = false,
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
    stopwatchTimer = Timer.periodic(const Duration(milliseconds: 10), (timer) {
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

  void resetTimer(VoidCallback onTick) {
    stopTimer();
    durationMs = 0;
    timeBeforeStartMs = 0;
    onTick();
  }

  /// "01:30"
  String formatTarget() {
    final minutes = (targetMs ~/ 60000).toString().padLeft(2, '0');
    final seconds = ((targetMs % 60000) ~/ 1000).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String formatDuration() {
    if (durationMs <= 0) return '—';
    final minutes = (durationMs ~/ 60000).toString().padLeft(2, '0');
    final seconds = ((durationMs % 60000) ~/ 1000).toString().padLeft(2, '0');
    final centiseconds = ((durationMs % 1000) ~/ 10).toString().padLeft(2, '0');
    return '$minutes:$seconds.$centiseconds';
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
  final TextEditingController _noteController = TextEditingController();

  /// Every saved set of this exercise; null until loaded, so no badge
  /// flashes up before there is something to compare with.
  PrTracker? _savedPrs;

  bool _highlighted = false;

  /// The live active-workout card (not the routine builder or the standalone
  /// "Log Exercise" page). Only here is a set's completion tracked per row —
  /// a tick (or stopping a timed set) completes it and starts the rest timer,
  /// and only completed sets are saved.
  bool get _isLiveWorkout =>
      widget.showCheckmark && !widget.showLogButton && widget.onChanged == null;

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
    _highlighted = widget.isHighlighted;
    if (_highlighted) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() {
            _highlighted = false;
          });
        }
      });
    }
    _loadPreviousLogs();
    if (widget.onChanged == null) {
      WorkoutManager().setTimersStopped.addListener(_onSetTimersStopped);
      WorkoutManager().setsChangedOutside.addListener(_onSetsChangedOutside);
    }

    if (widget.onChanged == null) {
      _exerciseNote = WorkoutManager().getNoteForExercise(widget.exerciseName);
      _loadLastNote();
    } else {
      _exerciseNote = widget.note ?? '';
    }

    if (widget.initialSets != null && widget.initialSets!.isNotEmpty) {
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
      final activeSets = WorkoutManager().getLogsForExercise(widget.exerciseName);
      if (activeSets != null && activeSets.isNotEmpty) {
        for (var setMap in activeSets) {
          double w = setWeight(setMap);
          int r = (setMap['reps'] as int?) ?? 0;
          bool completed = (setMap['isCompleted'] as int?) == 1;

          final setData = _createSetData(weight: w, reps: r);
          setData.isCompleted = completed;
          setData.isPrefilled = (setMap['isPrefilled'] as int?) == 1;
          setData.isSkipped = (setMap['isSkipped'] as int?) == 1;
          if (widget.variant == LogSetCardVariant.timed) {
            int w = (setMap['time'] as int?) ?? setWeight(setMap).toInt();
            setData.durationMs = w * 1000;
            setData.timeBeforeStartMs = w * 1000;
            setData.targetMs = ((setMap['targetTime'] as int?) ?? 0) * 1000;
            final runningSince = setMap['runningSinceMs'] as int?;
            if (runningSince != null) {
              final elapsed = DateTime.now().millisecondsSinceEpoch - runningSince;
              setData.durationMs = elapsed;
              setData.timeBeforeStartMs = elapsed;
              setData.startTimer(() {
                if (mounted) setState(() {});
              });
            }
          }
          _sets.add(setData);
        }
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
      set.weightFocusNode.addListener(() => setState(() {}));
      set.repsFocusNode.addListener(() => setState(() {}));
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

  /// The manager stopped set timers (target reached, Finish pressed, or
  /// another set started) and stored the times; show the same values here.
  void _onSetTimersStopped() {
    if (!mounted || !_sets.any((s) => s.isRunning)) return;
    final stored = WorkoutManager().getLogsForExercise(widget.exerciseName);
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
  }

  /// A set was ticked, skipped, started or stopped from the notification.
  void _onSetsChangedOutside() {
    final stored = WorkoutManager().getLogsForExercise(widget.exerciseName);
    if (!mounted || stored == null) return;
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
  }

  @override
  void dispose() {
    WorkoutManager().setTimersStopped.removeListener(_onSetTimersStopped);
    WorkoutManager().setsChangedOutside.removeListener(_onSetsChangedOutside);
    for (var set in _sets) {
      set.dispose();
    }
    _noteController.dispose();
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
      if (mounted) setState(() => _savedPrs = savedPrs);
      if (logs.isNotEmpty) {
        final Map<String, List<ExerciseLog>> grouped = {};
        for (var log in logs) {
          grouped.putIfAbsent(log.workoutId, () => []).add(log);
        }
        final sortedIds = grouped.keys.toList()
          ..sort((a, b) {
            final tA = int.tryParse(a) ?? 0;
            final tB = int.tryParse(b) ?? 0;
            return tB.compareTo(tA);
          });
        if (sortedIds.isNotEmpty) {
          final latestLogs = grouped[sortedIds.first]!;
          latestLogs.sort((a, b) => a.setNumber.compareTo(b.setNumber));
          if (mounted) {
            setState(() {
              _previousLogs = latestLogs;
            });
          }
        }
      }
    } catch (e) {
      // Handle or ignore gracefully
    }
  }

  /// Which rows are a PR, against saved sets and the rows above. Only where
  /// sets are being done: a routine is a plan, and the past-workout editor's
  /// own sets are already among the saved ones.
  Set<int> _prRows() {
    if (!widget.showCheckmark || _savedPrs == null) return const {};
    final tracker = _savedPrs!.copy();
    final rows = <int>{};
    for (var i = 0; i < _sets.length; i++) {
      final set = _sets[i];
      if (set.isSuggestion) continue;
      // Only a finished timed set can be a record, not one still running.
      if (widget.variant == LogSetCardVariant.timed && (set.isRunning || !set.isCompleted)) continue;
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
      // A copy of an untouched suggestion is still only a suggestion.
      newSet.isPrefilled = _sets.isNotEmpty && _sets.last.isSuggestion;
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
      newSet.weightFocusNode.addListener(() => setState(() {}));
      newSet.repsFocusNode.addListener(() => setState(() {}));
      _sets.add(newSet);
      if (widget.onChanged == null) {
        WorkoutManager().incrementSet();
      }
      _notifyChanges();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(
          context,
          alignment: 0.9,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _removeSet(int index) {
    if (_sets.length > 1) {
      setState(() {
        _sets[index].dispose();
        _sets.removeAt(index);
        if (widget.onChanged == null) {
          WorkoutManager().decrementSet();
        }
        _notifyChanges();
      });
    }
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

    final isBodyweight = widget.variant == LogSetCardVariant.bodyweight;
    final hasValues = isBodyweight
        ? setData.reps > 0
        : setData.weight > 0 && setData.reps > 0;
    if (!hasValues) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(isBodyweight
              ? "Enter reps for set ${index + 1} first"
              : "Enter weight and reps for set ${index + 1} first"),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setData.weightFocusNode.unfocus();
    setData.repsFocusNode.unfocus();
    setState(() {
      setData.isCompleted = true;
      setData.isSkipped = false;
      _notifyChanges();
    });
    _onSetCompleted();
  }

  void _onSetCompleted() {
    HapticFeedback.lightImpact();
    RestTimerNotifier().start();
  }

  void _showTimeAdjustmentBottomSheet(BuildContext context, int index) async {
    final setData = _sets[index];
    // A set that can still be timed gets a target; a finished one (or one in
    // the routine builder / past-workout editor) has its time corrected.
    final asksTarget = widget.showCheckmark && !setData.isCompleted;

    final result = await showModalBottomSheet<({int ms, bool isTarget})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        
        final Color headerTextColor = colorScheme.onSurfaceVariant;
        final Color brandPurple = colorScheme.primary;
        final Color borderTheme = colorScheme.outlineVariant;

        final initialMs = asksTarget ? setData.targetMs : setData.durationMs;
        int tempMin = (initialMs ~/ 60000).clamp(0, 99);
        int tempSec = ((initialMs % 60000) ~/ 1000).clamp(0, 59);

        final minController = TextEditingController(text: tempMin.toString().padLeft(2, '0'));
        final secController = TextEditingController(text: tempSec.toString().padLeft(2, '0'));

        return StatefulBuilder(
          builder: (context, sheetSetState) {
            return Container(
              padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 24),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(ResponsiveHelper.w(2)),
                      ),
                    ),
                  ),
                  Text(
                    asksTarget ? "Target time — set ${index + 1}" : "Adjust time — set ${index + 1}",
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(20),
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: ResponsiveHelper.h(4)),
                  Text(
                    asksTarget
                        ? "The timer stops at the target. Already done? Log it as done."
                        : "Use the arrows or tap the number to edit",
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(14),
                      color: headerTextColor,
                    ),
                  ),
                  SizedBox(height: ResponsiveHelper.h(24)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // MIN Column
                      Column(
                        children: [
                          Text("MIN", style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor)),
                          SizedBox(height: ResponsiveHelper.h(8)),
                          IconButton(
                            onPressed: () {
                              tempMin = (tempMin + 1).clamp(0, 99);
                              minController.text = tempMin.toString().padLeft(2, '0');
                              sheetSetState(() {});
                            },
                            icon: Icon(Icons.keyboard_arrow_up, color: colorScheme.onSurface),
                          ),
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(ResponsiveHelper.w(16)),
                            ),
                            child: TextField(
                              controller: minController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: ResponsiveHelper.sp(32), fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                              decoration: InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(16))),
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                              onChanged: (val) {
                                tempMin = (int.tryParse(val) ?? 0).clamp(0, 99);
                              },
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              tempMin = (tempMin - 1).clamp(0, 99);
                              minController.text = tempMin.toString().padLeft(2, '0');
                              sheetSetState(() {});
                            },
                            icon: Icon(Icons.keyboard_arrow_down, color: colorScheme.onSurface),
                          ),
                        ],
                      ),
                      SizedBox(width: ResponsiveHelper.w(16)),
                      Padding(
                        padding: EdgeInsets.only(bottom: 12.0),
                        child: Text(":", style: TextStyle(fontSize: ResponsiveHelper.sp(36), fontWeight: FontWeight.bold, color: headerTextColor)),
                      ),
                      SizedBox(width: ResponsiveHelper.w(16)),
                      // SEC Column
                      Column(
                        children: [
                          Text("SEC", style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor)),
                          SizedBox(height: ResponsiveHelper.h(8)),
                          IconButton(
                            onPressed: () {
                              tempSec = (tempSec + 1).clamp(0, 59);
                              secController.text = tempSec.toString().padLeft(2, '0');
                              sheetSetState(() {});
                            },
                            icon: Icon(Icons.keyboard_arrow_up, color: colorScheme.onSurface),
                          ),
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(ResponsiveHelper.w(16)),
                            ),
                            child: TextField(
                              controller: secController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: ResponsiveHelper.sp(32), fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                              decoration: InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(16))),
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                              onChanged: (val) {
                                tempSec = (int.tryParse(val) ?? 0).clamp(0, 59);
                              },
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              tempSec = (tempSec - 1).clamp(0, 59);
                              secController.text = tempSec.toString().padLeft(2, '0');
                              sheetSetState(() {});
                            },
                            icon: Icon(Icons.keyboard_arrow_down, color: colorScheme.onSurface),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: ResponsiveHelper.h(24)),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => asksTarget
                              ? Navigator.pop(context, (ms: (tempMin * 60 + tempSec) * 1000, isTarget: false))
                              : Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: borderTheme),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                            ),
                            padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(14)),
                          ),
                          child: Text(
                            asksTarget ? "Log as done" : "Cancel",
                            style: TextStyle(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: ResponsiveHelper.w(12)),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            final totalMs = (tempMin * 60 + tempSec) * 1000;
                            Navigator.pop(context, (ms: totalMs, isTarget: asksTarget));
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brandPurple,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                            ),
                            padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(14)),
                            elevation: 0,
                          ),
                          child: Text(
                            asksTarget ? "Set target" : "Save",
                            style: TextStyle(
                              color: colorScheme.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            );
          },
        );
      },
    );

    // The set may have been removed, or the card scrolled away, meanwhile.
    if (result == null || !mounted || !_sets.contains(setData)) return;
    setState(() {
      setData.markTouched();
      if (result.isTarget) {
        setData.targetMs = result.ms;
      } else {
        setData.stopTimer();
        setData.durationMs = result.ms;
        setData.timeBeforeStartMs = result.ms;
        setData.isCompleted = result.ms >= 1000;
      }
      _notifyChanges();
    });
  }

  void _notifyChanges() {
    final setsData = _sets.map((s) {
      if (widget.variant == LogSetCardVariant.timed) {
        return <String, dynamic>{
          'weight': 0,
          'reps': 0,
          'time': s.durationMs ~/ 1000,
          'isCompleted': s.isCompleted ? 1 : 0,
          if (s.isPrefilled) 'isPrefilled': 1,
          if (s.isSkipped) 'isSkipped': 1,
          if (s.targetMs > 0) 'targetTime': s.targetMs ~/ 1000,
          // Epoch ms the stopwatch would have started from zero. Lets a
          // running timer keep going when this card is rebuilt (minimize /
          // maximize) or the workout is restored after the app was killed.
          if (s.isRunning && s.timerStartTime != null)
            'runningSinceMs':
                s.timerStartTime!.millisecondsSinceEpoch - s.timeBeforeStartMs,
        };
      } else if (widget.variant == LogSetCardVariant.bodyweight) {
        return <String, dynamic>{
          'weight': 0,
          'reps': s.reps,
          'isCompleted': s.isCompleted ? 1 : 0,
          if (s.isPrefilled) 'isPrefilled': 1,
          if (s.isSkipped) 'isSkipped': 1,
        };
      } else {
        return <String, dynamic>{
          'weight': s.weight,
          'reps': s.reps,
          'isCompleted': s.isCompleted ? 1 : 0,
          if (s.isPrefilled) 'isPrefilled': 1,
          if (s.isSkipped) 'isSkipped': 1,
        };
      }
    }).toList();
    if (widget.onChanged != null) {
      widget.onChanged!(setsData);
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
          if (widget.showCheckmark) {
            // Last time's result is something to aim for, not time done.
            if (!setData.isCompleted) setData.targetMs = seconds * 1000;
          } else {
            setData.durationMs = seconds * 1000;
            setData.timeBeforeStartMs = seconds * 1000;
            setData.isCompleted = seconds > 0;
          }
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

  void _showMoreOptionsBottomSheet(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Material(
          color: colorScheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: EdgeInsets.only(top: 12, bottom: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle pill
                Container(
                  width: 40,
                  height: 4,
                  margin: EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(ResponsiveHelper.w(2)),
                  ),
                ),
                if (widget.onReorder != null)
                  ListTile(
                    leading: Icon(Icons.swap_vert, color: colorScheme.onSurface),
                    title: Text(
                      "Reorder Exercises",
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(16),
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onReorder!();
                    },
                  ),
                if (widget.onReplace != null)
                  ListTile(
                    leading: Icon(Icons.sync, color: colorScheme.onSurface),
                    title: Text(
                      "Replace Exercise",
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(16),
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onReplace!();
                    },
                  ),
                ListTile(
                  leading: Icon(Icons.add, color: colorScheme.onSurface),
                  title: Text(
                    "Add To Superset",
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(16),
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Supersets coming soon!"),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                if (widget.onRemove != null)
                  ListTile(
                    leading: Icon(Icons.close, color: colorScheme.error),
                    title: Text(
                      "Remove Exercise",
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(16),
                        fontWeight: FontWeight.w500,
                        color: colorScheme.error,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onRemove!();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showExerciseNoteBottomSheet(BuildContext context) {
    _noteController.text = _exerciseNote;
    final colorScheme = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: EdgeInsets.fromLTRB(24, 20, 24, 32),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(ResponsiveHelper.w(2)),
                    ),
                  ),
                ),
                Text(
                  "Exercise note",
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(18),
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: ResponsiveHelper.h(4)),
                Text(
                  widget.exerciseName,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(13),
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: ResponsiveHelper.h(16)),
                TextField(
                  controller: _noteController,
                  autofocus: true,
                  maxLength: 200,
                  maxLines: 4,
                  style: TextStyle(fontSize: ResponsiveHelper.sp(15), color: colorScheme.onSurface),
                  decoration: InputDecoration(
                    hintText: _lastNote != null ? "Last: $_lastNote" : "e.g. felt strong, wide grip, paused reps...",
                    hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                      borderSide: BorderSide.none,
                    ),
                    counterStyle: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ),
                SizedBox(height: ResponsiveHelper.h(12)),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _exerciseNote = '';
                            _noteController.clear();
                          });
                          if (widget.onChanged == null) {
                            WorkoutManager().setNoteForExercise(widget.exerciseName, '');
                          }
                          widget.onNoteChanged?.call('');
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colorScheme.outlineVariant),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ResponsiveHelper.w(12))),
                          padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(14)),
                        ),
                        child: Text("Clear", style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    SizedBox(width: ResponsiveHelper.w(12)),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final note = _noteController.text.trim();
                          setState(() {
                            _exerciseNote = note;
                          });
                          if (widget.onChanged == null) {
                            WorkoutManager().setNoteForExercise(widget.exerciseName, note);
                          }
                          widget.onNoteChanged?.call(note);
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ResponsiveHelper.w(12))),
                          padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(14)),
                        ),
                        child: Text("Save", style: TextStyle(color: colorScheme.onPrimary, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    
    final Color lineTheme = colorScheme.outlineVariant;
    final Color borderTheme = colorScheme.outlineVariant;
    final Color badgeBg = colorScheme.primaryContainer;
    final Color brandPurple = colorScheme.primary;
    final Color headerTextColor = colorScheme.onSurfaceVariant;

    final Color currentBorderColor = _highlighted ? brandPurple : borderTheme;
    final double currentBorderWidth = _highlighted ? 2.5 : 1.0;
    final Color currentBgColor = _highlighted 
        ? brandPurple.withValues(alpha: 0.08) 
        : colorScheme.surface;
    final borderSide = BorderSide(color: currentBorderColor, width: currentBorderWidth);
    // Horizontal inset of the column header and set rows.
    final double rowInset = ResponsiveHelper.w(widget.fullWidth ? 16.0 : 24.0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOut,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: currentBgColor,
        borderRadius: widget.fullWidth ? null : BorderRadius.circular(ResponsiveHelper.w(24)),
        border: widget.fullWidth
            ? Border(top: borderSide, bottom: borderSide)
            : Border.fromBorderSide(borderSide),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Title and Add Set Button
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(16.0), vertical: ResponsiveHelper.h(12.0)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.headerTitle ?? "Log sets",
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(20),
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                SizedBox(width: ResponsiveHelper.w(8)),
                ElevatedButton.icon(
                  onPressed: _addSet,
                  icon: Icon(Icons.add, size: ResponsiveHelper.w(16), color: colorScheme.onPrimaryContainer),
                  label: Text(
                    "Add set",
                    style: TextStyle(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                      fontSize: ResponsiveHelper.sp(14),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: badgeBg,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(12), vertical: ResponsiveHelper.h(8)),
                  ),
                ),
                if (!widget.showLogButton &&
                    (widget.onRemove != null || widget.onReplace != null || widget.onReorder != null)) ...[
                  SizedBox(width: ResponsiveHelper.w(4)),
                  IconButton(
                    onPressed: () => _showMoreOptionsBottomSheet(context),
                    icon: Icon(Icons.more_vert, color: colorScheme.onSurface),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ],
            ),
          ),

          // Exercise-level note row: active workout, or an editor that saves notes
          if (widget.onChanged == null || widget.onNoteChanged != null) ...[
            GestureDetector(
              onTap: () => _showExerciseNoteBottomSheet(context),
              child: Padding(
                padding: EdgeInsets.only(
                  left: ResponsiveHelper.w(16),
                  right: ResponsiveHelper.w(16),
                  bottom: ResponsiveHelper.h(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      _exerciseNote.isNotEmpty
                          ? Icons.notes_rounded
                          : _lastNote != null
                              ? Icons.history_rounded
                              : Icons.add_comment_outlined,
                      size: ResponsiveHelper.w(14),
                      color: _exerciseNote.isNotEmpty
                          ? brandPurple
                          : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                    SizedBox(width: ResponsiveHelper.w(6)),
                    Expanded(
                      child: Text(
                        _exerciseNote.isNotEmpty
                            ? _exerciseNote
                            : _lastNote != null
                                ? "Last: $_lastNote"
                                : "Add note...",
                        style: TextStyle(
                          fontSize: ResponsiveHelper.sp(13),
                          color: _exerciseNote.isNotEmpty
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                          fontStyle: _exerciseNote.isEmpty ? FontStyle.italic : FontStyle.normal,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Table Columns Header Row
          Padding(
            padding: EdgeInsets.symmetric(horizontal: rowInset, vertical: ResponsiveHelper.h(8.0)),
            child: Row(
              children: [
                SizedBox(
                  width: ResponsiveHelper.w(45),
                  child: Center(
                    child: Text(
                      "SET",
                      style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor),
                    ),
                  ),
                ),
                SizedBox(width: ResponsiveHelper.w(8)),
                Expanded(
                  flex: 3,
                  child: Center(
                    child: Text(
                      "PREV",
                      style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor),
                    ),
                  ),
                ),
                SizedBox(width: ResponsiveHelper.w(8)),
                if (widget.variant == LogSetCardVariant.timed) ...[
                  Expanded(
                    flex: 6,
                    child: Center(
                      child: Text(
                        "TIME",
                        style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor),
                      ),
                    ),
                  ),
                ] else if (widget.variant == LogSetCardVariant.bodyweight) ...[
                  Expanded(
                    flex: 6,
                    child: Center(
                      child: Text(
                        "REPS",
                        style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor),
                      ),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: Text(
                        "KG",
                        style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor),
                      ),
                    ),
                  ),
                  SizedBox(width: ResponsiveHelper.w(8)),
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: Text(
                        "REPS",
                        style: TextStyle(fontSize: ResponsiveHelper.sp(12), fontWeight: FontWeight.bold, color: headerTextColor),
                      ),
                    ),
                  ),
                ],
                if (widget.showCheckmark)
                  SizedBox(width: ResponsiveHelper.w(52)), // Matches checkmark column
              ],
            ),
          ),

          // Divider below columns header
          Container(
            height: 1,
            color: lineTheme,
          ),

          // Set rows list
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _sets.length,
            itemBuilder: (context, index) {
              final setData = _sets[index];

              // Determine previous set text
              String previousText = "-";
              if (index < _previousLogs.length) {
                final log = _previousLogs[index];
                if (widget.variant == LogSetCardVariant.timed) {
                  final seconds = log.time ?? log.weight.toInt();
                  final min = (seconds ~/ 60).toString().padLeft(2, '0');
                  final sec = (seconds % 60).toString().padLeft(2, '0');
                  previousText = "$min:$sec";
                } else if (widget.variant == LogSetCardVariant.bodyweight) {
                  previousText = "${log.reps}";
                } else {
                  previousText = "${formatWeight(log.weight)} × ${log.reps}";
                }
              }

              // Background row color highlighted if checked (greenish accent)
              final Color rowColor = setData.isCompleted && widget.variant != LogSetCardVariant.timed
                  ? (isDark ? const Color(0xFF0E2A1E) : const Color(0xFFE8F8EE))
                  : Colors.transparent;

              return Dismissible(
                key: ValueKey(setData.hashCode),
                direction: _sets.length > 1 ? DismissDirection.endToStart : DismissDirection.none,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: EdgeInsets.only(right: 20.0),
                  child: Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (direction) {
                  _removeSet(index);
                },
                child: Container(
                  color: rowColor,
                  padding: EdgeInsets.symmetric(horizontal: rowInset, vertical: ResponsiveHelper.h(8.0)),
                  child: _buildRowContent(context, index, setData, previousText, brandPurple, borderTheme, lineTheme, isDark),
                ),
              );
            },
          ),

          // Bottom padding or Log Exercise button
          if (widget.showLogButton) ...[
            Padding(
              padding: EdgeInsets.all(ResponsiveHelper.w(16.0)),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: BouncingButton(
                  onTap: () async {
                    // Save and unfocus
                    for (var set in _sets) {
                      set.weightFocusNode.unfocus();
                      set.repsFocusNode.unfocus();
                    }

                    // Validation check
                    for (int i = 0; i < _sets.length; i++) {
                      final set = _sets[i];
                      if (widget.variant == LogSetCardVariant.weighted) {
                        if (set.weightTextController.text.trim().isEmpty ||
                            set.repsTextController.text.trim().isEmpty) {
                          final messenger = ScaffoldMessenger.of(context);
                          messenger.clearSnackBars();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text("Please fill in weight and reps for set ${i + 1}"),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }
                      } else if (widget.variant == LogSetCardVariant.bodyweight) {
                        if (set.repsTextController.text.trim().isEmpty) {
                          final messenger = ScaffoldMessenger.of(context);
                          messenger.clearSnackBars();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text("Please fill in reps for set ${i + 1}"),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }
                      } else if (widget.variant == LogSetCardVariant.timed) {
                        if (set.durationMs < 1000) {
                          final messenger = ScaffoldMessenger.of(context);
                          messenger.clearSnackBars();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text("Please record a time for set ${i + 1}"),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }
                      }
                    }

                    final bool? shouldLog = await showDialog<bool>(
                      context: context,
                      builder: (context) => const ConfirmLog(),
                    );
                    
                    if (shouldLog == true) {
                      final setData = _sets
                          .map((set) {
                            if (widget.variant == LogSetCardVariant.timed) {
                              return <String, dynamic>{'weight': 0, 'reps': 0, 'time': set.durationMs ~/ 1000};
                            } else if (widget.variant == LogSetCardVariant.bodyweight) {
                              return <String, dynamic>{'weight': 0, 'reps': set.reps};
                            } else {
                              return <String, dynamic>{'weight': set.weight, 'reps': set.reps};
                            }
                          })
                          .toList();
                      await widget.onFinish(setData);

                      WorkoutManager().removeExercise(widget.exerciseName);

                      setState(() {
                        for (var set in _sets) {
                          set.dispose();
                        }
                        _sets.clear();

                        final defaultSet = _createSetData();
                        defaultSet.weightFocusNode.addListener(() => setState(() {}));
                        defaultSet.repsFocusNode.addListener(() => setState(() {}));
                        _sets.add(defaultSet);

                        _loadPreviousLogs();
                      });

                      WorkoutManager().incrementSet();
                      _notifyChanges();
                    }
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: brandPurple,
                      borderRadius: BorderRadius.circular(ResponsiveHelper.w(12)),
                    ),
                    child: Text(
                      "Log Exercise",
                      style: TextStyle(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: ResponsiveHelper.sp(16),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ] else ...[
            SizedBox(height: ResponsiveHelper.h(12)),
          ],
        ],
      ),
    );
  }

  Widget _buildSetNumberColumn(
    BuildContext context,
    int index,
    _SetData setData,
    ColorScheme colorScheme, {
    bool showRemoveButton = false,
  }) {
    return SizedBox(
      width: ResponsiveHelper.w(45),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "${index + 1}",
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(16),
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          if (setData.isSkipped)
            Text(
              "Skipped",
              style: TextStyle(fontSize: ResponsiveHelper.sp(9), color: colorScheme.onSurfaceVariant),
            ),
          if (_prRows().contains(index))
            Container(
              margin: EdgeInsets.only(top: 2),
              padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(4), vertical: ResponsiveHelper.h(2)),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(4)),
              ),
              child: Text(
                "PR",
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(9),
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ),
          if (showRemoveButton && index > 0)
            Padding(
              padding: EdgeInsets.only(top: 2),
              child: IconButton(
                onPressed: () => _removeSet(index),
                icon: Icon(Icons.remove_circle_outline, color: colorScheme.primary, size: ResponsiveHelper.w(16)),
                tooltip: "Remove set",
                padding: EdgeInsets.zero,
                constraints: BoxConstraints(maxWidth: ResponsiveHelper.w(24), maxHeight: ResponsiveHelper.h(20)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTickButton(int index, _SetData setData, ColorScheme colorScheme) {
    final done = setData.isCompleted;
    return SizedBox(
      width: ResponsiveHelper.w(44),
      height: ResponsiveHelper.h(40),
      child: TextButton(
        onPressed: () => _toggleSetComplete(index),
        style: TextButton.styleFrom(
          backgroundColor: done ? colorScheme.primary : colorScheme.surfaceContainerHighest,
          side: BorderSide(
            color: done ? colorScheme.primary : colorScheme.outlineVariant,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Icon(
          Icons.check_rounded,
          color: done ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
          size: ResponsiveHelper.w(20),
        ),
      ),
    );
  }

  Widget _buildRemoveSetButton(int index, ColorScheme colorScheme) {
    return SizedBox(
      width: ResponsiveHelper.w(44),
      height: ResponsiveHelper.h(40),
      child: index > 0
          ? IconButton(
              onPressed: () => _removeSet(index),
              icon: Icon(Icons.remove_circle_outline, color: colorScheme.primary, size: ResponsiveHelper.w(22)),
              tooltip: "Remove set",
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            )
          : null,
    );
  }

  Widget _buildRowContent(
    BuildContext context,
    int index,
    _SetData setData,
    String previousText,
    Color brandPurple,
    Color borderTheme,
    Color lineTheme,
    bool isDark,
  ) {
    if (widget.variant == LogSetCardVariant.timed) {
      return _buildTimedRow(context, index, setData, previousText, brandPurple, borderTheme, lineTheme, isDark);
    } else if (widget.variant == LogSetCardVariant.bodyweight) {
      return _buildBodyweightRow(context, index, setData, previousText, brandPurple, borderTheme, lineTheme, isDark);
    } else {
      return _buildWeightedRow(context, index, setData, previousText, brandPurple, borderTheme, lineTheme, isDark);
    }
  }

  Widget _buildWeightedRow(
    BuildContext context,
    int index,
    _SetData setData,
    String previousText,
    Color brandPurple,
    Color borderTheme,
    Color lineTheme,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        _buildSetNumberColumn(context, index, setData, colorScheme, showRemoveButton: _isLiveWorkout),
        SizedBox(width: ResponsiveHelper.w(8)),
        Expanded(
          flex: 3,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: index < _previousLogs.length ? () => _copyPreviousToCurrent(index) : null,
            child: Text(
              previousText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(14),
                color: index < _previousLogs.length ? brandPurple : colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        SizedBox(width: ResponsiveHelper.w(8)),
        Expanded(
          flex: 3,
          child: TextField(
            controller: setData.weightTextController,
            focusNode: setData.weightFocusNode,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(15),
              fontWeight: FontWeight.bold,
              color: setData.isSuggestion ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest,
              contentPadding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(10.0)),
              isDense: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                borderSide: BorderSide(
                  color: colorScheme.outlineVariant,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                borderSide: BorderSide(
                  color: brandPurple,
                  width: 1.5,
                ),
              ),
            ),
            inputFormatters: [weightInputFormatter],
            onChanged: (val) {
              setState(() {
                setData.markTouched();
                setData.weight = parseWeight(val);
                if (val.trim().isEmpty) {
                  setData.isCompleted = false;
                }
                _notifyChanges();
              });
            },
          ),
        ),
        SizedBox(width: ResponsiveHelper.w(8)),
        Expanded(
          flex: 3,
          child: TextField(
            controller: setData.repsTextController,
            focusNode: setData.repsFocusNode,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(15),
              fontWeight: FontWeight.bold,
              color: setData.isSuggestion ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest,
              contentPadding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(10.0)),
              isDense: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                borderSide: BorderSide(
                  color: colorScheme.outlineVariant,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                borderSide: BorderSide(
                  color: brandPurple,
                  width: 1.5,
                ),
              ),
            ),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (val) {
              setState(() {
                setData.markTouched();
                setData.reps = int.tryParse(val) ?? 0;
                if (val.trim().isEmpty) {
                  setData.isCompleted = false;
                }
                _notifyChanges();
              });
            },
          ),
        ),
        if (widget.showCheckmark) ...[
          SizedBox(width: ResponsiveHelper.w(8)),
          _isLiveWorkout
              ? _buildTickButton(index, setData, colorScheme)
              : _buildRemoveSetButton(index, colorScheme),
        ],
      ],
    );
  }

  Widget _buildBodyweightRow(
    BuildContext context,
    int index,
    _SetData setData,
    String previousText,
    Color brandPurple,
    Color borderTheme,
    Color lineTheme,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        _buildSetNumberColumn(context, index, setData, colorScheme, showRemoveButton: _isLiveWorkout),
        SizedBox(width: ResponsiveHelper.w(8)),
        Expanded(
          flex: 3,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: index < _previousLogs.length ? () => _copyPreviousToCurrent(index) : null,
            child: Text(
              previousText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(14),
                color: index < _previousLogs.length ? brandPurple : colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        SizedBox(width: ResponsiveHelper.w(8)),
        Expanded(
          flex: 6,
          child: TextField(
            controller: setData.repsTextController,
            focusNode: setData.repsFocusNode,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(15),
              fontWeight: FontWeight.bold,
              color: setData.isSuggestion ? colorScheme.onSurfaceVariant : colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest,
              contentPadding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(10.0)),
              isDense: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                borderSide: BorderSide(
                  color: colorScheme.outlineVariant,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                borderSide: BorderSide(
                  color: brandPurple,
                  width: 1.5,
                ),
              ),
            ),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (val) {
              setState(() {
                setData.markTouched();
                setData.reps = int.tryParse(val) ?? 0;
                if (val.trim().isEmpty) {
                  setData.isCompleted = false;
                }
                _notifyChanges();
              });
            },
          ),
        ),
        if (widget.showCheckmark) ...[
          SizedBox(width: ResponsiveHelper.w(8)),
          _isLiveWorkout
              ? _buildTickButton(index, setData, colorScheme)
              : _buildRemoveSetButton(index, colorScheme),
        ],
      ],
    );
  }

  Widget _buildTimedRow(
    BuildContext context,
    int index,
    _SetData setData,
    String previousText,
    Color brandPurple,
    Color borderTheme,
    Color lineTheme,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final timeStr = setData.formatDuration();
    final hasTarget = setData.targetMs > 0;
    final isRunning = setData.isRunning;
    final isCompleted = setData.isCompleted;

    return Row(
      children: [
        _buildSetNumberColumn(context, index, setData, colorScheme, showRemoveButton: true),
        SizedBox(width: ResponsiveHelper.w(8)),
        Expanded(
          flex: 3,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: index < _previousLogs.length ? () => _copyPreviousToCurrent(index) : null,
            child: Text(
              previousText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(14),
                color: index < _previousLogs.length ? brandPurple : colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        SizedBox(width: ResponsiveHelper.w(8)),
        Expanded(
          flex: 6,
          child: GestureDetector(
            onTap: () => _showTimeAdjustmentBottomSheet(context, index),
            child: Container(
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(8.0)),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                border: Border.all(
                  color: isRunning
                      ? brandPurple
                      : colorScheme.outlineVariant,
                  width: 1.5,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    // Not started: just the target, greyed out.
                    text: timeStr == '—' && hasTarget ? setData.formatTarget() : timeStr,
                    children: [
                      if (timeStr != '—' && hasTarget)
                        TextSpan(
                          text: ' / ${setData.formatTarget()}',
                          style: TextStyle(
                            fontSize: ResponsiveHelper.sp(12),
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(15),
                    fontWeight: FontWeight.bold,
                    color: isRunning
                        ? brandPurple
                        : (timeStr == '—' || setData.isSuggestion ? colorScheme.onSurfaceVariant : colorScheme.onSurface),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.showCheckmark) ...[
          SizedBox(width: ResponsiveHelper.w(8)),
          SizedBox(
            width: ResponsiveHelper.w(44),
            height: ResponsiveHelper.h(40),
            child: isCompleted && !isRunning
                ? TextButton(
                    onPressed: () {
                      setState(() {
                        setData.resetTimer(() {});
                        setData.isCompleted = false;
                        _notifyChanges();
                      });
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      side: BorderSide(
                        color: colorScheme.outlineVariant,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: Icon(
                      Icons.restart_alt,
                      color: colorScheme.onSurfaceVariant,
                      size: ResponsiveHelper.w(18),
                    ),
                  )
                : TextButton(
                    onPressed: () => _toggleTimer(index),
                    style: TextButton.styleFrom(
                      backgroundColor: isRunning
                          ? (isDark ? const Color(0xFF2A1616) : const Color(0xFFFEE2E2))
                          : colorScheme.surfaceContainerHighest,
                      side: BorderSide(
                        color: isRunning
                            ? Colors.red
                            : colorScheme.outlineVariant,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(ResponsiveHelper.w(10)),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: Icon(
                      isRunning ? Icons.stop : Icons.play_arrow,
                      color: isRunning
                          ? Colors.red
                          : colorScheme.onSurfaceVariant,
                      size: ResponsiveHelper.w(18),
                    ),
                  ),
          ),
        ],
      ],
    );
  }
}
