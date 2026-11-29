import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class RepostService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  static Future<Map<String, dynamic>> toggleRepost(int textId) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/repost'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {
          'success': true,
          'is_reposted': data['is_reposted'],
          'reposts_count': data['reposts_count'],
        };
      }
    } catch (e) {
      developer.log('Error: $e', name: 'RepostService');
    }
    return {'success': false};
  }

  static Future<Map<String, dynamic>> quote(int textId, String content) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/quote'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'content': content}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 201) {
        return {'success': true};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'RepostService');
    }
    return {'success': false, 'message': 'تعذّر نشر الاقتباس'};
  }

  static Future<Map<String, dynamic>> getStatus(int textId) async {
    final token = await _getToken();
    if (token == null) return {'is_reposted': false, 'reposts_count': 0};

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId/repost-status'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'RepostService');
    }
    return {'is_reposted': false, 'reposts_count': 0};
  }

  static Future<List<dynamic>> getUserReposts(int userId) async {
    final token = await _getToken();

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/reposts'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'RepostService');
    }
    return [];
  }

  static Future<List<dynamic>> getUserQuotes(int userId) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/users/$userId/quotes'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'RepostService');
    }
    return [];
  }
}
