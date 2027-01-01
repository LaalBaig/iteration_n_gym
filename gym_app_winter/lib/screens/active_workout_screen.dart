import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/datamodel/exercise.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/main_screen.dart';
import 'package:gym_app_winter/state/rest_timer_notifier.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/bottom_navigation_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/discard_workout_dialog.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';
import 'package:gym_app_winter/widgets/wheel_sheets.dart';

/// The workout that is going on: its exercises in one list, and a bar at the
/// bottom for what belongs to the moment (exercises, rest, a running set).
class ActiveWorkoutScreen extends StatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  final _manager = WorkoutManager();

  /// One per exercise id, to scroll to its card and to keep it when the
  /// order changes.
  final Map<String, GlobalKey> _cardKeys = {};
  String? _newExerciseId;

  /// From the bottom of the page to a message: just above the bar.
  double _messageBottom = AppSize.margin;

  @override
  void initState() {
    super.initState();
    if (!_manager.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _manager.startWorkout());
    }
  }

  @override
  void dispose() {
    FocusManager.instance.primaryFocus?.unfocus();
    super.dispose();
  }

  void _minimize() {
    FocusScope.of(context).unfocus();
    _manager.minimize();
    MainScreen.activeTabNotifier.value = 0;
    _leave();
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/');

  void _finish() {
    FocusScope.of(context).unfocus();
    _manager.stopSetTimers();
    if (_manager.completedSetsCount == 0) {
      showAppMessage(context, 'Nothing to save yet. Tick or fill in a set first.', bottom: _messageBottom);
      return;
    }
    context.push('/save_workout');
  }

  Future<void> _discard() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (await showDiscardWorkoutDialog(context) != true) return;
    await _manager.discardWorkout();
    if (mounted) _leave();
  }

  Future<void> _changeStart() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final start = _manager.startTime;
    if (start == null) return;
    final picked = await showStartTimeSheet(context, start);
    if (picked != null) _manager.setStartTime(picked);
  }

  /// Lets the user pick an exercise that is not in the workout yet.
  Future<Exercise?> _pickExercise() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return null;
    final result = await context.push('/add_exercise?mode=workout');
    final exercise = switch (result) {
      Exercise() => result,
      CatalogExercise() => Exercise(
          id: result.id,
          name: result.name,
          category: result.category,
          lastLog: '',
          exerciseType: result.exerciseType,
          trackingType: result.trackingType,
        ),
      _ => null,
    };
    if (exercise == null || !mounted) return null;
    if (_manager.activeExercises.any((e) => e.name == exercise.name)) {
      showAppMessage(context, '${exercise.name} is already in this workout', bottom: _messageBottom);
      return null;
    }
    return exercise;
  }

  Future<void> _addExercise() async {
    final exercise = await _pickExercise();
    if (exercise == null) return;
    _newExerciseId = exercise.id;
    _manager.addExercise(exercise);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _newExerciseId = null;
      _showCard(exercise.id);
    });
  }

  Future<void> _replaceExercise(String oldName) async {
    final exercise = await _pickExercise();
    if (exercise != null) _manager.replaceExercise(oldName, exercise);
  }

  void _removeExercise(String name) {
    final undo = _manager.removeExercise(name);
    showAppMessage(context, '$name removed', bottom: _messageBottom, onUndo: undo);
  }

  void _showCard(String exerciseId) {
    final card = _cardKeys[exerciseId]?.currentContext;
    if (card == null) return;
    Scrollable.ensureVisible(card, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  Future<void> _openExercises() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await showAppSheet<Object>(
      context,
      title: 'Exercises',
      scrolls: false,
      children: (sheetContext) => [
        Flexible(child: _ExerciseOrder(onTap: (exercise) => Navigator.pop(sheetContext, exercise))),
        AppButton(
          label: 'Add exercise',
          icon: Icons.add_rounded,
          expand: true,
          height: AppSize.mainButton,
          onTap: () => Navigator.pop(sheetContext, true),
        ),
      ],
    );
    if (!mounted) return;
    if (choice is Exercise) _showCard(choice.id);
    if (choice == true) _addExercise();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final barHeight = 12 + AppSize.mainButton + MediaQuery.viewPaddingOf(context).bottom.clamp(AppSize.margin, 34.0);
    _messageBottom = typing ? AppSize.margin : barHeight + 8;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _minimize();
      },
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: p.page,
          body: SafeArea(
            bottom: false,
            child: ListenableBuilder(
              listenable: _manager,
              builder: (context, _) {
                final exercises = _manager.activeExercises;
                return Column(
                  children: [
                    _Header(
                      onMinimize: _minimize,
                      onChangeStart: _changeStart,
                      onFinish: exercises.isEmpty ? null : _finish,
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: exercises.isEmpty
                                ? _buildEmpty(typing ? 0 : barHeight)
                                : _buildList(exercises, typing ? 0 : barHeight),
                          ),
                          // With the keyboard open the sets need the room.
                          if (!typing)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: _BottomBar(
                                height: barHeight,
                                onExercises: _openExercises,
                                onAdd: exercises.isEmpty ? _addExercise : null,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(double barHeight) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, barHeight),
        child: Column(
          children: [
            Semantics(header: true, child: Text('What do you train first?', style: AppText.section)),
            const SizedBox(height: 8),
            Text(
              'Add an exercise to log your first set.\nThe workout time is already running.',
              textAlign: TextAlign.center,
              style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
            ),
            const SizedBox(height: 20),
            _buildDiscard(),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscard() => AppButton(
        label: 'Discard workout',
        kind: AppButtonKind.plain,
        danger: true,
        onTap: _discard,
      );

  Widget _buildList(List<Exercise> exercises, double barHeight) {
    _cardKeys.removeWhere((id, _) => !exercises.any((e) => e.id == id));
    // Not a lazy list: the sheet with the exercises can jump to every card.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(AppSize.margin, 4, AppSize.margin, barHeight + 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final exercise in exercises)
            Padding(
              key: _cardKeys.putIfAbsent(exercise.id, GlobalKey.new),
              padding: const EdgeInsets.only(bottom: 8),
              child: LogSetCard(
                // A renamed exercise keeps its id, but not its name.
                key: ValueKey(exercise.name),
                exerciseName: exercise.name,
                headerTitle: exercise.name,
                variant: variantFor(
                  trackingType: exercise.trackingType,
                  exerciseType: exercise.exerciseType,
                  category: exercise.category,
                ),
                showLogButton: false,
                isHighlighted: exercise.id == _newExerciseId,
                messageBottom: _messageBottom,
                onAddSet: () {},
                onFinish: (_) {},
                onReorder: _openExercises,
                onReplace: () => _replaceExercise(exercise.name),
                onRemove: () => _removeExercise(exercise.name),
              ),
            ),
          const SizedBox(height: 4),
          AppButton(
            label: 'Add exercise',
            icon: Icons.add_rounded,
            kind: AppButtonKind.card,
            expand: true,
            height: 52,
            onTap: _addExercise,
          ),
          const SizedBox(height: 8),
          _buildDiscard(),
        ],
      ),
    );
  }
}

/// Minimize, the running time (tap to correct the start), and Finish.
class _Header extends StatelessWidget {
  const _Header({required this.onMinimize, required this.onChangeStart, required this.onFinish});

  final VoidCallback onMinimize;
  final VoidCallback onChangeStart;
  final VoidCallback? onFinish;

  static const _sideWidth = 84.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final manager = WorkoutManager();
    final sets = manager.completedSetsCount;
    final volume = manager.totalVolume;
    final totals = sets == 0
        ? 'No sets yet'
        : [
            sets == 1 ? '1 set' : '$sets sets',
            if (volume > 0) '${formatStatNumber(volume)} kg',
          ].join(' · ');
    final clock = manager.formattedDuration;

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSize.margin, 4, AppSize.margin, 4),
      child: Row(
        children: [
          SizedBox(
            width: _sideWidth,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppIconButton(
                icon: Icons.keyboard_arrow_down_rounded,
                semanticLabel: 'Minimize workout',
                onTap: onMinimize,
              ),
            ),
          ),
          Expanded(
            child: BouncingButton(
              onTap: onChangeStart,
              semanticLabel: 'Workout time $clock, $totals. Change start time',
              child: SizedBox(
                height: AppSize.touch,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 18), // as wide as the pencil, so the time is centred
                          Text(
                            clock,
                            style: AppText.section.copyWith(
                              height: 24 / 20,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.edit_outlined, size: 14, color: p.secondary),
                        ],
                      ),
                      Text(totals, style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: _sideWidth,
            child: onFinish == null
                ? null
                : Align(
                    alignment: Alignment.centerRight,
                    // Large text must not break the word.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AppButton(label: 'Finish', semanticLabel: 'Finish workout', onTap: onFinish),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The bar at the bottom. What it offers follows the moment: the exercises
/// and a rest, the rest that runs, or the timed set that runs.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.height, required this.onExercises, this.onAdd});

  final double height;
  final VoidCallback onExercises;

  /// Set while there are no exercises: then this is the only choice.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BottomFade(),
        Container(
          height: height,
          alignment: Alignment.topCenter,
          color: context.palette.page,
          padding: const EdgeInsets.fromLTRB(AppSize.margin, 12, AppSize.margin, 0),
          child: SizedBox(
            height: AppSize.mainButton,
            child: ListenableBuilder(listenable: RestTimerNotifier(), builder: _buildContent),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(BuildContext context, Widget? _) {
    final rest = RestTimerNotifier();
    if (onAdd != null) {
      return AppButton(
        label: 'Add exercise',
        icon: Icons.add_rounded,
        kind: AppButtonKind.main,
        expand: true,
        height: AppSize.mainButton,
        onTap: onAdd,
      );
    }
    final step = WorkoutManager().currentStep;
    final running = step != null && step.isRunning ? step : null;
    if (running == null && !rest.isRunning) {
      return Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Exercises',
              icon: Icons.format_list_bulleted_rounded,
              expand: true,
              height: AppSize.mainButton,
              onTap: onExercises,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AppButton(
              label: 'Rest',
              icon: Icons.timer_outlined,
              semanticLabel: 'Start rest timer',
              expand: true,
              height: AppSize.mainButton,
              onTap: rest.start,
            ),
          ),
        ],
      );
    }
    final p = context.palette;
    return Row(
      children: [
        BouncingButton(
          onTap: onExercises,
          semanticLabel: 'Exercises',
          child: Container(
            width: AppSize.mainButton,
            height: AppSize.mainButton,
            decoration: BoxDecoration(color: p.raised, shape: BoxShape.circle),
            child: Icon(Icons.format_list_bulleted_rounded, size: 24, color: p.text),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: running != null ? _StopSet(step: running) : const _RestPill()),
      ],
    );
  }
}

class _StopSet extends StatelessWidget {
  const _StopSet({required this.step});

  final WorkoutStep step;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = step.exercise.name;
    final target = (step.set['targetTime'] as int?) ?? 0;
    return BouncingButton(
      onTap: () {
        HapticFeedback.lightImpact();
        WorkoutManager().perform(WorkoutAction.stop, name, step.index);
      },
      child: Container(
        height: AppSize.mainButton,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: ShapeDecoration(color: p.main, shape: const StadiumBorder()),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Stop $name, set ${step.index + 1}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.button.copyWith(color: p.onMain),
            ),
            if (target > 0)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Stops by itself at ${formatClock(target)}',
                  style: AppText.secondary.copyWith(height: 18 / 14, color: p.onMain),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RestPill extends StatelessWidget {
  const _RestPill();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rest = RestTimerNotifier();
    Widget adjust(int seconds) => BouncingButton(
          onTap: () => rest.adjust(seconds),
          semanticLabel: '${seconds.abs()} seconds ${seconds < 0 ? 'less' : 'more'}',
          child: SizedBox(
            width: AppSize.touch,
            height: AppSize.touch,
            child: Center(
              child: Text(
                '${seconds < 0 ? '−' : '+'}${seconds.abs()}',
                style: AppText.link.copyWith(fontWeight: FontWeight.w700, color: p.text),
              ),
            ),
          ),
        );
    return Container(
      height: AppSize.mainButton,
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(color: p.raised, shape: const StadiumBorder()),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (rest.remainingTime / rest.totalTime).clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: p.heat[1]),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: AppText.scaled(20), right: 6),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatClock(rest.remainingTime),
                          style: AppText.section.copyWith(
                            height: 24 / 20,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text('Rest', style: AppText.label.copyWith(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                adjust(-15),
                adjust(15),
                const SizedBox(width: 4),
                AppButton(label: 'Skip', semanticLabel: 'Skip rest', kind: AppButtonKind.main, onTap: rest.cancel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The exercises in their order: tap to go to one, drag the handle to move it.
class _ExerciseOrder extends StatelessWidget {
  const _ExerciseOrder({required this.onTap});

  final ValueChanged<Exercise> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final manager = WorkoutManager();
    return ListenableBuilder(
      listenable: manager,
      builder: (context, _) => ReorderableListView.builder(
        shrinkWrap: true,
        buildDefaultDragHandles: false,
        itemCount: manager.activeExercises.length,
        onReorderStart: (_) => HapticFeedback.selectionClick(),
        onReorderItem: manager.reorderExercises,
        proxyDecorator: (child, _, _) => Material(
          color: p.raised,
          shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(AppSize.fieldRadius)),
          child: child,
        ),
        itemBuilder: (context, index) {
          final exercise = manager.activeExercises[index];
          final sets = manager.getLogsForExercise(exercise.name) ?? const [];
          final allDone = sets.isNotEmpty && sets.every((s) => s['isCompleted'] == 1);
          final progress = manager.progressOf(exercise.name);
          return Row(
            key: ValueKey(exercise.id),
            children: [
              Expanded(
                child: BouncingButton(
                  onTap: () => onTap(exercise),
                  semanticLabel: 'Go to ${exercise.name}, $progress',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSize.row),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(exercise.name, style: AppText.row),
                              Text(
                                progress,
                                style: AppText.secondary.copyWith(height: 18 / 14, color: p.secondary),
                              ),
                            ],
                          ),
                        ),
                        if (allDone) Icon(Icons.check_rounded, size: 20, color: p.purple),
                      ],
                    ),
                  ),
                ),
              ),
              ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: 'Move ${exercise.name}',
                  child: SizedBox(
                    width: AppSize.touch,
                    height: AppSize.row,
                    child: Icon(Icons.drag_handle_rounded, size: 24, color: p.secondary),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
