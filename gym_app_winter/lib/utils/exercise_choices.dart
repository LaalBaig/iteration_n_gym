import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:gym_app_winter/constants/muscles.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/models/catalog_exercise.dart';

/// Every exercise the user can add: the app's own and the user's. An app
/// exercise the user already has is given as it is stored.
Future<List<CatalogExercise>> loadExerciseChoices(AppDatabase db) async {
  final catalog = jsonDecode(await rootBundle.loadString('assets/exercises.json')) as List;
  final active = [for (final e in await db.select(db.exercises).get()) if (!e.isDeleted) e];
  // By name too: a row that came from a routine has an id of its own.
  final byId = {for (final e in active) e.id: e};
  final byName = {for (final e in active) e.name: e};
  Exercise? stored(Map json) => byId[json['id']] ?? byName[json['name']];
  final own = [
    for (final e in active)
      if (isCustomExerciseId(e.id))
        CatalogExercise(
          id: e.id,
          name: e.name,
          category: e.category,
          muscles: [for (final m in await db.getMusclesForExercise(e.id)) m.muscle.name],
          exerciseType: e.exerciseType,
          trackingType: e.trackingType,
        ),
  ];
  // The user's own wins over an app exercise of the same name (one that the
  // app got later), so the name isn't listed twice.
  final ownNames = {for (final e in own) e.name.toLowerCase()};
  return [
    for (final json in catalog)
      if (!ownNames.contains((json['name'] as String).toLowerCase()))
        CatalogExercise(
          id: json['id'],
          name: stored(json)?.name ?? json['name'],
          category: stored(json)?.category ?? json['category'],
          muscles: List<String>.from(json['muscles'] ?? const []),
          exerciseType: stored(json)?.exerciseType ?? json['exerciseType'],
          trackingType: stored(json)?.trackingType ?? json['trackingType'],
        ),
    ...own,
  ];
}

/// When an exercise was last done, as the Exercises tab groups its list.
enum LastUse {
  week('Last 7 days'),
  month('Last 4 weeks'),
  earlier('Earlier'),
  never('Not done yet');

  const LastUse(this.label);
  final String label;

  static LastUse of(DateTime? last, DateTime now) {
    if (last == null) return never;
    final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(last.year, last.month, last.day)).inDays;
    return days < 7 ? week : (days < 28 ? month : earlier);
  }
}

/// The last used first; those not done yet at the end, by name.
List<ListedExercise> sortByLastUse(Iterable<ListedExercise> listed) => listed.toList()
  ..sort((a, b) {
    final byDate = (b.last ?? DateTime(0)).compareTo(a.last ?? DateTime(0));
    return byDate != 0 ? byDate : a.exercise.name.toLowerCase().compareTo(b.exercise.name.toLowerCase());
  });

/// [sortByLastUse], in groups. Empty groups are left out.
Map<LastUse, List<ListedExercise>> groupByLastUse(Iterable<ListedExercise> listed, DateTime now) {
  final groups = <LastUse, List<ListedExercise>>{};
  for (final e in sortByLastUse(listed)) {
    (groups[LastUse.of(e.last, now)] ??= []).add(e);
  }
  return groups;
}

/// The muscle group to list an exercise under. The category of a user's own
/// exercise is its main muscle ("Lats"), which belongs to a group ("Back").
String exerciseGroup(CatalogExercise exercise) {
  const others = {'Cardio', 'Full Body'};
  if (muscleRegions.containsKey(exercise.category) || others.contains(exercise.category)) return exercise.category;
  for (final muscle in [exercise.category, ...exercise.muscles]) {
    if (muscle == 'Cardio') return muscle;
    for (final MapEntry(key: group, value: muscles) in muscleRegions.entries) {
      if (muscles.contains(muscle)) return group;
    }
  }
  return 'Other';
}

/// Exercises by [exerciseGroup], the groups by name and "Other" last. Every
/// word of [query] must be in the name, a muscle or the group.
Map<String, List<CatalogExercise>> groupExercises(
  List<CatalogExercise> exercises, {
  String query = '',
  String? group,
}) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final groups = <String, List<CatalogExercise>>{};
  for (final e in exercises) {
    final ofGroup = exerciseGroup(e);
    if (group != null && ofGroup != group) continue;
    final text = [e.name, ofGroup, ...e.muscles].join('\n').toLowerCase();
    if (words.every(text.contains)) groups.putIfAbsent(ofGroup, () => []).add(e);
  }
  final names = groups.keys.toList()
    ..sort((a, b) => a == 'Other' ? 1 : (b == 'Other' ? -1 : a.compareTo(b)));
  return {for (final name in names) name: groups[name]!};
}
