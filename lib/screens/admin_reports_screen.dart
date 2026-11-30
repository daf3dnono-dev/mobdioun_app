import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/admin_service.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  List<dynamic> _reports = [];
  bool _isLoading = true;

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

  String _getReasonLabel(String reason) {
    switch (reason) {
      case 'spam': return '📧 رسائل مزعجة';
      case 'harassment': return '😡 تحرش';
      case 'inappropriate': return '🚫 محتوى غير لائق';
      case 'misinformation': return '❌ معلومات مضللة';
      case 'copyright': return '📋 انتهاك حقوق';
      case 'fake_account': return '🎭 حساب وهمي';
      case 'other': return '⚠️ سبب آخر';
      default: return reason;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} د';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} س';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  Future<void> _toggleUserActive(int userId, bool currentlyActive) async {
    final action = currentlyActive ? 'تعطيل' : 'تفعيل';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(currentlyActive ? Icons.block : Icons.check_circle, size: 50, color: currentlyActive ? AppColors.error : AppColors.copper),
              const SizedBox(height: 12),
              Text('تأكيد $action الحساب', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(height: 8),
              Text(
                currentlyActive ? 'لن يستطيع المستخدم تسجيل الدخول' : 'سيتمكن المستخدم من تسجيل الدخول',
                style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: currentlyActive ? AppColors.error : AppColors.darkBrown),
                      child: Text(action, style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final result = await AdminService.toggleUserActive(userId);
      if (mounted) {
        if (result['success']) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['is_active'] ? 'تم تفعيل الحساب' : 'تم تعطيل الحساب',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
              backgroundColor: AppColors.darkBrown,
            ),
          );
          _load();
        }
      }
    }
  }

  Future<void> _deleteUser(int userId, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(Icons.warning, size: 50, color: AppColors.error),
              const SizedBox(height: 12),
              Text('حذف الحساب نهائياً', style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.error)),
              const SizedBox(height: 8),
              Text(
                'سيتم حذف $name وكل نصوصه نهائياً',
                style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      child: Text('حذف', style: GoogleFonts.cairo(color: AppColors.onAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final success = await AdminService.deleteUser(userId);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم الحذف', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)), backgroundColor: AppColors.darkBrown),
        );
        _load();
      }
    }
  }

  Future<void> _ignoreReport(int reportId) async {
    final noteC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('حلّ البلاغ', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('سيصل للمبلّغ إشعار بأن بلاغه رُوجع.', style: GoogleFonts.cairo(fontSize: 12)),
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
    final success = await AdminService.resolveReportWithNote(reportId, noteC.text.trim());
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حلّ البلاغ', style: GoogleFonts.cairo()), backgroundColor: AppColors.darkBrown),
      );
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('البلاغات', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : _reports.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.flag_outlined, size: 80, color: AppColors.copper.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text('لا توجد بلاغات', style: GoogleFonts.cairo(fontSize: 16, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.copper,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _reports.length,
                    itemBuilder: (context, index) => _buildReportCard(_reports[index]),
                  ),
                ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final target = report['target'] ?? {};
    final reporter = report['reporter'] ?? {};
    final isResolved = report['status'] == 'resolved';
    final targetType = report['target_type'];
    
    // معلومات الهدف
    Map<String, dynamic> targetUser = {};
    String? textTitle;
    if (targetType == 'user') {
      targetUser = Map<String, dynamic>.from(target);
    } else {
      targetUser = Map<String, dynamic>.from(target['author'] ?? {});
      textTitle = (targetType == 'comment' || targetType == 'message')
          ? '${target['title'] ?? ''}: ${target['content'] ?? ''}'
          : target['title'];
    }
    
    final targetName = targetUser['full_name'] ?? targetUser['username'] ?? 'محذوف';
    final targetActive = targetUser['is_active'] ?? true;
    final avatarUrl = targetUser['avatar_url'];
    final targetUserId = targetUser['id'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isResolved ? AppColors.cream : AppColors.lightBeige,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isResolved ? AppColors.darkBeige.withValues(alpha: 0.3) : AppColors.error.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isResolved ? AppColors.copper : AppColors.error,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isResolved ? 'مراجَع' : 'جديد',
                    style: GoogleFonts.cairo(fontSize: 10, color: AppColors.onAccent, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(_formatDate(report['created_at']), style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
              ],
            ),
            const SizedBox(height: 12),
            
            // المستخدم المُبلّغ عنه
            if (targetUserId != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.paperWhite,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    if (!targetActive)
                       Icon(Icons.block, color: AppColors.error, size: 16),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(targetName, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkBrown)),
                        Text('@${targetUser['username']}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                        if (!targetActive)
                          Text('🚫 معطّل', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.error, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.darkBeige,
                      backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                      child: avatarUrl == null ?  Icon(Icons.person, color: AppColors.copper) : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            
            // النص المُبلّغ عنه
            if (textTitle != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.paperWhite,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        const Spacer(),
                        Text('📝 النص:', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      textTitle,
                      style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, fontWeight: FontWeight.bold),
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            
            // السبب
            SizedBox(
              width: double.infinity,
              child: Text(
                _getReasonLabel(report['reason'] ?? ''),
                style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
            
            // المُبلّغ
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: Text(
                'بلّغ عنه: ${reporter['full_name'] ?? '@${reporter['username']}' ?? '...'}',
                style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
              ),
            ),
            
            // أزرار الإجراءات
            if (!isResolved && targetUserId != null) ...[
              const SizedBox(height: 12),
               Divider(height: 1, color: AppColors.darkBeige),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton.icon(
                    onPressed: () => _ignoreReport(report['id']),
                    icon:  Icon(Icons.check, color: AppColors.copper, size: 16),
                    label: Text('تجاهل', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                  ),
                  TextButton.icon(
                    onPressed: () => _toggleUserActive(targetUserId, targetActive),
                    icon: Icon(
                      targetActive ? Icons.block : Icons.check_circle_outline,
                      color: targetActive ? AppColors.error : AppColors.copper,
                      size: 16,
                    ),
                    label: Text(
                      targetActive ? 'تعطيل' : 'تفعيل',
                      style: GoogleFonts.cairo(fontSize: 11, color: targetActive ? AppColors.error : AppColors.copper, fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _deleteUser(targetUserId, targetName),
                    icon:  Icon(Icons.delete_outline, color: AppColors.error, size: 16),
                    label: Text('حذف', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.bold)),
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
