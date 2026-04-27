import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class NotificationService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // قائمة الإشعارات
  static Future<List<dynamic>> getNotifications() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/notifications/'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'NotificationService');
    }
    return [];
  }

  // عدد الإشعارات غير المقروءة
  static Future<int> getUnreadCount() async {
    final token = await _getToken();
    if (token == null) return 0;

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/notifications/unread-count'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return data['count'] ?? 0;
      }
    } catch (e) {
      developer.log('Error: $e', name: 'NotificationService');
    }
    return 0;
  }

  // تحديد إشعار كمقروء
  static Future<bool> markAsRead(int notifId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/notifications/$notifId/read'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 204;
    } catch (e) {
      return false;
    }
  }

  // تحديد كل الإشعارات كمقروءة
  static Future<bool> markAllAsRead() async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/notifications/read-all'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 204;
    } catch (e) {
      return false;
    }
  }
}
