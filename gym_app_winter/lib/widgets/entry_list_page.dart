import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';

/// A long list about one exercise, drawn as one card. Only the rows on screen
/// are built, so years of sessions stay quick.
class EntryListPage extends StatelessWidget {
  const EntryListPage({
    super.key,
    required this.title,
    required this.exerciseName,
    required this.count,
    required this.empty,
    required this.itemBuilder,
  });

  final String title;
  final String exerciseName;

  /// Null while loading.
  final int? count;
  final String empty;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final count = this.count;
    return Scaffold(
      backgroundColor: p.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(left: 4), child: AppBackButton(onTap: () => context.pop())),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(AppSize.margin, 0, AppSize.margin, AppSize.margin),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(header: true, child: Text(title, style: AppText.pageTitle)),
                          const SizedBox(height: 4),
                          Text(
                            exerciseName,
                            style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      AppSize.margin,
                      0,
                      AppSize.margin,
                      // Clear of the bar of a running workout.
                      MediaQuery.viewPaddingOf(context).bottom + 120,
                    ),
                    sliver: count == null
                        ? const SliverToBoxAdapter()
                        : count == 0
                            ? SliverToBoxAdapter(
                                child: AppCard(
                                  child: Text(empty, style: AppText.secondary.copyWith(color: p.secondary)),
                                ),
                              )
                            : DecoratedSliver(
                                decoration: ShapeDecoration(
                                  color: p.card,
                                  shape: RoundedSuperellipseBorder(
                                    borderRadius: BorderRadius.circular(AppSize.cardRadius),
                                  ),
                                ),
                                sliver: SliverPadding(
                                  padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 8),
                                  sliver: SliverList.separated(
                                    itemCount: count,
                                    itemBuilder: itemBuilder,
                                    separatorBuilder: (context, _) => Container(height: 1, color: p.raised),
                                  ),
                                ),
                              ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
