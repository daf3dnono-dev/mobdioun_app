import 'dart:convert';
import 'dart:developer' as developer;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../widgets/in_app_banner.dart';
import 'auth_client.dart';
import '../screens/text_detail_screen.dart';

final GlobalKey<ScaffoldMessengerState> appMessengerKey = GlobalKey<ScaffoldMessengerState>();

class PushService {
  static bool _fgListening = false;

  /// إشعار داخل التطبيق أثناء فتحه (النظام لا يعرض بانر في المقدمة).
  static void _listenForeground() {
    if (_fgListening) return;
    _fgListening = true;
    FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n == null) return;
      final overlay = appNavigatorKey.currentState?.overlay;
      if (overlay == null) return;
      InAppBanner.show(overlay, title: n.title ?? 'مبدعون', body: n.body ?? '');
    });
  }

  static bool _openListening = false;

  /// الضغط على إشعار النظام: افتح النص (والتعليق) بدل فتح التطبيق فقط
  static void _openFromPush(RemoteMessage m) {
    final tid = int.tryParse('${m.data['text_id'] ?? ''}');
    if (tid == null) return;
    final cid = int.tryParse('${m.data['comment_id'] ?? ''}');
    Future.delayed(const Duration(milliseconds: 600), () {
      appNavigatorKey.currentState?.push(MaterialPageRoute(
        builder: (_) => TextDetailScreen(text: {'id': tid}, focusCommentId: cid),
      ));
    });
  }

  static void _listenOpen() {
    if (_openListening) return;
    _openListening = true;
    FirebaseMessaging.onMessageOpenedApp.listen(_openFromPush);
    FirebaseMessaging.instance.getInitialMessage().then((m) {
      if (m != null) _openFromPush(m);
    });
  }

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // طلب الأذونات وحفظ Token
  static Future<void> initialize() async {
    if (kIsWeb) return;
    try {
      // طلب الإذن
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        _listenForeground();
        _listenOpen();
        // الحصول على Token
        final token = await _messaging.getToken();
        if (token != null) {
          developer.log('FCM Token: $token', name: 'PushService');
          await _saveTokenToServer(token);
        }

        // تحديث Token عند التغيير
        _messaging.onTokenRefresh.listen(_saveTokenToServer);
      }
    } catch (e) {
      developer.log('Error: $e', name: 'PushService');
    }
  }

  // حفظ Token في Backend
  static Future<void> _saveTokenToServer(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final accessToken = prefs.getString('access_token');
      if (accessToken == null) return;

      await http.post(
        Uri.parse('${AppConstants.apiUrl}/auth/fcm-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({'fcm_token': token}),
      ).timeout(const Duration(seconds: 10));

      developer.log('FCM token saved', name: 'PushService');
    } catch (e) {
      developer.log('Error saving token: $e', name: 'PushService');
    }
  }
}
