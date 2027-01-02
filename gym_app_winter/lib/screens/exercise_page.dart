import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app_winter/constants/body_shapes.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/workout_manager.dart';
import 'package:gym_app_winter/theme/app_palette.dart';
import 'package:gym_app_winter/theme/app_text.dart';
import 'package:gym_app_winter/utils/exercise_progress.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/stats_utils.dart' show bodyLevels;
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/widgets/app_button.dart';
import 'package:gym_app_winter/widgets/app_card.dart';
import 'package:gym_app_winter/widgets/app_sheet.dart';
import 'package:gym_app_winter/widgets/body_figure.dart';
import 'package:gym_app_winter/widgets/bottom_action_bar.dart';
import 'package:gym_app_winter/widgets/bouncing_button.dart';
import 'package:gym_app_winter/widgets/entry_row.dart';
import 'package:gym_app_winter/widgets/exercise_progress_card.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;
import 'package:gym_app_winter/widgets/log_sets_sheet.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:gym_app_winter/widgets/rest_controls.dart';

/// One exercise: my best, last time, and whether I improve. "Log sets" adds
/// sets outside a workout.
class ExercisePage extends StatefulWidget {
  const ExercisePage({super.key, required this.exerciseName});
  final String exerciseName;

  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  /// The route's name, until the exercise is renamed from this page.
  late String _name = widget.exerciseName;

  /// Null until loaded, or when the exercise is gone for good.
  Exercise? _exercise;
  List<String> _muscles = const [];
  bool _isLoaded = false;

  late Stream<List<ExerciseLogWithWorkout>> _logs = DatabaseService().db.watchLogsWithWorkoutForExercise(_name);

  @override
  void initState() {
    super.initState();
    _loadExercise();
  }

  Future<void> _loadExercise() async {
    final db = DatabaseService().db;
    final rows = await (db.select(db.exercises)..where((t) => t.name.equals(_name))).get();
    final exercise = rows.where((e) => !e.isDeleted).firstOrNull ?? rows.firstOrNull;
    final muscles = exercise == null ? const <MuscleTarget>[] : await db.getMusclesForExercise(exercise.id);
    if (!mounted) return;
    setState(() {
      _exercise = exercise;
      _muscles = [for (final m in muscles) m.muscle.name];
      _isLoaded = true;
    });
  }

  Future<void> _editExercise() async {
    final saved = await context.push<CatalogExercise>('/custom', extra: _exercise);
    if (saved == null || !mounted) return;
    LogSetCardVariant variant(String category, String? tracking, String? type) =>
        variantFor(category: category, trackingType: tracking, exerciseType: type);
    final old = _exercise!;
    final typeChanged = variant(old.category, old.trackingType, old.exerciseType) !=
        variant(saved.category, saved.trackingType, saved.exerciseType);
    // Sets entered but not saved would be read as the new type.
    if (typeChanged) WorkoutManager().clearLoose(saved.name);
    setState(() {
      _name = saved.name;
      _logs = DatabaseService().db.watchLogsWithWorkoutForExercise(_name);
    });
    await _loadExercise();
  }

  LogSetCardVariant _variantOf(List<ExerciseLogWithWorkout> logs) {
    final exercise = _exercise;
    if (exercise == null) return variantFromLogs([for (final l in logs) l.log]);
    return variantFor(
      trackingType: exercise.trackingType,
      exerciseType: exercise.exerciseType,
      category: exercise.category,
    );
  }

  void _openLogSets(LogSetCardVariant variant, ExerciseSession? last) => showLogSetsSheet(
        context,
        exerciseName: _name,
        variant: variant,
        // The same sets as last time; a time is something to aim for.
        suggested: [
          for (final set in last?.sets ?? const <ExerciseLog>[])
            variant == LogSetCardVariant.timed
                ? {'time': 0, 'targetTime': loggedSeconds(set)}
                : {'weight': set.weight, 'reps': set.reps},
        ],
        onSave: _saveSets,
      );

