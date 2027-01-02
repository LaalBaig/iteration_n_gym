import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/add_exercise_screen.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_choices.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_search_field.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/exercise_list_parts.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:intl/intl.dart';

/// The user's exercises, the last used first.
class ExercisesTab extends StatefulWidget {
  const ExercisesTab({super.key});

  @override
  State<ExercisesTab> createState() => _ExercisesTabState();
}

class _ExercisesTabState extends State<ExercisesTab> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _listed = DatabaseService().db.watchListedExercises();
  final _recentlyDeleted = DatabaseService().db.watchRecentlyDeletedExercises();

  /// Swiped away; the list from the database follows a moment later.
  final _swiped = <String>{};
  String? _group;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _message(String text, {VoidCallback? onUndo}) => showAppMessage(
        context,
        text,
        onUndo: onUndo,
        bottom: AppSize.margin + (MinimizedWorkoutBar.isShown ? MinimizedWorkoutBar.height + 8 : 0),
      );

  Future<void> _add({String query = '', String? group}) async {
    FocusScope.of(context).unfocus();
    final added = await context.push<List<CatalogExercise>>(
      '/add_exercise',
      extra: ExercisePick(PickFor.exercises, query: query, group: group),
    );
    if (added == null || added.isEmpty || !mounted) return;
    _search.clear();
    setState(() => _group = null);
    _message(added.length == 1 ? '${added.single.name} added' : '${added.length} exercises added');
  }

  Future<void> _delete(Exercise exercise) async {
    final db = DatabaseService().db;
    setState(() => _swiped.add(exercise.id));
    await db.softDeleteExercise(exercise.id);
    if (!mounted) return;
    _message(
      'Moved to Recently deleted',
      onUndo: () async {
        await db.restoreExercise(exercise.id);
        if (mounted) setState(() => _swiped.remove(exercise.id));
      },
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ListedExercise>>(
        stream: _listed,
        builder: (context, snapshot) => ListenableBuilder(
          listenable: WorkoutManager(),
          builder: (context, _) => _buildPage(context, snapshot.data),
        ),
      );

  Widget _buildPage(BuildContext context, List<ListedExercise>? listed) {
    // Nothing until the list is known, so the empty state doesn't flash by.
    _swiped.removeWhere((id) => listed != null && !listed.any((e) => e.exercise.id == id));
    final all = [
      for (final e in listed ?? const <ListedExercise>[])
        if (!_swiped.contains(e.exercise.id)) e,
    ];
    final byId = {for (final e in all) e.exercise.id: e};
    final choices = [
      for (final (:exercise, :muscles, last: _) in all)
        CatalogExercise(id: exercise.id, name: exercise.name, category: exercise.category, muscles: muscles),
    ];
    final query = _search.text.trim();
    final shown = groupExercises(choices, query: query, group: _group);
    final now = DateTime.now();
    final groups = groupByLastUse([for (final list in shown.values) for (final e in list) byId[e.id]!], now);
    final hasBar = MinimizedWorkoutBar.isShown;
    final mainKind = hasBar ? AppButtonKind.raised : AppButtonKind.main;

    return CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSize.margin, 8, AppSize.margin, 0),
          sliver: SliverList.list(
            children: [
              _buildTop(context, canAdd: all.isNotEmpty),
              const SizedBox(height: AppSize.margin),
              if (all.isNotEmpty) ...[
                AppSearchField(
                  controller: _search,
                  semanticLabel: 'Search your exercises or muscles',
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: 8),
                MuscleGroupFilter(
                  exercises: choices,
                  group: _group,
                  onChanged: (group) {
                    setState(() => _group = group);
                    if (_scroll.hasClients) _scroll.jumpTo(0);
                  },
                ),
                if (groups.isEmpty) ...[
                  const SizedBox(height: 8),
                  EmptyCard(
                    title: query.isEmpty ? 'None in your list' : 'No “$query” in your list',
                    text: 'It can still be in the app’s full list.',
                    buttons: [
                      AppButton(
                        label: 'Look in all exercises',
                        kind: mainKind,
                        expand: true,
                        height: AppSize.mainButton,
                        onTap: () => _add(query: query, group: _group),
                      ),
                    ],
                  ),
                ],
              ] else if (listed != null)
                EmptyCard(
                  title: 'No exercises yet',
                  text: 'Exercises that you log in a workout show up here. You can also add some now.',
                  buttons: [
                    AppButton(
                      label: 'Add exercises',
                      kind: mainKind,
                      expand: true,
                      height: AppSize.mainButton,
                      onTap: _add,
                    ),
                  ],
                ),
            ],
          ),
        ),
        for (final MapEntry(key: use, value: exercises) in groups.entries)
          SliverCardSection(
            title: use.label,
            itemCount: exercises.length,
            itemBuilder: (context, i) => _buildRow(context, exercises[i], now),
          ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: MediaQuery.paddingOf(context).bottom +
                AppSize.section +
                (hasBar ? MinimizedWorkoutBar.height + 8 : 0),
          ),
        ),
      ],
    );
  }

  Widget _buildTop(BuildContext context, {required bool canAdd}) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.touch),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                container: true, // else one with the button, when that is alone
                header: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Exercises', style: AppText.pageTitle),
                ),
              ),
            ),
            StreamBuilder<List<Exercise>>(
              stream: _recentlyDeleted,
              builder: (context, snapshot) {
                final count = snapshot.data?.length ?? 0;
                return count == 0
                    ? const SizedBox.shrink()
                    : AppButton(
                        label: '$count',
                        icon: Icons.delete_outline_rounded,
                        kind: AppButtonKind.plain,
                        semanticLabel: 'Recently deleted, $count ${count == 1 ? 'exercise' : 'exercises'}',
                        onTap: () => context.push('/recently_deleted'),
                      );
              },
            ),
            if (canAdd) ...[
              const SizedBox(width: 8),
              AppButton(
                label: 'Add',
                icon: Icons.add_rounded,
                semanticLabel: 'Add exercises to your list',
                onTap: _add,
              ),
            ],
          ],
        ),
      );

  Widget _buildRow(BuildContext context, ListedExercise listed, DateTime now) {
    final p = context.palette;
    final (:exercise, :muscles, :last) = listed;
    final about = '${isCustomExerciseId(exercise.id) ? 'Yours · ' : ''}'
        '${muscles.isEmpty ? exercise.category : muscles.join(', ')}';
    final date = last == null
        ? null
        : DateFormat(now.difference(last).inDays < 300 ? 'MMM d' : 'MMM d, y').format(last);
    final secondary = AppText.secondary.copyWith(height: 18 / 14, color: p.secondary);
    return Semantics(
      key: ValueKey(exercise.id),
      customSemanticsActions: {const CustomSemanticsAction(label: 'Delete'): () => _delete(exercise)},
      child: Dismissible(
        key: ValueKey('swipe_${exercise.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => _delete(exercise),
        background: Align(
          alignment: Alignment.centerRight,
          child: Container(
            width: 88,
            height: AppSize.touch,
            alignment: Alignment.center,
            decoration: ShapeDecoration(color: p.red, shape: const StadiumBorder()),
            child: Text('Delete', style: AppText.link.copyWith(fontWeight: FontWeight.w700, color: p.page)),
          ),
        ),
        child: BouncingButton(
          onTap: () {
            FocusScope.of(context).unfocus();
            context.push('/exercise_page/${Uri.encodeComponent(exercise.name)}');
          },
          semanticLabel: [exercise.name, about, if (date != null) 'last done $date'].join(', '),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(exercise.name, style: AppText.row), Text(about, style: secondary)],
                    ),
                  ),
                  if (date != null) ...[const SizedBox(width: 8), Text(date, style: secondary)],
                  const SizedBox(width: 4),
                  Transform.translate(
                    offset: const Offset(4, 0),
                    child: Icon(Icons.chevron_right_rounded, size: 24, color: p.secondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
