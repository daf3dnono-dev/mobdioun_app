import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class DraftService {
  static Future<Map<String, String>?> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return t == null ? null : {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'};
  }

  static Future<List<Map<String, dynamic>>> list() async {
    try {
      final h = await _h();
      if (h == null) return [];
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/drafts'), headers: h).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> save({int? id, String? title, required String content, required String type}) async {
    try {
      final h = await _h();
      if (h == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};
      final r = await http
          .post(Uri.parse('${AppConstants.apiUrl}/drafts'),
              headers: h, body: jsonEncode({'id': id, 'title': title, 'content': content, 'text_type': type}))
          .timeout(const Duration(seconds: 10));
      final b = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200) return {'success': true, 'draft': b};
      return {'success': false, 'message': b['detail']?.toString() ?? 'تعذّر الحفظ'};
    } catch (_) {
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  static Future<void> delete(int id) async {
    try {
      final h = await _h();
      if (h == null) return;
      await http.delete(Uri.parse('${AppConstants.apiUrl}/drafts/$id'), headers: h).timeout(const Duration(seconds: 10));
    } catch (_) {}
  }
}
