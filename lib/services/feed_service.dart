import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class FeedService {
  /// الفيد "لك": مرتب بالحداثة والتفاعل والمتابعة، والاقتباسات تأتي ككروت (حقل quote).
  static Future<Map<String, dynamic>> forYou({int skip = 0, int limit = 20, String mode = 'for_you'}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/feed/for-you?skip=$skip&limit=$limit&mode=$mode'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        return {'success': true, 'texts': jsonDecode(utf8.decode(response.bodyBytes))};
      }
      return {'success': false, 'message': 'خطأ في جلب النصوص'};
    } catch (e) {
      developer.log('Error: $e', name: 'FeedService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }
}
