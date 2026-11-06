import 'package:figma_squircle/figma_squircle.dart';
import 'package:flutter/material.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/workout_button_top.dart';

/// Home page top: a slim Mon–Sun bar of days trained, then the Start button.
class HomeStartPanel extends StatelessWidget {
  const HomeStartPanel({super.key, required this.daysTrained, required this.todayIndex});

  /// Monday first, 7 entries.
  final List<bool> daysTrained;

  /// 0 = Monday.
  final int todayIndex;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final count = daysTrained.where((d) => d).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'This week',
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(13),
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              count == 1 ? '1 day trained' : '$count days trained',
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(13),
                fontWeight: FontWeight.w600,
                color: count > 0 ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        SizedBox(height: ResponsiveHelper.h(8)),
        Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) SizedBox(width: ResponsiveHelper.w(4)),
              Expanded(
                child: _DaySegment(
                  letter: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                  trained: daysTrained[i],
                  isToday: i == todayIndex,
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: ResponsiveHelper.h(14)),
        // Rebuilds only the button as a workout starts or ends.
        ListenableBuilder(
          listenable: WorkoutManager(),
          builder: (context, _) {
            final active = WorkoutManager().isActive;
            return BouncingButton(
              onTap: () => WorkoutButtonTop.start(context),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(14)),
                decoration: ShapeDecoration(
                  color: colorScheme.primary,
                  shape: SmoothRectangleBorder(
                    borderRadius: SmoothBorderRadius(cornerRadius: 16, cornerSmoothing: 1),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      active ? Icons.timer_outlined : Icons.play_arrow_rounded,
                      color: colorScheme.onPrimary,
                      size: ResponsiveHelper.w(22),
                    ),
                    SizedBox(width: ResponsiveHelper.w(8)),
                    Flexible(
                      child: Text(
                        active ? 'Workout in progress' : 'Start workout',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: ResponsiveHelper.sp(17),
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DaySegment extends StatelessWidget {
  const _DaySegment({required this.letter, required this.trained, required this.isToday});

  final String letter;
  final bool trained;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Container(
          height: ResponsiveHelper.w(6),
          decoration: BoxDecoration(
            // Trained: solid. Today, not yet trained: tinted. Otherwise: track.
            color: trained
                ? colorScheme.primary
                : isToday
                    ? colorScheme.primary.withValues(alpha: 0.3)
                    : colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(ResponsiveHelper.w(3)),
          ),
        ),
        SizedBox(height: ResponsiveHelper.h(4)),
        Text(
          letter,
          maxLines: 1,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(11),
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
            color: isToday ? colorScheme.primary : colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
