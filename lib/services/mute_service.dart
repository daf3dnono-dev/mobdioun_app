import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class MuteService {
  static Future<Map<String, String>> _h() async {
    final t = (await SharedPreferences.getInstance()).getString('access_token');
    return {if (t != null) 'Authorization': 'Bearer $t'};
  }

  static Future<bool> mute(int userId) async {
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/mutes/$userId'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> unmute(int userId) async {
    try {
      final r = await http.delete(Uri.parse('${AppConstants.apiUrl}/mutes/$userId'), headers: await _h()).timeout(const Duration(seconds: 10));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> list() async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/mutes'), headers: await _h()).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return [];
  }
}
