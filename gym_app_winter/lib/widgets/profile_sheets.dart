import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app_winter/constants/app_info.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/display_name.dart';
import 'package:gym_app_winter/state/weekly_goal.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_name_field.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// "1 day", "3 days".
String formatDays(int days) => days == 1 ? '1 day' : '$days days';

AppButton _saveButton(VoidCallback onTap) => AppButton(
      label: 'Save',
      kind: AppButtonKind.main,
      expand: true,
      height: AppSize.mainButton,
      onTap: onTap,
    );

Future<void> showNameSheet(BuildContext context) =>
    showAppSheet<void>(context, title: 'Your name', children: (_) => const [_NameForm()]);

Future<void> showBodyweightSheet(BuildContext context, {required bool hasWorkouts}) => showAppSheet<void>(
      context,
      title: 'Body weight',
      text: 'Used for the volume of pull-ups, dips and the like. ${Bodyweight.kg.value != null ? 'A new weight is for new workouts; past workouts keep theirs.' : hasWorkouts ? 'Your past workouts get this first weight too.' : 'You can skip it.'}',
      children: (_) => const [_BodyweightForm()],
    );

/// [daysThisWeek] are the days already trained in this week.
Future<void> showWeeklyGoalSheet(BuildContext context, {required int daysThisWeek}) => showAppSheet<void>(
      context,
      title: 'Weekly goal',
      text: 'A week counts for your streak when you train on this many days.',
      children: (_) => [_GoalForm(daysThisWeek: daysThisWeek)],
    );

/// Opens a web page outside the app. If that fails, [sheet] is closed, as the
/// message would lie behind it.
Future<void> openLink(BuildContext context, String url, {BuildContext? sheet}) async {
  var opened = false;
  try {
    opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Opening $url failed: $e');
  }
  if (opened) return;
  if (sheet != null && sheet.mounted) Navigator.pop(sheet);
  if (context.mounted) showAppMessage(context, 'The page could not be opened');
}

Future<void> showCreditsSheet(BuildContext context) => showAppSheet<void>(
      context,
      title: 'Credits and licences',
      text: bodyPictureCredit,
      children: (sheetContext) => [
        Column(
          children: [
            for (final (i, (title, onTap)) in [
              ('Original picture', () => openLink(context, bodyPictureUrl, sheet: sheetContext)),
              ('Licence CC BY 4.0', () => openLink(context, bodyPictureLicenceUrl, sheet: sheetContext)),
              (
                'Software licences',
                () => showLicensePage(
                      context: context,
                      applicationName: 'Fitness Tracker',
                      applicationVersion: 'Version $appVersion',
                    ),
              ),
            ].indexed) ...[
              if (i > 0) Container(height: 1, color: sheetContext.palette.raised),
              AppValueRow(title: title, padding: 0, onTap: onTap),
            ],
          ],
        ),
        AppButton(
          label: 'Done',
          kind: AppButtonKind.main,
          expand: true,
          height: AppSize.mainButton,
          onTap: () => Navigator.pop(sheetContext),
        ),
      ],
    );

class _NameForm extends StatefulWidget {
  const _NameForm();

  @override
  State<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<_NameForm> {
  late final _name = TextEditingController(text: DisplayName.value.value);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.requestFocus();
  }

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await DisplayName.set(_name.text.trim());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          AppNameField(
            controller: _name,
            focusNode: _focus,
            hint: 'Name',
            capitalization: TextCapitalization.words,
            maxLength: 30,
            onSheet: true,
          ),
          const SizedBox(height: AppSize.section),
          _saveButton(_save),
        ],
      );
}

class _BodyweightForm extends StatefulWidget {
  const _BodyweightForm();

  @override
  State<_BodyweightForm> createState() => _BodyweightFormState();
}

class _BodyweightFormState extends State<_BodyweightForm> {
  final _isNew = Bodyweight.kg.value == null;
  late final _kg = TextEditingController(text: _isNew ? '' : formatWeight(Bodyweight.kg.value!));
  String? _error;

  @override
  void dispose() {
    _kg.dispose();
    super.dispose();
  }