  Future<void> _saveSets(List<Map<String, dynamic>> sets) async {
    final db = DatabaseService().db;
    final name = _name;
    final note = WorkoutManager().looseNoteOf(name).trim();
    final now = DateTime.now();
    final workoutId = now.millisecondsSinceEpoch.toString();
    await db.transaction(() async {
      await db.insertWorkout(WorkoutsCompanion.insert(
        id: workoutId,
        startTime: now,
        endTime: Value(now),
        isStandalone: const Value(true),
        bodyweightKg: Value(Bodyweight.kg.value),
      ));
      for (final (i, set) in sets.indexed) {
        await db.insertExerciseLog(ExerciseLogsCompanion.insert(
          workoutId: workoutId,
          exerciseId: Value(_exercise?.id),
          exerciseName: name,
          setNumber: i + 1,
          weight: setWeight(set),
          reps: (set['reps'] as int?) ?? 0,
          time: set.containsKey('time') ? Value(set['time'] as int?) : const Value.absent(),
          notes: i == 0 && note.isNotEmpty ? Value(note) : const Value.absent(),
        ));
      }
      await db.refreshLastLogs();
    });
    WorkoutManager().clearLoose(name);
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    showAppMessage(
      context,
      sets.length == 1 ? '1 set saved' : '${sets.length} sets saved',
      bottom: BottomActionBar.heightOf(context),
      onUndo: () => db.deleteWorkout(workoutId),
    );
  }

  void _openWorkout(String id) => context.push('/workout/${Uri.encodeComponent(id)}');

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ExerciseLogWithWorkout>>(
        stream: _logs,
        builder: (context, snapshot) => ListenableBuilder(
          listenable: WorkoutManager(),
          builder: (context, _) => _buildPage(context, _isLoaded ? snapshot.data : null),
        ),
      );

  Widget _buildPage(BuildContext context, List<ExerciseLogWithWorkout>? logs) {
    final exercise = _exercise;
    final variant = _variantOf(logs ?? const []);
    final sessions = exerciseSessions(logs ?? const [], variant);
    final comparable = [for (final s in sessions) if (s.variant == variant) s];
    // The bar of a running workout lies above the button and is then the one
    // solid shape.
    final hasBar = WorkoutManager().isActive && WorkoutManager().isMinimized;

    return ActionPage(
      onBack: () => context.pop(),
      extraBottom: hasBar ? MinimizedWorkoutBar.height + 8 : 0,
      trailing: exercise != null && isCustomExerciseId(exercise.id)
          ? AppIconButton(icon: Icons.edit_outlined, semanticLabel: 'Edit exercise', onTap: _editExercise)
          : null,
      button: Row(
        children: [
          const RestButton(),
          const SizedBox(width: 8),
          Expanded(
            child: AppButton(
              label: 'Log sets',
              kind: hasBar ? AppButtonKind.raised : AppButtonKind.main,
              expand: true,
              height: AppSize.mainButton,
              onTap: logs == null ? null : () => _openLogSets(variant, comparable.firstOrNull),
            ),
          ),
        ],
      ),
      children: [
        _buildName(context),
        const SizedBox(height: AppSize.margin),
        // Nothing until the sets are known, so the empty state doesn't flash by.
        if (logs != null)
          if (sessions.isEmpty) _buildNew(context) else ..._buildSessions(context, sessions, comparable, variant, logs),
      ],
    );
  }

