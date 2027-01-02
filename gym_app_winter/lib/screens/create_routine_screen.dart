import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart' hide Exercise;
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/add_exercise_screen.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_reorder_list.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:intl/intl.dart';

enum _LeaveChoice { save, keepEditing, discard }

/// One exercise of the routine, with its planned sets.
class _Planned {
  _Planned({required this.exercise, required this.sets, this.filledFrom});

  final Exercise exercise;
  List<Map<String, dynamic>> sets;

  /// The day the sets were copied from, when they come from the last time.
  final DateTime? filledFrom;

  final cardKey = GlobalKey();

  LogSetCardVariant get variant => variantFor(
        trackingType: exercise.trackingType,
        exerciseType: exercise.exerciseType,
        category: exercise.category,
      );
}

/// Makes a routine, or edits one: a name, and the exercises with their sets.
class CreateRoutineScreen extends StatefulWidget {
  const CreateRoutineScreen({super.key, this.routine});

  /// The routine to edit; null to create a new one.
  final RoutineWithExercises? routine;

  @override
  State<CreateRoutineScreen> createState() => _CreateRoutineScreenState();
}

class _CreateRoutineScreenState extends State<CreateRoutineScreen> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  final List<_Planned> _exercises = [];
  bool _isSaving = false;

  /// Just added alone and without values: its first field gets the keyboard.
  _Planned? _toType;

  @override
  void initState() {
    super.initState();
    if (_isEditing) _loadRoutine(widget.routine!);
    _savedState = _currentState();
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  bool get _isEditing => widget.routine != null;

  /// What the page opened with, to tell whether anything has changed.
  late final String _savedState;

  String _currentState() => jsonEncode([
        _name.text.trim(),
        for (final e in _exercises) [e.exercise.name, e.sets],
      ]);

  bool get _hasUnsavedChanges => _currentState() != _savedState;

  static List<Map<String, dynamic>> _emptySets() => [
        {'weight': 0, 'reps': 0, 'isCompleted': 0},
      ];

  void _loadRoutine(RoutineWithExercises routine) {
    _name.text = routine.routine.title;
    for (final re in routine.exercises) {
      var sets = <Map<String, dynamic>>[];
      try {
        sets = (jsonDecode(re.sets ?? '[]') as List).cast<Map<String, dynamic>>().toList();
      } catch (e) {
        debugPrint('Reading routine sets failed: $e');
      }
      _exercises.add(_Planned(
        exercise: Exercise(
          id: 'routine_exercise_${re.id}',
          name: re.exerciseName,
          category: re.category,
          lastLog: '',
          exerciseType: re.exerciseType,
          trackingType: re.trackingType,
        ),
        // Never empty: LogSetCard would show the active workout's sets instead.
        sets: sets.isEmpty ? _emptySets() : sets,
      ));
    }
  }

  void _message(String text, {VoidCallback? onUndo}) =>
      showAppMessage(context, text, bottom: BottomActionBar.heightOf(context) + 8, onUndo: onUndo);

  // ------------------------------------------------------------- exercises

  Future<List<CatalogExercise>> _pick({_Planned? replaces}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await context.push<List<CatalogExercise>>(
      '/add_exercise',
      extra: ExercisePick(
        PickFor.routine,
        // Names must be unique: a workout started from the routine keys its
        // sets by exercise name.
        taken: {for (final e in _exercises) e.exercise.name},
        replaces: replaces == null ? null : (name: replaces.exercise.name, category: replaces.exercise.category),
      ),
    );
    return [
      for (final e in picked ?? const <CatalogExercise>[])
        if (!_exercises.any((known) => known.exercise.name == e.name)) e,
    ];
  }

  /// With the sets of the last time the user did it, if there is one.
  Future<_Planned> _plan(CatalogExercise picked) async {
    final exercise = Exercise(
      id: picked.id,
      name: picked.name,
      category: picked.category,
      lastLog: '',
      exerciseType: picked.exerciseType,
      trackingType: picked.trackingType,
    );
    final empty = _Planned(exercise: exercise, sets: _emptySets());
    try {
      final db = DatabaseService().db;
      // Newest workout first. Sets of another type can't be a plan for this one.
      final logs = [
        for (final l in await db.getLogsForExercise(picked.name))
          if (loggedVariant(l, empty.variant) == empty.variant) l,
      ];
      if (logs.isEmpty) return empty;
      final workout = await db.getWorkoutById(logs.first.workoutId);
      final last = [for (final l in logs) if (l.workoutId == logs.first.workoutId) l];
      final sets = [
        for (final set in logsToSetMaps(last, empty.variant))
          // A time counts as entered; the others are only planned.
          if (setHasValues(empty.variant, set))
            {...set, 'isCompleted': empty.variant == LogSetCardVariant.timed ? 1 : 0},
      ];
      if (sets.isEmpty) return empty;
      return _Planned(exercise: exercise, sets: sets, filledFrom: workout?.startTime);
    } catch (e) {
      debugPrint('Reading the last sets failed: $e');
      return empty;
    }
  }

  Future<void> _addExercises() async {
    final added = [for (final e in await _pick()) await _plan(e)];
    if (added.isEmpty || !mounted) return;
    setState(() {
      _exercises.addAll(added);
      _toType = added.length == 1 && added.single.filledFrom == null ? added.single : null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _toType = null;
      final card = added.first.cardKey.currentContext;
      if (card == null) return;
      Scrollable.ensureVisible(card, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  Future<void> _replace(_Planned old) async {
    final picked = (await _pick(replaces: old)).firstOrNull;
    if (picked == null) return;
    var planned = await _plan(picked);
    // The plan stays. Sets of another type don't carry over: 60 kg is not 60 s.
    if (planned.variant == old.variant) planned = _Planned(exercise: planned.exercise, sets: old.sets);
    final index = _exercises.indexOf(old);
    if (mounted && index != -1) setState(() => _exercises[index] = planned);
  }

  void _remove(_Planned exercise) {
    final index = _exercises.indexOf(exercise);
    setState(() => _exercises.removeAt(index));
    _message(
      '${exercise.exercise.name} removed',
      onUndo: () {
        // Added again meanwhile.
        if (!mounted || _exercises.any((e) => e.exercise.name == exercise.exercise.name)) return;
        setState(() => _exercises.insert(index.clamp(0, _exercises.length), exercise));
      },
    );
  }

  Future<void> _changeOrder() {
    FocusManager.instance.primaryFocus?.unfocus();
    return showAppSheet<void>(
      context,
      title: 'Change the order',
      scrolls: false,
      children: (sheetContext) => [
        Flexible(
          child: StatefulBuilder(
            builder: (context, setSheetState) => AppReorderList(
              itemCount: _exercises.length,
              keyOf: (i) => _exercises[i].exercise.id,
              nameOf: (i) => _exercises[i].exercise.name,
              onReorder: (from, to) {
                setState(() => _exercises.insert(to, _exercises.removeAt(from)));
                setSheetState(() {});
              },
              itemBuilder: (context, i) => Container(
                constraints: const BoxConstraints(minHeight: 52),
                alignment: Alignment.centerLeft,
                child: Text(_exercises[i].exercise.name, style: AppText.row),
              ),
            ),
          ),
        ),
        AppButton(
          label: 'Done',
          expand: true,
          height: AppSize.mainButton,
          onTap: () => Navigator.pop(sheetContext),
        ),
      ],
    );
  }

  // --------------------------------------------------------- save and leave

  Future<void> _save() async {
    if (_isSaving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_exercises.isEmpty) {
      _message('Add an exercise first');
      return;
    }
    final title = _name.text.trim();
    if (title.isEmpty) {
      _message('Give the routine a name first');
      _nameFocus.requestFocus();
      return;
    }
    setState(() => _isSaving = true);
    try {
      final db = DatabaseService().db;
      final exercises = [
        for (final e in _exercises) {...e.exercise.toMap(), 'sets': jsonEncode(e.sets)},
      ];
      if (_isEditing) {
        await db.updateRoutine(widget.routine!.routine.id, title, exercises);
      } else {
        await db.insertRoutine(title, exercises);
      }
      if (!mounted) return;
      _message('Routine saved');
      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Saving the routine failed: $e');
      if (!mounted) return;
      setState(() => _isSaving = false);
      _message('The routine could not be saved. Try again.');
    }
  }

  Future<void> _askToLeave() async {
    if (_isSaving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await showAppSheet<_LeaveChoice>(
      context,
      title: _isEditing ? 'Save your changes?' : 'Save this routine?',
      text: 'If you leave without saving, your changes are lost.',
      children: (sheetContext) => [
        for (final (label, choice) in const [
          ('Save routine', _LeaveChoice.save),
          ('Keep editing', _LeaveChoice.keepEditing),
          ('Discard', _LeaveChoice.discard),
        ])
          AppButton(
            label: label,
            kind: choice == _LeaveChoice.save ? AppButtonKind.main : AppButtonKind.raised,
            danger: choice == _LeaveChoice.discard,
            expand: true,
            height: AppSize.mainButton,
            onTap: () => Navigator.pop(sheetContext, choice),
          ),
      ],
    );
    if (!mounted) return;
    if (choice == _LeaveChoice.discard) Navigator.of(context).pop();
    if (choice == _LeaveChoice.save) await _save();
  }

  // ---------------------------------------------------------------- drawing

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_name, WorkoutManager()]),
        builder: (context, _) {
          final hasBar = MinimizedWorkoutBar.isShown;
          final isEmpty = _exercises.isEmpty;
          return PopScope(
            canPop: !_isSaving && !_hasUnsavedChanges,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _askToLeave();
            },
            child: ActionPage(
              onBack: () => Navigator.maybePop(context),
              closes: true,
              extraBottom: hasBar ? MinimizedWorkoutBar.height + 8 : 0,
              button: AppButton(
                label: isEmpty ? 'Add exercises' : 'Save routine',
                kind: hasBar ? AppButtonKind.raised : AppButtonKind.main,
                expand: true,
                height: AppSize.mainButton,
                onTap: _isSaving ? null : (isEmpty ? _addExercises : _save),
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(_isEditing ? 'Edit routine' : 'New routine', style: AppText.pageTitle),
                ),
                const SizedBox(height: AppSize.margin),
                _buildName(context),
                const SizedBox(height: AppSize.margin),
                if (isEmpty)
                  _buildEmpty(context)
                else ...[
                  for (final exercise in _exercises) _buildExercise(context, exercise),
                  AppButton(
                    label: 'Add exercises',
                    icon: Icons.add_rounded,
                    kind: AppButtonKind.card,
                    expand: true,
                    height: 52,
                    onTap: _isSaving ? null : _addExercises,
                  ),
                ],
              ],
            ),
          );
        },
      );

  Widget _buildName(BuildContext context) {
    final p = context.palette;
    return TextField(
      controller: _name,
      focusNode: _nameFocus,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      cursorColor: p.purple,
      style: AppText.section.copyWith(color: p.text),
      decoration: InputDecoration(
        hintText: 'Routine name',
        hintStyle: AppText.section.copyWith(color: p.secondary),
        filled: true,
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSize.fieldRadius),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: AppSize.section),
        child: Column(
          children: [
            Text('No exercises yet', style: AppText.section),
            const SizedBox(height: 8),
            Text(
              'A routine is a plan that you can start again and again. Add the exercises, set your targets, and save.',
              textAlign: TextAlign.center,
              style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
            ),
          ],
        ),
      );

  Widget _buildExercise(BuildContext context, _Planned planned) {
    final from = planned.filledFrom;
    return Padding(
      key: planned.cardKey,
      padding: const EdgeInsets.only(bottom: AppSize.margin),
      child: LogSetCard(
        exerciseName: planned.exercise.name,
        headerTitle: planned.exercise.name,
        subtitle: from == null
            ? null
            : 'Filled from your last time, '
                '${DateFormat(DateTime.now().difference(from).inDays < 300 ? 'MMM d' : 'MMM d, y').format(from)}',
        variant: planned.variant,
        showCheckmark: false,
        isHighlighted: planned == _toType,
        messageBottom: BottomActionBar.heightOf(context) + 8,
        initialSets: planned.sets,
        // Rebuild, so that leaving knows there are changes.
        onChanged: (sets) => setState(() => planned.sets = sets),
        onAddSet: () {},
        onFinish: (_) {},
        onReorder: _exercises.length > 1 ? _changeOrder : null,
        onReplace: () => _replace(planned),
        onRemove: () => _remove(planned),
      ),
    );
  }
}
