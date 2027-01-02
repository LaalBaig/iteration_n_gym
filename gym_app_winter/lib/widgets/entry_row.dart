import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

/// "★ Record" in gold.
class RecordLabel extends StatelessWidget {
  const RecordLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final gold = context.palette.gold;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 16, color: gold),
        const SizedBox(width: 4),
        Text('Record', style: AppText.secondary.copyWith(fontWeight: FontWeight.w700, color: gold)),
      ],
    );
  }
}

/// A saved set: its number, "80 kg × 8", and whether it was a record.
class SetLine extends StatelessWidget {
  const SetLine({super.key, required this.number, required this.text, required this.isRecord});

  final int number;
  final String text;
  final bool isRecord;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 12),
              child: Text('$number', style: AppText.secondary.copyWith(color: context.palette.secondary)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: AppText.row)),
            if (isRecord) const RecordLabel(),
          ],
        ),
      );
}

/// One session or note in a card: two lines and an arrow.
class EntryRow extends StatelessWidget {
  const EntryRow({super.key, required this.first, required this.second, required this.onTap, this.isRecord = false});

  final Widget first;
  final Widget second;
  final VoidCallback onTap;
  final bool isRecord;

  /// The date, then the sets below it.
  EntryRow.session({
    super.key,
    required BuildContext context,
    required String day,
    required String sets,
    required this.onTap,
    this.isRecord = false,
  })  : first = Text(day, style: AppText.row),
        second = Text(sets, style: AppText.secondary.copyWith(color: context.palette.secondary));

  /// A small date, then the whole note.
  EntryRow.note({super.key, required BuildContext context, required String day, required String note, required this.onTap})
      : first = Text(day, style: AppText.secondary.copyWith(color: context.palette.secondary)),
        second = Text(note, style: AppText.row.copyWith(fontWeight: FontWeight.w400)),
        isRecord = false;

  @override
  Widget build(BuildContext context) => BouncingButton(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: first),
                          if (isRecord) const RecordLabel(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      second,
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 20, color: context.palette.secondary),
              ],
            ),
          ),
        ),
      );
}

/// Rows with a subtle line between them, for inside a card.
class EntryRows extends StatelessWidget {
  const EntryRows({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) Container(height: 1, color: context.palette.raised),
            row,
          ],
        ],
      );
}
