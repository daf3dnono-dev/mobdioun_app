import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';

/// رنين المكالمة والتطبيق مغلق: رسالة FCM data بأولوية عالية تُظهر شاشة اتصال كاملة.
@pragma('vm:entry-point')
Future<void> callPushBackgroundHandler(RemoteMessage m) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  await CallPush.handle(m.data);
}

class CallPush {
  static Future<void> handle(Map<String, dynamic> d) async {
    final type = d['type']?.toString();
    final id = d['call_id']?.toString();
    if (id == null) return;
    if (type == 'call_cancel') {
      await FlutterCallkitIncoming.endCall(id);
      return;
    }
    if (type != 'incoming_call') return;
    final params = CallKitParams(
      id: id,
      nameCaller: d['caller_name']?.toString() ?? 'مبدعون',
      appName: 'مبدعون',
      handle: 'مكالمة صوتية',
      type: 0,
      duration: 45000,
      missedCallNotification: const NotificationParams(showNotification: true, isShowCallback: false, subtitle: 'مكالمة فائتة'),
      extra: <String, dynamic>{'call_id': id, 'caller_id': d['caller_id']?.toString() ?? '', 'name': d['caller_name']?.toString() ?? '', 'avatar_url': d['avatar_url']?.toString() ?? ''},
      android: const AndroidParams(
        textAccept: 'رد',
        textDecline: 'رفض',
        isImportant: true,
        isFullScreen: true,
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#2A1810',
        actionColor: '#C47B4A',
        incomingCallNotificationChannelName: 'مكالمات واردة',
        isShowFullLockedScreen: true,
      ),
    );
    await FlutterCallkitIncoming.showCallkitIncoming(params);
  }

  static String encode(Map m) => jsonEncode(m);
}
