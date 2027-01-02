import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_choices.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/exercise_list_parts.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';

/// Deleted exercises, to bring back or to delete for good. Ordered by last
/// use: when they were deleted is not saved.
class RecentlyDeletedScreen extends StatefulWidget {
  const RecentlyDeletedScreen({super.key});

  @override
  State<RecentlyDeletedScreen> createState() => _RecentlyDeletedScreenState();
}

class _RecentlyDeletedScreenState extends State<RecentlyDeletedScreen> {
  final _deleted = DatabaseService().db.watchListedExercises(deleted: true);

  void _message(String text, {VoidCallback? onUndo}) => showAppMessage(
        context,
        text,
        onUndo: onUndo,
        bottom: MinimizedWorkoutBar.isShown
            // Above the bar. The message itself already keeps clear of the home indicator.
            ? BottomActionBar.heightOf(context) + MinimizedWorkoutBar.height + 8 - MediaQuery.viewPaddingOf(context).bottom
            : AppSize.margin,
      );

  Future<void> _bringBack(Exercise exercise) async {
    final db = DatabaseService().db;
    await db.restoreExercise(exercise.id);
    if (!mounted) return;
    _message('${exercise.name} is back with its history', onUndo: () => db.softDeleteExercise(exercise.id));
  }

  Future<void> _deleteForGood(Exercise exercise) async {
    final isOwn = isCustomExerciseId(exercise.id);
    final confirmed = await showAppSheet<bool>(
      context,
      title: 'Delete ${exercise.name} for good?',
      text: isOwn
          ? 'You cannot undo this. Your past workouts stay and keep its name.'
          : 'You cannot undo this. Your past workouts stay, and show it as “${exercise.name} (Deleted)”. '
              'You can still add it again from all exercises, without its history.',
      children: (sheetContext) => [
        AppButton(
          label: 'Keep it',
          kind: AppButtonKind.main,
          expand: true,
          height: AppSize.mainButton,
          onTap: () => Navigator.pop(sheetContext, false),
        ),
        AppButton(
          label: 'Delete for good',
          danger: true,
          expand: true,
          height: AppSize.mainButton,
          onTap: () => Navigator.pop(sheetContext, true),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    final db = DatabaseService().db;
    await (isOwn ? db.untrackCustomExercise(exercise.id) : db.deleteExercisePermanently(exercise.id, exercise.name));
    if (mounted) _message('${exercise.name} deleted for good');
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ListedExercise>>(
        stream: _deleted,
        builder: (context, snapshot) => ListenableBuilder(
          listenable: WorkoutManager(),
          builder: (context, _) {
            final deleted = snapshot.data;
            final now = DateTime.now();
            return ActionPage(
              onBack: () => context.canPop() ? context.pop() : context.go('/'),
              extraBottom: MinimizedWorkoutBar.isShown ? MinimizedWorkoutBar.height + 8 : 0,
              children: [
                Semantics(header: true, child: Text('Recently deleted', style: AppText.pageTitle)),
                // Nothing more until the list is known, so the empty state doesn't flash by.
                if (deleted != null && deleted.isEmpty) ...[
                  const SizedBox(height: AppSize.margin),
                  const EmptyCard(
                    title: 'Nothing here',
                    text: 'Exercises that you delete come here first, so that you can bring them back.',
                  ),
                ] else if (deleted != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Exercises stay here until you bring them back or delete them for good.',
                    style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
                  ),
                  const SizedBox(height: AppSize.margin),
                  AppListCard(children: [for (final e in sortByLastUse(deleted)) _buildRow(context, e, now)]),
                ],
              ],
            );
          },
        ),
      );

  Widget _buildRow(BuildContext context, ListedExercise deleted, DateTime now) {
    final p = context.palette;
    final (:exercise, :muscles, :last) = deleted;
    final secondary = AppText.secondary.copyWith(height: 18 / 14, color: p.secondary);
    return Padding(
      key: ValueKey(exercise.id),
      padding: const EdgeInsets.fromLTRB(AppSize.margin, 8, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exercise.name, style: AppText.row),
                Text(
                  '${isCustomExerciseId(exercise.id) ? 'Yours · ' : ''}'
                  '${muscles.isEmpty ? exercise.category : muscles.join(', ')}',
                  style: secondary,
                ),
                Text(last == null ? 'Not done yet' : 'Last done ${formatShortDay(last, now)}', style: secondary),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppTextLink(
            label: 'Bring back',
            semanticLabel: 'Bring back ${exercise.name}',
            onTap: () => _bringBack(exercise),
          ),
          const SizedBox(width: 8),
          AppIconButton(
            icon: Icons.delete_outline_rounded,
            semanticLabel: 'Delete ${exercise.name} for good',
            color: p.secondary,
            onTap: () => _deleteForGood(exercise),
          ),
        ],
      ),
    );
  }
}
