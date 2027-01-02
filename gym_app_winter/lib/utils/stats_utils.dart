import 'package:intl/intl.dart';
import 'package:gym_app_winter/constants/body_shapes.dart';
import 'package:gym_app_winter/constants/muscles.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/utils/volume_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// Pure aggregation behind the Stats tab, kept out of the widgets so it can
/// be tested. Units never mix: lifting volume is kg, timed work is seconds,
/// and muscles are counted in sets.

/// Periods that end today and roll along, so no period is empty only because
/// it has just begun (`../design/DESIGN.md`, decision 11).
enum StatsPeriod {
  week('7 days'),
  month('4 weeks'),
  year('12 months'),
  all('All time');

  const StatsPeriod(this.label);
  final String label;

  /// First moment of the period, or null for all time. The 12 months are this
  /// month and the 11 before it.
  DateTime? startFrom(DateTime now) => switch (this) {
        StatsPeriod.week => DateTime(now.year, now.month, now.day - 6),
        StatsPeriod.month => DateTime(now.year, now.month, now.day - 27),
        StatsPeriod.year => DateTime(now.year, now.month - 11),
        StatsPeriod.all => null,
      };

  /// The same length of time just before, to compare with; null for all time.
  /// For the 12 months both end on the same day of the month, so a month that
  /// has just begun is not compared with a full one.
  ({DateTime from, DateTime to})? before(DateTime now) {
    final start = startFrom(now);
    return switch (this) {
      StatsPeriod.week => (from: DateTime(now.year, now.month, now.day - 13), to: start!),
      StatsPeriod.month => (from: DateTime(now.year, now.month, now.day - 55), to: start!),
      StatsPeriod.year => (
          from: DateTime(now.year - 1, now.month - 11),
          to: _earlier(DateTime(now.year - 1, now.month, now.day + 1), DateTime(now.year - 1, now.month + 1)),
        ),
      StatsPeriod.all => null,
    };
  }
}

DateTime _earlier(DateTime a, DateTime b) => a.isBefore(b) ? a : b;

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

List<LogWithWorkoutAndExercise> logsBetween(List<LogWithWorkoutAndExercise> logs, DateTime from, DateTime to) => [
      for (final l in logs)
        if (!l.workout.startTime.isBefore(from) && l.workout.startTime.isBefore(to)) l,
    ];

List<LogWithWorkoutAndExercise> logsInPeriod(
  List<LogWithWorkoutAndExercise> logs,
  StatsPeriod period,
  DateTime now,
) {
  final from = period.startFrom(now);
  return from == null ? logs : logsBetween(logs, from, DateTime(now.year, now.month, now.day + 1));
}

/// "3,051 kg less than the 7 days before", and whether that is more. Under 2
/// percent is "about the same". Null when neither has volume.
({String text, bool more})? compareVolume(double volume, double before, StatsPeriod period) {
  final than = 'the ${period.label} before';
  if (before <= 0) return volume > 0 ? (text: 'No volume in $than', more: false) : null;
  final difference = volume - before;
  if (difference.abs() < 0.02 * before) return (text: 'About the same as $than', more: false);
  final amount = formatStatNumber(difference.abs());
  return difference > 0
      ? (text: '$amount kg more than $than', more: true)
      : (text: '$amount kg less than $than', more: false);
}

class StatsSummary {
  const StatsSummary({
    required this.workouts,
    required this.sets,
    required this.reps,
    required this.volumeKg,
    required this.timedSeconds,
  });

  final int workouts;
  final int sets;
  final int reps;
  final double volumeKg;
  final int timedSeconds;
}

StatsSummary summarize(List<LogWithWorkoutAndExercise> logs) {
  var reps = 0;
  var volume = 0.0;
  var timed = 0;
  for (final item in logs) {
    if (isTimedSet(item)) {
      timed += item.log.time ?? 0;
      continue;
    }
    reps += item.log.reps;
    volume += liftVolumeKg(item);
  }
  return StatsSummary(
    workouts: {for (final l in logs) l.workout.id}.length,
    sets: logs.length,
    reps: reps,
    volumeKg: volume,
    timedSeconds: timed,
  );
}

