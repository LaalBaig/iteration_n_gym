import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback, rootBundle;
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/constants/muscles.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart' show bodyLevelsOf;
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_name_field.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/body_figure.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';

/// Make or edit an exercise of the user's own. Pops a [CatalogExercise] when
/// saved, null when left or when the exercise was deleted here.
class CustomExerciseScreen extends StatefulWidget {
  const CustomExerciseScreen({super.key, this.exercise, this.initialName = '', this.isForWorkout = false});

  /// The custom exercise to edit; null to create a new one.
  final Exercise? exercise;

  /// A name to start a new one with: what the user searched for.
  final String initialName;

  /// Made to log in the active workout: removed again if it isn't logged.
  final bool isForWorkout;

  @override
  State<CustomExerciseScreen> createState() => _CustomExerciseScreenState();
}

class _CustomExerciseScreenState extends State<CustomExerciseScreen> {
  static const _types = {
    LogSetCardVariant.weighted: ('Weight and reps', 'Like bench press or squats'),
    LogSetCardVariant.bodyweight: ('Reps only', 'Like pull-ups. Volume uses your body weight'),
    LogSetCardVariant.timed: ('Time', 'Like a plank or rowing'),
  };

  late final _name = TextEditingController(text: widget.exercise?.name ?? widget.initialName);
  late LogSetCardVariant _type = _isEditing ? _currentType : LogSetCardVariant.weighted;

  /// The main muscle first, then the others in the order they were picked.
  List<String> _muscles = const [];
  List<String> _savedMuscles = const [];
  bool _hasMain = false;

  /// Shown below the name. [_deleted] is the exercise it is about, if it can
  /// be brought back.
  String? _nameError;
  Exercise? _deleted;
  bool _isSaving = false;
  bool _isLoading = false;

  bool get _isEditing => widget.exercise != null;

  /// How the exercise being edited is logged now.
  LogSetCardVariant get _currentType => variantFor(
        trackingType: widget.exercise!.trackingType,
        exerciseType: widget.exercise!.exerciseType,
        category: widget.exercise!.category,
      );

  bool get _typeChanged => _isEditing && _type != _currentType;

  /// The workout's sets are already filled in for the current type.
  bool get _isInWorkout =>
      _isEditing && WorkoutManager().activeExercises.any((e) => e.name == widget.exercise!.name);

  String? get _main => _hasMain ? _muscles.first : null;
  List<String> get _others => _hasMain ? _muscles.sublist(1) : _muscles;

  void _setMuscles(String? main, List<String> others) => setState(() {
        _hasMain = main != null;
        _muscles = [?main, ...others];
      });

  bool get _hasUnsavedChanges =>
      _name.text.trim() != (widget.exercise?.name ?? widget.initialName).trim() ||
      _type != (_isEditing ? _currentType : LogSetCardVariant.weighted) ||
      _muscles.join('\n') != _savedMuscles.join('\n');

