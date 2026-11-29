import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class SeriesService {
  static Future<Map<String, String>> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return {if (t != null) 'Authorization': 'Bearer $t', 'Content-Type': 'application/json'};
  }

  static Future<List<Map<String, dynamic>>> mine() async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/series/mine'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return [];
  }

  static Future<List<Map<String, dynamic>>> byUser(int userId) async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/series/user/$userId'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>?> detail(int id) async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/series/$id'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> create(String title, String? description) async {
    try {
      final r = await http
          .post(Uri.parse('${AppConstants.apiUrl}/series'),
              headers: await _h(), body: jsonEncode({'title': title, 'description': description}))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 201) return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return null;
  }

  static Future<bool> addText(int seriesId, int textId) async {
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/series/$seriesId/texts/$textId'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> removeText(int seriesId, int textId) async {
    try {
      final r = await http.delete(Uri.parse('${AppConstants.apiUrl}/series/$seriesId/texts/$textId'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> delete(int id) async {
    try {
      final r = await http.delete(Uri.parse('${AppConstants.apiUrl}/series/$id'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }
}
