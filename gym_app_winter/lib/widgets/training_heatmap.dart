import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';

/// The last 9 weeks, a column for each, Monday at the top. Stronger colour
/// means more sets that day. Today has an outline until something is logged.
class TrainingHeatmap extends StatelessWidget {
  const TrainingHeatmap({super.key, required this.setsByDay, required this.now});

  final Map<DateTime, int> setsByDay;
  final DateTime now;

  static const weeks = 9;
  static const _square = 12.0;
  static const _pitch = 15.0;
  static const size = Size((weeks - 1) * _pitch + _square, 6 * _pitch + _square);

  static int level(int sets) => sets <= 0 ? 0 : sets < 8 ? 1 : sets < 16 ? 2 : 3;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Days trained in the last $weeks weeks. Stronger colour means more sets.',
        child: CustomPaint(
          size: Size(AppText.scaled(size.width), AppText.scaled(size.height)),
          painter: _HeatmapPainter(setsByDay, dayOf(now), context.palette),
        ),
      );
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter(this.setsByDay, this.today, this.palette);

  final Map<DateTime, int> setsByDay;
  final DateTime today;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / TrainingHeatmap.size.width);
    final first = weekStart(today, -(TrainingHeatmap.weeks - 1));
    for (var i = 0; i < TrainingHeatmap.weeks * 7; i++) {
      final day = DateTime(first.year, first.month, first.day + i);
      if (day.isAfter(today)) break;
      final level = TrainingHeatmap.level(setsByDay[day] ?? 0);
      final rect = Rect.fromLTWH(
        (i ~/ 7) * TrainingHeatmap._pitch,
        (i % 7) * TrainingHeatmap._pitch,
        TrainingHeatmap._square,
        TrainingHeatmap._square,
      );
      if (day == today && level == 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(0.75), const Radius.circular(3.25)),
          Paint()
            ..color = palette.text
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)), Paint()..color = palette.heat[level]);
      }
    }
  }

  @override
  bool shouldRepaint(_HeatmapPainter old) =>
      old.setsByDay != setsByDay || old.today != today || old.palette != palette;
}
