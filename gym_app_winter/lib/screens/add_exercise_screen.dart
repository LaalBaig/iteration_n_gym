import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_choices.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_search_field.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/exercise_list_parts.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';

/// Where the exercises go.
enum PickFor {
  /// The list of the Exercises tab. Written here, at once.
  exercises('in your exercises'),

  /// The active workout: its catalog changes wait until it is saved.
  workout('in this workout'),

  /// A routine or a past workout: this page only picks, and writes nothing.
  routine('in this routine'),
  pastWorkout('in this workout');

  const PickFor(this.place);
  final String place;
}

/// What [AddExerciseScreen] is opened with (the route's `extra`).
class ExercisePick {
  const ExercisePick(this.target, {this.taken = const {}, this.replaces, this.query = '', this.group});

  final PickFor target;

  /// Names that are there already; they can't be picked again.
  final Set<String> taken;

  /// The exercise to put another one in place of: one tap picks.
  final ({String name, String category})? replaces;

  /// What to search for, and the muscle group to show, at the start.
  final String query;
  final String? group;
}

/// Choose one or more exercises, or make one. Pops a `List<CatalogExercise>`.
class AddExerciseScreen extends StatefulWidget {
  const AddExerciseScreen({super.key, this.pick = const ExercisePick(PickFor.exercises)});

  final ExercisePick pick;

  @override
  State<AddExerciseScreen> createState() => _AddExerciseScreenState();
}

class _AddExerciseScreenState extends State<AddExerciseScreen> {
  late final _search = TextEditingController(text: widget.pick.query);
  final _scroll = ScrollController();

  /// Null until loaded.
  List<CatalogExercise>? _all;

  /// Ids of the exercises used last, newest first.
  List<String> _recent = const [];

  /// Lower case.
  late Set<String> _taken = {for (final name in widget.pick.taken) name.toLowerCase()};

  /// In the order they were picked, which is the order they are added in.
  final List<CatalogExercise> _picked = [];
  late String? _group = widget.pick.group;

  /// Lower case names of deleted exercises: adding one asks what to do.
  Set<String> _deleted = const {};
  bool _isAdding = false;

  PickFor get _target => widget.pick.target;
  bool get _isReplacing => widget.pick.replaces != null;

  @override
  void initState() {
    super.initState();
    final replaces = widget.pick.replaces;
    if (replaces != null) {
      // Most likely another one for the same muscles.
      _group = exerciseGroup(CatalogExercise(id: '', name: '', category: replaces.category, muscles: const []));
      if (_group == 'Other') _group = null;
    }
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = DatabaseService().db;
    try {
      final all = await loadExerciseChoices(db);
      final recent = await db.recentExerciseNames();
      final rows = await db.select(db.exercises).get();
      final active = {for (final e in rows) if (!e.isDeleted) e.name.toLowerCase()};
      final names = _target == PickFor.exercises ? active : _taken;
      final asks = _target == PickFor.exercises || _target == PickFor.workout;
      if (!mounted) return;
      setState(() {
        _all = all;
        _recent = recent;
        _taken = names;
        _deleted = asks
            ? {for (final e in rows) if (e.isDeleted) e.name.toLowerCase()}.difference(active)
            : const {};
        // Deleted here meanwhile.
        _picked.removeWhere((e) => !all.any((a) => a.id == e.id));
      });
    } catch (e) {
      debugPrint('Loading the exercises failed: $e');
      if (mounted) setState(() => _all ??= const []);
    }
  }

  bool _isTaken(CatalogExercise e) => _taken.contains(e.name.toLowerCase());
  bool _isPicked(CatalogExercise e) => _picked.any((p) => p.id == e.id);

  void _message(String text, {VoidCallback? onUndo}) =>
      showAppMessage(context, text, bottom: BottomActionBar.heightOf(context) + 8, onUndo: onUndo);

  void _tap(CatalogExercise exercise) {
    FocusScope.of(context).unfocus();
    if (_isReplacing) {
      _finish([exercise]);
      return;
    }
    setState(() => _isPicked(exercise) ? _picked.removeWhere((e) => e.id == exercise.id) : _picked.add(exercise));
  }

