import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/display_name.dart';
import 'package:gym_app_winter/state/weekly_goal.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/streak_utils.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/profile_sheets.dart';
import 'package:gym_app_winter/widgets/week_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _Step { name, weight, goal, ready }

/// The first launch: name and body weight (both can be skipped), the weekly
/// goal, and the empty week to fill. Everything is saved after the goal.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  final _kg = TextEditingController();
  final _nameFocus = FocusNode();
  final _kgFocus = FocusNode();
  _Step _step = _Step.name;
  int _goal = defaultWeeklyGoal;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _focus();
  }

  @override
  void dispose() {
    _name.dispose();
    _kg.dispose();
    _nameFocus.dispose();
    _kgFocus.dispose();
    super.dispose();
  }

  /// Opens the keyboard where the step has a field, and closes it elsewhere.
  void _focus() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        switch (_step) {
          case _Step.name:
            _nameFocus.requestFocus();
          case _Step.weight:
            _kgFocus.requestFocus();
          case _Step.goal || _Step.ready:
            FocusScope.of(context).unfocus();
        }
      });

  void _goTo(_Step step) {
    setState(() {
      _step = step;
      _error = null;
    });
    _focus();
  }

  void _back() => _goTo(_Step.values[_step.index - 1]);

  Future<void> _next() async {
    if (_step == _Step.ready) return context.go('/');
    if (_step == _Step.weight && _kg.text.trim().isNotEmpty && parseBodyweight(_kg.text) == null) {
      return setState(() => _error = 'Type a weight above 0.');
    }
    HapticFeedback.selectionClick();
    if (_step == _Step.goal && !await _save()) return;
    if (mounted) _goTo(_Step.values[_step.index + 1]);
  }

  Future<bool> _save() async {
    if (_isSaving) return false;
    _isSaving = true;
    try {
      final name = _name.text.trim();
      final kg = parseBodyweight(_kg.text);
      if (name.isNotEmpty) await DisplayName.set(name);
      if (kg != null) await Bodyweight.set(kg);
      await WeeklyGoal.set(_goal, DateTime.now());
      // Last: if something fails, the questions come back.
      await (await SharedPreferences.getInstance()).setBool('hasCompletedOnboarding', true);
      return true;
    } catch (e) {
      debugPrint('Saving the first settings failed: $e');
      if (mounted) {
        showAppMessage(context, 'That could not be saved. Try again.', bottom: AppSize.mainButton + AppSize.section);
      }
      return false;
    } finally {
      _isSaving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: _step == _Step.name || _step == _Step.ready,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : _back(),
      child: Scaffold(
        backgroundColor: p.page,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.touch),
                child: _step == _Step.ready ? null : _buildHeader(context),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250),
                  layoutBuilder: (current, previous) =>
                      Stack(fit: StackFit.expand, children: [...previous, ?current]),
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.all(AppSize.margin),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _buildStep(context)),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSize.margin,
                  0,
                  AppSize.margin,
                  typing ? 12 : MediaQuery.viewPaddingOf(context).bottom.clamp(AppSize.margin, 34),
                ),
                child: AppButton(
                  label: _step == _Step.ready ? 'Start training' : 'Continue',
                  kind: AppButtonKind.main,
                  expand: true,
                  height: AppSize.mainButton,
                  onTap: _next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _step == _Step.name ? null : AppBackButton(onTap: _back),
            ),
          ),
          Semantics(
            label: 'Step ${_step.index + 1} of 3',
            child: Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: 24,
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: ShapeDecoration(
                      color: i <= _step.index ? p.purple : p.line,
                      shape: const StadiumBorder(),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: ListenableBuilder(
                listenable: Listenable.merge([_name, _kg]),
                builder: (context, _) => switch (_step) {
                  _Step.name when _name.text.trim().isEmpty => _buildSkip(),
                  _Step.weight when _kg.text.trim().isEmpty => _buildSkip(),
                  _ => const SizedBox(),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkip() => Padding(
        padding: const EdgeInsets.only(right: 4),
        child: AppButton(label: 'Skip', kind: AppButtonKind.plain, semanticLabel: 'Skip this step', onTap: _next),
      );

  List<Widget> _buildStep(BuildContext context) {
    final p = context.palette;
    final quiet = AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary);
    List<Widget> heading(String title, String text, {bool withIcon = false}) => [
          // On a small phone the keyboard needs the room.
          if (withIcon && MediaQuery.sizeOf(context).height >= 700) ...[
            const Align(alignment: Alignment.centerLeft, child: _AppIcon()),
            const SizedBox(height: AppSize.section),
          ],
          Semantics(header: true, child: Text(title, style: AppText.pageTitle)),
          const SizedBox(height: 8),
          Text(text, style: AppText.row.copyWith(height: 24 / 17, fontWeight: FontWeight.w400, color: p.secondary)),
          const SizedBox(height: AppSize.section),
        ];
    switch (_step) {
      case _Step.name:
        return [
          ...heading('Welcome', 'What should we call you?', withIcon: true),
          _Field(
            controller: _name,
            focusNode: _nameFocus,
            hint: 'Your name',
            clearLabel: 'Clear the name',
            keyboardType: TextInputType.name,
            maxLength: 30,
            onDone: _next,
          ),
          const SizedBox(height: 8),
          Text(
            'No account. Your workouts stay on your ${defaultTargetPlatform == TargetPlatform.iOS ? 'iPhone' : 'phone'}.',
            style: AppText.secondary.copyWith(color: p.secondary),
          ),
        ];
      case _Step.weight:
        return [
          ...heading('Your body weight', 'For the volume of pull-ups, dips and the like. You can change it in Profile.'),
          _Field(
            controller: _kg,
            focusNode: _kgFocus,
            hint: '70 kg',
            unit: 'kg',
            clearLabel: 'Clear the weight',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            formatter: bodyweightInputFormatter,
            onChanged: () {
              if (_error != null) setState(() => _error = null);
            },
            onDone: _next,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Semantics(liveRegion: true, child: Text(_error!, style: quiet.copyWith(color: p.red))),
          ],
        ];
      case _Step.goal:
        return [
          ...heading('Your weekly goal', 'How many days a week do you want to train? You can change it in Profile.'),
          WeeklyGoalPicker(goal: _goal, onChanged: (n) => setState(() => _goal = n), color: p.card),
          const SizedBox(height: AppSize.section),
          Semantics(
            liveRegion: true,
            child: Text('Reach ${formatDays(_goal)} in a week to build your streak.', style: quiet),
          ),
        ];
      case _Step.ready:
        final name = _name.text.trim().split(RegExp(r'\s+')).first;
        return [
          ...heading(
            'You’re all set${name.isEmpty ? '' : ', $name'}',
            'Your profile is ready. Time to train.',
            withIcon: true,
          ),
          WeekCard((
            trained: List.filled(7, false),
            today: DateTime.now().weekday - 1,
            days: 0,
            goal: _goal,
            streak: 0,
            title: 'Start a streak',
            text: 'Train ${formatDays(_goal)} in a week to start it.',
          )),
        ];
    }
  }
}

/// The app's icon, without the empty space around it in the file.
class _AppIcon extends StatelessWidget {
  const _AppIcon();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipRect(
          child: Align(
            alignment: const Alignment(0, -0.14),
            widthFactor: 784 / 1024,
            heightFactor: 624 / 1024,
            child: Image.asset(
              Theme.of(context).brightness == Brightness.dark
                  ? 'assets/icon/app_icon_nobg_white.png'
                  : 'assets/icon/app_icon_nobg.png',
              width: 104,
              height: 104,
              cacheWidth: 416,
            ),
          ),
        ),
      );
}

/// The large field of a step. The unit and the cross show once there is text.
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.clearLabel,
    required this.keyboardType,
    required this.onDone,
    this.unit,
    this.maxLength,
    this.formatter,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String clearLabel;
  final TextInputType keyboardType;
  final VoidCallback onDone;
  final String? unit;
  final int? maxLength;
  final TextInputFormatter? formatter;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = AppText.section.copyWith(color: p.text);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        maxLength: maxLength,
        inputFormatters: [?formatter],
        onChanged: (_) => onChanged?.call(),
        // Not onSubmitted: that closes the keyboard, which the next step opens again.
        onEditingComplete: onDone,
        cursorColor: p.purple,
        style: style,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: style.copyWith(color: p.secondary),
          counterText: '',
          filled: true,
          fillColor: p.card,
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSize.fieldRadius),
            borderSide: BorderSide.none,
          ),
          suffixIcon: controller.text.isEmpty
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (unit != null)
                      Text(unit!, style: AppText.row.copyWith(fontWeight: FontWeight.w400, color: p.secondary)),
                    // Apart from the unit, for a screen reader.
                    Semantics(
                      container: true,
                      child: AppIconButton(
                        icon: Icons.close_rounded,
                        semanticLabel: clearLabel,
                        color: p.secondary,
                        onTap: () {
                          controller.clear();
                          onChanged?.call();
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
