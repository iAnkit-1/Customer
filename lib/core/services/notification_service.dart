import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flower_studio/core/services/api_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  debugPrint('[FCM Customer Background] Message ID: ${message.messageId}');
}

class CustomerNotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Initialize Push Notifications on Customer App
  static Future<void> initialize({String? userId, String? phone}) async {
    try {
      // 1. Set background message handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // 2. Request Notification Permissions (iOS & Android 13+)
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint('[FCM Customer] Authorization status: ${settings.authorizationStatus}');

      // 3. Automatically subscribe to broadcast topic for promotional alerts & festive updates
      await _messaging.subscribeToTopic('all_customers');

      // 4. Retrieve FCM Token and register with backend
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        debugPrint('[FCM Customer] Device Token registered: $token');
        await ApiService.registerFcmToken(token, userId: userId, phone: phone);
      }

      // 5. Handle token refresh
      _messaging.onTokenRefresh.listen((newToken) {
        ApiService.registerFcmToken(newToken, userId: userId, phone: phone);
      });

      // 6. Foreground message listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ?? message.data['title'] ?? 'Flower Studio';
        final body = message.notification?.body ?? message.data['body'] ?? '';
        debugPrint('[FCM Customer Foreground] $title - $body');
      });

      // 7. Handle notification tap when app opened from background
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('[FCM Customer Tap] Opened with data: ${message.data}');
      });
    } catch (e) {
      debugPrint('[FCM Customer] Notification init notice: $e');
    }
  }

  /// Register authenticated customer
  static Future<void> syncCustomerUser({String? userId, String? phone}) async {
    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiService.registerFcmToken(token, userId: userId, phone: phone);
      }
    } catch (_) {}
  }
}
