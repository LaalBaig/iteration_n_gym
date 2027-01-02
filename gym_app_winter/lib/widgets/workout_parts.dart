import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/wheel_sheets.dart';

/// Parts that the pages about one whole workout share: saving it, the summary
/// after it, and looking back at it.

/// "50 min Duration, 15 Sets, 7,395 kg Volume", side by side.
class WorkoutTotals extends StatelessWidget {
  const WorkoutTotals({super.key, required this.totals});

  final List<({String value, String label})> totals;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, total) in totals.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(fit: BoxFit.scaleDown, child: Text(total.value, style: AppText.section)),
                    Text(
                      total.label,
                      style: AppText.secondary.copyWith(height: 18 / 14, color: context.palette.secondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
}

/// Start, end and duration, each changed in its own sheet. Changing the start
/// moves the whole workout; changing the end or the duration changes how long
/// it was.
class WorkoutTimeCard extends StatelessWidget {
  const WorkoutTimeCard({
    super.key,
    required this.start,
    required this.end,
    required this.onChanged,
    this.hasLength = true,
  });

  final DateTime start;
  final DateTime end;
  final void Function(DateTime start, DateTime end) onChanged;

  /// False for sets logged outside a workout: they have a moment, no length.
  final bool hasLength;

  Future<void> _editStart(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final length = end.difference(start);
    final picked = await showStartDaySheet(context, start, hasLength ? length : null);
    if (picked != null && context.mounted) onChanged(picked, picked.add(length));
  }

  Future<void> _editEnd(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await showEndTimeSheet(context, start, end);
    if (picked != null && context.mounted) onChanged(start, picked);
  }

  Future<void> _editLength(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final length = await showLengthSheet(context, end.difference(start));
    if (length != null && context.mounted) onChanged(start, start.add(length));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    String clock(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
    String dayAndClock(DateTime t) => '${formatDay(t, now)}, ${clock(t)}';
    return AppListCard(
      children: [
        _TimeRow(
          label: hasLength ? 'Start' : 'Time',
          value: dayAndClock(start),
          onTap: () => _editStart(context),
        ),
        if (hasLength) ...[
          _TimeRow(
            label: 'End',
            value: DateUtils.isSameDay(start, end) ? clock(end) : dayAndClock(end),
            onTap: () => _editEnd(context),
          ),
          _TimeRow(label: 'Duration', value: formatLength(end.difference(start)), onTap: () => _editLength(context)),
        ],
      ],
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return BouncingButton(
      onTap: onTap,
      semanticLabel: '$label $value, edit',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 8),
        child: Row(
          children: [
            Text(label, style: AppText.row.copyWith(fontWeight: FontWeight.w400)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 20, color: p.secondary),
          ],
        ),
      ),
    );
  }
}

/// "How did your workout go?"
class WorkoutDescriptionCard extends StatelessWidget {
  const WorkoutDescriptionCard({super.key, required this.controller, this.minLines = 4, this.onChanged});

  final TextEditingController controller;
  final int minLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Description', style: AppText.section)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            onChanged: onChanged,
            minLines: minLines,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: p.purple,
            style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.text),
            decoration: InputDecoration(
              hintText: 'How did your workout go?',
              hintStyle: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
              filled: true,
              fillColor: p.field,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSize.fieldRadius),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
