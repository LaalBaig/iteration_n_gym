import 'package:flutter/material.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_choices.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';

/// "All muscles ⌄": shows one muscle group of [exercises], or all with null.
class MuscleGroupFilter extends StatelessWidget {
  const MuscleGroupFilter({super.key, required this.exercises, required this.group, required this.onChanged});

  final List<CatalogExercise> exercises;
  final String? group;
  final ValueChanged<String?> onChanged;

  Future<void> _choose(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final groups = groupExercises(exercises);
    final choice = await showAppSheet<String>(
      context,
      title: 'Show',
      children: (sheetContext) => [
        Column(
          children: [
            for (final (name, count) in [
              ('', exercises.length),
              for (final MapEntry(:key, :value) in groups.entries) (key, value.length),
            ])
              _GroupRow(
                name: name.isEmpty ? 'All muscles' : name,
                count: count,
                isSelected: name == (group ?? ''),
                onTap: () => Navigator.pop(sheetContext, name),
              ),
          ],
        ),
      ],
    );
    if (choice != null && context.mounted) onChanged(choice.isEmpty ? null : choice);
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: AppTextLink(
          label: group ?? 'All muscles',
          icon: Icons.keyboard_arrow_down_rounded,
          semanticLabel: 'Show: ${group ?? 'All muscles'}',
          onTap: () => _choose(context),
        ),
      );
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.name, required this.count, required this.isSelected, required this.onTap});

  final String name;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      selected: isSelected,
      child: BouncingButton(
        onTap: onTap,
        semanticLabel: '$name, $count ${count == 1 ? 'exercise' : 'exercises'}',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(child: Text(name, style: AppText.row)),
              Text('$count', style: AppText.secondary.copyWith(color: p.secondary)),
              const SizedBox(width: 8),
              SizedBox(width: 20, child: isSelected ? Icon(Icons.check_rounded, size: 20, color: p.purple) : null),
            ],
          ),
        ),
      ),
    );
  }
}

/// A heading and its rows in one card. A sliver, so that a long list only
/// builds the rows on the screen.
class SliverCardSection extends StatelessWidget {
  const SliverCardSection({super.key, required this.title, required this.itemCount, required this.itemBuilder});

  final String title;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSize.margin, AppSize.margin, AppSize.margin, 12),
          sliver: SliverToBoxAdapter(child: Semantics(header: true, child: Text(title, style: AppText.section))),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSize.margin),
          sliver: DecoratedSliver(
            decoration: ShapeDecoration(
              color: p.card,
              shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.cardRadius)),
            ),
            sliver: SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 4),
              sliver: SliverList.separated(
                itemCount: itemCount,
                separatorBuilder: (context, _) => Container(height: 1, color: p.raised),
                itemBuilder: itemBuilder,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Says why there is nothing, with what to do about it.
class EmptyCard extends StatelessWidget {
  const EmptyCard({super.key, required this.title, required this.text, this.buttons = const []});

  final String title;
  final String text;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.fromLTRB(
          AppSize.margin,
          AppSize.section,
          AppSize.margin,
          buttons.isEmpty ? AppSize.section : AppSize.margin,
        ),
        child: Column(
          children: [
            SizedBox(width: double.infinity, child: Text(title, textAlign: TextAlign.center, style: AppText.section)),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
            ),
            const SizedBox(height: 8),
            for (final button in buttons) ...[const SizedBox(height: 8), button],
          ],
        ),
      );
}
