import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/add_exercise_screen.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_progress.dart' show formatSet;
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart' show formatStatNumber;
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/utils/workout_history.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/entry_row.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:gym_app_winter/widgets/workout_parts.dart';
import 'package:intl/intl.dart';

/// One past workout. "Edit" changes its time, description and sets, and saves
/// them together; "Delete workout" is at the end of the page.
class WorkoutDetailScreen extends StatefulWidget {
  const WorkoutDetailScreen({super.key, required this.workoutId});

  final String workoutId;

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

/// One exercise's sets while editing.
class _EditedExercise {
  _EditedExercise({
    required this.key,
    required this.name,
    required this.exerciseId,
    required this.variant,
    required this.sets,
    required this.note,
    this.loggedAs,
    this.added,
  });

  final int key;
  final String name;
  String? exerciseId;
  final LogSetCardVariant variant;
  List<Map<String, dynamic>> sets;
  String note;

  /// Kept as stored, see `ExerciseLogs.loggedAs`.
  final String? loggedAs;

  /// Set when added while editing: its catalog row is only ensured on save,
  /// and only if it got sets.
  final CatalogExercise? added;
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  /// With all sets ever logged, to know which were a record.
  late final Stream<PastWorkout?> _stream = DatabaseService().db.watchWorkoutWithLogs(widget.workoutId).asyncMap(
        (item) async => item == null
            ? null
            : pastWorkouts([item], await DatabaseService().db.watchAllLogsWithWorkoutAndExercise().first).single,
      );

  /// Still shown while the page closes after "Delete".
  PastWorkout? _shown;

  bool _editing = false;
  bool _dirty = false;
  bool _saving = false;
  bool _deleting = false;
  late DateTime _start;
  late DateTime _end;
  bool _isStandalone = false;
  final _descriptionController = TextEditingController();
  List<_EditedExercise> _exercises = [];
  int _nextKey = 0;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  void _message(String text, {VoidCallback? onUndo}) =>
      showAppMessage(context, text, bottom: BottomActionBar.heightOf(context) + 8, onUndo: onUndo);

  void _startEditing(PastWorkout item) => setState(() {
        _start = item.start;
        _end = item.workout.endTime ?? item.start;
        _isStandalone = item.workout.isStandalone;
        _descriptionController.text = item.workout.description ?? '';
        _exercises = [
          for (final e in item.exercises)
            _EditedExercise(
              key: _nextKey++,
              name: e.name,
              exerciseId: e.logs.first.exerciseId,
              variant: e.variant,
              loggedAs: e.logs.first.loggedAs,
              sets: logsToSetMaps(e.logs, e.variant),
              note: e.logs.first.notes ?? '',
            ),
        ];
        _dirty = false;
        _editing = true;
      });

  Future<void> _cancelEditing() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (_dirty &&
        !await showAppQuestion(
          context,
          title: 'Discard changes?',
          text: 'Your edits to this workout will be lost.',
          confirm: 'Discard changes',
          keep: 'Keep editing',
        )) {
      return;
    }
    if (mounted) setState(() => _editing = false);
  }

