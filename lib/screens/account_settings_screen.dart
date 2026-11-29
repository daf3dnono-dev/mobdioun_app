import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import 'edit_profile_screen.dart';

/// إعدادات الحساب: اليوزر، الإيميل، كلمة السر، والملف الشخصي.
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});
  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  String _username = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await AuthService.getUser();
    if (!mounted) return;
    setState(() {
      _username = (u?['username'] ?? '').toString();
      _email = (u?['email'] ?? '').toString();
    });
  }

  Future<void> _edit({required String title, required String field}) async {
    final valueC = TextEditingController(text: field == 'username' ? _username : field == 'email' ? _email : '');
    final pwC = TextEditingController();
    final pw2C = TextEditingController();
    bool busy = false;
    String? err;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(title, style: GoogleFonts.amiri(fontWeight: FontWeight.w900)),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (field != 'password')
                  TextField(
                    controller: valueC,
                    keyboardType: field == 'email' ? TextInputType.emailAddress : TextInputType.text,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(labelText: field == 'email' ? 'الإيميل الجديد' : 'اليوزر الجديد'),
                  )
                else ...[
                  TextField(
                    controller: pw2C,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'كلمة السر الجديدة (8 أحرف على الأقل)'),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: pwC,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'كلمة السر الحالية'),
                ),
                if (err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(err!, style: GoogleFonts.cairo(color: AppColors.error, fontSize: 12)),
                  ),
              ]),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        setD(() {
                          busy = true;
                          err = null;
                        });
                        final res = await AuthService.changeAccount(
                          currentPassword: pwC.text,
                          username: field == 'username' ? valueC.text.trim() : null,
                          email: field == 'email' ? valueC.text.trim() : null,
                          newPassword: field == 'password' ? pw2C.text : null,
                        );
                        if (res['success'] == true) {
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } else {
                          setD(() {
                            busy = false;
                            err = res['message']?.toString();
                          });
                        }
                      },
                child: Text(busy ? '...' : 'حفظ'),
              ),
            ],
          ),
        );
      }),
    );
    if (ok == true) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم الحفظ')));
    }
  }

  Widget _item(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.darkBrown),
        title: Text(title, style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
        subtitle: subtitle.isEmpty ? null : Text(subtitle, style: GoogleFonts.cairo(fontSize: 12), textDirection: TextDirection.ltr, textAlign: TextAlign.right),
        trailing: const Icon(Icons.chevron_left),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text('الحساب', style: GoogleFonts.amiri(fontWeight: FontWeight.w900)), centerTitle: true),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          _item(Icons.person_outline, 'تعديل الملف الشخصي', 'الاسم، النبذة، الصورة والغلاف', () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
            _load();
          }),
          _item(Icons.alternate_email, 'اليوزر', '@$_username', () => _edit(title: 'تغيير اليوزر', field: 'username')),
          _item(Icons.email_outlined, 'الإيميل', _email, () => _edit(title: 'تغيير الإيميل', field: 'email')),
          _item(Icons.lock_outline, 'كلمة السر', '', () => _edit(title: 'تغيير كلمة السر', field: 'password')),
        ]),
      ),
    );
  }
}
