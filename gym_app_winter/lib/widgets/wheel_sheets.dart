import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:intl/intl.dart';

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
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(height: 220, child: Row(children: columns)),
            ),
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
    this.loops = true,
  });

  final int count;
  final int initial;
  final String Function(int) label;
  final ValueChanged<int> onChanged;
  final double width;
  final bool loops;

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
          looping: widget.loops && widget.count > 2,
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
  final VoidCallback? onMain;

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

/// Hour and minute, with AM and PM where the phone uses them.
List<_Column> _clockColumns(
  BuildContext context,
  TimeOfDay time,
  ValueChanged<TimeOfDay> onChanged, {
  double width = 80,
}) {
  final twelveHours = !MediaQuery.alwaysUse24HourFormatOf(context);
  return [
    _Column(
      key: const ValueKey('hour'),
      width: width,
      count: twelveHours ? 12 : 24,
      initial: twelveHours ? time.hour % 12 : time.hour,
      label: (i) => twelveHours ? '${i == 0 ? 12 : i}' : _two(i),
      onChanged: (i) => onChanged(time.replacing(hour: twelveHours ? i + (time.hour >= 12 ? 12 : 0) : i)),
    ),
    _Column(
      key: const ValueKey('minute'),
      width: width,
      count: 60,
      initial: time.minute,
      label: _two,
      onChanged: (i) => onChanged(time.replacing(minute: i)),
    ),
    if (twelveHours)
      _Column(
        key: const ValueKey('half'),
        width: width,
        count: 2,
        initial: time.hour ~/ 12,
        label: (i) => i == 0 ? 'AM' : 'PM',
        onChanged: (i) => onChanged(time.replacing(hour: time.hour % 12 + i * 12)),
      ),
  ];
}

/// "0 min", "1 h 5 min": a length the wheels can make, so no seconds.
String formatMinutes(Duration length) => length.inMinutes < 1 ? '0 min' : formatLength(length);

/// The start that a clock time means: a time later than [now] was yesterday,
/// for a workout that began before midnight.
DateTime startAt(TimeOfDay time, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return today.isAfter(now) ? DateTime(now.year, now.month, now.day - 1, time.hour, time.minute) : today;
}

/// Changes when the workout started. Null when closed.
Future<DateTime?> showStartTimeSheet(BuildContext context, DateTime start) {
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
          final time = formatMinutes(now.difference(picked));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${picked.day != now.day ? 'Started yesterday. ' : ''}Workout time: $time',
                style: AppText.secondary.copyWith(color: context.palette.secondary),
              ),
              const SizedBox(height: 16),
              _Wheels(
                columns: _clockColumns(
                  context,
                  TimeOfDay(hour: hour, minute: minute),
                  (time) => setState(() => (hour, minute) = (time.hour, time.minute)),
                ),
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

/// Changes [value] with wheels, and says what the choice means. Null when
/// closed or not changed, so that seconds no wheel shows are not lost.
Future<T?> _showValueSheet<T extends Object>(
  BuildContext context, {
  required String title,
  required T value,
  required String Function(T) explain,
  required List<_Column> Function(BuildContext, T, ValueChanged<T>) columns,
  bool Function(T)? isAllowed,
}) async {
  var picked = value;
  final saved = await showAppSheet<bool>(
    context,
    title: title,
    children: (_) => [
      StatefulBuilder(
        builder: (sheetContext, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(explain(picked), style: AppText.secondary.copyWith(color: context.palette.secondary)),
            const SizedBox(height: 16),
            _Wheels(columns: columns(context, picked, (v) => setState(() => picked = v))),
            _Buttons(
              other: 'Cancel',
              onOther: () => Navigator.pop(sheetContext),
              main: 'Save',
              onMain: isAllowed?.call(picked) ?? true ? () => Navigator.pop(sheetContext, true) : null,
            ),
          ],
        ),
      ),
    ],
  );
  return saved == true && picked != value ? picked : null;
}

/// The day and time a finished workout started; its [length] stays. Null for
/// sets logged outside a workout, which have none.
Future<DateTime?> showStartDaySheet(BuildContext context, DateTime start, Duration? length) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  // A year back from today, or from the workout when that is earlier.
  final daysBack = 365 + max<int>(0, DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays);
  DateTime dayAt(int i) => DateTime(today.year, today.month, today.day - daysBack + i);
  final startDay = DateTime(start.year, start.month, start.day);
  // By calendar day; a difference in hours would be wrong when clocks change.
  final first = List.generate(daysBack + 1, (i) => i).lastWhere((i) => !dayAt(i).isAfter(startDay), orElse: () => 0);
  return _showValueSheet<DateTime>(
    context,
    title: length == null ? 'Logged at' : 'Workout started at',
    value: start,
    isAllowed: (picked) => !picked.isAfter(now),
    explain: (picked) => picked.isAfter(now)
        ? 'This time is later than now.'
        : length == null
            ? 'The sets move to this day and time.'
            : 'The duration stays ${formatLength(length)}. The end moves too.',
    columns: (context, picked, onChanged) => [
      _Column(
        key: const ValueKey('day'),
        width: 136,
        count: daysBack + 1,
        loops: false,
        initial: first,
        label: (i) => i == daysBack ? 'Today' : DateFormat(daysBack - i < 300 ? 'EEE, MMM d' : 'MMM d, y').format(dayAt(i)),
        onChanged: (i) {
          final day = dayAt(i);
          onChanged(DateTime(day.year, day.month, day.day, picked.hour, picked.minute));
        },
      ),
      ..._clockColumns(
        context,
        TimeOfDay.fromDateTime(picked),
        (t) => onChanged(DateTime(picked.year, picked.month, picked.day, t.hour, t.minute)),
        width: 64,
      ),
    ],
  );
}

/// The end that a clock time means: before or at [start] is the next day.
DateTime endAt(TimeOfDay time, DateTime start) {
  final sameDay = DateTime(start.year, start.month, start.day, time.hour, time.minute);
  return sameDay.isAfter(start)
      ? sameDay
      : DateTime(start.year, start.month, start.day + 1, time.hour, time.minute);
}

/// When a finished workout ended; its [start] stays.
Future<DateTime?> showEndTimeSheet(BuildContext context, DateTime start, DateTime end) => _showValueSheet<DateTime>(
      context,
      title: 'Workout ended at',
      value: end,
      explain: (picked) => '${DateUtils.isSameDay(start, picked) ? '' : 'The next day. '}'
          'Duration: ${formatLength(picked.difference(start))}',
      columns: (context, picked, onChanged) => _clockColumns(
        context,
        TimeOfDay.fromDateTime(picked),
        (t) => onChanged(endAt(t, start)),
      ),
    );

/// How long a finished workout was.
Future<Duration?> showLengthSheet(BuildContext context, Duration length) => _showValueSheet<Duration>(
      context,
      title: 'Workout duration',
      value: length,
      isAllowed: (picked) => picked > Duration.zero,
      explain: (_) => 'The end changes, the start stays.',
      columns: (context, picked, onChanged) => [
        _Column(
          key: const ValueKey('hours'),
          width: 100,
          count: 24,
          initial: picked.inHours % 24,
          label: (i) => '$i h',
          onChanged: (i) => onChanged(Duration(hours: i, minutes: picked.inMinutes % 60)),
        ),
        _Column(
          key: const ValueKey('minutes'),
          width: 100,
          count: 60,
          initial: picked.inMinutes % 60,
          label: (i) => '$i min',
          onChanged: (i) => onChanged(Duration(hours: picked.inHours % 24, minutes: i)),
        ),
      ],
    );
