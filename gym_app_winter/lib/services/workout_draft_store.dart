import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Persists the in-progress workout as a single JSON file so a session
/// survives the app being killed. Only ever holds one draft.
class WorkoutDraftStore {
  static final WorkoutDraftStore _instance = WorkoutDraftStore._internal();
  factory WorkoutDraftStore() => _instance;
  WorkoutDraftStore._internal();

  static const _fileName = 'active_workout.json';

  /// Overridable so tests can point the store at a temp directory.
  @visibleForTesting
  static Future<Directory> Function() directoryProvider =
      getApplicationDocumentsDirectory;

  // Writes and deletes are chained so they land in call order and a slow
  // write can never overwrite a later clear().
  Future<void> _queue = Future.value();

  Future<File> _file() async {
    final dir = await directoryProvider();
    return File('${dir.path}/$_fileName');
  }

  Future<void> save(Map<String, dynamic> draft) {
    final json = jsonEncode(draft);
    return _enqueue(() async {
      final file = await _file();
      // Write-then-rename so a kill mid-write leaves the previous draft intact.
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(json, flush: true);
      await tmp.rename(file.path);
    });
  }

  Future<void> clear() => _enqueue(() async {
        final file = await _file();
        if (await file.exists()) await file.delete();
      });

  Future<Map<String, dynamic>?> load() async {
    await _queue;
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Discarding unreadable workout draft: $e');
      return null;
    }
  }

  Future<void> _enqueue(Future<void> Function() op) {
    final next = _queue.then((_) => op()).catchError((e) {
      debugPrint('Workout draft write failed: $e');
    });
    _queue = next;
    return next;
  }
}
