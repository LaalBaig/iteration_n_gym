import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/services/workout_draft_store.dart';

void main() {
  late Directory dir;
  final store = WorkoutDraftStore();

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('draft_store_test');
    WorkoutDraftStore.directoryProvider = () async => dir;
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('load returns null when no draft exists', () async {
    expect(await store.load(), isNull);
  });

  test('save then load round-trips the draft', () async {
    await store.save({'version': 1, 'sets': [1, 2, 3]});
    expect(await store.load(), {'version': 1, 'sets': [1, 2, 3]});
  });

  test('clear removes the draft, even right after a queued save', () async {
    store.save({'version': 1});
    await store.clear();
    expect(await store.load(), isNull);
  });

  test('an unreadable draft loads as null instead of throwing', () async {
    await File('${dir.path}/active_workout.json').writeAsString('{not json');
    expect(await store.load(), isNull);
  });
}
