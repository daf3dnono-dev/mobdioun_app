import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class AuthService {
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      if (response.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', data['access_token']);
        await prefs.setString('refresh_token', data['refresh_token']);
        await prefs.setString('user', jsonEncode(data['user']));
        return {'success': true, 'user': data['user']};
      } else {
        // معالجة خاصة للحساب المعطّل
        if (response.statusCode == 403 && data['detail'] == 'ACCOUNT_DISABLED') {
          return {'success': false, 'disabled': true, 'message': 'ACCOUNT_DISABLED'};
        }
        return {'success': false, 'message': data['detail'] ?? 'خطأ في تسجيل الدخول'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AuthService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  static Future<Map<String, dynamic>> register({
    required String email,
    required String username,
    required String password,
    String? gender,
    String? fullName,
    String? referrer,
  }) async {
    try {
      final body = <String, dynamic>{
        'email': email,
        'username': username,
        'password': password,
      };
      if (gender != null) body['gender'] = gender;
      if (referrer != null && referrer.trim().isNotEmpty) body['referrer'] = referrer.trim();
      if (fullName != null && fullName.isNotEmpty) {
        body['full_name'] = fullName;
      }

      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      if (response.statusCode == 201 || response.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', data['access_token']);
        await prefs.setString('refresh_token', data['refresh_token']);
        await prefs.setString('user', jsonEncode(data['user']));
        return {'success': true, 'user': data['user']};
      } else {
        return {'success': false, 'message': data['detail'] ?? 'خطأ في التسجيل'};
      }
    } catch (e) {
      developer.log('Error: $e', name: 'AuthService');
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  static Future<Map<String, dynamic>> changeAccount({
    required String currentPassword,
    String? username,
    String? email,
    String? newPassword,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      final body = <String, dynamic>{'current_password': currentPassword};
      if (username != null) body['username'] = username;
      if (email != null) body['email'] = email;
      if (newPassword != null) body['new_password'] = newPassword;
      final r = await http
          .put(Uri.parse('${AppConstants.apiUrl}/auth/me/account'),
              headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      final b = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200) {
        await prefs.setString('user', utf8.decode(r.bodyBytes));
        return {'success': true};
      }
      final d = b['detail'];
      return {'success': false, 'message': d is String ? d : 'تحقق من البيانات المدخلة'};
    } catch (_) {
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  static Future<Map<String, dynamic>> deleteAccount(String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      final r = await http
          .delete(Uri.parse('${AppConstants.apiUrl}/auth/me'),
              headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
              body: jsonEncode({'password': password}))
          .timeout(const Duration(seconds: 15));
      if (r.statusCode == 204) {
        await logout();
        return {'success': true};
      }
      final b = jsonDecode(utf8.decode(r.bodyBytes));
      return {'success': false, 'message': b['detail']?.toString() ?? 'تعذّر حذف الحساب'};
    } catch (_) {
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }

  /// يحدّث بيانات المستخدم المحفوظة من السيرفر (الصلاحيات تتغيّر من الأدمن). يرجع المستخدم أو المحفوظ.
  static Future<Map<String, dynamic>?> refreshUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token == null) return null;
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/auth/me'), headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        await prefs.setString('user', utf8.decode(r.bodyBytes));
        return jsonDecode(utf8.decode(r.bodyBytes));
      }
    } catch (_) {}
    return getUser();
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user');
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') != null;
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) return jsonDecode(userStr);
    return null;
  }

  static Future<bool?> usernameAvailable(String u) async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/auth/check-username?u=${Uri.encodeQueryComponent(u)}')).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      return jsonDecode(r.body)['available'] == true;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> resetAvailable() async {
    try {
      final r = await http.get(Uri.parse('${AppConstants.apiUrl}/auth/reset-available')).timeout(const Duration(seconds: 8));
      return r.statusCode == 200 && jsonDecode(r.body)['available'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> forgotPassword(String email) async {
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/auth/forgot-password'),
          headers: {'Content-Type': 'application/json'}, body: jsonEncode({'email': email})).timeout(const Duration(seconds: 20));
      if (r.statusCode == 200) return null;
      return r.statusCode == 429 ? 'طلبات كثيرة، جرّب بعد قليل' : 'تعذّر إرسال الكود الآن';
    } catch (_) {
      return 'تحقق من الاتصال';
    }
  }

  static Future<String?> resetPassword(String email, String code, String pw) async {
    try {
      final r = await http.post(Uri.parse('${AppConstants.apiUrl}/auth/reset-password'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'code': code, 'new_password': pw})).timeout(const Duration(seconds: 20));
      if (r.statusCode == 200) return null;
      try {
        return jsonDecode(utf8.decode(r.bodyBytes))['detail'].toString();
      } catch (_) {
        return 'تعذّر تغيير كلمة السر';
      }
    } catch (_) {
      return 'تحقق من الاتصال';
    }
  }
}
