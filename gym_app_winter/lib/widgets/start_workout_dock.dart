import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/bottom_navigation_bar.dart';

/// "Start workout", fixed above the tab bar, on a fade of the page. Place it
/// in a `Stack` that fills a tab.
class StartWorkoutDock extends StatelessWidget {
  const StartWorkoutDock({super.key});

  /// From the top of the tab bar to the button, and the button itself.
  static const _gap = 12.0;
  static const area = _gap + AppSize.mainButton;

  @override
  Widget build(BuildContext context) => Positioned(
        left: 0,
        right: 0,
        // The tab bar is part of this padding, because pages are drawn behind it.
        bottom: MediaQuery.paddingOf(context).bottom,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            const BottomFade(height: area + 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSize.margin, 0, AppSize.margin, _gap),
              // The bar of a running workout takes this place (MinimizedWorkoutBar).
              child: ListenableBuilder(
                listenable: WorkoutManager(),
                builder: (context, _) => WorkoutManager().isActive && WorkoutManager().isMinimized
                    ? const SizedBox.shrink()
                    : AppButton(
                        label: 'Start workout',
                        icon: Icons.play_arrow_rounded,
                        kind: AppButtonKind.main,
                        expand: true,
                        height: AppSize.mainButton,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          // Active but not minimized: its page is open or was left some other way.
                          if (!WorkoutManager().isActive) WorkoutManager().startWorkout();
                          context.push('/active_workout');
                        },
                      ),
              ),
            ),
          ],
        ),
      );
}
