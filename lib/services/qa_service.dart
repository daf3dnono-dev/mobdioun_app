import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class QaService {
  static Future<Map<String, String>> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return {'Content-Type': 'application/json', 'Authorization': 'Bearer $t'};
  }

  static Future<List<Map<String, dynamic>>> _list(String path) async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _h()).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        return (jsonDecode(utf8.decode(r.bodyBytes)) as List).cast<Map<String, dynamic>>();
      }
    } catch (_) {}
    return [];
  }

  static Future<List<Map<String, dynamic>>> answered(int userId) => _list('/users/$userId/questions');
  static Future<List<Map<String, dynamic>>> pending() => _list('/questions/pending');

  static Future<Map<String, dynamic>> _post(String path, Map body) async {
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}$path'), headers: await _h(), body: jsonEncode(body)).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200 || r.statusCode == 201) return {'success': true};
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      final detail = d['detail'];
      return {'success': false, 'message': detail is String ? detail : 'تحقق من النص (5 أحرف على الأقل)'};
    } catch (_) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  static Future<Map<String, dynamic>> ask(int userId, String q) => _post('/users/$userId/questions', {'question': q});
  static Future<Map<String, dynamic>> answer(int id, String a) => _post('/questions/$id/answer', {'answer': a});

  static Future<void> delete(int id) async {
    try {
      await http.delete(Uri.parse('${AppConstants.apiUrl}/questions/$id'), headers: await _h()).timeout(const Duration(seconds: 12));
    } catch (_) {}
  }
}
