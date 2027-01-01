import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';

/// Opens the design's bottom sheet: a title, an optional text, and [children]
/// (normally full-width buttons) 8 apart. The result is what they pop.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  String? text,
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
    builder: (sheetContext) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSize.margin,
        AppSize.section,
        AppSize.margin,
        MediaQuery.viewPaddingOf(sheetContext).bottom.clamp(AppSize.margin, 34),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: AppText.section)),
          if (text != null) ...[
            const SizedBox(height: 8),
            Text(text, style: AppText.secondary.copyWith(color: p.secondary)),
          ],
          const SizedBox(height: 20),
          for (final (i, child) in children(sheetContext).indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            child,
          ],
        ],
      ),
    ),
  );
}

/// Says what was just done, with "Undo" for a few seconds.
void showUndo(BuildContext context, String message, VoidCallback onUndo, {double bottom = AppSize.margin}) {
  final p = context.palette;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      persist: false,
      elevation: 0,
      backgroundColor: p.raised,
      margin: EdgeInsets.fromLTRB(AppSize.margin, 0, AppSize.margin, bottom),
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.cardRadius)),
      content: Text(message, style: AppText.link.copyWith(color: p.text)),
      action: SnackBarAction(label: 'Undo', textColor: p.purple, onPressed: onUndo),
    ));
}