  /// Adds [exercises] and closes. Everything is asked before anything changes.
  Future<void> _finish(List<CatalogExercise> exercises) async {
    if (_isAdding || exercises.isEmpty) return;
    _isAdding = true;
    try {
      final db = DatabaseService().db;
      final manager = WorkoutManager();
      final intoWorkout = _target == PickFor.workout && manager.isActive;
      if (_target == PickFor.exercises || intoWorkout) {
        final rows = await db.select(db.exercises).get();
        final changes = <({CatalogExercise exercise, Exercise? deleted, bool restore})>[];
        for (final exercise in exercises) {
          // By name too: a row that came from a routine has an id of its own.
          bool isSame(Exercise e) =>
              e.id == exercise.id || e.name.toLowerCase() == exercise.name.toLowerCase();
          if (rows.any((e) => !e.isDeleted && isSame(e))) continue;
          final deleted = rows.where((e) => e.isDeleted && isSame(e)).firstOrNull;
          var restore = false;
          if (deleted != null) {
            if (!mounted) return;
            final answer = await _askRestore(exercise.name, intoWorkout: intoWorkout);
            if (answer == null) return;
            restore = answer;
          }
          changes.add((exercise: exercise, deleted: deleted, restore: restore));
        }
        if (intoWorkout) {
          // Written by finishWorkout(), and only for exercises with sets.
          for (final (:exercise, :deleted, :restore) in changes) {
            manager.registerPendingCatalogEntry(
              exercise.name,
              PendingCatalogEntry(
                kind: deleted == null
                    ? PendingCatalogKind.create
                    : (restore ? PendingCatalogKind.restore : PendingCatalogKind.recreate),
                exerciseId: deleted?.id ?? exercise.id,
                muscles: exercise.muscles,
                replacedName: deleted?.name,
              ),
            );
          }
        } else {
          await db.transaction(() async {
            for (final (:exercise, :deleted, :restore) in changes) {
              if (restore) {
                await db.restoreExercise(deleted!.id);
                continue;
              }
              if (deleted != null) await db.deleteExercisePermanently(deleted.id, deleted.name);
              await db.addExerciseWithMuscles(
                ExercisesCompanion(
                  id: Value(exercise.id),
                  name: Value(exercise.name),
                  category: Value(exercise.category),
                  lastLog: const Value(''),
                  exerciseType: Value(exercise.exerciseType),
                  trackingType: Value(exercise.trackingType),
                ),
                exercise.muscles,
              );
            }
          });
        }
      }
      if (mounted) _close(exercises);
    } catch (e) {
      debugPrint('Adding the exercises failed: $e');
      if (mounted) _message('The exercises could not be added. Try again.');
    } finally {
      _isAdding = false;
    }
  }

  void _close([List<CatalogExercise>? result]) => context.canPop() ? context.pop(result) : context.go('/');

  /// True to bring it back, false to start new, null to do nothing.
  Future<bool?> _askRestore(String name, {required bool intoWorkout}) => showAppSheet<bool>(
        context,
        title: 'You deleted $name recently',
        text: 'Bring it back with its history, or start new? If you start new, past sets show as “$name (Deleted)”.'
            '${intoWorkout ? ' Nothing changes until you log a set.' : ''}',
        children: (sheetContext) => [
          AppButton(
            label: 'Bring back with history',
            kind: AppButtonKind.main,
            expand: true,
            height: AppSize.mainButton,
            onTap: () => Navigator.pop(sheetContext, true),
          ),
          AppButton(
            label: 'Start new',
            danger: true,
            expand: true,
            height: AppSize.mainButton,
            onTap: () => Navigator.pop(sheetContext, false),
          ),
        ],
      );

