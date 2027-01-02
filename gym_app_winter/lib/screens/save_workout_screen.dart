import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/discard_workout_dialog.dart';
import 'package:gym_app_winter/widgets/workout_parts.dart';

/// The last look before a workout is saved: what counts, when it was, and a
/// description.
class SaveWorkoutScreen extends StatefulWidget {
  const SaveWorkoutScreen({super.key});

  @override
  State<SaveWorkoutScreen> createState() => _SaveWorkoutScreenState();
}

class _SaveWorkoutScreenState extends State<SaveWorkoutScreen> {
  final _manager = WorkoutManager();
  final _description = TextEditingController();

  // The end is the moment this page opened. Changing the start moves the whole
  // workout; changing the end or the duration changes how long it was.
  late DateTime _end = DateTime.now();
  late DateTime _start = _manager.startTime ?? _end;

  // Read once: saving empties the workout while this page still shows.
  late final int _sets = _manager.completedSetsCount;
  late final double _volume = _manager.totalVolume;
  late final int _open = _manager.openSetsCount;
  late final int _unticked = _manager.untickedSetsCount;
  bool _saving = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final description = _description.text.trim();
    try {
      final id = await _manager.finishWorkout(
        exerciseOrder: [for (final e in _manager.activeExercises) e.name],
        customStartTime: _start,
        customEndTime: _end,
        description: description.isEmpty ? null : description,
      );
      if (mounted) context.pushReplacement('/workout_summary/$id');
    } catch (e) {
      debugPrint('Saving the workout failed: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      showAppMessage(
        context,
        'The workout could not be saved. Try again.',
        bottom: BottomActionBar.heightOf(context) + 8,
      );
    }
  }

  Future<void> _discard() async {
    FocusScope.of(context).unfocus();
    if (await showDiscardWorkoutDialog(context) != true) return;
    await _manager.discardWorkout();
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: ActionPage(
      onBack: _saving ? null : () => context.pop(),
      button: AppButton(
        label: 'Save workout',
        kind: AppButtonKind.main,
        expand: true,
        height: AppSize.mainButton,
        onTap: _saving ? null : _save,
      ),
      children: [
        Semantics(header: true, child: Text('Save workout', style: AppText.pageTitle)),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _Total(number: '$_sets', label: _sets == 1 ? 'Set' : 'Sets')),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _volume > 0
                        ? _Total(number: formatStatNumber(_volume), label: 'kg volume')
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              if (_open > 0) ...[
                const SizedBox(height: 12),
                _Explanation(_open == 1
                    ? '1 set is not done. It will not be saved.'
                    : '$_open sets are not done. They will not be saved.'),
              ],
              if (_unticked > 0) ...[
                SizedBox(height: _open > 0 ? 4 : 12),
                _Explanation('${_unticked == 1 ? '1 set without a tick is' : '$_unticked sets without a tick are'}'
                    ' saved, because you typed the numbers.'),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        WorkoutTimeCard(
          start: _start,
          end: _end,
          onChanged: (start, end) => setState(() {
            _start = start;
            _end = end;
          }),
        ),
        const SizedBox(height: 16),
        WorkoutDescriptionCard(controller: _description),
        const SizedBox(height: 16),
        Center(
          child: AppButton(
            label: 'Discard workout',
            kind: AppButtonKind.plain,
            danger: true,
            onTap: _saving ? null : _discard,
          ),
        ),
      ],
    ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.number, required this.label});

  final String number;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(number, style: AppText.pageTitle)),
          Text(label, style: AppText.secondary.copyWith(height: 18 / 14, color: context.palette.secondary)),
        ],
      );
}

class _Explanation extends StatelessWidget {
  const _Explanation(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
      );
}
