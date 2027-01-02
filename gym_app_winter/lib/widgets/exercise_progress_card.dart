import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_progress.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart' show StatsPeriod;
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_segments.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;
import 'package:intl/intl.dart';

/// "Progress" on the exercise page: one measure over time, in one sentence and
/// a line with real dates. After one session there is nothing to draw yet.
class ExerciseProgressCard extends StatefulWidget {
  const ExerciseProgressCard({super.key, required this.sessions, required this.variant});

  /// Newest first; only those logged as [variant], so the units never mix.
  final List<ExerciseSession> sessions;
  final LogSetCardVariant variant;

  @override
  State<ExerciseProgressCard> createState() => _ExerciseProgressCardState();
}

class _ExerciseProgressCardState extends State<ExerciseProgressCard> {
  late var _measure = ProgressMeasure.of(widget.variant).first;
  var _period = StatsPeriod.year;

  /// The tapped point; until then the newest.
  int? _picked;

  @override
  void didUpdateWidget(ExerciseProgressCard old) {
    super.didUpdateWidget(old);
    if (old.variant != widget.variant) _measure = ProgressMeasure.of(widget.variant).first;
    if (old.sessions.length != widget.sessions.length) _picked = null;
  }

  Future<void> _chooseMeasure() async {
    final chosen = await showAppSheet<ProgressMeasure>(
      context,
      title: 'Show progress by',
      children: (sheetContext) => [
        for (final measure in ProgressMeasure.of(widget.variant))
          Semantics(
            selected: measure == _measure,
            child: BouncingButton(
              onTap: () => Navigator.pop(sheetContext, measure),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.touch),
                child: Row(
                  children: [
                    Expanded(child: Text(measure.label, style: AppText.row)),
                    if (measure == _measure) Icon(Icons.check_rounded, size: 24, color: context.palette.purple),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _measure = chosen;
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final many = widget.sessions.length > 1;
    final now = DateTime.now();
    final progress = exerciseProgress(widget.sessions, _measure, _period, now);
    final points = progress.points;
    final picked = (_picked ?? points.length - 1).clamp(0, points.isEmpty ? 0 : points.length - 1);
    String describe(int i) => '${formatDay(points[i].date, now)}: ${_measure.format(points[i].value)}';

    final card = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Progress', style: AppText.section)),
          const SizedBox(height: 4),
          Text(
            many ? progress.comparison : 'Log it again to see your progress',
            style: AppText.link.copyWith(color: many && progress.isBetter ? p.purple : p.secondary),
          ),
          if (many) ...[
            const SizedBox(height: 12),
            AppSegments(
              semanticLabel: 'Period',
              options: {for (final period in StatsPeriod.values.skip(1)) period: period.label},
              selected: _period,
              onChanged: (period) => setState(() {
                _period = period;
                _picked = null;
              }),
            ),
            if (points.isNotEmpty) ...[
              const SizedBox(height: AppSize.margin),
              Semantics(
                liveRegion: true,
                child: Text(describe(picked), style: AppText.secondary.copyWith(color: p.secondary)),
              ),
              const SizedBox(height: 8),
              _Chart(
                progress: progress,
                now: now,
                picked: picked,
                marksBest: _measure.isBestSet,
                format: _measure.format,
                describe: describe,
                onPicked: (i) => setState(() => _picked = i),
              ),
            ],
          ],
        ],
      ),
    );
    if (!many || ProgressMeasure.of(widget.variant).length < 2) return card;
    return Stack(
      children: [
        card,
        // Over the card, so that all of its 44 points react.
        Positioned(
          top: 7,
          right: AppSize.margin,
          child: AppTextLink(
            label: _measure.label,
            icon: Icons.keyboard_arrow_down_rounded,
            semanticLabel: 'Measure: ${_measure.label}, change',
            onTap: _chooseMeasure,
          ),
        ),
      ],
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({
    required this.progress,
    required this.now,
    required this.picked,
    required this.marksBest,
    required this.format,
    required this.describe,
    required this.onPicked,
  });

  static const _height = 114.0;

  final ExerciseProgress progress;
  final DateTime now;
  final int picked;
  final bool marksBest;
  final String Function(double) format;
  final String Function(int) describe;
  final ValueChanged<int> onPicked;

  /// Where each point is, in a drawing [width] wide.
  List<Offset> _positions(double width) {
    const inset = 6.0;
    final start = progress.from.millisecondsSinceEpoch;
    final span = now.millisecondsSinceEpoch - start;
    final low = progress.lowest;
    final range = progress.highest - low;
    return [
      for (final point in progress.points)
        Offset(
          inset +
              (width - 2 * inset) *
                  (span <= 0 ? 1.0 : ((point.date.millisecondsSinceEpoch - start) / span).clamp(0.0, 1.0)),
          range == 0
              ? _height / 2
              : _ChartPainter.bottom - (_ChartPainter.bottom - _ChartPainter.top) * (point.value - low) / range,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final label = AppText.label.copyWith(fontWeight: FontWeight.w400, color: p.secondary);
    final isFlat = progress.highest == progress.lowest;
    final from = progress.from;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final positions = _positions(box.maxWidth);
                  void pick(double x) {
                    var nearest = 0;
                    for (final (i, at) in positions.indexed) {
                      if ((at.dx - x).abs() <= (positions[nearest].dx - x).abs()) nearest = i;
                    }
                    if (nearest == picked) return;
                    HapticFeedback.selectionClick();
                    onPicked(nearest);
                  }

                  return Semantics(
                    label: 'Chart',
                    value: describe(picked),
                    increasedValue: picked < positions.length - 1 ? describe(picked + 1) : null,
                    decreasedValue: picked > 0 ? describe(picked - 1) : null,
                    onIncrease: picked < positions.length - 1 ? () => onPicked(picked + 1) : null,
                    onDecrease: picked > 0 ? () => onPicked(picked - 1) : null,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTapDown: (d) => pick(d.localPosition.dx),
                      onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
                      child: CustomPaint(
                        size: const Size(double.infinity, _height),
                        painter: _ChartPainter(
                          positions: positions,
                          picked: picked,
                          best: marksBest ? progress.best : -1,
                          palette: p,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            ExcludeSemantics(
              child: SizedBox(
                height: _height,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: isFlat ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
                  children: [
                    Text(format(progress.highest), style: label),
                    if (!isFlat) Text(format(progress.lowest), style: label),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Row(
            children: [
              Text(DateFormat(now.difference(from).inDays < 300 ? 'MMM d' : 'MMM d, y').format(from), style: label),
              const Spacer(),
              Text('Today', style: label),
              // Under the line, not under the numbers at its right.
              Opacity(opacity: 0, child: Padding(padding: const EdgeInsets.only(left: 8), child: Text(format(progress.highest), style: label))),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({required this.positions, required this.picked, required this.best, required this.palette});

  static const top = 10.0;
  static const bottom = 104.0;

  final List<Offset> positions;
  final int picked;
  final int best;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = palette.raised
      ..strokeWidth = 1;
    for (final y in [top, bottom]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    canvas.drawPath(
      Path()..addPolygon(positions, false),
      Paint()
        ..color = palette.purple
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    void dot(int i, double radius, Color color) {
      canvas.drawCircle(positions[i], radius + 1, Paint()..color = palette.card);
      canvas.drawCircle(positions[i], radius, Paint()..color = color);
    }

    if (best >= 0) dot(best, 4, palette.gold);
    dot(picked, 5, picked == best ? palette.gold : palette.purple);
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
