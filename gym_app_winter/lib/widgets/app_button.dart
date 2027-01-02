import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

enum AppButtonKind {
  /// Solid white (black in light mode). One on each screen.
  main,

  /// Filled grey, on a card or a sheet.
  raised,

  /// Filled grey, on the page.
  card,

  /// No fill.
  plain,
}

/// The pill button of the design. Full width with [expand], else as wide as
/// its text. Without [onTap] it is dimmed.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.kind = AppButtonKind.raised,
    this.danger = false,
    this.expand = false,
    this.height = AppSize.touch,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final AppButtonKind kind;
  final bool danger;
  final bool expand;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fill = switch (kind) {
      AppButtonKind.main => p.main,
      AppButtonKind.raised => p.raised,
      AppButtonKind.card => p.card,
      AppButtonKind.plain => null,
    };
    final color = danger
        ? p.red
        : switch (kind) {
            AppButtonKind.main => p.onMain,
            AppButtonKind.plain => p.secondary,
            _ => p.text,
          };
    final large = height > AppSize.touch;
    final style = large ? AppText.button : AppText.link.copyWith(fontWeight: FontWeight.w700);
    return BouncingButton(
      onTap: onTap,
      semanticLabel: semanticLabel ?? label,
      child: Container(
        width: expand ? double.infinity : null,
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(horizontal: kind == AppButtonKind.plain && !expand ? 8 : 16),
        decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: large ? 24 : 20, color: color),
              SizedBox(width: large ? 8 : 4),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center, style: style.copyWith(color: color))),
          ],
        ),
      ),
    );
  }
}

/// A round 44 point button with only an icon.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.fill,
    this.color,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final Color? fill;
  final Color? color;

  @override
  Widget build(BuildContext context) => BouncingButton(
        onTap: onTap,
        semanticLabel: semanticLabel,
        child: Container(
          width: AppSize.touch,
          height: AppSize.touch,
          decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
          child: Icon(icon, size: 24, color: color ?? context.palette.text),
        ),
      );
}

/// A purple text link, 44 points high: "See all 12 sessions".
class AppTextLink extends StatelessWidget {
  const AppTextLink({super.key, required this.label, required this.onTap, this.icon, this.semanticLabel});

  final String label;
  final VoidCallback onTap;

  /// After the text.
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final color = context.palette.purple;
    return BouncingButton(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.touch),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label, style: AppText.link.copyWith(color: color))),
            if (icon != null) ...[const SizedBox(width: 4), Icon(icon, size: 20, color: color)],
          ],
        ),
      ),
    );
  }
}
