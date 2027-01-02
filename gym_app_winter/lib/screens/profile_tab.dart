import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/constants/app_info.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/state/appearance.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/display_name.dart';
import 'package:gym_app_winter/state/weekly_goal.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_segments.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:gym_app_winter/widgets/profile_sheets.dart';
import 'package:intl/intl.dart';

/// The user's name and totals, the settings, and their data.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

typedef _Totals = ({int workouts, int sets, int workoutsThisWeek, int daysThisWeek, DateTime? since});

class _ProfileTabState extends State<ProfileTab> {
  final _logs = DatabaseService().db.watchAllLogsWithWorkoutAndExercise();

  static _Totals _count(List<LogWithWorkoutAndExercise> logs, DateTime now) {
    final starts = {for (final l in logs) l.workout.id: l.workout.startTime};
    final monday = weekStart(now);
    return (
      workouts: starts.length,
      sets: logs.length,
      workoutsThisWeek: starts.values.where((t) => weekStart(t) == monday).length,
      daysThisWeek: daysTrainedIn(starts.values, now),
      since: starts.values.fold<DateTime?>(null, (first, t) => first == null || t.isBefore(first) ? t : first),
    );
  }

  Future<void> _clear(_Totals totals) async {
    String count(int n, String one) => '${NumberFormat('#,##0').format(n)} $one${n == 1 ? '' : 's'}';
    final choice = await showAppSheet<String>(
      context,
      title: 'Clear all history?',
      text: 'This deletes ${count(totals.workouts, 'workout')} and ${count(totals.sets, 'set')}, and with them your '
          'records and your streak. You cannot undo this. Your routines and exercises stay.',
      children: (sheetContext) => [
        for (final (label, value, kind) in [
          ('Keep my history', 'keep', AppButtonKind.main),
          ('Export first', 'export', AppButtonKind.raised),
          ('Delete ${count(totals.workouts, 'workout')}', 'delete', AppButtonKind.raised),
        ])
          AppButton(
            label: label,
            kind: kind,
            danger: value == 'delete',
            expand: true,
            height: AppSize.mainButton,
            onTap: () => Navigator.pop(sheetContext, value),
          ),
      ],
    );
    if (!mounted) return;
    if (choice == 'export') context.push('/export_history');
    if (choice != 'delete') return;
    await DatabaseService().db.clearAllHistory();
    if (!mounted) return;
    showAppMessage(
      context,
      'All history cleared',
      bottom: AppSize.margin + (MinimizedWorkoutBar.isShown ? MinimizedWorkoutBar.height + 8 : 0),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<LogWithWorkoutAndExercise>>(
        stream: _logs,
        builder: (context, snapshot) => ListenableBuilder(
          listenable: Listenable.merge(
            [DisplayName.value, Bodyweight.kg, WeeklyGoal.goals, Appearance.mode, WorkoutManager()],
          ),
          builder: (context, _) {
            final now = DateTime.now();
            final logs = snapshot.data;
            return _buildPage(context, logs == null ? null : _count(logs, now), now);
          },
        ),
      );

  Widget _buildPage(BuildContext context, _Totals? totals, DateTime now) {
    final hasHistory = totals != null && totals.workouts > 0;
    final bodyweight = Bodyweight.kg.value;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSize.margin,
        8,
        AppSize.margin,
        MediaQuery.paddingOf(context).bottom +
            AppSize.section +
            (MinimizedWorkoutBar.isShown ? MinimizedWorkoutBar.height + 8 : 0),
      ),
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: AppSize.touch),
          alignment: Alignment.centerLeft,
          child: Semantics(header: true, child: Text('Profile', style: AppText.pageTitle)),
        ),
        const SizedBox(height: AppSize.margin),
        _buildYou(context, totals),
        const SizedBox(height: AppSize.margin),
        AppListCard(
          children: [
            AppValueRow(
              title: 'Weekly goal',
              value: formatDays(WeeklyGoal.goals.value.of(now)),
              onTap: () => showWeeklyGoalSheet(context, daysThisWeek: totals?.daysThisWeek ?? 0),
            ),
            AppValueRow(
              title: 'Body weight',
              value: bodyweight == null ? 'Add' : '${formatWeight(bodyweight)} kg',
              invites: bodyweight == null,
              onTap: () => showBodyweightSheet(context, hasWorkouts: hasHistory),
            ),
            _buildAppearance(context),
          ],
        ),
        if (hasHistory) ...[
          const SizedBox(height: AppSize.margin),
          AppListCard(
            children: [
              AppValueRow(title: 'Export workout history', onTap: () => context.push('/export_history')),
              AppValueRow(title: 'Clear all history', danger: true, onTap: () => _clear(totals)),
            ],
          ),
        ],
        const SizedBox(height: AppSize.margin),
        AppListCard(
          children: [
            AppValueRow(title: 'Credits and licences', onTap: () => showCreditsSheet(context)),
            if (privacyPolicyUrl.isNotEmpty)
              AppValueRow(title: 'Privacy policy', onTap: () => openLink(context, privacyPolicyUrl)),
          ],
        ),
        const SizedBox(height: AppSize.margin),
        Text(
          'Version $appVersion',
          textAlign: TextAlign.center,
          style: AppText.secondary.copyWith(height: 18 / 14, color: context.palette.secondary),
        ),
      ],
    );
  }

  Widget _buildYou(BuildContext context, _Totals? totals) {
    final p = context.palette;
    final name = DisplayName.value.value?.trim() ?? '';
    final since = totals?.since;
    final about = totals == null
        ? ''
        : since == null
            ? 'Your totals show here after your first workout'
            : 'Training since ${DateFormat('MMMM y').format(since)}';
    final secondary = AppText.secondary.copyWith(height: 18 / 14, color: p.secondary);
    final number = NumberFormat('#,##0');
    return AppCard(
      child: Column(
        children: [
          BouncingButton(
            onTap: () => showNameSheet(context),
            semanticLabel: '${name.isEmpty ? 'Add your name' : '$name, change your name'}. $about',
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.raised, shape: BoxShape.circle),
                  child: name.isEmpty
                      ? Icon(Icons.person_outline_rounded, size: 24, color: p.text)
                      : Text(name.characters.first.toUpperCase(), style: AppText.section),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Add your name' : name,
                        style: AppText.section.copyWith(color: name.isEmpty ? p.purple : p.text),
                      ),
                      Text(about, style: secondary),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.edit_outlined, size: 20, color: p.secondary),
              ],
            ),
          ),
          if (since != null) ...[
            const SizedBox(height: AppSize.margin),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, (value, label)) in [
                  (totals!.workouts, totals.workouts == 1 ? 'Workout' : 'Workouts'),
                  (totals.sets, totals.sets == 1 ? 'Set' : 'Sets'),
                  (totals.workoutsThisWeek, 'This week'),
                ].indexed) ...[
                  if (i > 0) const SizedBox(width: AppSize.margin),
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(number.format(value), style: AppText.section),
                          Text(label, style: secondary),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAppearance(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 8),
        child: Row(
          children: [
            Text('Appearance', style: AppText.row),
            const SizedBox(width: 8),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 204),
                  child: AppSegments(
                    semanticLabel: 'Appearance',
                    options: const {ThemeMode.system: 'Auto', ThemeMode.light: 'Light', ThemeMode.dark: 'Dark'},
                    selected: Appearance.mode.value,
                    onChanged: Appearance.set,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
