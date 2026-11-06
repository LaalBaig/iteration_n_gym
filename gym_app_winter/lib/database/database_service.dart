import 'package:flutter/foundation.dart';
import 'package:gym_app_winter/database/database.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  AppDatabase _db = AppDatabase();
  AppDatabase get db => _db;

  /// Lets tests swap in an in-memory database (`AppDatabase.forTesting`).
  @visibleForTesting
  set db(AppDatabase value) => _db = value;

  // Helper methods can be added here if needed to wrap complex logic
}
