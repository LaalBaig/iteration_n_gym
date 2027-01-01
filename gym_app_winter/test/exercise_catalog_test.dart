import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/constants/muscles.dart';
import 'package:gym_app_winter/constants/ready_made_routines.dart';
import 'package:gym_app_winter/utils/history_utils.dart';
import 'package:gym_app_winter/widgets/log_set_card.dart' show LogSetCardVariant;

/// Guards assets/exercises.json: the app and stats rely on these invariants.
void main() {
  final List<dynamic> catalog = jsonDecode(File('assets/exercises.json').readAsStringSync());
  const categories = {'Chest', 'Back', 'Legs', 'Shoulders', 'Arms', 'Core', 'Cardio', 'Full Body'};

  test('ids and names are unique', () {
    final ids = catalog.map((e) => e['id']).toList();
    final names = catalog.map((e) => (e['name'] as String).toLowerCase()).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(names.toSet(), hasLength(names.length));
  });

  test('every entry is complete and fits the schema', () {
    for (final e in catalog) {
      final name = e['name'] as String;
      expect(name.length, inInclusiveRange(1, 50), reason: name); // Exercises.name limit
      expect(categories, contains(e['category']), reason: name);
      expect(['Weighted', 'Bodyweight'], contains(e['exerciseType']), reason: name);
      expect(['Reps', 'Time Based'], contains(e['trackingType']), reason: name);
      expect(e['muscles'], isNotEmpty, reason: name);
    }
  });

  test('every catalog muscle can be picked for a custom exercise', () {
    final used = {for (final e in catalog) ...List<String>.from(e['muscles'])};
    expect(used.difference(allMuscles.toSet()), isEmpty);
    expect(allMuscles.toSet(), hasLength(allMuscles.length));
  });

  test('ready-made routines use exercises from the catalog', () {
    final byName = {for (final e in catalog) e['name']: e};
    for (final routine in readyMadeRoutines) {
      for (final exercise in routine['exercises'] as List<Map<String, dynamic>>) {
        final name = '${routine['title']}: ${exercise['name']}';
        final entry = byName[exercise['name']];
        expect(entry, isNotNull, reason: '$name is not in the catalog');
        for (final key in ['category', 'exerciseType', 'trackingType']) {
          expect(exercise[key], entry[key], reason: '$name, $key');
        }
        expect(jsonDecode(exercise['sets'] as String), isNotEmpty, reason: name);
      }
    }
  });

  test('each old routine name leads to one catalog exercise, and is not one itself', () {
    final names = {for (final e in catalog) e['name'] as String};
    expect(oldReadyMadeNames, hasLength(15));
    expect(names, containsAll(oldReadyMadeNames.values));
    expect(names.intersection(oldReadyMadeNames.keys.toSet()), isEmpty);
    expect(oldReadyMadeNames.values.toSet(), hasLength(oldReadyMadeNames.length));
  });

  test('cardio is always timed', () {
    for (final e in catalog.where((e) => e['category'] == 'Cardio')) {
      final variant = variantFor(
        trackingType: e['trackingType'],
        exerciseType: e['exerciseType'],
        category: e['category'],
      );
      expect(variant, LogSetCardVariant.timed, reason: e['name']);
    }
  });

  test('existing catalog ids are kept (history and routines refer to them)', () {
    final ids = catalog.map((e) => e['id']).toSet();
    for (final id in ['ex_bench_press', 'ex_squat', 'ex_deadlift', 'ex_plank', 'ex_running', 'ex_farmers_walk']) {
      expect(ids, contains(id));
    }
  });
}
