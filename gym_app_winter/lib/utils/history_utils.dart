import 'package:intl/intl.dart';
import 'package:gym_app_winter/utils/weight_utils.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// Which set layout an exercise uses, from whatever metadata it has.
LogSetCardVariant variantFor({String? trackingType, String? exerciseType, String? category}) {
  final tType = trackingType?.toLowerCase();
  final eType = exerciseType?.toLowerCase();
  final cat = category?.toLowerCase();
  if (tType == 'time based' || tType == 'timed' || cat == 'timed' || cat == 'cardio') {
    return LogSetCardVariant.timed;
  }
  if (eType == 'bodyweight' || cat == 'bodyweight') return LogSetCardVariant.bodyweight;
  return LogSetCardVariant.weighted;
}

/// The category for an exercise with these [muscles]: normally the main one.
/// But 'Cardio' as a category makes an exercise timed, so a muscle that would
/// contradict [type] is passed over, down to [current], then 'Custom'.
String categoryForType(
  LogSetCardVariant type, {
  required String? trackingType,
  required String? exerciseType,
  required List<String> muscles,
  String? current,
}) =>
    [...muscles, ?current].firstWhere(
      (c) => variantFor(trackingType: trackingType, exerciseType: exerciseType, category: c) == type,
      orElse: () => 'Custom',
    );

/// How a set was logged: as marked when its exercise's type was changed, else
/// like the exercise is [current]ly logged.
LogSetCardVariant loggedVariant(ExerciseLog log, LogSetCardVariant current) =>
    LogSetCardVariant.values.asNameMap()[log.loggedAs] ?? current;

/// How [exercise] is logged now; guessed from its [logs] when its row is gone.
LogSetCardVariant exerciseVariant(Exercise exercise, List<ExerciseLog> logs) => exercise.id.isEmpty
    ? variantFromLogs(logs)
    : variantFor(
        trackingType: exercise.trackingType,
        exerciseType: exercise.exerciseType,
        category: exercise.category,
      );

/// For logs whose exercise row is gone: guess the layout from the sets.
LogSetCardVariant variantFromLogs(List<ExerciseLog> logs) {
  final marked = LogSetCardVariant.values.asNameMap()[logs.firstOrNull?.loggedAs];
  if (marked != null) return marked;
  if (logs.any((l) => (l.time ?? 0) > 0)) return LogSetCardVariant.timed;
  if (logs.isNotEmpty && logs.every((l) => l.weight == 0)) return LogSetCardVariant.bodyweight;
  return LogSetCardVariant.weighted;
}

/// Whether a set map holds enough to be worth saving for its layout.
bool setHasValues(LogSetCardVariant variant, Map<String, dynamic> set) {
  final weight = setWeight(set);
  final reps = (set['reps'] as int?) ?? 0;
  final time = (set['time'] as int?) ?? 0;
  switch (variant) {
    case LogSetCardVariant.timed:
      return time > 0 || weight > 0;
    case LogSetCardVariant.bodyweight:
      return reps > 0;
    case LogSetCardVariant.weighted:
      return weight > 0 && reps > 0;
  }
}

/// Stored sets → the set maps `LogSetCard` edits.
List<Map<String, dynamic>> logsToSetMaps(List<ExerciseLog> logs, LogSetCardVariant variant) {
  return logs.map((l) {
    switch (variant) {
      case LogSetCardVariant.timed:
        // Pre-v11 timed sets kept seconds in `weight`.
        return <String, dynamic>{'weight': 0, 'reps': 0, 'time': l.time ?? l.weight.toInt(), 'isCompleted': 1};
      case LogSetCardVariant.bodyweight:
        return <String, dynamic>{'weight': 0, 'reps': l.reps, 'isCompleted': 1};
      case LogSetCardVariant.weighted:
        return <String, dynamic>{'weight': l.weight, 'reps': l.reps, 'isCompleted': 1};
    }
  }).toList();
}

/// "0:45", "1:30", "1:05:12".
String formatClock(int seconds) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = seconds ~/ 3600;
  final minutes = seconds % 3600 ~/ 60;
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds % 60)}' : '$minutes:${two(seconds % 60)}';
}

/// "Mon, Dec 28"; with the year only where the same day could also be meant
/// in this one.
String formatDay(DateTime day, DateTime now) =>
    DateFormat(now.difference(day).inDays < 300 ? 'EEE, MMM d' : 'EEE, MMM d, y').format(day);

/// "Dec 28"; the year as in [formatDay].
String formatShortDay(DateTime day, DateTime now) =>
    DateFormat(now.difference(day).inDays < 300 ? 'MMM d' : 'MMM d, y').format(day);

/// "Today", "Yesterday", "4 days ago".
String formatDaysAgo(DateTime day, DateTime now) {
  final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  return switch (days) { <= 0 => 'Today', 1 => 'Yesterday', _ => '$days days ago' };
}

/// "24 min", "1 h 5 min"; seconds only when there is not one full minute.
String formatLength(Duration length) {
  if (length.inMinutes < 1) return '${length.inSeconds} sec';
  final minutes = length.inMinutes % 60;
  if (length.inHours == 0) return '$minutes min';
  return minutes == 0 ? '${length.inHours} h' : '${length.inHours} h $minutes min';
}

/// "5 sec", "1:05 min": how much longer.
String formatSecondsMore(int seconds) => seconds < 60 ? '$seconds sec' : '${formatClock(seconds)} min';

/// Seconds of a timed set; before v11 they were kept in `weight`.
int loggedSeconds(ExerciseLog log) => log.time ?? log.weight.toInt();

/// All sets of one exercise in a line: "80 kg × 8, 7 · 82.5 kg × 6",
/// "10, 9, 8 reps", "1:00, 0:55".
String formatSetsLine(List<ExerciseLog> logs, LogSetCardVariant variant) {
  switch (variant) {
    case LogSetCardVariant.timed:
      return [for (final l in logs) formatClock(loggedSeconds(l))].join(', ');
    case LogSetCardVariant.bodyweight:
      final one = logs.length == 1 && logs.first.reps == 1;
      return '${[for (final l in logs) '${l.reps}'].join(', ')} ${one ? 'rep' : 'reps'}';
    case LogSetCardVariant.weighted:
      final parts = <({double weight, List<int> reps})>[];
      for (final l in logs) {
        if (parts.isEmpty || parts.last.weight != l.weight) parts.add((weight: l.weight, reps: []));
        parts.last.reps.add(l.reps);
      }
      return [for (final part in parts) '${formatWeight(part.weight)} kg × ${part.reps.join(', ')}'].join(' · ');
  }
}

/// A note left on one exercise in one workout.
class ExerciseNote {
  const ExerciseNote({required this.workoutId, required this.date, required this.text});
  final String workoutId;
  final DateTime date;
  final String text;
}

/// One note per workout (notes live on set 1), keeping [logs]' order:
/// newest first, as `watchLogsWithWorkoutForExercise` returns them.
List<ExerciseNote> exerciseNotes(List<ExerciseLogWithWorkout> logs) {
  final seen = <String>{};
  final notes = <ExerciseNote>[];
  for (final item in logs) {
    final text = item.log.notes?.trim() ?? '';
    if (text.isEmpty || !seen.add(item.workout.id)) continue;
    notes.add(ExerciseNote(workoutId: item.workout.id, date: item.workout.startTime, text: text));
  }
  return notes;
}
