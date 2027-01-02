import 'dart:math';

import 'package:flutter/material.dart';
import 'package:gym_app_winter/navigation/app_router.dart';
import 'package:gym_app_winter/navigation/popup_observer.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bottom_navigation_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/discard_workout_dialog.dart';

/// The running workout, above the tab bar. It takes the place of "Start
/// workout" and is then the one solid shape on the screen.
class MinimizedWorkoutBar extends StatelessWidget {
  const MinimizedWorkoutBar({super.key});

  static const height = 60.0;

  /// Then it lies above a page's main button, and is the one solid shape.
  static bool get isShown => WorkoutManager().isActive && WorkoutManager().isMinimized;

  static String _where(WorkoutManager manager) {
    final step = manager.currentStep;
    if (step != null) return '${step.exercise.name}, set ${step.index + 1} of ${step.setCount}';
    return manager.activeExercises.isEmpty ? 'No exercises yet' : 'All sets done';
  }

  Future<void> _discard() async {
    // This bar is above the navigator, so a sheet needs the router's context.
    final navigator = AppRouter.navigatorKey.currentState?.overlay?.context;
    if (navigator == null) return;
    if (await showDiscardWorkoutDialog(navigator) == true) await WorkoutManager().discardWorkout();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListenableBuilder(
      listenable: Listenable.merge([WorkoutManager(), PopupObserver.isOpen]),
      builder: (context, _) {
        final manager = WorkoutManager();
        if (!manager.isActive || !manager.isMinimized || PopupObserver.isOpen.value) return const SizedBox.shrink();
        final where = _where(manager);

        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSize.margin,
            0,
            AppSize.margin,
            // Above the tab bar, and clear of a page's main button where there
            // is no home indicator.
            max(
              CustomBottomNavigationBar.heightOf(context) + 12,
              BottomActionBar.heightOf(context) - 12 + 4,
            ),
          ),
          child: Material(
            color: p.main,
            shape: const StadiumBorder(),
            child: Container(
              constraints: const BoxConstraints(minHeight: height),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Expanded(
                    child: BouncingButton(
                      semanticLabel: 'Open workout, ${manager.formattedDuration}, $where',
                      onTap: () {
                        manager.maximize();
                        AppRouter.routeManager.push('/active_workout');
                      },
                      child: Row(
                        children: [
                          Container(
                            width: AppSize.touch,
                            height: AppSize.touch,
                            decoration: BoxDecoration(color: p.purple, shape: BoxShape.circle),
                            child: Icon(Icons.keyboard_arrow_up_rounded, color: p.onPurple, size: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  manager.formattedDuration,
                                  style: AppText.button.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: p.onMain,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                Text(
                                  where,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.secondary.copyWith(
                                    height: 18 / 14,
                                    fontWeight: FontWeight.w500,
                                    color: p.onMain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.delete_outline_rounded,
                    semanticLabel: 'Discard workout',
                    color: p.onMain,
                    onTap: _discard,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
