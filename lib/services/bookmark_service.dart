import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class BookmarkService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // تبديل المحفوظات (إضافة/إزالة)
  static Future<Map<String, dynamic>> toggleBookmark(int textId) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/bookmark'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {
          'success': true,
          'bookmarked': data['bookmarked'],
        };
      }
      return {'success': false, 'message': 'خطأ في العملية'};
    } catch (e) {
      developer.log('Error: $e', name: 'BookmarkService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // التحقق من حالة المحفوظات
  static Future<bool> getBookmarkStatus(int textId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/bookmark-status'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['is_bookmarked'] ?? false;
      }
    } catch (e) {
      developer.log('Error: $e', name: 'BookmarkService');
    }
    return false;
  }

  // قائمة المحفوظات
  static Future<List<dynamic>> getMyBookmarks() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/me/bookmarks'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'BookmarkService');
    }
    return [];
  }
}
