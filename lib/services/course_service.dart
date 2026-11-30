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
  // تفاصيل دورة
  static Future<Map<String, dynamic>?> getCourse(int courseId) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/courses/$courseId'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'CourseService');
    }
    return null;
  }

  // دروس الدورة
  static Future<List<dynamic>> getLessons(int courseId) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/courses/$courseId/lessons'),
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
  // إضافة درس
  static Future<Map<String, dynamic>> createLesson({
    required int courseId,
    required String title,
    String? description,
    String? content,
    String? videoUrl,
    String? audioUrl,
    int durationSeconds = 0,
    int orderIndex = 0,
    bool hasPractice = true,
    String? practicePrompt,
  }) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'سجل دخول'};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/$courseId/lessons'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'title': title,
          'description': description,
          'content': content,
          'video_url': videoUrl,
          'audio_url': audioUrl,
          'duration_seconds': durationSeconds,
          'order_index': orderIndex,
          'has_practice': hasPractice,
          'practice_prompt': practicePrompt,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true, 'lesson': jsonDecode(utf8.decode(response.bodyBytes))};
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return {'success': false, 'message': data['detail'] ?? 'خطأ'};
    } catch (e) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }
  // تقديم تطبيق على درس
  static Future<Map<String, dynamic>> submitPractice({
    required int lessonId,
    required String content,
    String? audioUrl,
  }) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'سجل دخول'};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/lessons/$lessonId/submit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'content': content,
          'audio_url': audioUrl,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return {'success': true};
      }
      return {'success': false, 'message': 'خطأ'};
    } catch (e) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // عرض تطبيقات الطلاب
  static Future<List<dynamic>> getSubmissions(int lessonId) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/courses/lessons/$lessonId/submissions'),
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
  // إعجاب على تطبيق
  static Future<Map<String, dynamic>> toggleSubmissionLike(int submissionId) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/submissions/$submissionId/like'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'CourseService');
    }
    return {'success': false};
  }

  // تحديد أفضل تطبيق (للمدرّب)
  static Future<Map<String, dynamic>> markBestSubmission(int submissionId) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.patch(
        Uri.parse('${AppConstants.apiUrl}/courses/submissions/$submissionId/mark-best'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'CourseService');
    }
    return {'success': false};
  }

  // إضافة نقد
  static Future<Map<String, dynamic>> createPeerReview(int submissionId, String content) async {
    final token = await _getToken();
    if (token == null) return {'success': false};

    try {
      final response = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/submissions/$submissionId/review'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'content': content}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return {'success': true};
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return {'success': false, 'message': data['detail'] ?? 'خطأ'};
    } catch (e) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }

  // عرض النقود على تطبيق
  static Future<List<dynamic>> getSubmissionReviews(int submissionId) async {
    final token = await _getToken();
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/courses/submissions/$submissionId/reviews'),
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

  // عدد النقود التي كتبها المستخدم على درس
  static Future<Map<String, dynamic>> getMyReviewsCount(int lessonId) async {
    final token = await _getToken();
    if (token == null) return {'count': 0, 'required': 2, 'can_proceed': false};

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/courses/lessons/$lessonId/my-reviews-count'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      }
    } catch (e) {
      developer.log('Error: $e', name: 'CourseService');
    }
    return {'count': 0, 'required': 2, 'can_proceed': false};
  }
  // دوراتي كمدرّب
  static Future<List<dynamic>> getMyTeaching() async {
    final token = await _getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/courses/me/teaching'),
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

  // ملاحظة المدرّب على تطبيق
  static Future<bool> teacherFeedback(int submissionId, String feedback) async {
    final token = await _getToken();
    if (token == null) return false;
    try {
      final r = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/submissions/$submissionId/feedback'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
        body: jsonEncode({'feedback': feedback}),
      ).timeout(const Duration(seconds: 10));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // شهادة الإتمام: ترجع الرابط أو رسالة بالمطلوب
  static Future<Map<String, dynamic>> claimCertificate(int courseId) async {
    final token = await _getToken();
    if (token == null) return {'success': false, 'message': 'يجب تسجيل الدخول'};
    try {
      final r = await http.post(
        Uri.parse('${AppConstants.apiUrl}/courses/$courseId/certificate'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200) return {'success': true, 'url': d['url']};
      return {'success': false, 'message': d['detail']?.toString() ?? 'خطأ'};
    } catch (_) {
      return {'success': false, 'message': 'تعذّر الاتصال'};
    }
  }
}
