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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paperWhite,
      appBar: AppBar(
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.darkBrown),
        title: Text(
          'البلاغات',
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
                    itemBuilder: (context, index) {
                      final r = _reports[index];
                      final reporter = r['reporter'] ?? {};
                      final isPending = r['status'] == 'pending';
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isPending ? AppColors.lightBeige : AppColors.cream,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isPending ? AppColors.error.withValues(alpha: 0.3) : AppColors.darkBeige.withValues(alpha: 0.3)),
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
                                      color: isPending ? AppColors.error : AppColors.copper,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isPending ? 'جديد' : 'مراجَع',
                                      style: GoogleFonts.cairo(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Text(_formatDate(r['created_at']), style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: Text(
                                  _getReasonLabel(r['reason'] ?? ''),
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkBrown,
                                  ),
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.paperWhite,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'ID: ${r['target_id']}',
                                      style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
                                    ),
                                    Text(
                                      r['target_type'] == 'text' ? '📝 نص' : '👤 مستخدم',
                                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (r['details'] != null && r['details'].toString().isNotEmpty) ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    r['details'],
                                    style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown),
                                    textDirection: TextDirection.rtl,
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'بلّغ عنه @${reporter['username'] ?? '...'}',
                                    style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
