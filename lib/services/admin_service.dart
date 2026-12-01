import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class AdminService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // قائمة المستخدمين مع فلاتر
  static Future<List<dynamic>> getUsers({
    String? search,
    bool? isVerified,
    bool? isFeatured,
    bool? isActive,
  }) async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final params = <String, String>{};
      if (search != null && search.isNotEmpty) params['search'] = search;
      if (isVerified != null) params['is_verified'] = isVerified.toString();
      if (isFeatured != null) params['is_featured'] = isFeatured.toString();
      if (isActive != null) params['is_active'] = isActive.toString();

      final uri = Uri.parse('${AppConstants.apiUrl}/admin/users')
          .replace(queryParameters: params.isEmpty ? null : params);

      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return [];
  }

  // تعديل حالة مستخدم
  static Future<Map<String, dynamic>> updateUser(
    int userId, {
    bool? isVerified,
    bool? isFeatured,
    bool? isActive,
  }) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final body = <String, dynamic>{};
      if (isVerified != null) body['is_verified'] = isVerified;
      if (isFeatured != null) body['is_featured'] = isFeatured;
      if (isActive != null) body['is_active'] = isActive;

      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/admin/users/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'user': data};
      } else if (response.statusCode == 403) {
        return {'success': false, 'message': 'ليس لديك صلاحيات إدارية'};
      }
      return {'success': false, 'message': 'خطأ في التحديث'};
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // حذف مستخدم
  static Future<bool> deleteUser(int userId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.delete(
        Uri.parse('${AppConstants.apiUrl}/admin/users/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 204;
    } catch (e) {
      return false;
    }
  }

  // حذف نص
  static Future<bool> deleteText(int textId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.delete(
        Uri.parse('${AppConstants.apiUrl}/admin/texts/$textId'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 204;
    } catch (e) {
      return false;
    }
  }
  // قائمة المقترحات
  static Future<List<dynamic>> getSuggestions() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/admin/suggestions'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return [];
  }

  // قائمة التبليغات
  static Future<List<dynamic>> getReports() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/admin/reports'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return [];
  }
  // تعطيل/تفعيل حساب
  static Future<Map<String, dynamic>> toggleUserActive(int userId) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/toggle-active'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'is_active': data['is_active']};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return {'success': false};
  }

  // تعليم البلاغ كمراجَع
  static Future<bool> resolveReport(int reportId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/admin/reports/$reportId/resolve'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
  // تثبيت/إلغاء تثبيت نص
  static Future<Map<String, dynamic>> togglePinText(int textId) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/admin/texts/$textId/toggle-pin'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'is_pinned': data['is_pinned']};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return {'success': false};
  }
  // إحصائيات
  static Future<Map<String, dynamic>?> getStats() async {
    final token = await _getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/admin/stats'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return null;
  }
  // منح/سحب صلاحية إنشاء الدورات
  static Future<Map<String, dynamic>> toggleCoursePermission(int userId) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/toggle-course-permission'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'can_create_courses': data['can_create_courses']};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return {'success': false};
  }

  // ترقية إلى أدمن
  static Future<Map<String, dynamic>> toggleAdmin(int userId) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/toggle-admin'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'role': data['role']};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return {'success': false};
  }

  // الرد على تذكرة
  static Future<bool> respondToSuggestion(int suggestionId, String response) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final res = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/admin/suggestions/$suggestionId/respond?response=${Uri.encodeComponent(response)}'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return res.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ===== أدوات الإشراف =====
  static Future<Map<String, dynamic>?> modHistory(int userId) async {
    final token = await _getToken();
    if (token == null) return null;
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/mod-history'),
          headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return null;
  }

  // ===== الدفعة الموسّعة: مشرف / حظر غرف / سحب محتوى / بث / سجل / ملاحظات =====

  /// منح/سحب صلاحية مشرف. يرجع {success, role} أو {success:false, message}
  static Future<Map<String, dynamic>> toggleModerator(int userId) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'غير مسجّل'};
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/toggle-moderator'),
          headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        return {'success': true, 'role': d['role']};
      }
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return {'success': false, 'message': d['detail'] is String ? d['detail'] : 'تعذّر التنفيذ'};
    } catch (e) {
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  /// حظر من الغرف الصوتية (action: voice-ban | voice-unban). يرجع null لو نجح أو رسالة الخطأ.
  static Future<String?> voiceBanAction(int userId, String action, {String reason = '', int? hours}) async {
    return modAction(userId, action, reason: reason, hours: hours);
  }

  /// سحب نص مخالف مع سبب يصل لصاحبه. يرجع null لو نجح أو رسالة الخطأ.
  static Future<String?> takedownText(int textId, String reason) async {
    final token = await _getToken();
    if (token == null) return 'غير مسجّل';
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/admin/texts/$textId/takedown'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'reason': reason})).timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) return null;
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return d['detail'] is String ? d['detail'] : 'تعذّر التنفيذ';
    } catch (e) {
      return 'تعذّر الاتصال بالسيرفر';
    }
  }

  /// إعلان عام (kind: announce) أو رسالة جماعية خاصة (kind: broadcast-dm). يرجع (null, count) أو (خطأ, 0).
  static Future<(String?, int)> broadcast(String kind, String content) async {
    final token = await _getToken();
    if (token == null) return ('غير مسجّل', 0);
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/admin/$kind'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'content': content})).timeout(const Duration(seconds: 30));
      if (r.statusCode == 200) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        final c = (d['count'] as num?)?.toInt() ?? 0;
        return (null, c);
      }
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return (d['detail'] is String ? d['detail'] as String : 'تعذّر الإرسال', 0);
    } catch (e) {
      return ('تعذّر الاتصال بالسيرفر', 0);
    }
  }

  /// سجل إجراءات الإشراف العام.
  static Future<List<dynamic>> modLog({int limit = 150}) async {
    final token = await _getToken();
    if (token == null) return [];
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/admin/mod-log?limit=$limit'),
          headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return [];
  }

  /// ملاحظات الإدارة على عضو.
  static Future<List<dynamic>> adminNotes(int userId) async {
    final token = await _getToken();
    if (token == null) return [];
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/notes'),
          headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      developer.log('Error: $e', name: 'AdminService');
    }
    return [];
  }

  static Future<String?> addAdminNote(int userId, String note) async {
    final token = await _getToken();
    if (token == null) return 'غير مسجّل';
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/notes'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'note': note})).timeout(const Duration(seconds: 15));
      if (r.statusCode == 201 || r.statusCode == 200) return null;
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return d['detail'] is String ? d['detail'] : 'تعذّر الحفظ';
    } catch (e) {
      return 'تعذّر الاتصال بالسيرفر';
    }
  }

  static Future<bool> deleteAdminNote(int userId, int noteId) async {
    final token = await _getToken();
    if (token == null) return false;
    try {
      final r = await http.delete(Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/notes/$noteId'),
          headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 10));
      return r.statusCode == 204;
    } catch (e) {
      return false;
    }
  }

  /// تغيير حالة البلاغ (pending / reviewed / resolved) — للأدمن والمشرف.
  static Future<bool> setReportStatus(int reportId, String status) async {
    final token = await _getToken();
    if (token == null) return false;
    try {
      final r = await http.patch(Uri.parse('${AppConstants.apiUrl}/admin/reports/$reportId/status?status=$status'),
          headers: {'Authorization': 'Bearer $token'}).timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// حلّ البلاغ مع ملاحظة اختيارية تصل للمبلّغ.
  static Future<bool> resolveReportWithNote(int reportId, String note) async {
    final token = await _getToken();
    if (token == null) return false;
    try {
      final r = await http.patch(Uri.parse('${AppConstants.apiUrl}/admin/reports/$reportId/resolve'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'note': note})).timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// action: warn | suspend | unsuspend | ban | unban . يرجع null لو نجح أو رسالة الخطأ.
  static Future<String?> modAction(int userId, String action, {String reason = '', int? hours}) async {
    final token = await _getToken();
    if (token == null) return 'غير مسجّل';
    try {
      final r = await http
          .post(Uri.parse('${AppConstants.apiUrl}/admin/users/$userId/$action'),
              headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
              body: jsonEncode({'reason': reason, if (hours != null) 'hours': hours}))
          .timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) return null;
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      return d['detail'] is String ? d['detail'] : 'تعذّر التنفيذ';
    } catch (e) {
      return 'تعذّر الاتصال بالسيرفر';
    }
  }
}