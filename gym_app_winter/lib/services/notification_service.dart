import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings: settings);

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  static const _restCompleteId = 0;
  static const _restAndroidDetails = AndroidNotificationDetails(
    'rest_timer',
    'Rest Timer',
    channelDescription: 'Notifies when your rest period is over',
    importance: Importance.high,
    priority: Priority.high,
    playSound: true,
  );

  // Foreground alert on iOS: only the sound is presented, no banner.
  static const _soundOnlyIosDetails = DarwinNotificationDetails(
    presentAlert: false,
    presentBanner: false,
    presentList: false,
    presentBadge: false,
    presentSound: true,
  );

  /// Schedules the rest-complete alert with the OS so it still fires while
  /// the app is suspended (screen off / backgrounded), when Dart timers stop.
  /// Re-scheduling replaces any pending alert, since the id is fixed.
  Future<void> scheduleRestComplete(DateTime at) async {
    // The present* flags only govern foreground presentation. In-app, the
    // rest timer gives haptics and a snackbar, and [playRestComplete] makes
    // the sound, so this one stays silent and off-screen there. Setting
    // presentSound to false would also mute it in the background unless
    // `sound` names a file that doesn't exist, which makes iOS fall back
    // to the default notification sound.
    const iosDetails = DarwinNotificationDetails(
      presentAlert: false,
      presentBanner: false,
      presentList: false,
      presentBadge: false,
      presentSound: false,
      sound: '',
    );
    const details = NotificationDetails(
      android: _restAndroidDetails,
      iOS: iosDetails,
    );
    await _plugin.zonedSchedule(
      id: _restCompleteId,
      // UTC is built into the timezone package, so no tz database load is
      // needed — only the absolute instant matters here.
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      title: 'Rest over',
      body: 'Time for your next set.',
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Sounds the rest-over alert now, replacing the scheduled one.
  /// See [playSetComplete] for why this is a notification.
  Future<void> playRestComplete() async {
    await cancelRestComplete();
    await _plugin.show(
      id: _restCompleteId,
      title: 'Rest over',
      body: 'Time for your next set.',
      notificationDetails: const NotificationDetails(
        android: _restAndroidDetails,
        iOS: _soundOnlyIosDetails,
      ),
    );
  }

  Future<void> cancelRestComplete() => _plugin.cancel(id: _restCompleteId);

  static const _setCompleteId = 1;
  static const _setAndroidDetails = AndroidNotificationDetails(
    'set_timer',
    'Set Timer',
    channelDescription: 'Notifies when a timed set reaches its target',
    importance: Importance.high,
    priority: Priority.high,
    playSound: true,
  );

  /// Schedules the "target reached" alert for a timed set, for when the app is
  /// suspended. Silent in the foreground (see [scheduleRestComplete] for the
  /// flags); there [playSetComplete] makes the sound.
  Future<void> scheduleSetComplete(DateTime at) => _plugin.zonedSchedule(
        id: _setCompleteId,
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        title: 'Set complete',
        body: 'You reached your target time.',
        notificationDetails: const NotificationDetails(
          android: _setAndroidDetails,
          iOS: DarwinNotificationDetails(
            presentAlert: false,
            presentBanner: false,
            presentList: false,
            presentBadge: false,
            presentSound: false,
            sound: '',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );

  /// Sounds the alert now, replacing the scheduled one. It goes through a
  /// notification because Flutter's `SystemSoundType.alert` is ignored on iOS
  /// and Android.
  Future<void> playSetComplete() async {
    await cancelSetComplete();
    await _plugin.show(
      id: _setCompleteId,
      title: 'Set complete',
      body: 'You reached your target time.',
      notificationDetails: const NotificationDetails(
        android: _setAndroidDetails,
        iOS: _soundOnlyIosDetails,
      ),
    );
  }

  Future<void> cancelSetComplete() => _plugin.cancel(id: _setCompleteId);
}
