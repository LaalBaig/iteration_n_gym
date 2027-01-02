import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/services/export_service.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_search_field.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/exercise_list_parts.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:intl/intl.dart';

String _count(int n, String what) => '$n $what${n == 1 ? '' : 's'}';

/// Makes a file of all workouts, or of one exercise, and hands it to the
/// phone's share sheet.
class ExportHistoryScreen extends StatefulWidget {
  const ExportHistoryScreen({super.key});

  @override
  State<ExportHistoryScreen> createState() => _ExportHistoryScreenState();
}

class _ExportHistoryScreenState extends State<ExportHistoryScreen> {
  /// Read once, so that the file holds what the button says.
  List<LogWithWorkoutAndExercise>? _logs;
  Map<String, int> _setsByExercise = const {};
  ExportFormat _format = ExportFormat.csv;
  String? _exercise;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final logs = await DatabaseService().db.watchAllLogsWithWorkoutAndExercise().first;
    final sets = <String, int>{};
    for (final l in logs) {
      sets.update(l.log.exerciseName, (n) => n + 1, ifAbsent: () => 1);
    }
    if (!mounted) return;
    setState(() {
      _logs = logs;
      _setsByExercise = {
        for (final name in sets.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())))
          name: sets[name]!,
      };
    });
  }

  Future<void> _choose() async {
    final chosen = await showAppSheet<String>(
      context,
      title: 'Which exercise?',
      scrolls: false,
      children: (_) => [
        Flexible(child: _ExercisePicker(setsByExercise: _setsByExercise, selected: _exercise)),
      ],
    );
    if (chosen != null && mounted) setState(() => _exercise = chosen);
  }

  Future<void> _export() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await ExportService.export(logs: _logs!, format: _format, exerciseName: _exercise);
    } catch (e) {
      debugPrint('Export failed: $e');
      if (mounted) {
        showAppMessage(
          context,
          'The file could not be made. Try again.',
          bottom: BottomActionBar.heightOf(context) +
              8 +
              (MinimizedWorkoutBar.isShown ? MinimizedWorkoutBar.height + 8 : 0) -
              MediaQuery.viewPaddingOf(context).bottom,
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: WorkoutManager(),
        builder: (context, _) {
          final logs = _logs;
          final hasBar = MinimizedWorkoutBar.isShown;
          final workouts = {for (final l in logs ?? const <LogWithWorkoutAndExercise>[]) l.workout.id}.length;
          final exercise = _exercise;
          return ActionPage(
            onBack: () => context.canPop() ? context.pop() : context.go('/'),
            extraBottom: hasBar ? MinimizedWorkoutBar.height + 8 : 0,
            button: workouts == 0
                ? null
                : AppButton(
                    label: _isBusy
                        ? 'Preparing your file…'
                        : 'Export ${exercise == null ? _count(workouts, 'workout') : _count(_setsByExercise[exercise]!, 'set')}',
                    icon: _isBusy ? null : Icons.ios_share_rounded,
                    kind: hasBar ? AppButtonKind.raised : AppButtonKind.main,
                    expand: true,
                    height: AppSize.mainButton,
                    onTap: _export,
                  ),
            children: [
              Semantics(header: true, child: Text('Export', style: AppText.pageTitle)),
              const SizedBox(height: 4),
              Text(
                'Get your workouts as a file, to keep or to open in another app.',
                style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
              ),
              if (logs != null && workouts == 0) ...[
                const SizedBox(height: AppSize.margin),
                const EmptyCard(title: 'Nothing to export yet', text: 'Your workouts can be exported after the first one.'),
              ] else if (logs != null)
                ..._buildChoices(context, logs, workouts),
            ],
          );
        },
      );

  List<Widget> _buildChoices(BuildContext context, List<LogWithWorkoutAndExercise> logs, int workouts) {
    final exercise = _exercise;
    final since = logs.map((l) => l.workout.startTime).reduce((a, b) => a.isBefore(b) ? a : b);
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: AppSize.section, bottom: 12),
          child: Semantics(header: true, child: Text(text, style: AppText.section)),
        );
    return [
      heading('What to export'),
      AppListCard(
        children: [
          AppChoiceRow(
            title: 'All workouts',
            text: '${_count(workouts, 'workout')} since ${DateFormat('MMMM y').format(since)}',
            isSelected: exercise == null,
            onTap: () => setState(() => _exercise = null),
          ),
          AppChoiceRow(
            title: 'One exercise',
            text: exercise == null ? 'Choose which one' : '$exercise · ${_count(_setsByExercise[exercise]!, 'set')}',
            isSelected: exercise != null,
            onTap: _choose,
          ),
        ],
      ),
      heading('File'),
      AppListCard(
        children: [
          for (final (format, title, text) in [
            (ExportFormat.csv, 'Spreadsheet (CSV)', 'For Excel, Numbers and Google Sheets'),
            (ExportFormat.json, 'Data (JSON)', 'For other apps and your own scripts'),
          ])
            AppChoiceRow(
              title: title,
              text: text,
              isSelected: _format == format,
              onTap: () => setState(() => _format = format),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        '${_format == ExportFormat.csv ? 'One line for each set, with the date, the exercise, weight, reps, time and notes.' : 'Each workout with its exercises, sets and notes.'}'
        ' The app cannot read the file back in.',
        style: AppText.secondary.copyWith(height: 18 / 14, color: context.palette.secondary),
      ),
    ];
  }
}

/// Every exercise that has sets, also deleted ones, by name.
class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.setsByExercise, required this.selected});

  final Map<String, int> setsByExercise;
  final String? selected;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final query = _search.text.trim().toLowerCase();
    final found = [for (final e in widget.setsByExercise.entries) if (e.key.toLowerCase().contains(query)) e];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchField(
          controller: _search,
          onChanged: () => setState(() {}),
          semanticLabel: 'Search your exercises',
          onSheet: true,
        ),
        const SizedBox(height: 8),
        Flexible(
          // Always the same height, or the sheet would jump while you type.
          child: SizedBox(
            height: 468,
            child: found.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSize.section),
                    child: Text(
                      'No exercise of yours has this name.',
                      textAlign: TextAlign.center,
                      style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: found.length,
                    separatorBuilder: (_, _) => Container(height: 1, color: p.raised),
                    itemBuilder: (context, i) {
                      final MapEntry(key: name, value: sets) = found[i];
                      final isSelected = name == widget.selected;
                      return Semantics(
                        selected: isSelected,
                        child: BouncingButton(
                          onTap: () => Navigator.pop(context, name),
                          semanticLabel: '$name, ${_count(sets, 'set')}',
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 52),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(child: Text(name, style: AppText.row)),
                                const SizedBox(width: 8),
                                Text(_count(sets, 'set'), style: AppText.secondary.copyWith(color: p.secondary)),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 20,
                                  child: isSelected ? Icon(Icons.check_rounded, size: 20, color: p.purple) : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
