import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class TextService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // نشر نص جديد
  static Future<Map<String, dynamic>> createText({
    String? title,
    required String content,
    required String textType,
  }) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول أولاً'};
    }

    try {
      final body = <String, dynamic>{
        'content': content,
        'text_type': textType,
      };
      if (title != null && title.isNotEmpty) {
        body['title'] = title;
      }

      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/texts/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'text': data};
      } else {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': false, 'message': data['detail'] ?? 'خطأ في النشر'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'TextService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  // عرض كل النصوص
  static Future<Map<String, dynamic>> getTexts({
    int skip = 0,
    int limit = 20,
    String? textType,
  }) async {
    try {
      String url = '${AppConstants.apiUrl}/texts/?skip=$skip&limit=$limit';
      if (textType != null) {
        url += '&text_type=$textType';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'texts': data};
      } else {
        return {'success': false, 'message': 'خطأ في جلب النصوص'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'TextService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  // نصوصي فقط
  static Future<Map<String, dynamic>> getMyTexts() async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/my?limit=100'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'texts': data};
      } else {
        return {'success': false, 'message': 'خطأ في جلب نصوصك'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'TextService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }


  // تعديل نص
  static Future<Map<String, dynamic>> updateText({
    required int textId,
    required String content,
    String? title,
  }) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final body = <String, dynamic>{'content': content};
      if (title != null && title.isNotEmpty) {
        body['title'] = title;
      }

      final response = await http.put(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'text': data};
      }
      if (response.statusCode == 403) {
        return {'success': false, 'message': 'لا يمكنك تعديل نص غيرك'};
      }
      return {'success': false, 'message': 'خطأ في التحديث'};
    } catch (e) {
      developer.log('Error: $e', name: 'TextService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // حذف نص
  static Future<bool> deleteText(int textId) async {
    final token = await _getToken();
    if (token == null) return false;

    try {
      final response = await http.delete(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // جلب نص واحد (يزيد عداد المشاهدات تلقائياً)
  static Future<Map<String, dynamic>> getTextById(int textId) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/texts/$textId'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': true, 'text': data};
      }
      return {'success': false};
    } catch (e) {
      return {'success': false};
    }
  }

  /// يرجع true لو صار مثبّتاً، false لو أُلغي، null عند الفشل
  static Future<bool?> pinOnProfile(int textId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      final r = await http
          .post(Uri.parse('${AppConstants.apiUrl}/texts/$textId/pin-profile'), headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) return jsonDecode(utf8.decode(r.bodyBytes))['pinned'] == true;
    } catch (_) {}
    return null;
  }
}
