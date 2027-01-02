import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_segments.dart';
import 'package:gym_app_winter/widgets/balance_chart.dart';
import 'package:gym_app_winter/widgets/body_figure.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

enum _View { body, balance, time }

/// The second Stats card: sets per muscle, on the body, as a balance of body
/// regions, or over time. All count sets, so lifting and cardio compare.
class StatsMusclesCard extends StatefulWidget {
  const StatsMusclesCard({
    super.key,
    required this.period,
    required this.muscles,
    required this.regions,
    required this.buckets,
    required this.overTime,
  });

  final StatsPeriod period;

  /// Sets per muscle, most first (see [setsByMuscle]).
  final List<MapEntry<String, double>> muscles;

  /// See [setsByRegion].
  final Map<String, double> regions;
  final PeriodBuckets buckets;

  /// See [muscleHeatmap].
  final ({List<String> rows, List<List<double>> cells}) overTime;

  @override
  State<StatsMusclesCard> createState() => _StatsMusclesCardState();
}

class _StatsMusclesCardState extends State<StatsMusclesCard> {
  static const _few = 5;

  var _view = _View.body;
  var _showAll = false;
  (String muscle, int column)? _cell;

  @override
  void didUpdateWidget(StatsMusclesCard old) {
    super.didUpdateWidget(old);
    // The chosen view stays; what was opened in it belongs to the old period.
    if (old.period != widget.period) {
      _showAll = false;
      _cell = null;
    }
  }

  @override
  Widget build(BuildContext context) => AppCard(
        // "Show all" has its own space around it.
        padding: EdgeInsets.fromLTRB(
          AppSize.margin,
          AppSize.margin,
          AppSize.margin,
          _view == _View.body && widget.muscles.length > _few ? 4 : AppSize.margin,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text('Muscles', style: AppText.section)),
            const SizedBox(height: 12),
            AppSegments(
              semanticLabel: 'Muscle view',
              options: const {_View.body: 'Body', _View.balance: 'Balance', _View.time: 'Over time'},
              selected: _view,
              onChanged: (v) => setState(() => _view = v),
            ),
            const SizedBox(height: AppSize.margin),
            ...switch (_view) {
              _View.body => _buildBody(context),
              _View.balance => [BalanceChart(setsByRegion: widget.regions)],
              _View.time => _buildOverTime(context),
            },
          ],
        ),
      );

  List<Widget> _buildBody(BuildContext context) {
    final p = context.palette;
    final all = widget.muscles.fold(0.0, (sum, m) => sum + m.value);
    final scaler = MediaQuery.textScalerOf(context);
    double wide(double w) => scaler.scale(AppText.scaled(w));
    return [
      BodyFigure(
        levels: bodyLevels(Map.fromEntries(widget.muscles)),
        semanticLabel: 'Body, front and back. Stronger colour means more sets. The list below has the numbers.',
      ),
      const SizedBox(height: 8),
      const _Legend(),
      const SizedBox(height: AppSize.margin),
      for (final m in _showAll ? widget.muscles : widget.muscles.take(_few))
        MergeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Row(
              children: [
                SizedBox(width: wide(92), child: Text(m.key, style: AppText.link)),
                const SizedBox(width: 8),
                Expanded(child: StatBar(part: m.value / widget.muscles.first.value)),
                const SizedBox(width: 8),
                SizedBox(
                  width: wide(72),
                  child: Text(
                    formatSets(m.value),
                    textAlign: TextAlign.right,
                    style: AppText.secondary.copyWith(color: p.secondary),
                  ),
                ),
                SizedBox(
                  width: wide(44),
                  child: Text(
                    '${(100 * m.value / all).round()}%',
                    textAlign: TextAlign.right,
                    style: AppText.secondary.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      if (widget.muscles.length > _few)
        Align(
          alignment: Alignment.centerLeft,
          child: BouncingButton(
            onTap: () => setState(() => _showAll = !_showAll),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touch),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  _showAll ? 'Show fewer' : 'Show all ${widget.muscles.length} muscles',
                  style: AppText.link.copyWith(color: p.purple),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _buildOverTime(BuildContext context) {
    final p = context.palette;
    final rows = widget.overTime.rows;
    final cells = widget.overTime.cells;
    final most = cells.expand((c) => c).fold(0.0, (a, b) => a > b ? a : b);
    final nameWidth = MediaQuery.textScalerOf(context).scale(AppText.scaled(90));
    String describe(int r, int c) => '${rows[r]}, ${widget.buckets.names[c]}: ${formatSets(cells[r][c])}';
    final (muscle, column) = _cell ?? ('', 0);
    final picked = rows.indexOf(muscle);
    return [
      Semantics(
        liveRegion: true,
        child: Text(
          picked < 0 ? 'Tap a square to see its sets' : describe(picked, column),
          style: AppText.secondary.copyWith(color: p.secondary),
        ),
      ),
      const SizedBox(height: 8),
      ExcludeSemantics(
        child: Row(
          children: [
            SizedBox(width: nameWidth + 2),
            for (final label in widget.buckets.labels)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: AppText.label.copyWith(color: p.secondary)),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 2),
      for (final (r, name) in rows.indexed)
        Row(
          children: [
            SizedBox(
              width: nameWidth,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.secondary.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 2),
            for (var c = 0; c < widget.buckets.length; c++)
              Expanded(
                child: Semantics(
                  button: true,
                  label: describe(r, c),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _cell = (name, c));
                    },
                    child: Container(
                      height: 24,
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: p.heat[setsLevel(cells[r][c], most)],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      foregroundDecoration: r == picked && c == column
                          ? BoxDecoration(
                              border: Border.all(color: p.text, width: 2, strokeAlign: BorderSide.strokeAlignOutside),
                              borderRadius: BorderRadius.circular(4),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      const SizedBox(height: 12),
      const _Legend(),
    ];
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = AppText.label.copyWith(fontWeight: FontWeight.w400, color: p.secondary);
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Fewer sets', style: style),
          const SizedBox(width: 6),
          for (final color in p.heat)
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
            ),
          const SizedBox(width: 6),
          Text('More', style: style),
        ],
      ),
    );
  }
}

/// A thin bar filled for [part] (0 to 1) of its width.
class StatBar extends StatelessWidget {
  const StatBar({super.key, required this.part});

  final double part;

  @override
  Widget build(BuildContext context) => Container(
        height: 6,
        alignment: Alignment.centerLeft,
        decoration: ShapeDecoration(color: context.palette.field, shape: const StadiumBorder()),
        child: FractionallySizedBox(
          widthFactor: part.clamp(0, 1),
          heightFactor: 1,
          child: DecoratedBox(
            decoration: ShapeDecoration(color: context.palette.purple, shape: const StadiumBorder()),
          ),
        ),
      );
}
