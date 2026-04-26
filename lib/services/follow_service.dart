import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class FollowService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // متابعة / إلغاء متابعة
  static Future<Map<String, dynamic>> toggleFollow(int userId) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/follow'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {
          'success': true,
          'is_following': data['is_following'],
          'followers_count': data['followers_count'],
        };
      } else if (response.statusCode == 400) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': false, 'message': data['detail']};
      }
      return {'success': false, 'message': 'خطأ'};
    } catch (e) {
      developer.log('Error: $e', name: 'FollowService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // حالة المتابعة + الإحصائيات
  static Future<Map<String, dynamic>> getFollowStatus(int userId) async {
    final token = await _getToken();
    if (token == null) {
      return {'is_following': false, 'followers_count': 0, 'following_count': 0};
    }

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/follow-status'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'FollowService');
    }
    return {'is_following': false, 'followers_count': 0, 'following_count': 0};
  }

  // قائمة المتابِعين
  static Future<List<dynamic>> getFollowers(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/followers'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'FollowService');
    }
    return [];
  }

  // قائمة من يتابعهم
  static Future<List<dynamic>> getFollowing(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/following'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'FollowService');
    }
    return [];
  }
}
