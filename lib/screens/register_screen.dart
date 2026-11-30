import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/auth_service.dart';
import 'main_navigation.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _referrerController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedGender;
  bool _isLoading = false;
  bool _showPassword = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _fullNameController.dispose();
    _passwordController.dispose();
    _unameTimer?.cancel();
    super.dispose();
  }

  bool? _usernameOk;
  bool _checkingUsername = false;
  Timer? _unameTimer;

  void _onUsernameChanged(String v) {
    _unameTimer?.cancel();
    setState(() => _usernameOk = null);
    final u = v.trim();
    if (!RegExp(r'^[a-zA-Z0-9_]{3,30}$').hasMatch(u)) return;
    _unameTimer = Timer(const Duration(milliseconds: 500), () async {
      setState(() => _checkingUsername = true);
      final ok = await AuthService.usernameAvailable(u);
      if (!mounted || _usernameController.text.trim() != u) return;
      setState(() {
        _usernameOk = ok;
        _checkingUsername = false;
      });
    });
  }

  Widget? _usernameStatusIcon() {
    if (_checkingUsername) {
      return const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)));
    }
    if (_usernameOk == true) return const Icon(Icons.check_circle, color: Colors.green);
    if (_usernameOk == false) return Icon(Icons.cancel, color: AppColors.error);
    return null;
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await AuthService.register(
      email: _emailController.text.trim(),
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      gender: _selectedGender,
      fullName: _fullNameController.text.trim(),
      referrer: _referrerController.text.trim(),
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (result['success']) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainNavigation()),
          (route) => false,
        );
      } else {
        setState(() => _errorMessage = result['message']);
      }
    }
  }

  InputDecoration _inputDecoration(String label, IconData icon, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.cairo(color: AppColors.copper),
      prefixIcon: Icon(icon, color: AppColors.copper),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.cream.withValues(alpha: 0.9),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide:  BorderSide(color: AppColors.copper, width: 2),
      ),
    );
  }

  Widget _buildGenderOption(String label, String value, IconData icon) {
    final isSelected = _selectedGender == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedGender = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.darkBrown : AppColors.cream.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.darkBrown : AppColors.darkBeige.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? AppColors.lightBeige : AppColors.copper,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.cairo(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? AppColors.lightBeige : AppColors.darkBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
      ),
      body: Container(
        decoration:  BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.paperWhite, AppColors.cream],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Image.asset('assets/images/logo.png', width: 80, height: 80),
                  const SizedBox(height: 16),
                  Text(
                    'انضم إلى مبدعون',
                    style: GoogleFonts.amiri(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkBrown,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ابدأ رحلتك الأدبية',
                    style: GoogleFonts.cairo(fontSize: 14, color: AppColors.copper),
                  ),
                  const SizedBox(height: 24),

                  if (_errorMessage != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: GoogleFonts.cairo(color: AppColors.error, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  // اختيار الجنس
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'الجنس (اختياري)',
                          style: GoogleFonts.cairo(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkBrown,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _buildGenderOption('ذكر', 'male', Icons.male),
                            const SizedBox(width: 12),
                            _buildGenderOption('أنثى', 'female', Icons.female),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    textDirection: TextDirection.ltr,
                    style: GoogleFonts.cairo(color: AppColors.darkBrown),
                    decoration: _inputDecoration('البريد الإلكتروني', Icons.email_outlined),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'أدخل البريد';
                      if (!v.contains('@') || !v.contains('.')) return 'بريد غير صحيح';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _usernameController,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newUsername],
                    onChanged: _onUsernameChanged,
                    textDirection: TextDirection.ltr,
                    style: GoogleFonts.cairo(color: AppColors.darkBrown),
                    decoration: _inputDecoration('اسم المستخدم', Icons.alternate_email, suffixIcon: _usernameStatusIcon()),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'أدخل اسم المستخدم';
                      if (v.length < 3) return 'قصير جداً';
                      if (_usernameOk == false) return 'اسم المستخدم مأخوذ';
                      if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v)) return 'حروف وأرقام فقط';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _fullNameController,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.cairo(color: AppColors.darkBrown),
                    decoration: _inputDecoration('الاسم الكامل (اختياري)', Icons.person_outline),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _referrerController,
                    textInputAction: TextInputAction.next,
                    textDirection: TextDirection.ltr,
                    style: GoogleFonts.cairo(color: AppColors.darkBrown),
                    decoration: _inputDecoration('يوزر من دعاك (اختياري)', Icons.card_giftcard_outlined),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _passwordController,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    onFieldSubmitted: (_) => _register(),
                    obscureText: !_showPassword,
                    textDirection: TextDirection.ltr,
                    style: GoogleFonts.cairo(color: AppColors.darkBrown),
                    decoration: _inputDecoration(
                      'كلمة السر',
                      Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showPassword ? Icons.visibility_off : Icons.visibility,
                          color: AppColors.copper,
                        ),
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'أدخل كلمة السر';
                      if (v.length < 8) return '8 أحرف على الأقل';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  const SizedBox(height: 8),
                  Text('بتسجيلك أنت توافق على شروط الاستخدام وسياسة الخصوصية',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.darkBrown,
                        foregroundColor: AppColors.lightBeige,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                        elevation: 4,
                      ),
                      child: _isLoading
                          ?  CircularProgressIndicator(color: AppColors.lightBeige)
                          : Text(
                              'إنشاء الحساب',
                              style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'لديك حساب بالفعل؟ ',
                        style: GoogleFonts.cairo(color: AppColors.mediumBrown),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Text(
                          'تسجيل الدخول',
                          style: GoogleFonts.cairo(
                            color: AppColors.copper,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
