import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';

/// One exercise note with its workout's date; tapping opens that workout.
class ExerciseNoteTile extends StatelessWidget {
  const ExerciseNoteTile({super.key, required this.note});

  final ExerciseNote note;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: ResponsiveHelper.h(10)),
      child: Material(
        color: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ResponsiveHelper.w(14)),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/workout/${Uri.encodeComponent(note.workoutId)}'),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(14), vertical: ResponsiveHelper.h(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: ResponsiveHelper.h(2)),
                  child: Icon(Icons.notes_rounded, size: ResponsiveHelper.w(16), color: colorScheme.primary),
                ),
                SizedBox(width: ResponsiveHelper.w(10)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEE d MMM yyyy').format(note.date),
                        style: TextStyle(
                          fontSize: ResponsiveHelper.sp(12),
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: ResponsiveHelper.h(2)),
                      Text(
                        note.text,
                        style: TextStyle(fontSize: ResponsiveHelper.sp(15), color: colorScheme.onSurface),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: ResponsiveHelper.w(20), color: colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
