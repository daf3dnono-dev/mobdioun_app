import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class ExploreService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  static Future<List<dynamic>> getTopTexts({int limit = 10}) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/explore/top-texts?limit=$limit'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'ExploreService');
    }
    return [];
  }

  static Future<List<dynamic>> getTrendingTexts({int limit = 5}) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/explore/trending-texts?limit=$limit'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'ExploreService');
    }
    return [];
  }

  static Future<List<Map<String, dynamic>>> getSuggestedWriters({int limit = 10}) async {
    final token = await _getToken();
    if (token == null) return [];
    try {
      final r = await http.get(
        Uri.parse('${AppConstants.apiUrl}/explore/suggested-writers?limit=$limit'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (e) {
      developer.log('Error: $e', name: 'ExploreService');
    }
    return [];
  }

  static Future<List<dynamic>> getNewWriters({int limit = 10}) async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/explore/new-writers?limit=$limit')).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      developer.log('Error: $e', name: 'ExploreService');
    }
    return [];
  }

  static Future<List<dynamic>> getFeaturedWriters({int limit = 10}) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/explore/featured-writers?limit=$limit'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'ExploreService');
    }
    return [];
  }

  static Future<List<dynamic>> getTopWriters() async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/badges/top-writers'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'ExploreService');
    }
    return [];
  }

  static Future<List<dynamic>> getTrendingTags() async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/tags/trending'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'ExploreService');
    }
    return [];
  }
}
