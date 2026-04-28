import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:developer';

/// معالج الرسائل في الخلفية - يجب أن يكون دالة مستقلة (Top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // تأكد من تهيئة Firebase إذا لم يكن مهيأً (مهم للرسائل في الخلفية)
  await Firebase.initializeApp();
  
  log("Handling a background message: ${message.messageId}");
  if (message.notification != null) {
    log('Message also contained a notification: ${message.notification?.title}');
  }
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// تهيئة الإشعارات وطلب الإذن من المستخدم
  static Future<void> initialize() async {
    // تسجيل معالج الرسائل في الخلفية
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // طلب الإذن (مهم لـ iOS و Android 13+)
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      log('User granted permission');
    } else {
      log('User declined or has not accepted permission');
    }

    // التعامل مع الرسائل عندما يكون التطبيق في المقدمة (Foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      log('Got a message whilst in the foreground!');
      log('Message data: ${message.data}');

      if (message.notification != null) {
        log('Message also contained a notification: ${message.notification?.title}');
      }
    });

    // التعامل مع الرسائل عند الضغط عليها وفتح التطبيق من الخلفية
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      log('Message clicked!');
    });
  }

  /// جلب توكن FCM الخاص بالجهاز
  static Future<String?> getFCMToken() async {
    try {
      String? token = await _messaging.getToken();
      log('FCM Token: $token');
      return token;
    } catch (e) {
      log('Error getting FCM token: $e');
      return null;
    }
  }
}

