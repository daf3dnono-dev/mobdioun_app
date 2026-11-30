import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class ProfileService {
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // رفع الصورة الشخصية
  static Future<Map<String, dynamic>> uploadAvatar(XFile imageFile) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConstants.apiUrl}/users/me/avatar'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromBytes('file', await imageFile.readAsBytes(), filename: imageFile.name));

      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        await _updateLocalUser('avatar_url', data['avatar_url']);
        return {'success': true, 'avatar_url': data['avatar_url']};
      } else {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': false, 'message': data['detail'] ?? 'فشل الرفع'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'ProfileService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // رفع صورة الغلاف
  static Future<Map<String, dynamic>> uploadCover(XFile imageFile) async {
    final token = await _getToken();
    if (token == null) {
      return {'success': false, 'message': 'يجب تسجيل الدخول'};
    }

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConstants.apiUrl}/users/me/cover'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromBytes('file', await imageFile.readAsBytes(), filename: imageFile.name));

      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        await _updateLocalUser('cover_url', data['cover_url']);
        return {'success': true, 'cover_url': data['cover_url']};
      } else {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        return {'success': false, 'message': data['detail'] ?? 'فشل الرفع'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'ProfileService');
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // تحديث المستخدم محلياً
  static Future<void> _updateLocalUser(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) {
      final user = jsonDecode(userStr);
      user[key] = value;
      await prefs.setString('user', jsonEncode(user));
    }
  }
}
