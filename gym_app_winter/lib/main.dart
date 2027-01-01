import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app_winter/constants/ready_made_routines.dart';
import 'package:gym_app_winter/navigation/app_router.dart';
import 'package:gym_app_winter/widgets/minimized_workout_bar.dart';
import 'package:gym_app_winter/palette/color_scheme.dart';
import 'package:gym_app_winter/utils/responsive_helper.dart';
import 'package:gym_app_winter/theme/app_theme.dart';
import 'package:gym_app_winter/services/notification_service.dart';
import 'package:gym_app_winter/database/database_service.dart';
import 'package:gym_app_winter/state/bodyweight.dart';
import 'package:gym_app_winter/state/display_name.dart';

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  Bodyweight.loadFrom(prefs);
  DisplayName.loadFrom(prefs);
  final isDark = prefs.getBool('isDarkTheme');
  final initialTheme = isDark == null
      ? ThemeMode.system
      : (isDark ? ThemeMode.dark : ThemeMode.light);
  runApp(MyApp(initialThemeMode: initialTheme));

  // Notification setup can involve a system permission dialog; doing this
  // after runApp() avoids blocking the first frame on it.
  NotificationService().initialize().catchError((e) {
    debugPrint('Notification initialization failed: $e');
  });

  _repairExerciseData().catchError((e) {
    debugPrint('Exercise data repair failed: $e');
  }).then((_) {
    // Repairs "last logged" dates left stale by workouts deleted before this
    // was kept in sync. Only after the repair above, which can merge two
    // exercises: run together, this wrote back the dates from before the merge.
    return DatabaseService().db.refreshLastLogs();
  }).catchError((e) {
    debugPrint('Refreshing last-logged dates failed: $e');
  });

  // Workouts from before v14 have no bodyweight of their own yet.
  final bodyweightKg = Bodyweight.kg.value;
  if (bodyweightKg != null) {
    DatabaseService().db.fillMissingBodyweight(bodyweightKg).catchError((e) {
      debugPrint('Filling in past bodyweight failed: $e');
    });
  }
}

/// Fixes rows written by older versions. Every step is safe to run on each
/// launch; the order matters (see `repairTimedLogs`).
Future<void> _repairExerciseData() async {
  final jsonString = await rootBundle.loadString('assets/exercises.json');
  final List<dynamic> jsonList = jsonDecode(jsonString);
  final catalogByName = <String, ({String? exerciseType, String? trackingType})>{
    for (final entry in jsonList)
      entry['name'] as String: (
        exerciseType: entry['exerciseType'] as String?,
        trackingType: entry['trackingType'] as String?,
      ),
  };
  final db = DatabaseService().db;
  try {
    await db.moveToCatalogNames(oldReadyMadeNames, {
      for (final entry in jsonList)
        entry['name'] as String: (
          category: entry['category'] as String,
          exerciseType: entry['exerciseType'] as String?,
          trackingType: entry['trackingType'] as String?,
        ),
    }, keepApart: oldNamesKeptApart);
  } catch (e) {
    // Nothing was changed; the other repairs don't depend on it.
    debugPrint('Moving to catalog names failed: $e');
  }
  await db.backfillExerciseMetadata(catalogByName);
  await db.repairTimedLogs();
  final muscles = {
    for (final entry in jsonList)
      entry['name'] as String: List<String>.from(entry['muscles'] ?? const []),
  };
  await db.syncCatalogMuscles({
    ...muscles,
    // A second exercise that stays still trains the same muscles.
    for (final name in oldNamesKeptApart) name: muscles[oldReadyMadeNames[name]] ?? const [],
  });
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.initialThemeMode = ThemeMode.system});

  final ThemeMode initialThemeMode;

  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  void toggleTheme(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkTheme', isDark);
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  final _appRouter = AppRouter();

  @override
  Widget build(BuildContext context) {
    ResponsiveHelper.init(context);
    return MaterialApp.router(
      scaffoldMessengerKey: scaffoldMessengerKey,
      title: "Fitness App",
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFFFFFF), // White
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF4C3BC9),
          onPrimary: Colors.white,
          primaryContainer: Color(0xFFEEEDFE),
          onPrimaryContainer: Color(0xFF3C3489),
          surface: Colors.white,
          onSurface: Color(0xFF111111),
          surfaceContainerHighest: Color(0xFFEEEEEE),
          onSurfaceVariant: Color(0xFF616161),
          outlineVariant: Color(0xFFE8E8E8),
          error: Colors.red,
          onError: Colors.white,
        ),
        textTheme: AppTheme.getResponsiveTextTheme(ThemeData.light().textTheme),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        extensions: const <ThemeExtension<dynamic>>[
          RestTimerTheme(
            buttonActiveBg: Color(0xFF3C3489),
            buttonInactiveBg: Color(0xFF4C3BC9), // M3 Primary Light
            buttonActiveTextColor: Colors.white,
            buttonInactiveTextColor: Colors.white,
            popupBg: Colors.white,
            popupTextColor: Colors.black87,
            trackColor: Color(0xFFEEEDFE),
            arcColor: Color(0xFF5048D4),
            adjustBtnBg: Color(0xFFEEEDFE),
            adjustBtnTextColor: Color(0xFF3C3489),
          ),
        ],
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF000000), // True Black
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF9F92EC),
          onPrimary: Color(0xFF000000),
          primaryContainer: Color(0xFF3C3489),
          onPrimaryContainer: Colors.white,
          surface: Color(0xFF1C1C1E),
          onSurface: Colors.white,
          surfaceContainerHighest: Color(0xFF2C2C2E),
          onSurfaceVariant: Color(0xFF9E9E9E),
          outlineVariant: Color(0xFF38383A), // Visible outlines
          error: Colors.redAccent,
          onError: Colors.white,
        ),
        textTheme: AppTheme.getResponsiveTextTheme(ThemeData.dark().textTheme),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        extensions: const <ThemeExtension<dynamic>>[
          RestTimerTheme(
            buttonActiveBg: Color(0xFF3C3489), // Dark Purple
            buttonInactiveBg: Color(0xFF9F92EC), // M3 Primary Dark
            buttonActiveTextColor: Colors.white,
            buttonInactiveTextColor: Color(0xFF000000),
            popupBg: Color(0xFF1C1C1E),
            popupTextColor: Colors.white70,
            trackColor: Color(0xFF2C2C2E),
            arcColor: Color(0xFF9F92EC),
            adjustBtnBg: Color(0xFF2C2C2E),
            adjustBtnTextColor: Color(0xFF9F92EC),
          ),
        ],
      ),
      routerConfig: _appRouter.getRouter(),
      builder: (context, child) {
        final mediaQueryData = MediaQuery.of(context);
        final clampedTextScaler = TextScaler.linear(
          mediaQueryData.textScaler.scale(1).clamp(0.85, 1.15),
        );
        return MediaQuery(
          data: mediaQueryData.copyWith(textScaler: clampedTextScaler),
          child: Stack(
            children: [
              ?child,
              Align(
                alignment: Alignment.bottomCenter,
                child: MinimizedWorkoutBar(),
              ),
            ],
          ),
        );
      },
    );
  }
}
