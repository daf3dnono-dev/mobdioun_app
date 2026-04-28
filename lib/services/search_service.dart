import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import '../utils/app_colors.dart';

class SearchService {
  // البحث في النصوص
  static Future<List<dynamic>> searchTexts(String query) async {
    if (query.trim().length < 2) return [];

    try {
      final encodedQuery = Uri.encodeComponent(query);
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/search/texts?q=$encodedQuery'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'SearchService');
    }
    return [];
  }

  // البحث في الكتاب
  static Future<List<dynamic>> searchUsers(String query) async {
    if (query.trim().length < 2) return [];

    try {
      final encodedQuery = Uri.encodeComponent(query);
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/search/users?q=$encodedQuery'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'SearchService');
    }
    return [];
  }
}