  Future<void> _delete(Workout workout) async {
    if (_deleting) return;
    final confirmed = await showAppQuestion(
      context,
      title: 'Delete this workout?',
      text: 'Its sets leave your history. Your records and stats are counted again without them.',
      confirm: 'Delete workout',
      keep: 'Keep workout',
    );
    if (!confirmed || !mounted) return;
    _deleting = true;
    final db = DatabaseService().db;
    final logs = await db.getLogsForWorkout(workout.id);
    await db.deleteWorkout(workout.id);
    if (!mounted) return;
    _message('Workout deleted', onUndo: () => db.restoreWorkout(workout, logs));
    context.pop();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();

    // A standalone log starts and ends at the same moment.
    if (_isStandalone ? _end.isBefore(_start) : !_end.isAfter(_start)) {
      _message('The end must be after the start. Change the duration.');
      return;
    }

    final toSave = [
      for (final exercise in _exercises)
        (exercise, exercise.sets.where((s) => setHasValues(exercise.variant, s)).toList()),
    ].where((e) => e.$2.isNotEmpty).toList();

    if (toSave.isEmpty) {
      _message('A workout needs at least one set. You can also delete the workout.');
      return;
    }

    setState(() => _saving = true);
    try {
      final db = DatabaseService().db;
      // Added exercises get a catalog row only now that they have sets.
      for (final (exercise, _) in toSave) {
        final added = exercise.added;
        if (added == null || exercise.exerciseId != null) continue;
        exercise.exerciseId = await db.ensureExerciseRow(
          id: added.id,
          name: added.name,
          category: added.category,
          exerciseType: added.exerciseType,
          trackingType: added.trackingType,
          muscles: added.muscles,
        );
      }

      final logs = <ExerciseLogsCompanion>[];
      for (final (exercise, valid) in toSave) {
        for (var i = 0; i < valid.length; i++) {
          final set = valid[i];
          final timed = exercise.variant == LogSetCardVariant.timed;
          logs.add(ExerciseLogsCompanion.insert(
            workoutId: widget.workoutId,
            exerciseId: Value(exercise.exerciseId),
            exerciseName: exercise.name,
            loggedAs: Value(exercise.loggedAs),
            setNumber: i + 1,
            weight: exercise.variant == LogSetCardVariant.weighted ? setWeight(set) : 0,
            reps: timed ? 0 : (set['reps'] as int?) ?? 0,
            time: timed ? Value((set['time'] as int?) ?? 0) : const Value.absent(),
            notes: i == 0 && exercise.note.isNotEmpty ? Value(exercise.note) : const Value.absent(),
          ));
        }
      }

      final description = _descriptionController.text.trim();
      await db.updateWorkoutWithLogs(
        workoutId: widget.workoutId,
        startTime: _start,
        endTime: _end,
        description: description.isEmpty ? null : description,
        logs: logs,
      );
    } catch (e) {
      debugPrint('Saving the changes failed: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      _message('The changes could not be saved. Try again.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _editing = false;
    });
    _message('Changes saved');
  }

  Future<void> _addExercise() async {
    FocusScope.of(context).unfocus();
    final picked = await context.push<List<CatalogExercise>>(
      '/add_exercise',
      extra: ExercisePick(PickFor.pastWorkout, taken: {for (final e in _exercises) e.name}),
    );
    if (!mounted) return;
    final added = [
      for (final e in picked ?? const <CatalogExercise>[])
        if (!_exercises.any((known) => known.name == e.name))
          _EditedExercise(
            key: _nextKey++,
            name: e.name,
            exerciseId: null,
            variant: variantFor(trackingType: e.trackingType, exerciseType: e.exerciseType, category: e.category),
            // An explicit empty set: with none, LogSetCard would pull in the
            // active workout's sets for this exercise.
            sets: [
              {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'note': ''},
            ],
            note: '',
            added: e,
          ),
    ];
    if (added.isEmpty) return;
    setState(() {
      _exercises.addAll(added);
      _dirty = true;
    });
  }

