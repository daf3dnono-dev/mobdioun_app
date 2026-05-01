import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class CourseService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  static Future<List<dynamic>> getCourses({String? category}) async {
    final token = await _getToken();
    try {
      final url = category != null
          ? '${AppConstants.apiUrl}/courses/?category=$category'
          : '${AppConstants.apiUrl}/courses/';
      final response = await http.get(
        Uri.parse(url),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'CourseService');
    }
    return [];
  }

  // إنشاء دورة (يرجع رمز خطأ خاص لو ما عنده صلاحية)
  static Future<Map<String, dynamic>> createCourse({
    required String title,
    String? description,
    String? category,
    String level = 'beginner',
  }) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'سجل دخول أولاً'};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'title': title,
          'description': description,
          'category': category,
          'level': level,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return {'success': true, 'course': jsonDecode(utf8.decode(response.bodyBytes))};
      }
      
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      // التحقق من الصلاحية
      if (response.statusCode == 403 && data['detail'] == 'NO_COURSE_PERMISSION') {
        return {'success': false, 'no_permission': true};
      }
      return {'success': false, 'message': data['detail'] ?? 'خطأ'};
    } catch (e) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // التسجيل في دورة
  static Future<bool> enroll(int courseId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/$courseId/enroll'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // دوراتي المسجلة
  static Future<List<dynamic>> getMyEnrolled() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/courses/me/enrolled'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'CourseService');
    }
    return [];
  }
}
