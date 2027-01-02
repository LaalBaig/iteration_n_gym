import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_winter/constants/ready_made_routines.dart';
import 'package:gym_app_winter/database/database.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/screens/explore_routines_screen.dart';

void main() {
  late AppDatabase db;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 2; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }
  }

  Future<void> open(WidgetTester tester, {Future<void> Function()? prepare}) async {
    rootBundle.clear();
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    DatabaseService().db = db;
    await tester.runAsync(() async => prepare?.call());
    await tester.pumpWidget(const MaterialApp(home: ExploreRoutinesScreen()));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  Future<List<String>> titles(WidgetTester tester) async =>
      [for (final r in (await tester.runAsync(() => db.watchAllRoutinesWithExercises().first))!) r.routine.title];

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => db.close());
  }

  testWidgets('add a group, undo, and add one from its sheet twice', (tester) async {
    await open(tester);
    expect(find.text('Add'), findsNWidgets(6));
    expect(find.text('Add both'), findsOneWidget);
    await tap(tester, find.text('Add all 3'));
    expect(await titles(tester), ['Push Day', 'Pull Day', 'Leg Day']);
    expect(find.text('Added'), findsNWidgets(3));
    expect(find.text('Add all 3'), findsNothing);
    await tap(tester, find.text('Undo'));
    expect(await titles(tester), isEmpty);
    expect(find.text('Added'), findsNothing);

    for (final label in ['Add to your routines', 'Add it again']) {
      await tap(tester, find.text('Push Day'));
      expect(find.text('3 × 15'), findsOneWidget);
      expect(find.text('Chest, Triceps, Front Delt'), findsOneWidget);
      await tap(tester, find.text(label));
    }
    expect(await titles(tester), ['Push Day', 'Push Day']);
    expect(find.text('Push Day added to your routines'), findsOneWidget);
    expect(find.text('Add all 2'), findsOneWidget);
    // Undo takes back only the last one.
    await tap(tester, find.text('Undo'));
    expect(await titles(tester), ['Push Day']);
    await close(tester);
  });

  testWidgets('knows a routine from before by its old name, but not one of your own', (tester) async {
    await open(tester, prepare: () async {
      final pull = readyMadeRoutines.firstWhere((r) => r['title'] == 'Pull Day');
      await db.insertRoutine('Pull Day (PPL)', pull['exercises'] as List<Map<String, dynamic>>);
      await db.insertRoutine('Leg Day', [{'name': 'Hack Squat', 'category': 'Legs'}]);
    });
    expect(find.text('Added'), findsOneWidget);
    expect(find.bySemanticsLabel('Add Pull Day to your routines'), findsNothing);
    expect(find.bySemanticsLabel('Add Leg Day to your routines'), findsOneWidget);
    await close(tester);
  });

  test('many routines added in the same moment each get their own id', () async {
    final db = AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    final ids = {
      for (var i = 0; i < 50; i++) ...await db.insertRoutines(readyMadeRoutines.take(3).toList()),
    };
    expect(ids, hasLength(150));
    await db.close();
  });
}
