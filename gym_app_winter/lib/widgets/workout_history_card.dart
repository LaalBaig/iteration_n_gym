import 'package:flutter/material.dart';
import 'package:figma_squircle/figma_squircle.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/palette/color_scheme.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

/// Compact summary of one past workout. Tapping opens its detail screen;
/// the pencil opens it straight in Edit mode.
class WorkoutHistoryCard extends StatelessWidget {
  const WorkoutHistoryCard({super.key, required this.item, this.onDelete});

  final WorkoutWithLogs item;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final workout = item.workout;
    final names = item.exerciseNames;

    final dateStr = DateFormat('EEEE, MMM d').format(workout.startTime);
    final timeStr = DateFormat('h:mm a').format(workout.startTime);
    final durationStr = formatWorkoutDuration(workout.startTime, workout.endTime);
    final setCount = item.logs.length;
    final setsStr = setCount == 1 ? '1 set' : '$setCount sets';
    final exercisesStr = names.isEmpty
        ? 'No sets logged'
        : names.length <= 3
            ? names.join(', ')
            : '${names.take(2).join(', ')} +${names.length - 2} more';

    return BouncingButton(
      onTap: () => context.push('/workout/${Uri.encodeComponent(workout.id)}'),
      child: Container(
        padding: EdgeInsets.all(ResponsiveHelper.w(16)),
        decoration: ShapeDecoration(
          color: context.colors.surfaceWhite,
          shape: SmoothRectangleBorder(
            borderRadius: SmoothBorderRadius(cornerRadius: 16, cornerSmoothing: 1),
            side: BorderSide(color: colorScheme.outlineVariant, width: 1.0),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateStr,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(17),
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: ResponsiveHelper.h(4)),
                  Text(
                    // One logged exercise has no length worth showing.
                    workout.isStandalone ? "$timeStr • $setsStr" : "$timeStr • $durationStr • $setsStr",
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(13),
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: ResponsiveHelper.h(8)),
                  Text(
                    exercisesStr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(14),
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (workout.description != null && workout.description!.isNotEmpty) ...[
                    SizedBox(height: ResponsiveHelper.h(6)),
                    Text(
                      workout.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(13),
                        fontStyle: FontStyle.italic,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _buildIconButton(
              context,
              icon: Icons.edit_outlined,
              onTap: () => context.push('/workout/${Uri.encodeComponent(workout.id)}?edit=1'),
            ),
            if (onDelete != null) _buildIconButton(context, icon: Icons.delete_outline, onTap: onDelete!),
            Padding(
              padding: EdgeInsets.only(top: ResponsiveHelper.h(4), left: ResponsiveHelper.w(4)),
              child: Icon(
                Icons.chevron_right,
                size: ResponsiveHelper.w(22),
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton(BuildContext context, {required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.all(ResponsiveHelper.w(4.0)),
        child: Icon(icon, size: ResponsiveHelper.w(22), color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
