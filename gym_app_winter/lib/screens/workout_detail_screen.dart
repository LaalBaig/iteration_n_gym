import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';
import 'package:gym_app_winter/screens/workout_history_screen.dart' show confirmAndDeleteWorkout;
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart';

/// One past workout: read-only by default, with an Edit mode that changes
/// its times, description and sets and saves them in one transaction.
class WorkoutDetailScreen extends StatefulWidget {
  const WorkoutDetailScreen({super.key, required this.workoutId, this.startEditing = false});

  final String workoutId;

  /// Open straight in Edit mode (the pencil on a history card).
  final bool startEditing;

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

/// One exercise's sets while editing.
class _EditedExercise {
  _EditedExercise({
    required this.key,
    required this.name,
    required this.exerciseId,
    required this.variant,
    required this.sets,
    required this.note,
    this.loggedAs,
    this.added,
  });

  final int key;
  final String name;
  String? exerciseId;
  final LogSetCardVariant variant;
  List<Map<String, dynamic>> sets;
  String note;

  /// Kept as stored, see `ExerciseLogs.loggedAs`.
  final String? loggedAs;

  /// Set when added while editing: its catalog row is only ensured on save,
  /// and only if it got sets.
  final CatalogExercise? added;
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  late final Stream<WorkoutWithLogs?> _stream =
      DatabaseService().db.watchWorkoutWithLogs(widget.workoutId);

  bool _editing = false;
  bool _autoEditStarted = false;
  bool _dirty = false;
  bool _saving = false;
  late DateTime _start;
  late DateTime _end;
  bool _isStandalone = false;
  final _descriptionController = TextEditingController();
  List<_EditedExercise> _exercises = [];
  int _nextKey = 0;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _startEditing(WorkoutWithLogs item) async {
    final db = DatabaseService().db;
    final edited = <_EditedExercise>[];
    for (final entry in item.logsByExercise.entries) {
      final logs = entry.value;
      final exerciseId = logs.first.exerciseId;
      final row = exerciseId == null
          ? null
          : await (db.select(db.exercises)..where((t) => t.id.equals(exerciseId))).getSingleOrNull();
      final variant = row == null
          ? variantFromLogs(logs)
          : loggedVariant(
              logs.first,
              variantFor(trackingType: row.trackingType, exerciseType: row.exerciseType, category: row.category),
            );
      edited.add(_EditedExercise(
        key: _nextKey++,
        name: entry.key,
        exerciseId: exerciseId,
        variant: variant,
        loggedAs: logs.first.loggedAs,
        sets: logsToSetMaps(logs, variant),
        note: logs.first.notes ?? '',
      ));
    }
    if (!mounted) return;
    setState(() {
      _start = item.workout.startTime;
      _end = item.workout.endTime ?? item.workout.startTime;
      _isStandalone = item.workout.isStandalone;
      _descriptionController.text = item.workout.description ?? '';
      _exercises = edited;
      _dirty = false;
      _editing = true;
    });
  }

  Future<void> _cancelEditing() async {
    if (_dirty && await _confirmDiscardChanges() != true) return;
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() => _editing = false);
    // Came in through the pencil: cancelling goes back where they were.
    if (widget.startEditing) context.pop();
  }

