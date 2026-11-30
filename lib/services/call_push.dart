import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Color;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../screens/call_screen.dart';

/// true = شاشة أندرويد الأصلية من المكتبة (الاحتياط)، false = شاشة مبدعون المتحركة (فلاتر) فوق القفل.
const bool kNativeCallUi = false;

/// رنين المكالمة والتطبيق مغلق: رسالة FCM data بأولوية عالية.
@pragma('vm:entry-point')
Future<void> callPushBackgroundHandler(RemoteMessage m) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  await CallPush.handle(m.data);
}

@pragma('vm:entry-point')
void _bgResponse(NotificationResponse r) {}

class CallPush {
  static final FlutterLocalNotificationsPlugin _ln = FlutterLocalNotificationsPlugin();
  static bool _inited = false;

  static Future<void> _init({bool foreground = false}) async {
    if (_inited && !foreground) return;
    _inited = true;
    await _ln.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/launcher_icon')),
      onDidReceiveNotificationResponse: (r) => _onResponse(r),
      onDidReceiveBackgroundNotificationResponse: _bgResponse,
    );
    await _ln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(
      AndroidNotificationChannel(
        'calls_v2',
        'مكالمات واردة',
        importance: Importance.max,
        playSound: true,
        sound: const UriAndroidNotificationSound('content://settings/system/ringtone'),
        audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 800, 1000, 800, 1000, 800, 1000]),
      ),
    );
  }

  static void _onResponse(NotificationResponse r) {
    final p = r.payload;
    if (p == null || p.isEmpty) return;
    try {
      final m = Map<String, dynamic>.from(jsonDecode(p) as Map);
      CallWatcher.openFromPush(m, action: r.actionId);
    } catch (_) {}
  }

  /// عند فتح التطبيق من الإشعار (full-screen intent) أو بعد البدء البارد.
  static Future<void> checkLaunch() async {
    if (kIsWeb || kNativeCallUi) return;
    try {
      await _init(foreground: true);
      final d = await _ln.getNotificationAppLaunchDetails();
      if (d != null && d.didNotificationLaunchApp && d.notificationResponse != null) {
        _onResponse(d.notificationResponse!);
      }
    } catch (_) {}
  }

  static Future<void> cancelRing(int id) async {
    if (kIsWeb) return;
    try {
      await _ln.cancel(id);
    } catch (_) {}
  }

  static Future<void> handle(Map<String, dynamic> d) async {
    final type = d['type']?.toString();
    final id = d['call_id']?.toString();
    if (id == null) return;
    if (type == 'call_cancel') {
      if (kNativeCallUi) {
        await FlutterCallkitIncoming.endCall(id);
      } else {
        await _init();
        await _ln.cancel(int.parse(id));
      }
      return;
    }
    if (type != 'incoming_call') return;
    final extra = <String, dynamic>{
      'call_id': id,
      'caller_id': d['caller_id']?.toString() ?? '',
      'name': d['caller_name']?.toString() ?? '',
      'avatar_url': d['avatar_url']?.toString() ?? '',
    };
    if (kNativeCallUi) return _showNative(id, d, extra);
    await _init();
    final name = d['caller_name']?.toString() ?? 'مبدعون';
    await _ln.show(
      int.parse(id),
      name,
      'مكالمة صوتية • مبدعون',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'calls_v2',
          'مكالمات واردة',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.call,
          fullScreenIntent: true,
          ongoing: true,
          autoCancel: false,
          timeoutAfter: 45000,
          visibility: NotificationVisibility.public,
          additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT: يكرر النغمة
          audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
          color: const Color(0xFFC47B4A),
          actions: const [
            AndroidNotificationAction('decline', 'رفض', showsUserInterface: true, cancelNotification: true),
            AndroidNotificationAction('accept', 'رد', showsUserInterface: true, cancelNotification: false),
          ],
        ),
      ),
      payload: jsonEncode(extra),
    );
  }

  static Future<void> _showNative(String id, Map<String, dynamic> d, Map<String, dynamic> extra) async {
    final params = CallKitParams(
      id: id,
      nameCaller: d['caller_name']?.toString() ?? 'مبدعون',
      appName: 'مكالمة صوتية • مبدعون',
      handle: '',
      type: 0,
      duration: 45000,
      missedCallNotification: const NotificationParams(showNotification: true, isShowCallback: false, subtitle: 'مكالمة فائتة'),
      avatar: (d['avatar_url']?.toString() ?? '').isEmpty ? null : d['avatar_url'].toString(),
      extra: extra,
      android: const AndroidParams(
        textAccept: 'رد',
        textDecline: 'رفض',
        isImportant: true,
        isFullScreen: true,
        isCustomNotification: false,
        isShowLogo: false,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#1B120E',
        backgroundUrl: 'https://kuzan.duckdns.org/app/call_bg.png',
        textColor: '#FFFFFF',
        isShowCallID: false,
        actionColor: '#C47B4A',
        incomingCallNotificationChannelName: 'مكالمات واردة',
        isShowFullLockedScreen: true,
      ),
    );
    await FlutterCallkitIncoming.showCallkitIncoming(params);
  }
}

// يُبقي الاستيراد مستخدماً على الويب.
typedef CallEv = CallEvent;
