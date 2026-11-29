import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../screens/login_screen.dart';
import 'push_service.dart' show appMessengerKey;

/// مفتاح التنقل العام لإرجاع المستخدم لشاشة الدخول عند انتهاء الجلسة نهائياً.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// عميل HTTP واحد لكل التطبيق (يُفعَّل في main عبر runWithClient):
/// - يرسل X-Token-Refresh فيحصل على توكن قصير العمر.
/// - عند 401 يجدّد التوكن بصمت بالـ refresh token ويعيد الطلب مرة واحدة.
/// - لو فشل التجديد نهائياً (التوكن مرفوض) يسجّل الخروج ويرجع لشاشة الدخول.
/// - أي خطأ شبكة لا يسجّل الخروج أبداً.
class AuthClient extends http.BaseClient {
  final http.Client _inner = http.Client();
  static Future<bool>? _refreshing;
  static bool _loggingOut = false;

  static const _noRefreshPaths = ['/auth/login', '/auth/register', '/auth/refresh', '/auth/forgot-password', '/auth/reset-password'];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.headers['X-Token-Refresh'] = '1';
    final usedAuth = request.headers['Authorization'];
    final resp = await _inner.send(request);
    if (resp.statusCode != 401 || usedAuth == null || _noRefreshPaths.any(request.url.path.endsWith)) return resp;

    final ok = await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
    if (!ok) return resp;
    if (request is! http.Request) return resp; // رفع ملفات: يُعاد يدوياً، التوكن صار جديداً
    final prefs = await SharedPreferences.getInstance();
    final fresh = prefs.getString('access_token');
    if (fresh == null) return resp;
    await resp.stream.drain<void>(); // أغلق الرد القديم
    final retry = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..headers['Authorization'] = 'Bearer $fresh'
      ..bodyBytes = request.bodyBytes
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects;
    return _inner.send(retry);
  }

  Future<bool> _refresh() async {
    final prefs = await SharedPreferences.getInstance();
    final rt = prefs.getString('refresh_token');
    if (rt == null) return false;
    try {
      final r = await _inner
          .post(Uri.parse('${AppConstants.apiUrl}/auth/refresh'),
              headers: {'Content-Type': 'application/json', 'X-Token-Refresh': '1'}, body: jsonEncode({'refresh_token': rt}))
          .timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        await prefs.setString('access_token', d['access_token']);
        if (d['refresh_token'] != null) await prefs.setString('refresh_token', d['refresh_token']);
        return true;
      }
      if (r.statusCode == 401 || r.statusCode == 403) await _sessionExpired(prefs);
    } catch (_) {
      // شبكة ضعيفة: لا نسجّل الخروج
    }
    return false;
  }

  Future<void> _sessionExpired(SharedPreferences prefs) async {
    if (_loggingOut) return;
    _loggingOut = true;
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user');
    final nav = appNavigatorKey.currentState;
    if (nav != null) {
      nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
      appMessengerKey.currentState?.showSnackBar(const SnackBar(content: Text('انتهت جلستك، سجّل الدخول من جديد')));
    }
    Future.delayed(const Duration(seconds: 3), () => _loggingOut = false);
  }
}