  Future<void> _create([String name = '']) async {
    FocusScope.of(context).unfocus();
    final created = await context.push<CatalogExercise>(
      Uri(path: '/custom', queryParameters: {
        if (name.isNotEmpty) 'name': name,
        if (_target == PickFor.workout) 'for': 'workout',
      }).toString(),
    );
    if (created == null || !mounted) return;
    // It is stored by now. Alone it is what the user came for.
    if (_picked.isEmpty || _isReplacing) {
      _close([created]);
      return;
    }
    if (_target != PickFor.exercises) _picked.add(created);
    _search.clear();
    await _load();
    if (mounted) _message(_target == PickFor.exercises ? '${created.name} added' : '${created.name} created and selected');
  }

  Future<void> _showOwnOptions(CatalogExercise exercise) async {
    FocusScope.of(context).unfocus();
    final forGood = await showAppSheet<bool>(
      context,
      title: exercise.name,
      text: 'Your own exercise. Past workouts keep their sets in both cases.',
      children: (sheetContext) => [
        for (final (title, text, danger) in const [
          ('Move to Recently deleted', 'You can bring it back from the Exercises tab', false),
          ('Delete for good', 'It shows as “(Deleted)” in your history', true),
        ])
          _OptionRow(title: title, text: text, danger: danger, onTap: () => Navigator.pop(sheetContext, danger)),
      ],
    );
    if (forGood == null || !mounted) return;
    final db = DatabaseService().db;
    if (forGood) {
      final confirmed = await showAppQuestion(
        context,
        title: 'Delete ${exercise.name} for good?',
        text: 'You cannot undo this. Past workouts keep its sets as “${exercise.name} (Deleted)”.',
        confirm: 'Delete for good',
        keep: 'Keep exercise',
      );
      if (!confirmed) return;
      await db.deleteCustomExerciseTemplate(exercise.id);
    } else {
      await db.softDeleteExercise(exercise.id);
    }
    await _load();
    if (!mounted) return;
    _message(
      '${exercise.name} deleted',
      onUndo: forGood
          ? null
          : () async {
              await db.restoreExercise(exercise.id);
              if (mounted) await _load();
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return ListenableBuilder(
      listenable: WorkoutManager(),
      builder: (context, _) {
        final hasBar = MinimizedWorkoutBar.isShown;
        return Scaffold(
          backgroundColor: p.page,
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, right: AppSize.margin),
                    child: Row(
                      children: [
                        AppBackButton(onTap: _close),
                        const Spacer(),
                        AppButton(
                          label: 'Create',
                          icon: Icons.add_rounded,
                          semanticLabel: 'Create your own exercise',
                          onTap: _create,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(child: _buildList(context, hasBar: hasBar)),
                        if (_picked.isNotEmpty && !typing)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: BottomActionBar(
                              child: AppButton(
                                label: 'Add ${_picked.length} ${_picked.length == 1 ? 'exercise' : 'exercises'}',
                                kind: hasBar ? AppButtonKind.raised : AppButtonKind.main,
                                expand: true,
                                height: AppSize.mainButton,
                                onTap: () => _finish([..._picked]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, {required bool hasBar}) {
    final p = context.palette;
    final all = _all;
    final query = _search.text.trim();
    final groups = groupExercises(all ?? const [], query: query, group: _group);
    final recent = query.isNotEmpty || _group != null || _target == PickFor.exercises
        ? const <CatalogExercise>[]
        : [
            for (final name in _recent) ...?all?.where((e) => e.name == name && !_isTaken(e)),
          ].take(5).toList();
    return CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSize.margin),
          sliver: SliverList.list(
            children: [
              Semantics(
                header: true,
                child: Text(_isReplacing ? 'Replace exercise' : 'Add exercises', style: AppText.pageTitle),
              ),
              if (_isReplacing) ...[
                const SizedBox(height: 4),
                Text(
                  'Instead of ${widget.pick.replaces!.name}. Your sets stay if you log both in the same way.',
                  style: AppText.secondary.copyWith(color: p.secondary),
                ),
              ],
              const SizedBox(height: AppSize.margin),
              AppSearchField(
                controller: _search,
                semanticLabel: 'Search exercises or muscles',
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 8),
              MuscleGroupFilter(
                exercises: all ?? const [],
                group: _group,
                onChanged: (group) {
                  setState(() => _group = group);
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                },
              ),
            ],
          ),
        ),
        if (recent.isNotEmpty) _buildGroup('Used recently', recent),
        for (final MapEntry(:key, :value) in groups.entries) _buildGroup(key, value),
        if (all != null && groups.isEmpty) _buildNone(context, query),
        SliverToBoxAdapter(
          child: SizedBox(
            height: BottomActionBar.heightOf(context) + 24 + (hasBar ? MinimizedWorkoutBar.height + 8 : 0),
          ),
        ),
      ],
    );
  }

  Widget _buildGroup(String name, List<CatalogExercise> exercises) => SliverCardSection(
        title: name,
        itemCount: exercises.length,
        itemBuilder: (context, i) => _buildRow(context, exercises[i]),
      );

  Widget _buildRow(BuildContext context, CatalogExercise exercise) {
    final p = context.palette;
    final isOwn = isCustomExerciseId(exercise.id);
    final isTaken = _isTaken(exercise);
    final isPicked = _isPicked(exercise);
    final muscles = exercise.muscles.isEmpty ? exercise.category : exercise.muscles.join(', ');
    final about = isTaken ? 'Already ${_target.place}' : '${_deleted.contains(exercise.name.toLowerCase()) ? 'Recently deleted · ' : ''}${isOwn ? 'Yours · ' : ''}$muscles';
    final box = AppText.scaled(36);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.name, style: AppText.row.copyWith(color: isTaken ? p.secondary : p.text)),
                  Text(about, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
                ],
              ),
            ),
            if (!isTaken) ...[
              const SizedBox(width: 12),
              Container(
                width: box,
                height: box,
                decoration: ShapeDecoration(
                  color: isPicked ? p.purple : p.field,
                  shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
                ),
                child: Icon(
                  isPicked ? Icons.check_rounded : Icons.add_rounded,
                  size: 20,
                  color: isPicked ? p.onPurple : p.text,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return Row(
      children: [
        Expanded(
          // Not a disabled button: that would be too dim to read.
          child: isTaken
              ? content
              : Semantics(
                  selected: isPicked,
                  child: BouncingButton(
                    onTap: () => _tap(exercise),
                    semanticLabel: '${exercise.name}, $about',
                    child: content,
                  ),
                ),
        ),
        if (isOwn)
          Transform.translate(
            offset: const Offset(12, 0),
            child: AppIconButton(
              icon: Icons.more_horiz_rounded,
              semanticLabel: '${exercise.name} options',
              color: p.secondary,
              onTap: () => _showOwnOptions(exercise),
            ),
          ),
      ],
    );
  }

  Widget _buildNone(BuildContext context, String query) {
    final hasBar = MinimizedWorkoutBar.isShown;
    // Something picked already has the one solid button.
    final isMain = _picked.isEmpty && !hasBar;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(AppSize.margin, 8, AppSize.margin, 0),
      sliver: SliverToBoxAdapter(
        child: EmptyCard(
          title: query.isEmpty ? 'No exercises here' : 'No “$query” in ${_group ?? 'the list'}',
          text: 'Make it your own exercise. You choose its muscles and how you log it.',
          buttons: [
            if (_group != null && query.isNotEmpty)
              AppButton(
                label: 'Search all muscles',
                expand: true,
                height: AppSize.mainButton,
                onTap: () => setState(() => _group = null),
              ),
            AppButton(
              label: query.isEmpty ? 'Create an exercise' : 'Create “$query”',
              kind: isMain ? AppButtonKind.main : AppButtonKind.raised,
              expand: true,
              height: AppSize.mainButton,
              onTap: () => _create(query),
            ),
          ],
        ),
      ),
    );
  }
}

/// A choice with a line that explains it.
class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.title, required this.text, required this.danger, required this.onTap});

  final String title;
  final String text;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return BouncingButton(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppText.row.copyWith(color: danger ? p.red : p.text)),
            Text(text, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
          ],
        ),
      ),
    );
  }
}
