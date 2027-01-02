import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/workout_history.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/entry_row.dart';
import 'package:gym_app_winter/widgets/history_row.dart';
import 'package:intl/intl.dart';

/// "Find a day": one month at a time, from the first workout to this month.
/// It opens on the month of the latest workout. A day with more workouts lists
/// them below.
class HistoryCalendar extends StatefulWidget {
  const HistoryCalendar({super.key, required this.workouts, required this.onOpen});

  /// Newest first, and not empty.
  final List<PastWorkout> workouts;
  final ValueChanged<PastWorkout> onOpen;

  @override
  State<HistoryCalendar> createState() => _HistoryCalendarState();
}

class _HistoryCalendarState extends State<HistoryCalendar> {
  late final _days = byDay(widget.workouts);
  final _today = DateUtils.dateOnly(DateTime.now());

  late DateTime _month = _monthOf(widget.workouts.first.start);
  late final _first = _monthOf(widget.workouts.last.start);
  late final _last = _month.isAfter(_monthOf(_today)) ? _month : _monthOf(_today);

  /// The day whose workouts are listed.
  DateTime? _listed;

  static DateTime _monthOf(DateTime day) => DateTime(day.year, day.month);

  void _go(int months) => setState(() {
        _month = DateTime(_month.year, _month.month + months);
        _listed = null;
      });

  void _tapDay(DateTime day) {
    final workouts = _days[day]!;
    if (workouts.length == 1) {
      widget.onOpen(workouts.single);
    } else {
      setState(() => _listed = _listed == day ? null : day);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final count = [
      for (final MapEntry(:key, :value) in _days.entries)
        if (_monthOf(key) == _month) value.length,
    ].fold(0, (a, b) => a + b);
    final listed = _days[_listed];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Text(DateFormat('MMMM y').format(_month), style: AppText.section),
              ),
            ),
            for (final (icon, label, step, isOpen) in [
              (Icons.chevron_left_rounded, 'Month before', -1, _month.isAfter(_first)),
              (Icons.chevron_right_rounded, 'Month after', 1, _month.isBefore(_last)),
            ])
              AppIconButton(icon: icon, semanticLabel: label, onTap: isOpen ? () => _go(step) : null),
          ],
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final letter in 'MTWTFSS'.split(''))
                Expanded(
                  child: Text(
                    letter,
                    textAlign: TextAlign.center,
                    style: AppText.label.copyWith(fontWeight: FontWeight.w600, color: p.secondary),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Always six weeks, so the arrows stay under the thumb.
        for (var week = 0; week < 6; week++)
          SizedBox(
            height: AppSize.touch,
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _buildDay(
                      context,
                      DateTime(_month.year, _month.month, 2 - _month.weekday + week * 7 + i),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        if (listed != null)
          EntryRows(
            rows: [for (final w in listed) HistoryRow(hit: (workout: w, exercises: const []), onTap: () => widget.onOpen(w))],
          )
        else
          Text(
            switch (count) {
              0 => 'No workouts in this month.',
              1 => '1 workout. Tap the day to open it.',
              _ => '$count workouts. Tap a day to open it.',
            },
            style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
          ),
      ],
    );
  }

  Widget _buildDay(BuildContext context, DateTime day) {
    if (day.month != _month.month) return const SizedBox();
    final p = context.palette;
    final workouts = _days[day]?.length ?? 0;
    final isToday = day == _today;
    final size = AppText.scaled(36);
    final label = '${DateFormat('MMMM d').format(day)}${isToday ? ', today' : ''}, ${switch (workouts) {
      0 => 'no workout',
      1 => 'open workout',
      _ => '$workouts workouts, show them',
    }}';
    final child = Center(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: workouts > 0 ? p.purple : (isToday ? p.raised : null),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(AppSize.fieldRadius),
            side: day == _listed ? BorderSide(color: p.text, width: 2) : BorderSide.none,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${day.day}',
            style: AppText.link.copyWith(
              fontWeight: workouts > 0 || isToday ? FontWeight.w700 : FontWeight.w500,
              color: workouts > 0 ? p.onPurple : (isToday ? p.text : p.secondary),
            ),
          ),
        ),
      ),
    );
    // Not a disabled button: that would be too dim to read.
    return workouts == 0
        ? Semantics(label: label, excludeSemantics: true, child: child)
        : BouncingButton(onTap: () => _tapDay(day), semanticLabel: label, child: child);
  }
}
