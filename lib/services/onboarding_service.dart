import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class OnboardingService {
  static Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> options() async {
    try {
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/onboarding/options'), headers: await _headers())
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      developer.log('Error: $e', name: 'OnboardingService');
    }
    return {'types': [], 'tags': []};
  }

  /// null عند الفشل
  static Future<List<String>?> getInterests() async {
    try {
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/onboarding/interests'), headers: await _headers())
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        return List<String>.from(jsonDecode(utf8.decode(r.bodyBytes))['interests'] ?? []);
      }
    } catch (e) {
      developer.log('Error: $e', name: 'OnboardingService');
    }
    return null;
  }

  static Future<bool> saveInterests(List<String> interests) async {
    try {
      final r = await http
          .put(Uri.parse('${AppConstants.apiUrl}/onboarding/interests'),
              headers: await _headers(), body: jsonEncode({'interests': interests}))
          .timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<List<dynamic>> suggestedWriters() async {
    try {
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/onboarding/suggested-writers?limit=10'), headers: await _headers())
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      developer.log('Error: $e', name: 'OnboardingService');
    }
    return [];
  }
}
