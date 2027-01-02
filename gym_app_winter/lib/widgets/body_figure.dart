import 'package:flutter/material.dart';
import 'package:gym_app_winter/constants/body_shapes.dart';
import 'package:gym_app_winter/theme/app_palette.dart';

/// The body, front and back, with each muscle in a heat colour.
class BodyFigure extends StatelessWidget {
  const BodyFigure({super.key, required this.levels, required this.semanticLabel, this.height = 246});

  /// Muscle name to step of [AppPalette.heat]; a missing muscle is step 0.
  final Map<String, int> levels;
  final String semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      image: true,
      label: semanticLabel,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size(height * _BodyPainter.width / _BodyPainter.height, height),
              painter: _BodyPainter(levels: levels, heat: p.heat, body: p.raised),
            ),
          ),
        ),
      ),
    );
  }
}

class _BodyPainter extends CustomPainter {
  const _BodyPainter({required this.levels, required this.heat, required this.body});

  /// Two figures side by side, as drawn in the design.
  static const width = 326.0;
  static const height = 264.0;

  final Map<String, int> levels;
  final List<Color> heat;
  final Color body;

  /// The shapes never change, so they are read only once.
  static final _front = _read(bodyFront);
  static final _back = _read(bodyBack);

  static Map<String, Path> _read(Map<String, String> shapes) => shapes.map((name, d) {
        final path = Path();
        for (final shape in d.split('Z')) {
          final points = [
            for (final point in shape.split(RegExp('[ML]')))
              if (point.trim().isNotEmpty)
                switch (point.trim().split(' ')) {
                  [final x, final y] => Offset(double.parse(x), double.parse(y)),
                  _ => throw FormatException('Not a point', point),
                },
          ];
          if (points.isNotEmpty) path.addPolygon(points, true);
        }
        return MapEntry(name, path);
      });

  @override
  void paint(Canvas canvas, Size size) {
    const scale = height / bodyShapeHeight;
    const half = width / 2;
    canvas.scale(size.width / width, size.height / height);
    for (final (i, shapes) in [_front, _back].indexed) {
      canvas.save();
      canvas.translate(i * half + (half - bodyShapeWidth * scale) / 2 + 3 * scale, 3 * scale);
      canvas.scale(scale);
      shapes.forEach((name, path) {
        canvas.drawPath(path, Paint()..color = name == 'none' ? body : heat[levels[name] ?? 0]);
      });
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => old.levels != levels || old.heat != heat || old.body != body;
}
