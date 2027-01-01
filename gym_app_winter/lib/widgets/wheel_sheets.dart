import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';

/// Wheels side by side with one band behind the chosen row.
class _Wheels extends StatelessWidget {
  const _Wheels({required this.columns});

  final List<_Column> columns;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 220,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: AppSize.touch,
              decoration: ShapeDecoration(
                color: context.palette.raised,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: columns),
          ],
        ),
      );
}

class _Column extends StatefulWidget {
  const _Column({
    super.key,
    required this.count,
    required this.initial,
    required this.label,
    required this.onChanged,
    this.width = 80,
  });

  final int count;
  final int initial;
  final String Function(int) label;
  final ValueChanged<int> onChanged;
  final double width;

  @override
  State<_Column> createState() => _ColumnState();
}

class _ColumnState extends State<_Column> {
  late final _controller = FixedExtentScrollController(initialItem: widget.initial);
  late int _selected = widget.initial;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.width,
        child: CupertinoPicker(
          scrollController: _controller,
          itemExtent: AppSize.touch,
          diameterRatio: 4,
          squeeze: 1,
          looping: widget.count > 2,
          selectionOverlay: null,
          onSelectedItemChanged: (i) {
            setState(() => _selected = i);
            widget.onChanged(i);
          },
          children: [
            for (var i = 0; i < widget.count; i++)
              Center(
                child: Text(
                  widget.label(i),
                  maxLines: 1,
                  style: AppText.section.copyWith(
                    fontWeight: i == _selected ? FontWeight.w700 : FontWeight.w500,
                    color: i == _selected ? context.palette.text : context.palette.secondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
      );
}

String _two(int n) => n.toString().padLeft(2, '0');

/// The quiet and the main button of a wheel sheet.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.other, required this.onOther, required this.main, required this.onMain});

  final String other;
  final VoidCallback onOther;
  final String main;
  final VoidCallback onMain;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Expanded(flex: 2, child: AppButton(label: other, expand: true, height: 56, onTap: onOther)),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: AppButton(label: main, kind: AppButtonKind.main, expand: true, height: 56, onTap: onMain),
            ),
          ],
        ),
      );
}

typedef SetTime = ({int seconds, bool isTarget});

/// Asks for the time of a timed set: a target to stop at, or with
/// [asksTarget] false the time that was done. Null when closed.
Future<SetTime?> showSetTimeSheet(
  BuildContext context, {
  required String exercise,
  required int setNumber,
  required int seconds,
  required bool asksTarget,
}) {
  var minute = (seconds ~/ 60).clamp(0, 99);
  var second = seconds % 60;
  return showAppSheet<SetTime>(
    context,
    title: '${asksTarget ? 'Target' : 'Time'} for $exercise, set $setNumber',
    text: asksTarget ? 'The timer stops at the target. Already done? Log it.' : null,
    children: (sheetContext) {
      void close({required bool isTarget}) =>
          Navigator.pop(sheetContext, (seconds: minute * 60 + second, isTarget: isTarget));
      return [
        _Wheels(
          columns: [
            _Column(
              key: const ValueKey('minutes'),
              count: 100,
              initial: minute,
              width: 100,
              label: (i) => '$i min',
              onChanged: (i) => minute = i,
            ),
            _Column(
              key: const ValueKey('seconds'),
              count: 60,
              initial: second,
              width: 100,
              label: (i) => '${_two(i)} sec',
              onChanged: (i) => second = i,
            ),
          ],
        ),
        _Buttons(
          other: asksTarget ? 'Log as done' : 'Cancel',
          onOther: () => asksTarget ? close(isTarget: false) : Navigator.pop(sheetContext),
          main: asksTarget ? 'Set target' : 'Save',
          onMain: () => close(isTarget: asksTarget),
        ),
      ];
    },
  );
}

/// The start that a clock time means: a time later than [now] was yesterday,
/// for a workout that began before midnight.
DateTime startAt(TimeOfDay time, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return today.isAfter(now) ? DateTime(now.year, now.month, now.day - 1, time.hour, time.minute) : today;
}

/// Changes when the workout started. Null when closed.
Future<DateTime?> showStartTimeSheet(BuildContext context, DateTime start) {
  final twelveHours = !MediaQuery.alwaysUse24HourFormatOf(context);
  var hour = start.hour;
  var minute = start.minute;
  return showAppSheet<DateTime>(
    context,
    title: 'Workout started at',
    children: (_) => [
      StatefulBuilder(
        builder: (sheetContext, setState) {
          final now = DateTime.now();
          final picked = startAt(TimeOfDay(hour: hour, minute: minute), now);
          final length = now.difference(picked);
          final time = length.inHours > 0 ? '${length.inHours} h ${length.inMinutes % 60} min' : '${length.inMinutes} min';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${picked.day != now.day ? 'Started yesterday. ' : ''}Workout time: $time',
                style: AppText.secondary.copyWith(color: context.palette.secondary),
              ),
              const SizedBox(height: 16),
              _Wheels(
                columns: [
                  _Column(
                    key: const ValueKey('hour'),
                    count: twelveHours ? 12 : 24,
                    initial: twelveHours ? hour % 12 : hour,
                    label: (i) => twelveHours ? '${i == 0 ? 12 : i}' : _two(i),
                    onChanged: (i) => setState(() => hour = twelveHours ? i + (hour >= 12 ? 12 : 0) : i),
                  ),
                  _Column(
                    key: const ValueKey('minute'),
                    count: 60,
                    initial: minute,
                    label: _two,
                    onChanged: (i) => setState(() => minute = i),
                  ),
                  if (twelveHours)
                    _Column(
                      key: const ValueKey('half'),
                      count: 2,
                      initial: hour ~/ 12,
                      label: (i) => i == 0 ? 'AM' : 'PM',
                      onChanged: (i) => setState(() => hour = hour % 12 + i * 12),
                    ),
                ],
              ),
              _Buttons(
                other: 'Cancel',
                onOther: () => Navigator.pop(sheetContext),
                main: 'Save',
                onMain: () => Navigator.pop(sheetContext, picked),
              ),
            ],
          );
        },
      ),
    ],
  );
}
