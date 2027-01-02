import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';

/// Opens "Log sets" for one exercise, outside any workout. [suggested] are the
/// sets it starts with; what the user enters is kept until it is saved.
/// [onSave] gets the sets; the sheet closes after it.
Future<void> showLogSetsSheet(
  BuildContext context, {
  required String exerciseName,
  required LogSetCardVariant variant,
  required List<Map<String, dynamic>> suggested,
  required Future<void> Function(List<Map<String, dynamic>> sets) onSave,
}) {
  final p = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    elevation: 0,
    // A page of its own inside, so "Undo" messages lie on the sheet and not
    // behind it.
    builder: (sheetContext) => ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Builder(
          builder: (context) {
            final bottom = MediaQuery.viewInsetsOf(sheetContext).bottom > 0
                ? AppSize.margin
                : MediaQuery.viewPaddingOf(sheetContext).bottom.clamp(AppSize.margin, 34.0);
            return Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    button: true,
                    label: 'Close',
                    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => Navigator.pop(sheetContext)),
                  ),
                ),
                // As high as the sets need, at most the whole page.
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    padding: EdgeInsets.only(bottom: bottom),
                    decoration: ShapeDecoration(
                      color: p.card,
                      shape: const RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSize.sheetRadius)),
                      ),
                    ),
                    child: LogSetCard(
                      exerciseName: exerciseName,
                      variant: variant,
                      isLogSheet: true,
                      initialSets: suggested,
                      messageBottom: bottom + AppSize.mainButton + 8,
                      onAddSet: () {},
                      onFinish: (sets) async {
                        await onSave(sets);
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
