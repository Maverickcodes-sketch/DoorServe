import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  debugPrint(
      "Handling a background message: ${message.messageId}");
}

class MessagingService {
  static final FirebaseMessaging _fcm =
      FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin
      _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications',
    importance: Importance.max,
  );

  Future<void> init() async {
    // Request permission
    NotificationSettings settings =
        await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
        'Permission Status: ${settings.authorizationStatus}');

    // Initialize local notifications
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings(
            '@mipmap/ic_launcher');

    const InitializationSettings initSettings =
        InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      initSettings,
    );

    // Create Android channel
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // Get FCM token
    String? token = await _fcm.getToken();

    debugPrint("FCM TOKEN:");
    debugPrint(token);

    // Foreground messages
    FirebaseMessaging.onMessage.listen(
      (RemoteMessage message) async {
        debugPrint(
            'Received foreground notification');

        RemoteNotification? notification =
            message.notification;

        if (notification != null) {
          await _localNotifications.show(
            notification.hashCode,
            notification.title,
            notification.body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                _channel.id,
                _channel.name,
                channelDescription:
                    _channel.description,
                importance: Importance.max,
                priority: Priority.high,
                icon: '@mipmap/ic_launcher',
              ),
            ),
          );
        }
      },
    );

    // App opened from notification
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        debugPrint(
            'Notification clicked: ${message.messageId}');
      },
    );

    // Background handler
    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    // App launched from terminated state
    RemoteMessage? initialMessage =
        await FirebaseMessaging.instance
            .getInitialMessage();

    if (initialMessage != null) {
      debugPrint(
          'Opened from terminated notification');
    }
  }
}