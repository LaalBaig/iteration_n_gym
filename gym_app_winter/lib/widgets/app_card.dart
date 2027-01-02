import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';

/// The card of the design: no border, no shadow, Apple's continuous corner.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSize.margin)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: ShapeDecoration(
          color: context.palette.card,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.cardRadius)),
        ),
        child: child,
      );
}

/// Rows in one card, with a subtle line between them that starts at the text.
class AppListCard extends StatelessWidget {
  const AppListCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0)
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(horizontal: AppSize.margin),
                  color: context.palette.raised,
                ),
              child,
            ],
          ],
        ),
      );
}

/// A row that opens something, with its present [value] at the right.
class AppValueRow extends StatelessWidget {
  const AppValueRow({
    super.key,
    required this.title,
    required this.onTap,
    this.value,
    this.invites = false,
    this.danger = false,
    this.padding = AppSize.margin,
  });

  final String title;
  final VoidCallback? onTap;
  final String? value;

  /// There is no value yet: [value] says what to do ("Choose").
  final bool invites;

  /// Red and without the arrow: it asks first, and goes nowhere.
  final bool danger;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = Text(title, style: AppText.row.copyWith(color: danger ? p.red : p.text));
    return BouncingButton(
      onTap: onTap,
      semanticLabel: value == null ? title : '$title: $value, change',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: EdgeInsets.symmetric(horizontal: padding, vertical: 12),
        child: Row(
          children: [
            if (value == null)
              Expanded(child: name)
            else ...[
              name,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value!,
                  textAlign: TextAlign.end,
                  style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: invites ? p.purple : p.secondary),
                ),
              ),
            ],
            if (!danger) ...[
              const SizedBox(width: 4),
              Transform.translate(
                offset: const Offset(4, 0),
                child: Icon(Icons.chevron_right_rounded, size: 24, color: p.secondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One of a few choices, with a tick at the chosen one. Without [onTap] the
/// choice is fixed for now.
class AppChoiceRow extends StatelessWidget {
  const AppChoiceRow({super.key, required this.title, required this.text, required this.isSelected, required this.onTap});

  final String title;
  final String text;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.row.copyWith(color: onTap == null && !isSelected ? p.secondary : p.text)),
                Text(text, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 20, child: isSelected ? Icon(Icons.check_rounded, size: 20, color: p.purple) : null),
        ],
      ),
    );
    return Semantics(
      selected: isSelected,
      // Not a disabled button: that would be too dim to read.
      child: onTap == null
          ? row
          : BouncingButton(
              onTap: () {
                HapticFeedback.selectionClick();
                onTap!();
              },
              semanticLabel: '$title. $text',
              child: row,
            ),
    );
  }
}