class RankedExercise {
  const RankedExercise(this.exercise, this.volumeKg, this.sets);
  final Exercise exercise;
  String get name => exercise.name;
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
  final exercises = <String, Exercise>{};
  for (final item in logs) {
    if (isTimedSet(item)) continue;
    final name = item.exercise.name;
    exercises[name] = item.exercise;
    volume[name] = (volume[name] ?? 0) + liftVolumeKg(item);
    sets[name] = (sets[name] ?? 0) + 1;
  }
  final ranked = volume.entries.where((e) => e.value > 0).map((e) => RankedExercise(exercises[e.key]!, e.value, sets[e.key]!)).toList()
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

/// Sets per body region for the balance view. A set counts once for each
/// region, at its highest value there.
Map<String, double> setsByRegion(List<LogWithWorkoutAndExercise> logs) {
  final counts = {for (final region in muscleRegions.keys) region: 0.0};
  for (final item in logs) {
    final sets = muscleSets(item);
    muscleRegions.forEach((region, muscles) {
      final highest = muscles.map((m) => sets[m] ?? 0).reduce((a, b) => a > b ? a : b);
      counts[region] = counts[region]! + highest;
    });
  }
  return counts;
}

/// 0 for nothing, then 1 to 3 for each third of [most].
int setsLevel(double sets, double most) => sets <= 0 || most <= 0 ? 0 : (sets / most * 3).ceil().clamp(1, 3);

/// How strongly each muscle is coloured on the body picture, 0 to 3. Sets of
/// an exercise that only names a whole region ("Legs") colour all of it.
Map<String, int> bodyLevels(Map<String, double> setsByMuscle) {
  final sets = <String, double>{};
  muscleRegions.forEach((region, muscles) {
    // Chest and Core are also muscles with a shape of their own.
    final isShape = region == 'Chest' || region == 'Core';
    final whole = isShape ? 0.0 : setsByMuscle[region] ?? 0;
    for (final m in muscles) {
      if (isShape || m != region) sets[m] = (setsByMuscle[m] ?? 0) + whole;
    }
  });
  final most = sets.values.fold(0.0, (a, b) => a > b ? a : b);
  return sets.map((m, n) => MapEntry(m, setsLevel(n, most)));
}

/// The same for what one exercise trains, the main muscle first. Null when
/// none of [muscles] has a shape on the body ("Cardio").
Map<String, int>? bodyLevelsOf(List<String> muscles) {
  final levels = bodyLevels({for (final m in muscles.skip(1)) m: 0.5, if (muscles.isNotEmpty) muscles.first: 1});
  return levels.entries.any((e) => e.value > 0 && (bodyFront.containsKey(e.key) || bodyBack.containsKey(e.key)))
      ? levels
      : null;
}

class HeaviestSet {
  const HeaviestSet(this.exercise, this.weightKg, this.reps, {this.isRecord = false});
  final Exercise exercise;
  String get name => exercise.name;
  final double weightKg;
  final int reps;
  final bool isRecord;
}

/// Heaviest single set per exercise, heaviest first. With equal weight the
/// one with more reps, then the one in [recordIds] (see `recordSets`).
List<HeaviestSet> heaviestSets(
  List<LogWithWorkoutAndExercise> logs, {
  Set<int> recordIds = const {},
  int count = 5,
}) {
  final best = <String, HeaviestSet>{};
  for (final item in logs) {
    if (isTimedSet(item) || item.log.weight <= 0) continue;
    final set = HeaviestSet(item.exercise, item.log.weight, item.log.reps, isRecord: recordIds.contains(item.log.id));
    final known = best[set.name];
    final order = known == null
        ? 1
        : set.weightKg != known.weightKg
            ? set.weightKg.compareTo(known.weightKg)
            : set.reps != known.reps
                ? set.reps.compareTo(known.reps)
                : (set.isRecord ? 1 : 0) - (known.isRecord ? 1 : 0);
    if (order > 0) best[set.name] = set;
  }
  final sorted = best.values.toList()..sort((a, b) => b.weightKg.compareTo(a.weightKg));
  return sorted.take(count).toList();
}

/// Whole days since 1970, free of daylight saving.
int _dayNumber(DateTime t) => DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

/// Time columns for a period: 7 days, 4 weeks, 12 months, or one column per
/// year for all time. [labels] are short, [names] complete.
class PeriodBuckets {
  PeriodBuckets._(this.labels, this.names, this._indexOf);

  final List<String> labels;
  final List<String> names;
  final int Function(DateTime) _indexOf;

  int get length => labels.length;
  int indexOf(DateTime t) => _indexOf(t).clamp(0, labels.length - 1);

  factory PeriodBuckets.forPeriod(StatsPeriod period, DateTime now, {DateTime? earliest}) {
    final start = period.startFrom(now);
    DateTime day(int i) => DateTime(start!.year, start.month, start.day + i);
    switch (period) {
      case StatsPeriod.week:
        return PeriodBuckets._(
          [for (var i = 0; i < 7; i++) DateFormat('EEE').format(day(i))],
          [for (var i = 0; i < 7; i++) DateFormat('EEE, MMM d').format(day(i))],
          (t) => _dayNumber(t) - _dayNumber(start!),
        );
      case StatsPeriod.month:
        return PeriodBuckets._(
          [for (var i = 0; i < 4; i++) DateFormat('MMM d').format(day(7 * i))],
          [for (var i = 0; i < 4; i++) _dayRange(day(7 * i), day(7 * i + 6))],
          (t) => (_dayNumber(t) - _dayNumber(start!)) ~/ 7,
        );
      case StatsPeriod.year:
        final months = [for (var i = 0; i < 12; i++) DateTime(start!.year, start.month + i)];
        return PeriodBuckets._(
          [for (final m in months) DateFormat('MMMMM').format(m)],
          [for (final m in months) DateFormat('MMMM y').format(m)],
          (t) => (t.year - start!.year) * 12 + t.month - start.month,
        );
      case StatsPeriod.all:
        final first = (earliest ?? now).year;
        final years = [for (var y = first; y <= now.year; y++) y];
        return PeriodBuckets._(
          [for (final y in years) years.length > 7 ? "'${'${y % 100}'.padLeft(2, '0')}" : '$y'],
          [for (final y in years) '$y'],
          (t) => t.year - first,
        );
    }
  }
}

String _dayRange(DateTime a, DateTime b) => '${DateFormat('MMM d').format(a)} – ${DateFormat('MMM d').format(b)}';

/// "Dec 26 – Jan 1", or "Feb 2026 – Jan 2027" for the long periods.
String formatPeriodRange(StatsPeriod period, DateTime now, {DateTime? earliest}) {
  final from = period.startFrom(now) ?? earliest ?? now;
  if (period == StatsPeriod.week || period == StatsPeriod.month) return _dayRange(from, now);
  final month = DateFormat('MMM y');
  final (a, b) = (month.format(from), month.format(now));
  return a == b ? a : '$a – $b';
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
