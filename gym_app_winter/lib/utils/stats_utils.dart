import 'package:intl/intl.dart';
import 'package:gym_app_winter/constants/muscles.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/volume_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// Pure aggregation behind the Stats tab, kept out of the widgets so it can
/// be tested. Units never mix: lifting volume is kg, timed work is seconds,
/// and the heatmap counts sets.

enum StatsPeriod {
  week('This week'),
  month('This month'),
  year('This year'),
  all('All time');

  const StatsPeriod(this.label);
  final String label;

  /// Inclusive start, or null for all time.
  DateTime? startFrom(DateTime now) => switch (this) {
        StatsPeriod.week => DateTime(now.year, now.month, now.day - (now.weekday - 1)),
        StatsPeriod.month => DateTime(now.year, now.month),
        StatsPeriod.year => DateTime(now.year),
        StatsPeriod.all => null,
      };

  /// Exclusive end.
  DateTime endBefore(DateTime now) => switch (this) {
        StatsPeriod.week => DateTime(now.year, now.month, now.day - (now.weekday - 1) + 7),
        StatsPeriod.month => DateTime(now.year, now.month + 1),
        StatsPeriod.year || StatsPeriod.all => DateTime(now.year + 1),
      };
}

/// How the set was logged, which can differ from the exercise's type today.
LogSetCardVariant _variantOf(LogWithWorkoutAndExercise item) {
  final e = item.exercise;
  if ((item.log.time ?? 0) > 0) return LogSetCardVariant.timed;
  return loggedVariant(
    item.log,
    variantFor(trackingType: e.trackingType, exerciseType: e.exerciseType, category: e.category),
  );
}

bool isTimedSet(LogWithWorkoutAndExercise item) => _variantOf(item) == LogSetCardVariant.timed;

/// Uses the bodyweight recorded with the workout, not today's.
double liftVolumeKg(LogWithWorkoutAndExercise item) {
  final variant = _variantOf(item);
  if (variant == LogSetCardVariant.timed) return 0;
  return calcSetVolume(
    weight: item.log.weight,
    reps: item.log.reps,
    trackingType: null,
    category: '',
    exerciseType: variant.name,
    bodyweightKg: item.workout.bodyweightKg,
  );
}

List<LogWithWorkoutAndExercise> logsInPeriod(
  List<LogWithWorkoutAndExercise> logs,
  StatsPeriod period,
  DateTime now,
) {
  final from = period.startFrom(now);
  final to = period.endBefore(now);
  return logs.where((l) {
    final t = l.workout.startTime;
    return (from == null || !t.isBefore(from)) && t.isBefore(to);
  }).toList();
}

class StatsSummary {
  const StatsSummary({
    required this.workouts,
    required this.sets,
    required this.reps,
    required this.volumeKg,
    required this.heaviestKg,
    required this.timedSeconds,
  });

  final int workouts;
  final int sets;
  final int reps;
  final double volumeKg;
  final double heaviestKg;
  final int timedSeconds;
}

StatsSummary summarize(List<LogWithWorkoutAndExercise> logs) {
  var reps = 0;
  var volume = 0.0;
  var heaviest = 0.0;
  var timed = 0;
  for (final item in logs) {
    if (isTimedSet(item)) {
      timed += item.log.time ?? 0;
      continue;
    }
    reps += item.log.reps;
    volume += liftVolumeKg(item);
    if (item.log.weight > heaviest) heaviest = item.log.weight;
  }
  return StatsSummary(
    workouts: {for (final l in logs) l.workout.id}.length,
    sets: logs.length,
    reps: reps,
    volumeKg: volume,
    heaviestKg: heaviest,
    timedSeconds: timed,
  );
}

class RankedExercise {
  const RankedExercise(this.name, this.volumeKg, this.sets);
  final String name;
  final double volumeKg;
  final int sets;
}

/// Lifts ranked by kg volume. Timed sets are left out, not added as seconds.
List<RankedExercise> topExercisesByVolume(
  List<LogWithWorkoutAndExercise> logs, {
  int count = 5,
}) {
  final volume = <String, double>{};
  final sets = <String, int>{};
  for (final item in logs) {
    if (isTimedSet(item)) continue;
    final name = item.exercise.name;
    volume[name] = (volume[name] ?? 0) + liftVolumeKg(item);
    sets[name] = (sets[name] ?? 0) + 1;
  }
  final ranked = volume.entries.where((e) => e.value > 0).map((e) => RankedExercise(e.key, e.value, sets[e.key]!)).toList()
    ..sort((a, b) => b.volumeKg.compareTo(a.volumeKg));
  return ranked.take(count).toList();
}

/// What one set counts for: 1 for the exercise's main muscle, 0.5 for each
/// other one (user decision, session 23). An exercise with no known muscles
/// counts for its category.
Map<String, double> muscleSets(LogWithWorkoutAndExercise item) {
  if (item.muscles.isEmpty) {
    final category = item.exercise.category;
    return category.isEmpty ? const {} : {category: 1};
  }
  return {
    for (final muscle in item.muscles.skip(1)) muscle: 0.5,
    item.muscles.first: 1,
  };
}

