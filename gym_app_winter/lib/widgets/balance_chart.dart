import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';

/// The balance view: a radar with one corner for each body region. The
/// region with the most sets reaches the edge.
class BalanceChart extends StatelessWidget {
  const BalanceChart({super.key, required this.setsByRegion});

  final Map<String, double> setsByRegion;

  /// Clockwise from the top.
  static const order = ['Chest', 'Shoulders', 'Arms', 'Core', 'Legs', 'Back'];
  static const _radius = 84.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scaler = MediaQuery.textScalerOf(context);
    final labels = [
      for (final (i, region) in order.indexed)
        TextPainter(
          textAlign: switch (i) { 0 || 3 => TextAlign.center, 1 || 2 => TextAlign.left, _ => TextAlign.right },
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          text: TextSpan(
            style: AppText.link.copyWith(color: p.text),
            children: [
              TextSpan(text: region),
              TextSpan(
                text: '\n${formatSets(setsByRegion[region] ?? 0)}',
                style: AppText.secondary.copyWith(color: p.secondary),
              ),
            ],
          ),
        )..layout(),
    ];
    // The circle stays one size and the labels get the room they need; on a
    // narrow phone or with large text the whole drawing is made smaller.
    final side = labels.map((l) => l.width).reduce(math.max);
    final size = Size(
      2 * (_radius * math.sin(math.pi / 3) + 8 + side),
      2 * (_radius + 6 + labels.first.height),
    );
    return Semantics(
      image: true,
      label: 'Balance. ${[for (final r in order) '$r: ${formatSets(setsByRegion[r] ?? 0)}'].join(', ')}',
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: CustomPaint(
            size: size,
            painter: _RadarPainter(
              values: [for (final r in order) setsByRegion[r] ?? 0],
              labels: labels,
              line: p.line,
              fill: p.purple,
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({required this.values, required this.labels, required this.line, required this.fill});

  final List<double> values;
  final List<TextPainter> labels;
  final Color line;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const r = BalanceChart._radius;
    final centre = size.center(Offset.zero);
    Offset at(int i, double d) => centre + Offset(math.sin(i * math.pi / 3), -math.cos(i * math.pi / 3)) * d;
    final thin = Paint()
      ..color = line
      ..style = PaintingStyle.stroke;
    for (final part in [1 / 3, 2 / 3, 1.0]) {
      canvas.drawPath(Path()..addPolygon([for (var i = 0; i < 6; i++) at(i, r * part)], true), thin);
    }
    for (var i = 0; i < 6; i++) {
      canvas.drawLine(centre, at(i, r), thin);
    }

    final most = values.reduce(math.max);
    if (most > 0) {
      final shape = Path()..addPolygon([for (var i = 0; i < 6; i++) at(i, r * values[i] / most)], true);
      canvas.drawPath(shape, Paint()..color = fill.withValues(alpha: 0.28));
      canvas.drawPath(
        shape,
        Paint()
          ..color = fill
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (final (i, label) in labels.indexed) {
      final corner = at(i, r);
      label.paint(
        canvas,
        switch (i) {
          0 => corner - Offset(label.width / 2, label.height + 6),
          3 => corner + Offset(-label.width / 2, 6),
          1 || 2 => corner + Offset(8, -label.height / 2),
          _ => corner - Offset(label.width + 8, label.height / 2),
        },
      );
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => true;
}