  Future<bool?> _confirmDiscardChanges() {
    final colorScheme = Theme.of(context).colorScheme;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surface,
        title: Text("Discard changes?", style: TextStyle(color: colorScheme.onSurface)),
        content: Text(
          "Your edits to this workout will be lost.",
          style: TextStyle(color: colorScheme.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text("Keep editing", style: TextStyle(color: colorScheme.primary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text("Discard", style: TextStyle(color: colorScheme.error)),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);

    // A standalone log starts and ends at the same moment.
    if (_isStandalone ? _end.isBefore(_start) : !_end.isAfter(_start)) {
      messenger.showSnackBar(const SnackBar(
        content: Text("The end time must be after the start time."),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    final toSave = [
      for (final exercise in _exercises)
        (exercise, exercise.sets.where((s) => setHasValues(exercise.variant, s)).toList()),
    ].where((e) => e.$2.isNotEmpty).toList();

    if (toSave.isEmpty) {
      messenger.showSnackBar(const SnackBar(
        content: Text("A workout needs at least one set. Delete it instead if you don't want it."),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _saving = true);
    final db = DatabaseService().db;
    // Added exercises get a catalog row only now that they have sets.
    for (final (exercise, _) in toSave) {
      final added = exercise.added;
      if (added == null || exercise.exerciseId != null) continue;
      exercise.exerciseId = await db.ensureExerciseRow(
        id: added.id,
        name: added.name,
        category: added.category,
        exerciseType: added.exerciseType,
        trackingType: added.trackingType,
        muscles: added.muscles,
      );
    }

    final logs = <ExerciseLogsCompanion>[];
    for (final (exercise, valid) in toSave) {
      for (var i = 0; i < valid.length; i++) {
        final set = valid[i];
        final timed = exercise.variant == LogSetCardVariant.timed;
        logs.add(ExerciseLogsCompanion.insert(
          workoutId: widget.workoutId,
          exerciseId: Value(exercise.exerciseId),
          exerciseName: exercise.name,
          loggedAs: Value(exercise.loggedAs),
          setNumber: i + 1,
          weight: exercise.variant == LogSetCardVariant.weighted ? setWeight(set) : 0,
          reps: timed ? 0 : (set['reps'] as int?) ?? 0,
          time: timed ? Value((set['time'] as int?) ?? 0) : const Value.absent(),
          notes: i == 0 && exercise.note.isNotEmpty ? Value(exercise.note) : const Value.absent(),
        ));
      }
    }

    final description = _descriptionController.text.trim();
    await db.updateWorkoutWithLogs(
      workoutId: widget.workoutId,
      startTime: _start,
      endTime: _end,
      description: description.isEmpty ? null : description,
      logs: logs,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _editing = false;
    });
    messenger.showSnackBar(const SnackBar(
      content: Text("Workout updated"),
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _addExercise() async {
    FocusScope.of(context).unfocus();
    // Routine mode only picks: it writes nothing to the catalog and leaves
    // any active workout alone.
    final picked = await context.push<CatalogExercise>('/add_exercise?mode=routine');
    if (picked == null || !mounted) return;
    if (_exercises.any((e) => e.name == picked.name)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("${picked.name} is already in this workout"),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() {
      _exercises.add(_EditedExercise(
        key: _nextKey++,
        name: picked.name,
        exerciseId: null,
        variant: variantFor(trackingType: picked.trackingType, exerciseType: picked.exerciseType, category: picked.category),
        // An explicit empty set: with none, LogSetCard would pull in the
        // active workout's sets for this exercise.
        sets: [
          {'weight': 0, 'reps': 0, 'time': 0, 'isCompleted': 0, 'note': ''},
        ],
        note: '',
        added: picked,
      ));
      _dirty = true;
    });
  }

  Future<void> _selectStart() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
      helpText: "WORKOUT STARTED AT",
    );
    if (time == null) return;
    // Moving the start keeps the workout's length, as on the save screen.
    final length = _end.difference(_start);
    setState(() {
      _start = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _end = _start.add(length);
      _dirty = true;
    });
  }

  Future<void> _selectEnd() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_end),
      helpText: "WORKOUT ENDED AT",
    );
    if (picked == null) return;
    var end = DateTime(_start.year, _start.month, _start.day, picked.hour, picked.minute);
    // An end earlier than the start means the session ran past midnight.
    if (!end.isAfter(_start)) end = end.add(const Duration(days: 1));
    setState(() {
      _end = end;
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return StreamBuilder<WorkoutWithLogs?>(
      stream: _stream,
      builder: (context, snapshot) {
        final item = snapshot.data;
        final loading = snapshot.connectionState == ConnectionState.waiting && item == null;
        if (widget.startEditing && item != null && !_autoEditStarted) {
          _autoEditStarted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => _startEditing(item));
        }

        return PopScope(
          canPop: !_editing,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _cancelEditing();
          },
          child: Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            appBar: AppBar(
              backgroundColor: theme.scaffoldBackgroundColor,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: IconButton(
                icon: Icon(_editing ? Icons.close : Icons.arrow_back, color: colorScheme.onSurface),
                onPressed: () => _editing ? _cancelEditing() : context.pop(),
              ),
              title: Text(
                _editing ? "Edit Workout" : "Workout",
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: ResponsiveHelper.sp(18),
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
              actions: [
                if (item != null && !_editing) ...[
                  IconButton(
                    tooltip: "Delete workout",
                    icon: Icon(Icons.delete_outline, color: colorScheme.onSurfaceVariant),
                    onPressed: () async {
                      final deleted = await confirmAndDeleteWorkout(context, item.workout);
                      if (deleted && context.mounted) context.pop();
                    },
                  ),
                  TextButton(
                    onPressed: () => _startEditing(item),
                    child: Text(
                      "Edit",
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontSize: ResponsiveHelper.sp(16),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (_editing)
                  TextButton(
                    onPressed: _saving ? null : _save,
                    child: Text(
                      "Save",
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontSize: ResponsiveHelper.sp(16),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                SizedBox(width: ResponsiveHelper.w(8)),
              ],
            ),
            body: loading
                ? const Center(child: CircularProgressIndicator())
                : item == null
                    ? Center(
                        child: Text(
                          "This workout no longer exists.",
                          style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: ResponsiveHelper.sp(16)),
                        ),
                      )
                    : _editing
                        ? _buildEditor(colorScheme)
                        : _buildDetails(item, colorScheme),
          ),
        );
      },
    );
  }

  Widget _buildDetails(WorkoutWithLogs item, ColorScheme colorScheme) {
    final workout = item.workout;
    final end = workout.endTime;
    final sameDay = end == null || DateUtils.isSameDay(workout.startTime, end);
    final timeRange = end == null || !end.isAfter(workout.startTime)
        ? DateFormat('h:mm a').format(workout.startTime)
        : '${DateFormat('h:mm a').format(workout.startTime)} – ${DateFormat(sameDay ? 'h:mm a' : 'EEE h:mm a').format(end)}';

    return ListView(
      padding: EdgeInsets.fromLTRB(ResponsiveHelper.w(24), ResponsiveHelper.h(8), ResponsiveHelper.w(24), ResponsiveHelper.h(32)),
      children: [
        Text(
          DateFormat('EEEE, MMM d, yyyy').format(workout.startTime),
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(24),
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        SizedBox(height: ResponsiveHelper.h(4)),
        Text(
          timeRange,
          style: TextStyle(fontSize: ResponsiveHelper.sp(14), color: colorScheme.onSurfaceVariant),
        ),
        SizedBox(height: ResponsiveHelper.h(20)),
        Row(
          children: [
            if (!workout.isStandalone)
              Expanded(child: _buildStat("Duration", formatWorkoutDuration(workout.startTime, end), colorScheme)),
            Expanded(child: _buildStat("Exercises", item.exerciseNames.length.toString(), colorScheme)),
            Expanded(child: _buildStat("Sets", item.logs.length.toString(), colorScheme)),
          ],
        ),
        if (workout.description != null && workout.description!.isNotEmpty) ...[
          SizedBox(height: ResponsiveHelper.h(20)),
          Text(
            workout.description!,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(15),
              fontStyle: FontStyle.italic,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        SizedBox(height: ResponsiveHelper.h(20)),
        Divider(color: colorScheme.outlineVariant, height: 1),
        for (final entry in item.logsByExercise.entries) _buildExerciseBlock(entry.key, entry.value, colorScheme),
      ],
    );
  }

  Widget _buildExerciseBlock(String name, List<ExerciseLog> logs, ColorScheme colorScheme) {
    final note = logs.first.notes;
    return Padding(
      padding: EdgeInsets.only(top: ResponsiveHelper.h(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: ResponsiveHelper.sp(16),
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          if (note != null && note.isNotEmpty) ...[
            SizedBox(height: ResponsiveHelper.h(4)),
            Text(
              note,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(13),
                fontStyle: FontStyle.italic,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          SizedBox(height: ResponsiveHelper.h(8)),
          for (var i = 0; i < logs.length; i++)
            Padding(
              padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(3)),
              child: Row(
                children: [
                  SizedBox(
                    width: ResponsiveHelper.w(32),
                    child: Text(
                      "${i + 1}",
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(14),
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    formatLoggedSet(logs[i]),
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(15),
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(12),
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: ResponsiveHelper.h(4)),
        Text(
          value,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(18),
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildEditor(ColorScheme colorScheme) {
    final sameDay = DateUtils.isSameDay(_start, _end);
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(top: ResponsiveHelper.h(8), bottom: ResponsiveHelper.h(48)),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildTimeField(
                        label: "Start",
                        value: DateFormat('EEE d MMM, h:mm a').format(_start),
                        icon: Icons.edit_calendar_outlined,
                        onTap: _selectStart,
                        colorScheme: colorScheme,
                      ),
                    ),
                    SizedBox(width: ResponsiveHelper.w(12)),
                    Expanded(
                      child: _buildTimeField(
                        label: "End",
                        value: DateFormat(sameDay ? 'h:mm a' : 'EEE d MMM, h:mm a').format(_end),
                        icon: Icons.schedule,
                        onTap: _selectEnd,
                        colorScheme: colorScheme,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveHelper.h(8)),
                Text(
                  "Duration: ${formatWorkoutDuration(_start, _end)}",
                  style: TextStyle(fontSize: ResponsiveHelper.sp(13), color: colorScheme.onSurfaceVariant),
                ),
                SizedBox(height: ResponsiveHelper.h(20)),
                Text(
                  "Description",
                  style: TextStyle(
                    fontSize: ResponsiveHelper.sp(12),
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: ResponsiveHelper.h(8)),
                TextField(
                  controller: _descriptionController,
                  onChanged: (_) => _dirty = true,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  style: TextStyle(fontSize: ResponsiveHelper.sp(15), color: colorScheme.onSurface),
                  decoration: InputDecoration(
                    hintText: "How did your workout go?",
                    hintStyle: TextStyle(color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                SizedBox(height: ResponsiveHelper.h(16)),
              ],
            ),
          ),
          if (_exercises.isEmpty)
            Padding(
              padding: EdgeInsets.all(ResponsiveHelper.w(24)),
              child: Text(
                "No exercises left. Add one below; saving needs at least one set.",
                style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: ResponsiveHelper.sp(14)),
              ),
            ),
          for (final exercise in _exercises)
            Padding(
              key: ValueKey(exercise.key),
              padding: EdgeInsets.only(bottom: ResponsiveHelper.h(16)),
              child: LogSetCard(
                exerciseName: exercise.name,
                headerTitle: exercise.name,
                variant: exercise.variant,
                showLogButton: false,
                showCheckmark: false,
                fullWidth: true,
                initialSets: exercise.sets,
                onChanged: (sets) {
                  exercise.sets = sets;
                  _dirty = true;
                },
                note: exercise.note,
                onNoteChanged: (note) {
                  exercise.note = note;
                  _dirty = true;
                },
                onRemove: () => setState(() {
                  _exercises.remove(exercise);
                  _dirty = true;
                }),
                onAddSet: () {},
                onFinish: (_) {},
              ),
            ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ResponsiveHelper.w(24)),
            child: OutlinedButton.icon(
              onPressed: _saving ? null : _addExercise,
              icon: Icon(Icons.add, color: colorScheme.primary),
              label: Text(
                "Add exercise",
                style: TextStyle(
                  color: colorScheme.primary,
                  fontSize: ResponsiveHelper.sp(15),
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: Size.fromHeight(ResponsiveHelper.h(48)),
                side: BorderSide(color: colorScheme.outlineVariant),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ResponsiveHelper.w(14))),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeField({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    required ColorScheme colorScheme,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ResponsiveHelper.w(8)),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: ResponsiveHelper.h(4.0), horizontal: ResponsiveHelper.w(4.0)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: ResponsiveHelper.sp(12),
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: ResponsiveHelper.h(4)),
            Row(
              children: [
                Flexible(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(16),
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
                SizedBox(width: ResponsiveHelper.w(6)),
                Icon(icon, size: ResponsiveHelper.w(16), color: colorScheme.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