/// Sets per muscle (see [muscleSets]), most-trained first.
List<MapEntry<String, double>> setsByMuscle(List<LogWithWorkoutAndExercise> logs) {
  final counts = <String, double>{};
  for (final item in logs) {
    muscleSets(item).forEach((muscle, sets) => counts[muscle] = (counts[muscle] ?? 0) + sets);
  }
  return counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

class PersonalRecord {
  const PersonalRecord(this.name, this.category, this.weightKg);
  final String name;
  final String category;
  final double weightKg;
}

/// Heaviest single set per exercise, heaviest first.
List<PersonalRecord> personalRecords(List<LogWithWorkoutAndExercise> logs, {int count = 5}) {
  final best = <String, PersonalRecord>{};
  for (final item in logs) {
    if (isTimedSet(item) || item.log.weight <= 0) continue;
    final name = item.exercise.name;
    if (item.log.weight > (best[name]?.weightKg ?? 0)) {
      best[name] = PersonalRecord(name, item.exercise.category, item.log.weight);
    }
  }
  final sorted = best.values.toList()..sort((a, b) => b.weightKg.compareTo(a.weightKg));
  return sorted.take(count).toList();
}

/// Time columns for a period: days of the week, weeks of the month, months
/// of the year, or one column per year for all time.
class PeriodBuckets {
  PeriodBuckets._(this.labels, this._indexOf);

  final List<String> labels;
  final int Function(DateTime) _indexOf;

  int get length => labels.length;
  int indexOf(DateTime t) => _indexOf(t).clamp(0, labels.length - 1);

  factory PeriodBuckets.forPeriod(StatsPeriod period, DateTime now, {DateTime? earliest}) {
    switch (period) {
      case StatsPeriod.week:
        final start = period.startFrom(now)!;
        return PeriodBuckets._(
          const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
          (t) => DateTime(t.year, t.month, t.day).difference(start).inDays,
        );
      case StatsPeriod.month:
        final days = DateTime(now.year, now.month + 1, 0).day;
        final weeks = (days - 1) ~/ 7 + 1;
        return PeriodBuckets._(List.generate(weeks, (i) => 'W${i + 1}'), (t) => (t.day - 1) ~/ 7);
      case StatsPeriod.year:
        return PeriodBuckets._(
          List.generate(12, (i) => DateFormat.MMM().format(DateTime(2000, i + 1))),
          (t) => t.month - 1,
        );
      case StatsPeriod.all:
        final first = (earliest ?? now).year;
        return PeriodBuckets._(
          [for (var y = first; y <= now.year; y++) '$y'],
          (t) => t.year - first,
        );
    }
  }
}

DateTime? earliestLog(List<LogWithWorkoutAndExercise> logs) {
  DateTime? earliest;
  for (final l in logs) {
    if (earliest == null || l.workout.startTime.isBefore(earliest)) earliest = l.workout.startTime;
  }
  return earliest;
}

/// Lifting volume (kg) per time column. Expects logs already in [period].
List<double> volumeTrend(
  List<LogWithWorkoutAndExercise> logs,
  PeriodBuckets buckets,
) {
  final values = List.filled(buckets.length, 0.0);
  for (final item in logs) {
    values[buckets.indexOf(item.workout.startTime)] += liftVolumeKg(item);
  }
  return values;
}

/// Sets per muscle per time column (see [muscleSets]): one unit, so cells
/// compare fairly across lifting and cardio rows. Rows: the muscles trained in
/// [logs], in [allMuscles] order, then any names not in that list.
({List<String> rows, List<List<double>> cells}) muscleHeatmap(
  List<LogWithWorkoutAndExercise> logs,
  PeriodBuckets buckets,
) {
  final byMuscle = <String, List<double>>{};
  for (final l in logs) {
    final column = buckets.indexOf(l.workout.startTime);
    muscleSets(l).forEach((muscle, sets) {
      (byMuscle[muscle] ??= List.filled(buckets.length, 0.0))[column] += sets;
    });
  }
  final rows = [
    ...allMuscles.where(byMuscle.containsKey),
    ...byMuscle.keys.where((m) => !allMuscles.contains(m)),
  ];
  return (rows: rows, cells: [for (final muscle in rows) byMuscle[muscle]!]);
}

/// "1 set", "2.5 sets".
String formatSets(double sets) =>
    '${sets == sets.roundToDouble() ? sets.toInt() : sets} ${sets == 1 ? 'set' : 'sets'}';

/// "980", "12,450", "124k" — whole numbers, compact past 100k.
String formatStatNumber(double value) {
  if (value >= 100000) return '${NumberFormat('#,##0').format(value / 1000)}k';
  return NumberFormat('#,##0').format(value);
}

/// "1h 20m", "45m", "30s".
String formatSeconds(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m';
  return '${seconds}s';
}

DateTime _weekStart(DateTime t) => DateTime(t.year, t.month, t.day - (t.weekday - 1));

/// Monday-first: whether anything was logged on each day of this week.
List<bool> daysTrainedThisWeek(List<LogWithWorkoutAndExercise> logs, DateTime now) {
  final start = _weekStart(now);
  final days = List.filled(7, false);
  for (final l in logs) {
    final t = l.workout.startTime;
    final d = DateTime(t.year, t.month, t.day).difference(start).inDays;
    if (d >= 0 && d < 7) days[d] = true;
  }
  return days;
}
