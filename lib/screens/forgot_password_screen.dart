import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pw = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _error;

  Future<void> _send() async {
    if (!_email.text.contains('@')) {
      setState(() => _error = 'أدخل بريدك الإلكتروني');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AuthService.forgotPassword(_email.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      _sent = err == null;
    });
  }

  Future<void> _reset() async {
    if (_code.text.trim().length != 6 || _pw.text.length < 8) {
      setState(() => _error = 'أدخل الكود (6 أرقام) وكلمة سر من 8 أحرف على الأقل');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AuthService.resetPassword(_email.text.trim(), _code.text.trim(), _pw.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تغيير كلمة السر، سجّل الدخول')));
      Navigator.pop(context);
    } else {
      setState(() => _error = err);
    }
  }

  InputDecoration _dec(String l, IconData i) => InputDecoration(
        labelText: l,
        labelStyle: GoogleFonts.cairo(color: AppColors.copper),
        prefixIcon: Icon(i, color: AppColors.copper),
        filled: true,
        fillColor: AppColors.cream.withValues(alpha: 0.9),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBeige,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.darkBrown),
        title: Text('استعادة كلمة السر', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            _sent ? 'أرسلنا كود من 6 أرقام إلى بريدك. أدخله مع كلمة السر الجديدة.' : 'أدخل بريدك الإلكتروني وسنرسل لك كودًا لاستعادة حسابك.',
            style: GoogleFonts.cairo(color: AppColors.mediumBrown),
          ),
          const SizedBox(height: 20),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: GoogleFonts.cairo(color: AppColors.error)),
            ),
          TextField(
            controller: _email,
            enabled: !_sent,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: _dec('البريد الإلكتروني', Icons.email_outlined),
          ),
          if (_sent) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              maxLength: 6,
              decoration: _dec('الكود', Icons.pin_outlined),
            ),
            TextField(
              controller: _pw,
              obscureText: true,
              textDirection: TextDirection.ltr,
              decoration: _dec('كلمة السر الجديدة', Icons.lock_outline),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _busy ? null : (_sent ? _reset : _send),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.darkBrown,
                foregroundColor: AppColors.lightBeige,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              ),
              child: _busy
                  ? CircularProgressIndicator(color: AppColors.lightBeige)
                  : Text(_sent ? 'تغيير كلمة السر' : 'إرسال الكود', style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
