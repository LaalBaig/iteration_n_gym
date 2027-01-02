import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/constants/ready_made_routines.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_choices.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';

/// The ready-made routines, in groups that belong together. The page stays
/// open after an add, so that more can be added.
class ExploreRoutinesScreen extends StatefulWidget {
  const ExploreRoutinesScreen({super.key});

  @override
  State<ExploreRoutinesScreen> createState() => _ExploreRoutinesScreenState();
}

class _ExploreRoutinesScreenState extends State<ExploreRoutinesScreen> {
  final _mine = DatabaseService().db.watchAllRoutinesWithExercises();
  Map<String, List<String>> _muscles = const {};
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    _loadMuscles();
  }

  Future<void> _loadMuscles() async {
    try {
      final choices = await loadExerciseChoices(DatabaseService().db);
      if (mounted) setState(() => _muscles = {for (final e in choices) e.name: e.muscles});
    } catch (e) {
      debugPrint('Loading the muscles failed: $e');
    }
  }

  static List<Map<String, dynamic>> _exercisesOf(Map<String, dynamic> routine) =>
      routine['exercises'] as List<Map<String, dynamic>>;

  /// The user has it: the name (also the one from before 1.2.0) and most of
  /// the exercises. The name alone could be a routine of their own.
  static bool _isAdded(Map<String, dynamic> routine, List<RoutineWithExercises> mine) {
    final title = routine['title'] as String;
    final names = {for (final e in _exercisesOf(routine)) e['name'] as String};
    return mine.any((r) =>
        (r.routine.title == title || r.routine.title == '$title (PPL)') &&
        r.exercises.where((e) => names.contains(e.exerciseName)).length * 2 >= names.length);
  }

  void _message(String text, {VoidCallback? onUndo}) => showAppMessage(
        context,
        text,
        onUndo: onUndo,
        bottom: MinimizedWorkoutBar.isShown
            ? BottomActionBar.heightOf(context) + MinimizedWorkoutBar.height + 8 - MediaQuery.viewPaddingOf(context).bottom
            : AppSize.margin,
      );

  Future<void> _add(List<Map<String, dynamic>> routines) async {
    if (_isAdding) return;
    _isAdding = true;
    final db = DatabaseService().db;
    try {
      final ids = await db.insertRoutines(routines);
      if (!mounted) return;
      _message(
        routines.length == 1 ? '${routines.first['title']} added to your routines' : '${routines.length} routines added',
        onUndo: () async {
          for (final id in ids) {
            await db.deleteRoutine(id);
          }
        },
      );
    } catch (e) {
      debugPrint('Adding a ready-made routine failed: $e');
      if (mounted) _message('That did not work. Nothing was added.');
    } finally {
      _isAdding = false;
    }
  }

  Future<void> _open(Map<String, dynamic> routine, {required bool isAdded}) async {
    final exercises = _exercisesOf(routine);
    final add = await showAppSheet<bool>(
      context,
      title: routine['title'] as String,
      text: routine['description'] as String,
      children: (sheetContext) {
        final p = sheetContext.palette;
        return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, e) in exercises.indexed) ...[
                if (i > 0) Container(height: 1, color: p.raised),
                _buildExercise(sheetContext, e),
              ],
            ],
          ),
          Text(
            'Sets × reps. You choose the weights when you train.',
            style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary),
          ),
          const SizedBox(height: 8),
          AppButton(
            label: isAdded ? 'Add it again' : 'Add to your routines',
            kind: AppButtonKind.main,
            expand: true,
            height: AppSize.mainButton,
            onTap: () => Navigator.pop(sheetContext, true),
          ),
        ];
      },
    );
    if (add == true && mounted) await _add([routine]);
  }

  Widget _buildExercise(BuildContext context, Map<String, dynamic> exercise) {
    final p = context.palette;
    final name = exercise['name'] as String;
    final muscles = _muscles[name] ?? const [];
    final sets = jsonDecode(exercise['sets'] as String) as List;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppText.row),
                  Text(
                    muscles.isEmpty ? exercise['category'] as String : muscles.join(', '),
                    style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${sets.length} × ${(sets.first as Map)['reps']}',
              semanticsLabel: '${sets.length} sets of ${(sets.first as Map)['reps']} reps',
              style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<RoutineWithExercises>>(
        stream: _mine,
        builder: (context, snapshot) => ListenableBuilder(
          listenable: WorkoutManager(),
          builder: (context, _) => ActionPage(
            onBack: () => context.canPop() ? context.pop() : context.go('/'),
            extraBottom: MinimizedWorkoutBar.isShown ? MinimizedWorkoutBar.height + 8 : 0,
            children: [
              Semantics(header: true, child: Text('Explore routines', style: AppText.pageTitle)),
              const SizedBox(height: 4),
              Text(
                'Add one to your routines. You can change everything in it later.',
                style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
              ),
              for (final group in readyMadeGroups) ..._buildGroup(context, group, snapshot.data),
            ],
          ),
        ),
      );

  List<Widget> _buildGroup(
    BuildContext context,
    ({String title, String text, List<Map<String, dynamic>> routines}) group,
    List<RoutineWithExercises>? mine,
  ) {
    final left = mine == null ? const [] : [for (final r in group.routines) if (!_isAdded(r, mine)) r];
    final addAll = left.length == 2 && group.routines.length == 2 ? 'Add both' : 'Add all ${left.length}';
    return [
      const SizedBox(height: AppSize.section),
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(group.title, style: AppText.section)),
                Text(
                  group.text,
                  style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
                ),
              ],
            ),
          ),
          if (left.length > 1) ...[
            const SizedBox(width: 8),
            AppTextLink(label: addAll, semanticLabel: '$addAll: ${group.title}', onTap: () => _add([...left])),
          ],
        ],
      ),
      const SizedBox(height: 12),
      AppListCard(
        children: [
          for (final r in group.routines) _buildRow(context, r, isAdded: mine == null ? null : _isAdded(r, mine)),
        ],
      ),
    ];
  }

  /// [isAdded] is null until it is known.
  Widget _buildRow(BuildContext context, Map<String, dynamic> routine, {required bool? isAdded}) {
    final p = context.palette;
    final title = routine['title'] as String;
    final exercises = _exercisesOf(routine);
    final summary = '${exercises.length} exercises · ${{for (final e in exercises) e['category']}.join(', ')}';
    return Padding(
      padding: const EdgeInsets.only(right: AppSize.margin),
      child: Row(
        children: [
          Expanded(
            child: BouncingButton(
              onTap: () => _open(routine, isAdded: isAdded ?? false),
              semanticLabel: '$title, $summary, see the exercises',
              child: Container(
                constraints: const BoxConstraints(minHeight: AppSize.row),
                padding: const EdgeInsets.fromLTRB(AppSize.margin, 12, 0, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.row),
                    Text(summary, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isAdded == true) ...[
            Icon(Icons.check_rounded, size: 20, color: p.purple),
            const SizedBox(width: 4),
            Text('Added', style: AppText.link.copyWith(color: p.secondary)),
          ] else if (isAdded == false)
            AppButton(label: 'Add', semanticLabel: 'Add $title to your routines', onTap: () => _add([routine])),
        ],
      ),
    );
  }
}
