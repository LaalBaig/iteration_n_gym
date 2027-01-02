import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';

/// The design's switch between a few views: one pill, the chosen part raised.
class AppSegments<T> extends StatelessWidget {
  const AppSegments({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticLabel,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// What is being chosen: "Period".
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final index = options.keys.toList().indexOf(selected);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Container(
        height: AppSize.touch,
        decoration: ShapeDecoration(color: dark ? p.field : p.raised, shape: const StadiumBorder()),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment(options.length < 2 ? 0 : 2 * index / (options.length - 1) - 1, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / options.length,
                heightFactor: 1,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: ShapeDecoration(color: dark ? p.line : p.card, shape: const StadiumBorder()),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final MapEntry(key: value, value: label) in options.entries)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: value == selected,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (value == selected) return;
                          HapticFeedback.selectionClick();
                          onChanged(value);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                maxLines: 1,
                                style: AppText.secondary.copyWith(
                                  fontWeight: value == selected ? FontWeight.w700 : FontWeight.w500,
                                  color: value == selected ? p.text : p.secondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
