import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import '../utils/app_colors.dart';

class TagService {
  // الهاشتاجات الأكثر تداولاً
  static Future<List<dynamic>> getTrendingTags() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/tags/trending'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'TagService');
    }
    return [];
  }

  // النصوص بهاشتاج معين
  static Future<List<dynamic>> getTextsByTag(String tagName) async {
    try {
      final encodedName = Uri.encodeComponent(tagName);
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/tags/$encodedName/texts'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'TagService');
    }
    return [];
  }
}