  void _step(double by) {
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _kg.text = formatWeight(((parseBodyweight(_kg.text) ?? 0) + by).clamp(1, 999));
    });
  }

  Future<void> _save() async {
    final kg = parseBodyweight(_kg.text);
    // Empty is an answer too: none.
    if (kg == null && _kg.text.trim().isNotEmpty) return setState(() => _error = 'Type a weight above 0.');
    await _set(kg);
  }

  Future<void> _set(double? kg) async {
    if (kg != Bodyweight.kg.value) await Bodyweight.set(kg);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasWeight = parseBodyweight(_kg.text) != null;
    final style = AppText.section.copyWith(color: p.text);
    Widget step(IconData icon, String label, double by) => BouncingButton(
          onTap: () => _step(by),
          semanticLabel: label,
          child: Container(
            width: AppSize.mainButton,
            height: AppSize.mainButton,
            decoration: BoxDecoration(color: p.raised, shape: BoxShape.circle),
            child: Icon(icon, size: 24, color: p.text),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (hasWeight) ...[step(Icons.remove_rounded, 'Half a kilogram less', -0.5), const SizedBox(width: 8)],
            Expanded(
              // The buttons beside it come and go. Without a key that makes a new
              // field, and deleting the last digit would close the keyboard.
              key: const ValueKey('field'),
              child: TextField(
                controller: _kg,
                autofocus: _isNew,
                onChanged: (_) => setState(() => _error = null),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [bodyweightInputFormatter],
                textAlign: TextAlign.center,
                cursorColor: p.purple,
                style: style,
                decoration: InputDecoration(
                  hintText: 'Type your weight',
                  hintStyle: style.copyWith(color: p.secondary),
                  // Both sides, so that the number and "kg" stay in the middle.
                  prefixIcon: hasWeight ? const SizedBox(width: 44) : null,
                  suffixIcon: hasWeight
                      ? SizedBox(width: 44, child: Center(child: Text('kg', style: style.copyWith(color: p.secondary))))
                      : null,
                  filled: true,
                  fillColor: p.raised,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSize.fieldRadius),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            if (hasWeight) ...[const SizedBox(width: 8), step(Icons.add_rounded, 'Half a kilogram more', 0.5)],
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(_error!, style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.red)),
          ),
        ],
        const SizedBox(height: AppSize.section),
        _saveButton(_save),
        if (!_isNew) ...[
          const SizedBox(height: 8),
          AppButton(label: 'Remove body weight', kind: AppButtonKind.plain, expand: true, onTap: () => _set(null)),
        ],
      ],
    );
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm({required this.daysThisWeek});

  final int daysThisWeek;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  late int _goal = WeeklyGoal.goals.value.of(DateTime.now());

  Future<void> _save() async {
    final now = DateTime.now();
    if (_goal != WeeklyGoal.goals.value.of(now)) await WeeklyGoal.set(_goal, now);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final days = widget.daysThisWeek;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeeklyGoalPicker(goal: _goal, onChanged: (n) => setState(() => _goal = n), color: p.raised),
        const SizedBox(height: AppSize.margin),
        Semantics(
          liveRegion: true,
          child: Text(
            days >= _goal ? 'This week: ${formatDays(days)}, goal reached' : 'This week: $days of ${formatDays(_goal)}',
            style: AppText.link,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'A new goal starts this week. Earlier weeks keep the goal they had.',
          style: AppText.secondary.copyWith(color: p.secondary),
        ),
        const SizedBox(height: AppSize.section),
        _saveButton(_save),
      ],
    );
  }
}

/// Seven circles, 1 to 7 days. [color] is that of the days not chosen.
class WeeklyGoalPicker extends StatelessWidget {
  const WeeklyGoalPicker({super.key, required this.goal, required this.onChanged, required this.color});

  final int goal;
  final ValueChanged<int> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        for (var n = 1; n <= 7; n++)
          Expanded(
            child: Semantics(
              selected: n == goal,
              child: BouncingButton(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(n);
                },
                semanticLabel: '${formatDays(n)} a week',
                child: Container(
                  height: AppSize.touch,
                  // Round where there is room for 44, smaller on a small phone.
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(color: n == goal ? p.purple : color, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('$n', style: AppText.button.copyWith(color: n == goal ? p.onPurple : p.text)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
