import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

/// Opens the design's bottom sheet: a title (or none, when the first child has one), an optional text, and [children]
/// (normally full-width buttons) 8 apart. The result is what they pop.
///
/// With [scrolls] false the children must limit their own height (a
/// `Flexible` list, for example).
Future<T?> showAppSheet<T>(
  BuildContext context, {
  String? title,
  String? text,
  bool scrolls = true,
  required List<Widget> Function(BuildContext sheetContext) children,
}) {
  final p = context.palette;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: p.card,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    elevation: 0,
    shape: const RoundedSuperellipseBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppSize.sheetRadius)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (sheetContext) {
      final keyboard = MediaQuery.viewInsetsOf(sheetContext).bottom;
      final padding = EdgeInsets.fromLTRB(
        AppSize.margin,
        AppSize.section,
        AppSize.margin,
        keyboard > 0
            ? keyboard + AppSize.margin
            : MediaQuery.viewPaddingOf(sheetContext).bottom.clamp(AppSize.margin, 34),
      );
      final content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) Semantics(header: true, child: Text(title, style: AppText.section)),
          if (text != null) ...[
            const SizedBox(height: 8),
            Text(text, style: AppText.secondary.copyWith(color: p.secondary)),
          ],
          if (title != null) SizedBox(height: text == null ? 12 : 20),
          for (final (i, child) in children(sheetContext).indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            child,
          ],
        ],
      );
      return scrolls
          ? SingleChildScrollView(padding: padding, child: content)
          : Padding(padding: padding, child: content);
    },
  );
}

/// Asks before something is lost. Returns `true` only if confirmed.
Future<bool> showAppQuestion(
  BuildContext context, {
  required String title,
  required String text,
  required String confirm,
  required String keep,
}) async =>
    await showAppSheet<bool>(
      context,
      title: title,
      text: text,
      children: (sheetContext) => [
        for (final (label, danger) in [(confirm, true), (keep, false)])
          AppButton(
            label: label,
            danger: danger,
            expand: true,
            height: AppSize.mainButton,
            onTap: () => Navigator.pop(sheetContext, danger),
          ),
      ],
    ) ??
    false;

enum LeaveChoice { save, keepEditing, discard }

/// Before unsaved changes are lost. Null when the sheet is only closed.
Future<LeaveChoice?> askToLeave(BuildContext context, {required String title, required String save}) =>
    showAppSheet<LeaveChoice>(
      context,
      title: title,
      text: 'If you leave without saving, your changes are lost.',
      children: (sheetContext) => [
        for (final (label, choice) in [
          (save, LeaveChoice.save),
          ('Keep editing', LeaveChoice.keepEditing),
          ('Discard', LeaveChoice.discard),
        ])
          AppButton(
            label: label,
            kind: choice == LeaveChoice.save ? AppButtonKind.main : AppButtonKind.raised,
            danger: choice == LeaveChoice.discard,
            expand: true,
            height: AppSize.mainButton,
            onTap: () => Navigator.pop(sheetContext, choice),
          ),
      ],
    );

/// A choice in a sheet's list: icon, then text.
class AppSheetRow extends StatelessWidget {
  const AppSheetRow({super.key, required this.icon, required this.label, required this.onTap, this.danger = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.palette.red : context.palette.text;
    return BouncingButton(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppText.row.copyWith(color: color))),
          ],
        ),
      ),
    );
  }
}

/// A short message above the bottom bar, with "Undo" when there is [onUndo].
/// Pass [messenger] where [context] has none above it.
void showAppMessage(
  BuildContext context,
  String message, {
  VoidCallback? onUndo,
  double bottom = AppSize.margin,
  int seconds = 4,
  ScaffoldMessengerState? messenger,
}) {
  final p = context.palette;
  (messenger ?? ScaffoldMessenger.of(context))
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      persist: false,
      duration: Duration(seconds: seconds),
      elevation: 0,
      backgroundColor: p.raised,
      margin: EdgeInsets.fromLTRB(AppSize.margin, 0, AppSize.margin, bottom),
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.cardRadius)),
      content: Text(message, style: AppText.link.copyWith(color: p.text)),
      action: onUndo == null ? null : SnackBarAction(label: 'Undo', textColor: p.purple, onPressed: onUndo),
    ));
}

/// "New record: 82.5 kg × 6", in the same place as [showAppMessage].
void showRecordMessage(BuildContext context, {required String title, required String text, required double bottom}) {
  final p = context.palette;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 4),
      elevation: 0,
      backgroundColor: p.raised,
      margin: EdgeInsets.fromLTRB(AppSize.margin, 0, AppSize.margin, bottom),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(30))),
      content: Row(
        children: [
          Icon(Icons.star_rounded, size: 28, color: p.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.button.copyWith(color: p.text)),
                Text(text, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
              ],
            ),
          ),
        ],
      ),
    ));
}