  Widget _buildName(BuildContext context) {
    final others = _muscles.skip(1).toList();
    final trains = _muscles.isEmpty
        ? _exercise?.category ?? ''
        : others.isEmpty
            ? _muscles.first
            : '${_muscles.first}, also ${[
                if (others.length > 1) others.take(others.length - 1).join(', '),
                others.last,
              ].join(' and ')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(_name, style: _name.length > 32 ? AppText.section : AppText.pageTitle),
        ),
        if (trains.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            trains,
            style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: context.palette.secondary),
          ),
        ],
      ],
    );
  }

  /// No sets yet: what it trains, instead of empty numbers.
  Widget _buildNew(BuildContext context) {
    final levels = bodyLevels({
      for (final m in _muscles.skip(1)) m: 0.5,
      if (_muscles.isNotEmpty) _muscles.first: 1,
    });
    final onBody = levels.keys.any((m) => levels[m]! > 0 && (bodyFront.containsKey(m) || bodyBack.containsKey(m)));
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSize.margin, vertical: AppSize.section),
      child: Column(
        children: [
          if (onBody) ...[
            BodyFigure(levels: levels, semanticLabel: 'Body, front and back. Trains ${_muscles.join(', ')}.'),
            const SizedBox(height: AppSize.section),
          ],
          Text('No sets yet', style: AppText.section),
          const SizedBox(height: 8),
          Text(
            'Log your first sets. Then you see your best set, your last session and your progress here.',
            textAlign: TextAlign.center,
            style: AppText.secondary.copyWith(color: context.palette.secondary),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSessions(
    BuildContext context,
    List<ExerciseSession> sessions,
    List<ExerciseSession> comparable,
    LogSetCardVariant variant,
    List<ExerciseLogWithWorkout> logs,
  ) {
    final now = DateTime.now();
    final best = bestSet(comparable, variant);
    final earlier = sessions.skip(1).take(4).toList();
    final notes = exerciseNotes(logs);
    const gap = SizedBox(height: AppSize.margin);
    return [
      if (best != null) ...[_Best(best: best, variant: variant, now: now), gap],
      _LastTime(session: sessions.first, now: now, onTap: () => _openWorkout(sessions.first.workout.id)),
      gap,
      ExerciseProgressCard(sessions: comparable, variant: variant),
      gap,
      if (earlier.isNotEmpty) ...[
        _ListCard(
          title: 'Earlier',
          rows: [
            for (final s in earlier)
              EntryRow.session(
                context: context,
                day: formatDay(s.date, now),
                sets: s.line,
                isRecord: s.recordIds.isNotEmpty,
                onTap: () => _openWorkout(s.workout.id),
              ),
          ],
          link: sessions.length > earlier.length + 1 ? 'See all ${sessions.length} sessions' : null,
          onLink: () => context.push('/see_all_history/${Uri.encodeComponent(_name)}'),
        ),
        gap,
      ],
      _ListCard(
        title: 'Notes',
        empty: 'Notes you add during a workout show up here.',
        rows: [
          for (final note in notes.take(3))
            EntryRow.note(
              context: context,
              day: formatDay(note.date, now),
              note: note.text,
              onTap: () => _openWorkout(note.workoutId),
            ),
        ],
        link: notes.length > 3 ? 'See all ${notes.length} notes' : null,
        onLink: () => context.push('/exercise_notes/${Uri.encodeComponent(_name)}'),
      ),
    ];
  }
}

class _Best extends StatelessWidget {
  const _Best({required this.best, required this.variant, required this.now});

  final ({ExerciseLog set, DateTime date}) best;
  final LogSetCardVariant variant;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final set = best.set;
    final (number, unit) = switch (variant) {
      LogSetCardVariant.weighted => (formatWeight(set.weight), 'kg × ${set.reps}'),
      LogSetCardVariant.bodyweight => ('${set.reps}', set.reps == 1 ? 'rep' : 'reps'),
      LogSetCardVariant.timed => (formatClock(loggedSeconds(set)), loggedSeconds(set) < 3600 ? 'min' : 'h'),
    };
    return AppCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.star_rounded, size: 16, color: p.gold),
                const SizedBox(width: 4),
                Text('Your best', style: AppText.link.copyWith(color: p.gold)),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(number, style: AppText.largeNumber),
                  const SizedBox(width: 8),
                  Text(unit, style: AppText.section.copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatDay(best.date, now),
              style: AppText.link.copyWith(fontWeight: FontWeight.w400, color: p.secondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _LastTime extends StatelessWidget {
  const _LastTime({required this.session, required this.now, required this.onTap});

  final ExerciseSession session;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final secondary = AppText.secondary.copyWith(color: p.secondary);
    return BouncingButton(
      onTap: onTap,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Last time', style: AppText.section)),
                Text(formatDaysAgo(session.date, now), style: secondary),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 20, color: p.secondary),
              ],
            ),
            const SizedBox(height: 4),
            for (final (i, set) in session.sets.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 12),
                      child: Text('${i + 1}', style: secondary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(formatSet(set, session.variant), style: AppText.row)),
                    if (session.recordIds.contains(set.id)) const RecordLabel(),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A title, rows, and a link when there is more.
class _ListCard extends StatelessWidget {
  const _ListCard({required this.title, required this.rows, this.empty, this.link, required this.onLink});

  final String title;
  final List<Widget> rows;
  final String? empty;
  final String? link;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) => AppCard(
        // The last row or the link has its own space below.
        padding: EdgeInsets.fromLTRB(AppSize.margin, AppSize.margin, AppSize.margin, rows.isEmpty ? AppSize.margin : 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(title, style: AppText.section)),
            if (rows.isEmpty && empty != null) ...[
              const SizedBox(height: 4),
              Text(empty!, style: AppText.secondary.copyWith(color: context.palette.secondary)),
            ],
            EntryRows(rows: rows),
            if (link != null) AppTextLink(label: link!, onTap: onLink),
          ],
        ),
      );
}