  @override
  void initState() {
    super.initState();
    if (_isEditing) _loadMuscles(widget.exercise!.id);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadMuscles(String id) async {
    // Saving before this finished would drop the current muscles.
    _isLoading = true;
    try {
      final muscles = [for (final m in await DatabaseService().db.getMusclesForExercise(id)) m.muscle.name];
      if (!mounted) return;
      setState(() {
        _muscles = _savedMuscles = muscles;
        _hasMain = muscles.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Loading muscles failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _message(String text) => showAppMessage(context, text, bottom: BottomActionBar.heightOf(context) + 8);

  // ------------------------------------------------------------------ save

  /// Why [name] can't be used, with the deleted exercise that has it; null if
  /// it can.
  Future<(String, Exercise?)?> _nameProblem(AppDatabase db, String name) async {
    final lower = name.toLowerCase();
    final editing = widget.exercise;
    // Only the name's own case changed, or nothing did.
    if (editing != null && editing.name.toLowerCase() == lower) return null;

    final sameName = await (db.select(db.exercises)..where((t) => t.name.lower().equals(lower))).get();
    if (!sameName.any((e) => !e.isDeleted)) {
      final deleted = sameName.where((e) => e.isDeleted && e.isTracked).firstOrNull;
      if (deleted != null) {
        // Bringing it back would throw away what was changed here.
        return editing == null
            ? ('You deleted “${deleted.name}” recently.', deleted)
            : ('“${deleted.name}” is in Recently deleted. Delete it there for good, or choose another name.', null);
      }
    }
    final catalog = jsonDecode(await rootBundle.loadString('assets/exercises.json')) as List;
    if (sameName.any((e) => !e.isDeleted) ||
        catalog.any((json) => (json['name'] as String).trim().toLowerCase() == lower)) {
      return ('“$name” is already in the app. Use it, or choose another name.', null);
    }
    // Routines and the active workout know exercises only by name, so taking
    // a name they already use would merge two exercises.
    if (editing != null &&
        (await db.isNameUsedInRoutine(name) ||
            WorkoutManager().activeExercises.any((e) => e.name.toLowerCase() == lower))) {
      return ('“$name” is already used in a routine or in your workout.', null);
    }
    return null;
  }

  /// True to change it, false to keep the old type, null to do nothing.
  Future<bool?> _confirmTypeChange() => showAppSheet<bool>(
        context,
        title: switch (_type) {
          LogSetCardVariant.timed => 'Change to time?',
          LogSetCardVariant.bodyweight => 'Change to reps only?',
          LogSetCardVariant.weighted => 'Change to weight and reps?',
        },
        text: 'Sets that you logged stay in your history as they were. New sets get their own records and chart. '
            'If a routine has this exercise, its planned values are cleared.',
        children: (sheetContext) => [
          for (final (label, change) in const [('Change and save', true), ('Keep it as it was', false)])
            AppButton(
              label: label,
              kind: change ? AppButtonKind.main : AppButtonKind.raised,
              expand: true,
              height: AppSize.mainButton,
              onTap: () => Navigator.pop(sheetContext, change),
            ),
        ],
      );

  Future<void> _save() async {
    if (_isSaving || _isLoading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final name = _name.text.trim();
    if (name.isEmpty) return setState(() => _nameError = 'Give the exercise a name.');

    setState(() => _isSaving = true);
    final db = DatabaseService().db;
    try {
      final problem = await _nameProblem(db, name);
      if (!mounted) return;
      if (problem != null) {
        setState(() {
          _nameError = problem.$1;
          _deleted = problem.$2;
        });
        return;
      }
      if (!_hasMain) return _message('Choose the main muscle first');
      if (_typeChanged) {
        if (_isInWorkout) return _message('Finish the workout to change how you log it');
        final change = await _confirmTypeChange();
        if (!mounted) return;
        if (change == false) setState(() => _type = _currentType);
        if (change != true) return;
      }

      final editing = widget.exercise;
      // Untouched types are kept exactly as stored.
      final keepType = editing != null && !_typeChanged;
      final newType = (
        exerciseType: _type == LogSetCardVariant.weighted ? 'Weights' : 'Bodyweight',
        trackingType: _type == LogSetCardVariant.timed ? 'Time based' : 'Weight based',
      );
      final exerciseType = keepType ? editing.exerciseType : newType.exerciseType;
      final trackingType = keepType ? editing.trackingType : newType.trackingType;
      final category = categoryForType(
        _type,
        trackingType: trackingType,
        exerciseType: exerciseType,
        muscles: _muscles,
        current: editing?.category,
      );
      final String id;
      if (editing != null) {
        id = editing.id;
        await db.updateCustomExercise(
          id: id,
          name: name,
          category: category,
          muscles: _muscles,
          newType: _typeChanged ? newType : null,
          previousType: _typeChanged ? _currentType.name : null,
        );
        WorkoutManager().renameExercise(editing.name, name, category: category);
      } else {
        id = 'custom_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(0xFFFFFF)}';
        await db.addExerciseWithMuscles(
          ExercisesCompanion(
            id: Value(id),
            name: Value(name),
            category: Value(category),
            lastLog: const Value(''),
            exerciseType: Value(exerciseType),
            trackingType: Value(trackingType),
          ),
          _muscles,
        );
        if (widget.isForWorkout && WorkoutManager().isActive) WorkoutManager().trackNewlyCreatedExercise(id);
      }
      if (!mounted) return;
      _close(CatalogExercise(
        id: id,
        name: name,
        category: category,
        muscles: _muscles,
        exerciseType: exerciseType,
        trackingType: trackingType,
      ));
    } catch (e) {
      debugPrint('Saving the exercise failed: $e');
      if (mounted) _message('The exercise could not be saved. Try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _close([CatalogExercise? saved]) => context.canPop() ? context.pop(saved) : context.go('/');

  Future<void> _bringBack(Exercise deleted) async {
    final db = DatabaseService().db;
    final muscles = await db.getMusclesForExercise(deleted.id);
    await db.restoreExercise(deleted.id);
    if (widget.isForWorkout && WorkoutManager().isActive) WorkoutManager().trackRestoredExercise(deleted.id);
    if (!mounted) return;
    _close(CatalogExercise(
      id: deleted.id,
      name: deleted.name,
      category: deleted.category,
      muscles: [for (final m in muscles) m.muscle.name],
      exerciseType: deleted.exerciseType,
      trackingType: deleted.trackingType,
    ));
  }

  /// The page below says so, with Undo: this one is gone by then.
  Future<void> _delete() async {
    await DatabaseService().db.softDeleteExercise(widget.exercise!.id);
    if (mounted) _close();
  }

  Future<void> _askToLeave() async {
    if (_isSaving) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await askToLeave(
      context,
      title: _isEditing ? 'Save your changes?' : 'Save this exercise?',
      save: _saveLabel,
    );
    if (!mounted) return;
    if (choice == LeaveChoice.discard) _close();
    if (choice == LeaveChoice.save) await _save();
  }

  String get _saveLabel => _isEditing ? 'Save changes' : 'Create exercise';

  // --------------------------------------------------------------- muscles

  Future<void> _chooseMain() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final main = await showAppSheet<String>(
      context,
      title: 'Main muscle',
      text: 'The muscle that works the most.',
      children: (sheetContext) => [
        _MuscleChips(
          muscles: _choices(),
          selected: {?_main},
          onTap: (muscle) => Navigator.pop(sheetContext, muscle),
        ),
      ],
    );
    if (main != null && mounted) _setMuscles(main, [..._others]..remove(main));
  }

  Future<void> _chooseOthers() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showAppSheet<void>(
      context,
      title: 'Also trains',
      text: 'Choose all that help.',
      scrolls: false,
      children: (sheetContext) => [
        Flexible(
          child: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setSheetState) => _MuscleChips(
                muscles: _choices(without: _main),
                selected: {..._others},
                onTap: (muscle) {
                  final others = [..._others];
                  if (!others.remove(muscle)) others.add(muscle);
                  _setMuscles(_main, others);
                  setSheetState(() {});
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Done',
          kind: AppButtonKind.main,
          expand: true,
          height: AppSize.mainButton,
          onTap: () => Navigator.pop(sheetContext),
        ),
      ],
    );
  }

  /// By body region. Cardio shares the line of Core.
  List<List<String>> _choices({String? without}) => [
        for (final MapEntry(key: region, value: muscles) in muscleRegions.entries)
          [
            for (final m in [...muscles, if (region == 'Core') 'Cardio'])
              if (m != without) m,
          ],
        // e.g. a category an old version stored as a muscle
        [
          for (final m in {..._savedMuscles, ..._muscles})
            if (!allMuscles.contains(m) && m != without) m,
        ],
      ].where((group) => group.isNotEmpty).toList();

  // --------------------------------------------------------------- drawing

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_name, WorkoutManager()]),
        builder: (context, _) {
          final hasBar = MinimizedWorkoutBar.isShown;
          final p = context.palette;
          final note = AppText.secondary.copyWith(height: 18 / 14, color: p.secondary);
          final deleted = _deleted;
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
                label: _saveLabel,
                kind: hasBar ? AppButtonKind.raised : AppButtonKind.main,
                expand: true,
                height: AppSize.mainButton,
                onTap: _isSaving || _isLoading ? null : _save,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(_isEditing ? 'Edit exercise' : 'New exercise', style: AppText.pageTitle),
                ),
                const SizedBox(height: AppSize.margin),
                AppNameField(
                  controller: _name,
                  hint: 'Exercise name',
                  capitalization: TextCapitalization.words,
                  maxLength: 50,
                  onChanged: () {
                    if (_nameError != null) setState(() => _nameError = _deleted = null);
                  },
                ),
                if (_nameError != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _nameError!,
                      style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.red),
                    ),
                  ),
                  if (deleted != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AppTextLink(label: 'Bring it back', onTap: () => _bringBack(deleted)),
                    ),
                ],
                const SizedBox(height: AppSize.section),
                Semantics(header: true, child: Text('How you log it', style: AppText.section)),
                const SizedBox(height: 12),
                AppListCard(
                  children: [
                    for (final MapEntry(key: type, value: (title, text)) in _types.entries)
                      _buildType(context, type, title, text),
                  ],
                ),
                if (_isInWorkout) ...[
                  const SizedBox(height: 8),
                  Text(
                    'This exercise is in your workout now. Finish the workout to change how you log it.',
                    style: note,
                  ),
                ],
                const SizedBox(height: AppSize.section),
                Semantics(header: true, child: Text('Muscles', style: AppText.section)),
                const SizedBox(height: 12),
                _buildMuscles(context),
                const SizedBox(height: 8),
                Text('In Stats, a set counts as 1 for the main muscle and as ½ for each other muscle.', style: note),
                if (_isEditing) ...[
                  const SizedBox(height: AppSize.margin),
                  Center(
                    child: BouncingButton(
                      onTap: _isSaving ? null : _delete,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: AppSize.touch),
                        padding: const EdgeInsets.symmetric(horizontal: AppSize.margin),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text('Delete exercise', style: AppText.link.copyWith(color: p.red)),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );

  Widget _buildType(BuildContext context, LogSetCardVariant type, String title, String text) {
    final p = context.palette;
    final isSelected = type == _type;
    final isLocked = _isInWorkout;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.row.copyWith(color: isLocked && !isSelected ? p.secondary : p.text)),
                Text(text, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 20, child: isSelected ? Icon(Icons.check_rounded, size: 20, color: p.purple) : null),
        ],
      ),
    );
    return Semantics(
      selected: isSelected,
      // Not a disabled button: that would be too dim to read.
      child: isLocked
          ? row
          : BouncingButton(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _type = type);
              },
              semanticLabel: '$title. $text',
              child: row,
            ),
    );
  }

  Widget _buildMuscles(BuildContext context) {
    final p = context.palette;
    final levels = _hasMain ? bodyLevelsOf(_muscles) : null;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 4),
      child: Column(
        children: [
          _buildMuscleRow(context, 'Main muscle', _main ?? 'Choose', _chooseMain, color: _hasMain ? null : p.purple),
          Container(height: 1, color: p.raised),
          _buildMuscleRow(context, 'Also trains', _others.isEmpty ? 'None' : _others.join(', '), _chooseOthers),
          if (levels != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: BodyFigure(levels: levels, semanticLabel: 'Body, front and back. Trains ${_muscles.join(', ')}.'),
            ),
        ],
      ),
    );
  }

  Widget _buildMuscleRow(BuildContext context, String title, String value, VoidCallback onTap, {Color? color}) {
    final p = context.palette;
    return BouncingButton(
      onTap: _isLoading ? null : onTap,
      semanticLabel: '$title: $value, change',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Text(title, style: AppText.row),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: color ?? p.secondary),
              ),
            ),
            const SizedBox(width: 4),
            Transform.translate(
              offset: const Offset(4, 0),
              child: Icon(Icons.chevron_right_rounded, size: 24, color: p.secondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Muscles to tap, one block for each body region.
class _MuscleChips extends StatelessWidget {
  const _MuscleChips({required this.muscles, required this.selected, required this.onTap});

  final List<List<String>> muscles;
  final Set<String> selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, group) in muscles.indexed) ...[
          if (i > 0) const SizedBox(height: AppSize.margin),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final muscle in group)
                Semantics(
                  selected: selected.contains(muscle),
                  child: BouncingButton(
                    onTap: () => onTap(muscle),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: AppSize.touch),
                      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 8),
                      decoration: ShapeDecoration(
                        color: selected.contains(muscle) ? p.purple : p.raised,
                        shape: const StadiumBorder(),
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          muscle,
                          style: AppText.link.copyWith(color: selected.contains(muscle) ? p.onPurple : p.text),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
