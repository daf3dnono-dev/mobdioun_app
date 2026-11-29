import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class ListService {
  static Future<Map<String, String>> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return {if (t != null) 'Authorization': 'Bearer $t', 'Content-Type': 'application/json'};
  }

  static String get _b => '${AppConstants.apiUrl}/lists';

  static Future<List<Map<String, dynamic>>> mine({int? textId}) async {
    try {
      final r = await http.get(Uri.parse('$_b/mine${textId != null ? '?text_id=$textId' : ''}'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return [];
  }

  static Future<List<Map<String, dynamic>>> byUser(int userId) async {
    try {
      final r = await http.get(Uri.parse('$_b/user/$userId'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>?> detail(int id) async {
    try {
      final r = await http.get(Uri.parse('$_b/$id'), headers: await _h()).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> create(String name, {bool isPublic = false}) async {
    try {
      final r = await http
          .post(Uri.parse(_b), headers: await _h(), body: jsonEncode({'name': name, 'is_public': isPublic}))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 201) return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return null;
  }

  static Future<bool> update(int id, {String? name, bool? isPublic}) async {
    try {
      final r = await http
          .put(Uri.parse('$_b/$id'), headers: await _h(), body: jsonEncode({if (name != null) 'name': name, if (isPublic != null) 'is_public': isPublic}))
          .timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> delete(int id) async {
    try {
      final r = await http.delete(Uri.parse('$_b/$id'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> addText(int listId, int textId) async {
    try {
      final r = await http.post(Uri.parse('$_b/$listId/texts/$textId'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> removeText(int listId, int textId) async {
    try {
      final r = await http.delete(Uri.parse('$_b/$listId/texts/$textId'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }
}
