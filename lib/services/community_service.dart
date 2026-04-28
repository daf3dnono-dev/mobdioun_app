import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class CommunityService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // إرسال اقتراح
  static Future<Map<String, dynamic>> sendSuggestion(String title, String content) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/suggestions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'title': title, 'content': content}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'message': 'خطأ في الإرسال'};
    } catch (e) {
      developer.log('Error: $e', name: 'CommunityService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // إرسال تبليغ
  static Future<Map<String, dynamic>> sendReport({
    required String targetType,
    required int targetId,
    required String reason,
    String? details,
  }) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/reports'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'target_type': targetType,
          'target_id': targetId,
          'reason': reason,
          'details': details,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'message': 'خطأ في الإرسال'};
    } catch (e) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // حظر/إلغاء حظر
  static Future<Map<String, dynamic>> toggleBlock(int userId) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/block'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'is_blocked': data['is_blocked']};
      }
      return {'success': false, 'message': 'خطأ في العملية'};
    } catch (e) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // حالة الحظر
  static Future<bool> getBlockStatus(int userId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/block-status'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['is_blocked'] ?? false;
      }
    } catch (e) {
      developer.log('Error: $e', name: 'CommunityService');
    }
    return false;
  }
}
