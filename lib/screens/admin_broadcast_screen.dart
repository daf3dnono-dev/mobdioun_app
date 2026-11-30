import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/admin_service.dart';
import '../utils/app_colors.dart';

/// بث جماعي من الإدارة: إعلان عام (إشعار لكل الأعضاء) أو رسالة جماعية خاصة.
class AdminBroadcastScreen extends StatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  State<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends State<AdminBroadcastScreen> {
  final _textC = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _textC.dispose();
    super.dispose();
  }

  Future<void> _send(String kind, String what) async {
    final text = _textC.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب النص أولاً')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('تأكيد $what', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
          content: Text('سيصل هذا $what إلى كل أعضاء مبدعون النشطين. لا يمكن التراجع بعد الإرسال.\n\n"$text"',
              style: GoogleFonts.cairo(fontSize: 13)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('إرسال للجميع', style: GoogleFonts.cairo(color: AppColors.error, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final (err, count) = await AdminService.broadcast(kind, text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      _textC.clear();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تم الإرسال إلى $count عضو', style: GoogleFonts.cairo())));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.paperWhite,
        appBar: AppBar(
          backgroundColor: AppColors.paperWhite,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.darkBrown),
          title: Text('البث الجماعي',
              style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('اكتب النص مرة واحدة، ثم اختر طريقة وصوله للأعضاء:',
                style: GoogleFonts.cairo(fontSize: 13, color: AppColors.mediumBrown)),
            const SizedBox(height: 12),
            TextField(
              controller: _textC,
              maxLines: 6,
              maxLength: 1000,
              decoration: InputDecoration(
                hintText: 'نص الإعلان أو الرسالة…',
                hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6)),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (_busy) const LinearProgressIndicator(),
            const SizedBox(height: 8),
            _sendCard(
              icon: Icons.campaign_outlined,
              title: 'إعلان عام',
              desc: 'يصل كإشعار لكل الأعضاء دفعة واحدة.',
              onTap: () => _send('announce', 'الإعلان العام'),
            ),
            const SizedBox(height: 10),
            _sendCard(
              icon: Icons.mark_email_unread_outlined,
              title: 'رسالة جماعية خاصة',
              desc: 'تصل كرسالة خاصة من حساب الإدارة إلى صندوق كل عضو.',
              onTap: () => _send('broadcast-dm', 'الرسالة الجماعية'),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sendCard({required IconData icon, required String title, required String desc, required VoidCallback onTap}) {
    return InkWell(
      onTap: _busy ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          Icon(icon, color: AppColors.copper, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: GoogleFonts.cairo(fontWeight: FontWeight.w800, color: AppColors.darkBrown)),
              Text(desc, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
            ]),
          ),
          Icon(Icons.chevron_left, color: AppColors.copper),
        ]),
      ),
    );
  }
}
