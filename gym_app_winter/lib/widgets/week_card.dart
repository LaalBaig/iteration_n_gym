import 'package:flutter/material.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/workout_summary.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/pop_in.dart';

/// The seven days of this week, the goal, and what they mean for the streak.
class WeekCard extends StatelessWidget {
  const WeekCard(this.week, {super.key});

  final SummaryWeek week;

  static const _names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final quiet = AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Semantics(header: true, child: Text('This week', style: AppText.section))),
              Text(
                week.days > week.goal ? '${week.days} days' : '${week.days} of ${week.goal} ${week.goal == 1 ? 'day' : 'days'}',
                style: quiet,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (i, name) in _names.indexed)
                Semantics(
                  label: '$name, ${week.trained[i] ? 'trained' : 'not trained'}',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(
                        name[0],
                        style: AppText.label.copyWith(
                          fontWeight: FontWeight.w600,
                          color: i == week.today ? p.text : p.secondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _buildDay(context, i),
                    ],
                  ),
                ),
            ],
          ),
          if (week.streak > 0) ...[
            const SizedBox(height: 16),
            BigNumber('${week.streak}', 'week streak'),
          ],
          if (week.title != null) ...[
            const SizedBox(height: 16),
            Text(week.title!, style: AppText.button),
          ],
          if (week.text != null) ...[
            SizedBox(height: week.streak > 0 || week.title != null ? 4 : 12),
            Text(week.text!, style: quiet),
          ],
        ],
      ),
    );
  }

  Widget _buildDay(BuildContext context, int i) {
    final p = context.palette;
    final size = AppText.scaled(36);
    final trained = week.trained[i];
    final day = Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: trained ? p.purple : p.field,
        shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
      ),
      child: trained ? Icon(Icons.check_rounded, size: 20, color: p.onPurple) : null,
    );
    return trained && i == week.today ? PopIn(delay: const Duration(milliseconds: 300), child: day) : day;
  }
}

/// A number of 56 with a few words beside it.
class BigNumber extends StatelessWidget {
  const BigNumber(this.number, this.label, {super.key});

  final String number;
  final String label;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            text: number,
            style: AppText.largeNumber,
            children: [
              if (label.isNotEmpty)
                TextSpan(text: ' $label', style: AppText.section.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0)),
            ],
          ),
        ),
      );
}
