import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class InteractionsService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // ============= LIKES =============

  static Future<Map<String, dynamic>> toggleLike(int textId) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/like'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {
          'success': true,
          'liked': data['liked'],
          'likes_count': data['likes_count'],
        };
      } else {
        return {'success': false, 'message': 'خطأ في العملية'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'InteractionsService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  static Future<Map<String, dynamic>> getLikeStatus(int textId) async {
    final token = await _getToken();
    if (token == null) {
      return {'is_liked': false, 'likes_count': 0};
    }

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/like-status'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'InteractionsService');
    }
    return {'is_liked': false, 'likes_count': 0};
  }

  // ============= COMMENTS =============

  static Future<Map<String, dynamic>> getComments(int textId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/comments'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'comments': data};
      } else {
        return {'success': false, 'message': 'خطأ في جلب التعليقات'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'InteractionsService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  static Future<Map<String, dynamic>> addComment({
    required int textId,
    required String content,
    int? parentId,
  }) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final body = <String, dynamic>{'content': content};
      if (parentId != null) body['parent_id'] = parentId;

      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/comments'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'comment': data};
      } else {
        return {'success': false, 'message': 'خطأ في إضافة التعليق'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'InteractionsService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  static Future<Map<String, dynamic>> getReplies(int commentId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/comments/$commentId/replies'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'replies': data};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'InteractionsService');
    }
    return {'success': false, 'replies': []};
  }

  static Future<bool> deleteComment(int commentId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.delete(
        Uri.parse('${AppConstants.apiUrl}/comments/$commentId'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 204;
    } catch (e) {
      return false;
    }
  }
}
