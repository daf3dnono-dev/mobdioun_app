import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class AiService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  /// messages: [{'role': 'user'|'assistant', 'text': '...'}]
  static Future<Map<String, dynamic>> askAssistant(List<Map<String, String>> messages) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};
    try {
      final response = await http
          .post(
            Uri.parse('${AppConstants.apiUrl}/ai/assistant'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'messages': messages}),
          )
          .timeout(const Duration(seconds: 45));
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        return {'success': true, 'reply': data['reply']};
      }
      final detail = data is Map ? data['detail'] : null;
      return {
        'success': false,
        'message': detail is String ? detail : 'تعذّر الحصول على رد، جرّب مرة أخرى',
      };
    } catch (e) {
      developer.log('Error: $e', name: 'AiService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  static Future<Map<String, dynamic>> _tool(String path, String content) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};
    try {
      final response = await http
          .post(
            Uri.parse('${AppConstants.apiUrl}/ai/$path'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'content': content}),
          )
          .timeout(const Duration(seconds: 45));
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) return {'success': true, 'data': data};
      final detail = data is Map ? data['detail'] : null;
      return {
        'success': false,
        'message': detail is String ? detail : 'تعذّر تنفيذ الطلب، جرّب مرة أخرى',
      };
    } catch (e) {
      developer.log('Error: $e', name: 'AiService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  static Future<Map<String, dynamic>> suggestTitles(String content) => _tool('suggest-titles', content);
  static Future<Map<String, dynamic>> fixGrammar(String content) => _tool('fix-grammar', content);
  static Future<Map<String, dynamic>> tashkeel(String content) => _tool('tashkeel', content);
  static Future<Map<String, dynamic>> summarize(String content) => _tool('summarize', content);
}
