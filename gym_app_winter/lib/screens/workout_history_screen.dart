import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/workout_history.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/history_calendar.dart';
import 'package:gym_app_winter/widgets/history_row.dart';
import 'package:intl/intl.dart';

/// Every past workout: one card for each month, newest first. A search finds
/// an exercise or a description, a calendar finds a day.
class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({super.key});

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  final _search = TextEditingController();
  late final Stream<List<PastWorkout>> _workouts = DatabaseService().db.watchWorkoutsWithLogs().asyncMap(
        (workouts) async =>
            pastWorkouts(workouts, await DatabaseService().db.watchAllLogsWithWorkoutAndExercise().first),
      );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(PastWorkout workout) {
    FocusScope.of(context).unfocus();
    context.push('/workout/${Uri.encodeComponent(workout.workout.id)}');
  }

  Future<void> _findDay(List<PastWorkout> workouts) async {
    FocusScope.of(context).unfocus();
    final picked = await showAppSheet<PastWorkout>(
      context,
      children: (sheetContext) => [
        HistoryCalendar(workouts: workouts, onOpen: (workout) => Navigator.pop(sheetContext, workout)),
      ],
    );
    if (picked != null && mounted) _open(picked);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<PastWorkout>>(
        stream: _workouts,
        builder: (context, snapshot) {
          final all = snapshot.data;
          final hasAny = all != null && all.isNotEmpty;
          final months = byMonth(searchHistory(all ?? const [], _search.text));
          return Scaffold(
            backgroundColor: context.palette.page,
            body: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          AppBackButton(onTap: () => context.canPop() ? context.pop() : context.go('/')),
                          const Spacer(),
                          if (hasAny)
                            AppIconButton(
                              icon: Icons.calendar_today_outlined,
                              semanticLabel: 'Find a day',
                              onTap: () => _findDay(all),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: CustomScrollView(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSize.margin),
                            sliver: SliverList.list(
                              children: [
                                Semantics(header: true, child: Text('History', style: AppText.pageTitle)),
                                const SizedBox(height: AppSize.margin),
                                if (hasAny) _buildSearch(context),
                              ],
                            ),
                          ),
                          // Nothing until the workouts are known, so the empty
                          // state doesn't flash by.
                          if (all != null && months.isEmpty) _buildNone(context, hasAny: hasAny),
                          for (final (:month, :hits) in months) ..._buildMonth(context, month, hits),
                          // Clear of the bar of a running workout.
                          SliverToBoxAdapter(
                            child: SizedBox(height: MediaQuery.viewPaddingOf(context).bottom + 120),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _buildSearch(BuildContext context) {
    final p = context.palette;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSize.fieldRadius),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.search,
      autocorrect: false,
      cursorColor: p.purple,
      style: AppText.row.copyWith(fontWeight: FontWeight.w400, color: p.text),
      decoration: InputDecoration(
        hint: Semantics(
          label: 'Search exercises or descriptions',
          excludeSemantics: true,
          child: Text('Search', style: AppText.row.copyWith(fontWeight: FontWeight.w400, color: p.secondary)),
        ),
        filled: true,
        fillColor: p.card,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
        border: border,
        prefixIcon: Icon(Icons.search_rounded, size: 22, color: p.secondary),
        prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: AppSize.touch),
        suffixIcon: _search.text.isEmpty
            ? null
            : AppIconButton(
                icon: Icons.close_rounded,
                semanticLabel: 'Clear search',
                color: p.secondary,
                onTap: () => setState(_search.clear),
              ),
        suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: AppSize.touch),
      ),
    );
  }

  Widget _buildNone(BuildContext context, {required bool hasAny}) => SliverPadding(
        padding: EdgeInsets.fromLTRB(AppSize.margin, hasAny ? AppSize.margin : 0, AppSize.margin, 0),
        sliver: SliverToBoxAdapter(
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: AppSize.section),
            child: Column(
              children: [
                Text(hasAny ? 'No workout found' : 'No workouts yet', style: AppText.section),
                const SizedBox(height: 8),
                Text(
                  hasAny ? 'Try another exercise name.' : 'Finish your first workout and it shows up here.',
                  textAlign: TextAlign.center,
                  style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
                ),
              ],
            ),
          ),
        ),
      );

  List<Widget> _buildMonth(BuildContext context, DateTime month, List<HistoryHit> hits) {
    final p = context.palette;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(AppSize.margin * 2, AppSize.section, AppSize.margin * 2, 8),
        sliver: SliverToBoxAdapter(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(DateFormat('MMMM y').format(month), style: AppText.section),
                ),
              ),
              Text(
                hits.length == 1 ? '1 workout' : '${hits.length} workouts',
                style: AppText.secondary.copyWith(color: p.secondary),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSize.margin),
        sliver: DecoratedSliver(
          decoration: ShapeDecoration(
            color: p.card,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.cardRadius)),
          ),
          // Only the rows on screen are built, so years stay quick.
          sliver: SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 4),
            sliver: SliverList.separated(
              itemCount: hits.length,
              separatorBuilder: (context, _) => Container(height: 1, color: p.raised),
              itemBuilder: (context, i) => HistoryRow(hit: hits[i], onTap: () => _open(hits[i].workout)),
            ),
          ),
        ),
      ),
    ];
  }
}
