import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';

class MessageService {
  static Future<Map<String, String>?> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    if (token == null) return null;
    return {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
  }

  static Future<int> unreadCount() async {
    try {
      final h = await _headers();
      if (h == null) return 0;
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/messages/unread-count'), headers: h)
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) return (jsonDecode(r.body)['count'] ?? 0) as int;
    } catch (_) {}
    return 0;
  }

  /// يرجع null عند الفشل (حتى لا تُعرض القائمة فاضية خطأً)
  static Future<List<Map<String, dynamic>>?> conversations() async {
    try {
      final h = await _headers();
      if (h == null) return null;
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/messages/conversations'), headers: h)
          .timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(utf8.decode(r.bodyBytes)));
      }
    } catch (_) {}
    return null;
  }

  /// يرجع null عند الفشل
  static Future<Map<String, dynamic>?> thread(int userId, {int? afterId}) async {
    try {
      final h = await _headers();
      if (h == null) return null;
      final q = afterId != null ? '?after_id=$afterId' : '';
      final r = await http
          .get(Uri.parse('${AppConstants.apiUrl}/messages/with/$userId$q'), headers: h)
          .timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)));
    } catch (_) {}
    return null;
  }

  /// يرفع صورة محادثة ويرجع الرابط أو null
  static Future<String?> uploadImage(XFile f) async {
    try {
      final h = await _headers();
      if (h == null) return null;
      final req = http.MultipartRequest('POST', Uri.parse('${AppConstants.apiUrl}/messages/image'));
      req.headers['Authorization'] = h['Authorization']!;
      req.files.add(await http.MultipartFile.fromBytes('file', await f.readAsBytes(), filename: f.name));
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 40)));
      if (res.statusCode == 200) return jsonDecode(res.body)['image_url'];
    } catch (_) {}
    return null;
  }

  static Future<bool> deleteMessage(int id) async {
    try {
      final h = await _headers();
      if (h == null) return false;
      final r = await http
          .delete(Uri.parse('${AppConstants.apiUrl}/messages/$id'), headers: h)
          .timeout(const Duration(seconds: 12));
      return r.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> editMessage(int id, String content) async {
    try {
      final h = await _headers();
      if (h == null) return false;
      final r = await http
          .patch(Uri.parse('${AppConstants.apiUrl}/messages/$id'), headers: h, body: jsonEncode({'content': content}))
          .timeout(const Duration(seconds: 12));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> react(int id, String emoji) async {
    try {
      final h = await _headers();
      if (h == null) return false;
      final r = await http.put(Uri.parse('${AppConstants.apiUrl}/messages/$id/reaction'),
          headers: h, body: jsonEncode({'emoji': emoji}));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> unreact(int id) async {
    try {
      final h = await _headers();
      if (h == null) return false;
      final r = await http.delete(Uri.parse('${AppConstants.apiUrl}/messages/$id/reaction'), headers: h);
      return r.statusCode == 204 || r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<void> typingPing(int userId) async {
    try {
      final h = await _headers();
      if (h == null) return;
      await http.post(Uri.parse('${AppConstants.apiUrl}/messages/typing'),
          headers: h, body: jsonEncode({'peer_id': userId}));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> send(int userId, String content, {int? replyToId, String? imageUrl}) async {
    try {
      final h = await _headers();
      if (h == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};
      final r = await http
          .post(Uri.parse('${AppConstants.apiUrl}/messages/to/$userId'),
              headers: h, body: jsonEncode({'content': content, if (replyToId != null) 'reply_to_id': replyToId, if (imageUrl != null) 'image_url': imageUrl}))
          .timeout(const Duration(seconds: 12));
      final body = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 201) return {'success': true, 'message_obj': body};
      return {'success': false, 'message': body['detail']?.toString() ?? 'تعذّر الإرسال'};
    } catch (_) {
      return {'success': false, 'message': 'تعذّر الاتصال بالسيرفر'};
    }
  }
}