  void _removeExercise(_EditedExercise exercise) {
    final index = _exercises.indexOf(exercise);
    setState(() {
      _exercises.removeAt(index);
      _dirty = true;
    });
    _message(
      '${exercise.name} removed',
      onUndo: () {
        if (mounted && _editing) setState(() => _exercises.insert(index.clamp(0, _exercises.length), exercise));
      },
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<PastWorkout?>(
        stream: _stream,
        builder: (context, snapshot) {
          final isLoaded = snapshot.connectionState != ConnectionState.waiting;
          if (snapshot.data != null || !_deleting) _shown = snapshot.data;
          final item = _shown;
          return PopScope(
            canPop: !_editing,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _cancelEditing();
            },
            child: ListenableBuilder(
              listenable: WorkoutManager(),
              builder: (context, _) {
                // The bar of a running workout lies above the button and is
                // then the one solid shape.
                final hasBar = MinimizedWorkoutBar.isShown;
                final extraBottom = hasBar ? MinimizedWorkoutBar.height + 8 : 0.0;
                if (_editing) {
                  return ActionPage(
                    key: const ValueKey('edit'),
                    onBack: _cancelEditing,
                    closes: true,
                    extraBottom: extraBottom,
                    button: AppButton(
                      label: 'Save changes',
                      kind: hasBar ? AppButtonKind.raised : AppButtonKind.main,
                      expand: true,
                      height: AppSize.mainButton,
                      onTap: _saving ? null : _save,
                    ),
                    children: _buildEditor(),
                  );
                }
                return ActionPage(
                  key: const ValueKey('view'),
                  onBack: () => context.pop(),
                  extraBottom: extraBottom,
                  trailing: item == null
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: AppButton(
                            label: 'Edit',
                            semanticLabel: 'Edit workout',
                            onTap: () => _startEditing(item),
                          ),
                        ),
                  children: item != null
                      ? _buildDetails(context, item)
                      : [
                          if (isLoaded)
                            AppCard(
                              child: Text(
                                'This workout was deleted.',
                                style: AppText.link.copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: context.palette.secondary,
                                ),
                              ),
                            ),
                        ],
                );
              },
            ),
          );
        },
      );

  static const _gap = SizedBox(height: AppSize.margin);

  List<Widget> _buildDetails(BuildContext context, PastWorkout item) {
    final start = item.start;
    final end = item.workout.endTime;
    final length = item.length;
    String clock(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
    final until = length == null || end == null || !end.isAfter(start)
        ? ''
        : ' to ${DateUtils.isSameDay(start, end) ? '' : '${DateFormat('EEE').format(end)} '}${clock(end)}';
    return [
      Semantics(header: true, child: Text(DateFormat('EEEE').format(start), style: AppText.pageTitle)),
      const SizedBox(height: 4),
      Text(
        '${DateFormat('MMMM d, y').format(start)}, ${clock(start)}$until',
        style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
      ),
      _gap,
      AppCard(
        child: WorkoutTotals(
          totals: [
            if (length != null) (value: formatLength(length), label: 'Duration'),
            (value: '${item.sets}', label: item.sets == 1 ? 'Set' : 'Sets'),
            if (item.volumeKg > 0) (value: '${formatStatNumber(item.volumeKg)} kg', label: 'Volume'),
          ],
        ),
      ),
      if (item.description.isNotEmpty) ...[
        _gap,
        AppCard(child: Text(item.description, style: AppText.row.copyWith(fontWeight: FontWeight.w400))),
      ],
      for (final e in item.exercises) ...[_gap, _ExerciseCard(exercise: e, recordIds: item.recordIds)],
      _gap,
      Center(
        child: AppButton(
          label: 'Delete workout',
          kind: AppButtonKind.plain,
          danger: true,
          onTap: () => _delete(item.workout),
        ),
      ),
    ];
  }

  List<Widget> _buildEditor() => [
        Semantics(header: true, child: Text('Edit workout', style: AppText.pageTitle)),
        _gap,
        WorkoutTimeCard(
          start: _start,
          end: _end,
          hasLength: !_isStandalone,
          onChanged: (start, end) => setState(() {
            _start = start;
            _end = end;
            _dirty = true;
          }),
        ),
        _gap,
        WorkoutDescriptionCard(
          controller: _descriptionController,
          minLines: 1,
          onChanged: (_) => _dirty = true,
        ),
        _gap,
        for (final exercise in _exercises)
          Padding(
            key: ValueKey(exercise.key),
            padding: const EdgeInsets.only(bottom: AppSize.margin),
            child: LogSetCard(
              exerciseName: exercise.name,
              headerTitle: exercise.name,
              variant: exercise.variant,
              showCheckmark: false,
              messageBottom: BottomActionBar.heightOf(context) + 8,
              initialSets: exercise.sets,
              onChanged: (sets) {
                exercise.sets = sets;
                _dirty = true;
              },
              note: exercise.note,
              onNoteChanged: (note) {
                exercise.note = note;
                _dirty = true;
              },
              onRemove: () => _removeExercise(exercise),
              onAddSet: () {},
              onFinish: (_) {},
            ),
          ),
        AppButton(
          label: 'Add exercises',
          icon: Icons.add_rounded,
          kind: AppButtonKind.card,
          expand: true,
          height: 52,
          onTap: _saving ? null : _addExercise,
        ),
      ];
}

/// The sets of one exercise; the name opens the page of the exercise.
class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise, required this.recordIds});

  final PastExercise exercise;
  final Set<int> recordIds;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final note = exercise.logs.first.notes?.trim() ?? '';
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSize.margin, 4, AppSize.margin, AppSize.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BouncingButton(
            onTap: () => context.push('/exercise_page/${Uri.encodeComponent(exercise.name)}'),
            semanticLabel: '${exercise.name}, open exercise',
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touch),
              child: Row(
                children: [
                  Expanded(child: Text(exercise.name, style: AppText.section)),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, size: 20, color: p.secondary),
                ],
              ),
            ),
          ),
          if (note.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.notes_rounded, size: 18, color: p.secondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(note, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
                ),
              ],
            ),
          for (final (i, set) in exercise.logs.indexed)
            SetLine(
              number: i + 1,
              text: formatSet(set, exercise.variant),
              isRecord: recordIds.contains(set.id),
            ),
        ],
      ),
    );
  }
}
