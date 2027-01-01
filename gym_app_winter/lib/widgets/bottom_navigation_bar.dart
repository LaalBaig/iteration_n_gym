import 'dart:math';

import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  const CustomBottomNavigationBar({super.key, required this.currentIndex, required this.onTabSelected});

  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  static const _tabs = [
    (Icons.fitness_center_rounded, 'Workout'),
    (Icons.format_list_bulleted_rounded, 'Exercises'),
    (Icons.bar_chart_rounded, 'Stats'),
    (Icons.person_outline_rounded, 'Profile'),
  ];

  /// Whole height, from the bottom edge of the screen. The tabs may reach a
  /// little into the area of the home indicator, as in Apple's tab bar.
  static double heightOf(BuildContext context) => 56 + max(MediaQuery.viewPaddingOf(context).bottom - 6, 4);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: heightOf(context),
      color: p.page,
      alignment: Alignment.topCenter,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: [
          for (final (i, (icon, label)) in _tabs.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == currentIndex,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTabSelected(i),
                  child: SizedBox(
                    height: 52,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 24, color: i == currentIndex ? p.text : p.secondary),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          maxLines: 1,
                          style: AppText.label.copyWith(
                            fontWeight: i == currentIndex ? FontWeight.w700 : FontWeight.w500,
                            color: i == currentIndex ? p.text : p.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Content fades out above a fixed bar, in place of a line.
class BottomFade extends StatelessWidget {
  const BottomFade({super.key, this.height = 24});

  final double height;

  @override
  Widget build(BuildContext context) {
    final page = context.palette.page;
    return IgnorePointer(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [page.withValues(alpha: 0), page],
          ),
        ),
      ),
    );
  }
}
