// Di lib/notification_helper.dart
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationHelper {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> requestPermission() async {
    await _fcm.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
  }

  Future<String?> getFcmToken() async {
    final token = await _fcm.getToken();
    print("FCM Token: $token"); // Penting untuk debug
    return token;
  }
}