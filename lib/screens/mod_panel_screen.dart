import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/admin_service.dart';

/// لوحة الإشراف للمشرفين: معالجة البلاغات (مراجعة/حلّ) وإزالة النصوص المخالفة فقط.
/// بلا عقوبات على الحسابات ولا صلاحيات أدمن.
class ModPanelScreen extends StatefulWidget {
  const ModPanelScreen({super.key});

  @override
  State<ModPanelScreen> createState() => _ModPanelScreenState();
}

class _ModPanelScreenState extends State<ModPanelScreen> {
  List<dynamic> _reports = [];
  bool _isLoading = true;
  String _filter = 'pending'; // pending | reviewed | resolved | all

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final list = await AdminService.getReports();
    if (mounted) {
      setState(() {
        _reports = list;
        _isLoading = false;
      });
    }
  }

  List<dynamic> get _filtered =>
      _filter == 'all' ? _reports : _reports.where((r) => r['status'] == _filter).toList();

  String _statusLabel(String s) {
    switch (s) {
      case 'pending':
        return 'جديد';
      case 'reviewed':
        return 'قيد المراجعة';
      case 'resolved':
        return 'محلول';
      default:
        return s;
    }
  }

  String _getReasonLabel(String reason) {
    switch (reason) {
      case 'spam':
        return '📧 رسائل مزعجة';
      case 'harassment':
        return '😡 تحرش';
      case 'inappropriate':
        return '🚫 محتوى غير لائق';
      case 'misinformation':
        return '❌ معلومات مضللة';
      case 'copyright':
        return '📋 انتهاك حقوق';
      case 'fake_account':
        return '🎭 حساب وهمي';
      case 'other':
        return '⚠️ سبب آخر';
      default:
        return reason;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
      backgroundColor: error ? AppColors.error : AppColors.darkBrown,
    ));
  }

  Future<void> _startReview(Map<String, dynamic> report) async {
    final ok = await AdminService.setReportStatus(report['id'], 'reviewed');
    if (ok) {
      _snack('البلاغ الآن قيد المراجعة');
      _load();
    } else {
      _snack('تعذّر التحديث', error: true);
    }
  }

  Future<void> _resolve(Map<String, dynamic> report) async {
    final noteC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('حلّ البلاغ', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('سيصل للمبلّغ إشعار بأن بلاغه رُوجع واتُّخذ الإجراء المناسب.',
                style: GoogleFonts.cairo(fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: noteC,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'ملاحظة للمبلّغ (اختياري)',
                border: OutlineInputBorder(),
              ),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final success = await AdminService.resolveReportWithNote(report['id'], noteC.text.trim());
    if (success) {
      _snack('تم حلّ البلاغ');
      _load();
    } else {
      _snack('تعذّر حلّ البلاغ', error: true);
    }
  }

  Future<void> _takedown(Map<String, dynamic> report) async {
    final target = report['target'] ?? {};
    final reasonC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('إزالة النص المخالف', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('سيُسحب النص «${target['title'] ?? ''}» ويصل لصاحبه إشعار بالسبب.',
                style: GoogleFonts.cairo(fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: reasonC,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'سبب الإزالة (يظهر لصاحب النص)',
                border: OutlineInputBorder(),
              ),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('إزالة', style: TextStyle(color: AppColors.error)),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final reason = reasonC.text.trim();
    if (reason.isEmpty) {
      _snack('اكتب سبب الإزالة أولاً', error: true);
      return;
    }
    final err = await AdminService.takedownText(report['target_id'], reason);
    if (err == null) {
      _snack('تمت إزالة النص');
      // حلّ البلاغ تلقائياً بعد الإزالة
      await AdminService.resolveReportWithNote(report['id'], 'أُزيل المحتوى المخالف.');
      _load();
    } else {
      _snack(err, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.darkBrown),
        title: Text('لوحة الإشراف',
            style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.lightBeige,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'صلاحياتك كمشرف: مراجعة البلاغات وحلّها وإزالة النصوص المخالفة. العقوبات على الحسابات من صلاحيات الإدارة.',
              style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _chip('الكل', 'all'),
                const SizedBox(width: 6),
                _chip('محلولة', 'resolved'),
                const SizedBox(width: 6),
                _chip('قيد المراجعة', 'reviewed'),
                const SizedBox(width: 6),
                _chip('جديدة', 'pending'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: AppColors.copper))
                : items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.flag_outlined, size: 80, color: AppColors.copper.withValues(alpha: 0.3)),
                            const SizedBox(height: 16),
                            Text('لا توجد بلاغات هنا',
                                style: GoogleFonts.cairo(
                                    fontSize: 16, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: AppColors.copper,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: items.length,
                          itemBuilder: (context, index) => _buildReportCard(items[index]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.darkBrown : AppColors.cream,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label,
            style: GoogleFonts.cairo(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: selected ? AppColors.onAccent : AppColors.mediumBrown)),
      ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final target = report['target'] ?? {};
    final reporter = report['reporter'] ?? {};
    final status = report['status'] ?? 'pending';
    final isResolved = status == 'resolved';
    final targetType = report['target_type'];

    Map<String, dynamic> targetUser = {};
    String? textTitle;
    if (targetType == 'user') {
      targetUser = Map<String, dynamic>.from(target);
    } else {
      targetUser = Map<String, dynamic>.from(target['author'] ?? {});
      textTitle = (targetType == 'comment' || targetType == 'message')
          ? '${target['title'] ?? ''}: ${target['content'] ?? ''}'
          : ((target['title'] ?? '').toString().isNotEmpty
              ? target['title']
              : target['content']);
    }

    final targetName = targetUser['full_name'] ?? targetUser['username'] ?? 'محذوف';
    final avatarUrl = targetUser['avatar_url'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isResolved ? AppColors.cream : AppColors.lightBeige,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: isResolved
                  ? AppColors.darkBeige.withValues(alpha: 0.3)
                  : AppColors.error.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isResolved
                        ? AppColors.copper
                        : (status == 'reviewed' ? AppColors.mediumBrown : AppColors.error),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_statusLabel(status),
                      style: GoogleFonts.cairo(fontSize: 10, color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                ),
                Text(_formatDate(report['created_at']),
                    style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
              ],
            ),
            const SizedBox(height: 12),
            if (targetUser.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.paperWhite, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(targetName,
                            style: GoogleFonts.cairo(
                                fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                        Text('@${targetUser['username']}',
                            style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                      ],
                    ),
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.darkBeige,
                      backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl == null ? Icon(Icons.person, color: AppColors.copper) : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (textTitle != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.paperWhite, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('📝 النص:',
                        style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      textTitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, fontWeight: FontWeight.bold),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: Text(
                _getReasonLabel(report['reason'] ?? ''),
                style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
            if ((report['details'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: Text(
                  report['details'],
                  style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: Text(
                'بلّغ عنه: ${reporter['full_name'] ?? '@${reporter['username'] ?? '...'}'}',
                style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
            if (!isResolved) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: AppColors.darkBeige),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (status == 'pending')
                    TextButton.icon(
                      onPressed: () => _startReview(report),
                      icon: Icon(Icons.visibility_outlined, color: AppColors.mediumBrown, size: 16),
                      label: Text('بدء المراجعة',
                          style: GoogleFonts.cairo(
                              fontSize: 11, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                    ),
                  if (targetType == 'text')
                    TextButton.icon(
                      onPressed: () => _takedown(report),
                      icon: Icon(Icons.remove_circle_outline, color: AppColors.error, size: 16),
                      label: Text('إزالة النص',
                          style:
                              GoogleFonts.cairo(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.bold)),
                    ),
                  TextButton.icon(
                    onPressed: () => _resolve(report),
                    icon: Icon(Icons.check, color: AppColors.copper, size: 16),
                    label: Text('حلّ البلاغ',
                        style:
                            GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
