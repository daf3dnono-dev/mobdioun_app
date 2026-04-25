import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _fullNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _specialtyController = TextEditingController();
  
  String? _avatarUrl;
  String? _coverUrl;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingAvatar = false;
  bool _isUploadingCover = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _bioController.dispose();
    _specialtyController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    setState(() => _isLoading = true);
    final user = await AuthService.getUser();
    if (user != null && mounted) {
      _fullNameController.text = user['full_name'] ?? '';
      _bioController.text = user['bio'] ?? '';
      _specialtyController.text = user['specialty'] ?? '';
      _avatarUrl = user['avatar_url'];
      _coverUrl = user['cover_url'];
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _pickAndUploadImage(bool isAvatar) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: isAvatar ? 800 : 1920,
        maxHeight: isAvatar ? 800 : 1080,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      setState(() {
        if (isAvatar) {
          _isUploadingAvatar = true;
        } else {
          _isUploadingCover = true;
        }
      });

      final file = File(pickedFile.path);
      final result = isAvatar
          ? await ProfileService.uploadAvatar(file)
          : await ProfileService.uploadCover(file);

      if (mounted) {
        if (result['success']) {
          setState(() {
            if (isAvatar) {
              _avatarUrl = result['avatar_url'];
            } else {
              _coverUrl = result['cover_url'];
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAvatar ? 'تم تحديث الصورة الشخصية' : 'تم تحديث صورة الغلاف',
                style: GoogleFonts.tajawal(fontWeight: FontWeight.bold),
              ),
              backgroundColor: AppColors.darkBrown,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              margin: const EdgeInsets.all(16),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'], style: GoogleFonts.tajawal()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل اختيار الصورة', style: GoogleFonts.tajawal()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingAvatar = false;
          _isUploadingCover = false;
        });
      }
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('يجب تسجيل الدخول', style: GoogleFonts.tajawal()),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      final body = <String, dynamic>{};
      if (_fullNameController.text.trim().isNotEmpty) {
        body['full_name'] = _fullNameController.text.trim();
      }
      body['bio'] = _bioController.text.trim();
      body['specialty'] = _specialtyController.text.trim();

      final response = await http.put(
        Uri.parse('${AppConstants.apiUrl}/auth/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (mounted) {
        if (response.statusCode == 200) {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          await prefs.setString('user', jsonEncode(data));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم حفظ التعديلات',
                style: GoogleFonts.tajawal(fontWeight: FontWeight.bold),
              ),
              backgroundColor: AppColors.darkBrown,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              margin: const EdgeInsets.all(16),
            ),
          );
          Navigator.pop(context, true);
        } else {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                data['detail']?.toString() ?? 'حدث خطأ',
                style: GoogleFonts.tajawal(),
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذّر الاتصال بالسيرفر', style: GoogleFonts.tajawal()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.tajawal(color: AppColors.copper),
      prefixIcon: Icon(icon, color: AppColors.copper),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.8),
      alignLabelWithHint: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: AppColors.copper, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'تعديل الملف',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.darkBrown,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.copper))
          : SingleChildScrollView(
              child: Column(
                children: [
                  // صورة الغلاف
                  Stack(
                    children: [
                      Container(
                        height: 160,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.darkBrown, AppColors.mediumBrown],
                          ),
                          image: _coverUrl != null
                              ? DecorationImage(
                                  image: NetworkImage(_coverUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        bottom: 16,
                        left: 16,
                        child: Material(
                          color: AppColors.darkBrown.withValues(alpha: 0.8),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _isUploadingCover ? null : () => _pickAndUploadImage(false),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: _isUploadingCover
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: CircularProgressIndicator(
                                        color: AppColors.lightBeige,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt,
                                      color: AppColors.lightBeige,
                                      size: 22,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // الصورة الشخصية
                  Transform.translate(
                    offset: const Offset(0, -50),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.paperWhite, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.darkBrown.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: _avatarUrl != null
                                ? Image.network(
                                    _avatarUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.person,
                                      size: 50,
                                      color: AppColors.copper,
                                    ),
                                  )
                                : const Icon(Icons.person, size: 50, color: AppColors.copper),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Material(
                            color: AppColors.darkBrown,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _isUploadingAvatar ? null : () => _pickAndUploadImage(true),
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: _isUploadingAvatar
                                    ? const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: CircularProgressIndicator(
                                          color: AppColors.lightBeige,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.camera_alt,
                                        color: AppColors.lightBeige,
                                        size: 18,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // الحقول
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(
                      children: [
                        TextField(
                          controller: _fullNameController,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.tajawal(color: AppColors.darkBrown),
                          decoration: _decoration('الاسم الكامل', Icons.person_outline),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _bioController,
                          textDirection: TextDirection.rtl,
                          maxLines: 4,
                          maxLength: 200,
                          style: GoogleFonts.tajawal(color: AppColors.darkBrown),
                          decoration: _decoration('السيرة الذاتية', Icons.info_outline),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _specialtyController,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.tajawal(color: AppColors.darkBrown),
                          decoration: _decoration('التخصص (مثل: شاعر، روائي)', Icons.work_outline),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.darkBrown,
                              foregroundColor: AppColors.lightBeige,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                              elevation: 4,
                            ),
                            child: _isSaving
                                ? const CircularProgressIndicator(color: AppColors.lightBeige)
                                : Text(
                                    'حفظ التعديلات',
                                    style: GoogleFonts.tajawal(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
