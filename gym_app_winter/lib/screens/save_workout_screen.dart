import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/discard_workout_dialog.dart';
import 'package:gym_app_winter/widgets/wheel_sheets.dart';
import 'package:intl/intl.dart';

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

  Future<void> _editStart() async {
    FocusScope.of(context).unfocus();
    final length = _end.difference(_start);
    final start = await showStartDaySheet(context, _start, length);
    if (start == null || !mounted) return;
    setState(() {
      _start = start;
      _end = start.add(length);
    });
  }

  Future<void> _editEnd() async {
    FocusScope.of(context).unfocus();
    final end = await showEndTimeSheet(context, _start, _end);
    if (end != null && mounted) setState(() => _end = end);
  }

  Future<void> _editLength() async {
    FocusScope.of(context).unfocus();
    final length = await showLengthSheet(context, _end.difference(_start));
    if (length != null && mounted) setState(() => _end = _start.add(length));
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

  String _clock(DateTime t) => TimeOfDay.fromDateTime(t).format(context);
  String _dayAndClock(DateTime t) => '${DateFormat('EEE, MMM d').format(t)}, ${_clock(t)}';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
        AppListCard(
          children: [
            _TimeRow(label: 'Start', value: _dayAndClock(_start), onTap: _editStart),
            _TimeRow(
              label: 'End',
              value: DateUtils.isSameDay(_start, _end) ? _clock(_end) : _dayAndClock(_end),
              onTap: _editEnd,
            ),
            _TimeRow(label: 'Duration', value: formatLength(_end.difference(_start)), onTap: _editLength),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text('Description', style: AppText.section)),
              const SizedBox(height: 8),
              TextField(
                controller: _description,
                minLines: 4,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: p.purple,
                style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.text),
                decoration: InputDecoration(
                  hintText: 'How did your workout go?',
                  hintStyle: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
                  filled: true,
                  fillColor: p.field,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSize.fieldRadius),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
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

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return BouncingButton(
      onTap: onTap,
      semanticLabel: '$label $value, edit',
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 8),
        child: Row(
          children: [
            Text(label, style: AppText.row.copyWith(fontWeight: FontWeight.w400)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 20, color: p.secondary),
          ],
        ),
      ),
    );
  }
}
