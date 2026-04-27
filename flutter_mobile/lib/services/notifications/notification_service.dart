import "dart:io";

import "package:flutter_local_notifications/flutter_local_notifications.dart";

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = "pranag_alerts";
  static const String _channelName = "PRANA-G Alerts";

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    final isMobile = Platform.isAndroid || Platform.isIOS;
    if (!isMobile) {
      _initialized = true;
      return;
    }

    const androidSettings =
        AndroidInitializationSettings("@mipmap/ic_launcher");
    const iosSettings = DarwinInitializationSettings();
    const initSettings =
        InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _local.initialize(initSettings);

    if (Platform.isAndroid) {
      const channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: "Alerts for latest cattle health updates",
        importance: Importance.high,
      );
      final androidImpl = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(channel);
      await androidImpl?.requestNotificationsPermission();
    }

    await _requestLocalPermissions();
    _initialized = true;
  }

  Future<void> _requestLocalPermissions() async {
    final iosImpl = _local.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await iosImpl?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    final macosImpl = _local.resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin>();
    await macosImpl?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();

    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
    );
  }

  Future<void> showAlertNotification({
    required String title,
    required String body,
  }) async {
    await _showLocalNotification(title: title, body: body);
  }

  Future<void> registerDeviceToken({required String uid}) async {
    if (uid.trim().isEmpty) return;
    // Remote push token sync is disabled in the Supabase-only build.
  }
}
