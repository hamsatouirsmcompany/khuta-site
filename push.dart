import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'main.dart' show Home;

// لما التطبيق يكون مقفول أو في الخلفية، النظام نفسه بيعرض الإشعار (مش محتاجين كود هنا)
@pragma('vm:entry-point')
Future<void> _bg(RemoteMessage m) async {
  await Firebase.initializeApp();
}

/// إشعارات العروض الجديدة: كل مستخدم بيتسجّل تلقائيًا في موضوع (topic) اسمه offers
class Push {
  static final _ln = FlutterLocalNotificationsPlugin();
  static const _ch = AndroidNotificationChannel('offers', 'العروض الجديدة', description: 'إشعار لما ننزل عرض جديد', importance: Importance.high);

  static Future<void> init(GlobalKey<NavigatorState> nav) async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_bg);
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission(alert: true, badge: true, sound: true); // أندرويد 13+ بيسأل المستخدم
      await _ln.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'), iOS: DarwinInitializationSettings()),
        onDidReceiveNotificationResponse: (_) => _open(nav),
      );
      await _ln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(_ch);
      await fm.subscribeToTopic('offers');
      // التطبيق مفتوح: بنعرض الإشعار بنفسنا
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n == null) return;
        _ln.show(
          n.hashCode, n.title, n.body,
          NotificationDetails(
            android: AndroidNotificationDetails(_ch.id, _ch.name, channelDescription: _ch.description, importance: Importance.high, priority: Priority.high, icon: '@mipmap/ic_launcher'),
            iOS: const DarwinNotificationDetails(),
          ),
        );
      });
      FirebaseMessaging.onMessageOpenedApp.listen((_) => _open(nav)); // ضغط على الإشعار والتطبيق في الخلفية
      final first = await fm.getInitialMessage(); // ضغط على الإشعار والتطبيق كان مقفول
      if (first != null) Future.delayed(const Duration(seconds: 3), () => _open(nav));
    } catch (e) {
      debugPrint('push disabled: $e'); // لو Firebase لسه مش متظبط، التطبيق يشتغل عادي من غير إشعارات
    }
  }

  static void _open(GlobalKey<NavigatorState> nav) =>
      nav.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Home(initial: 0)), (r) => false);
}
