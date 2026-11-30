import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import 'ticket_thread_screen.dart';
import '../services/admin_service.dart';

class AdminSuggestionsScreen extends StatefulWidget {
  const AdminSuggestionsScreen({super.key});

  @override
  State<AdminSuggestionsScreen> createState() => _AdminSuggestionsScreenState();
}

class _AdminSuggestionsScreenState extends State<AdminSuggestionsScreen> {
  List<dynamic> _suggestions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final list = await AdminService.getSuggestions();
    if (mounted) {
      setState(() {
        _suggestions = list;
        _isLoading = false;
      });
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

  Future<void> _showResponseDialog(Map<String, dynamic> suggestion) async {
    final controller = TextEditingController(text: suggestion['admin_response'] ?? '');
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('الرد على التذكرة', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                textDirection: TextDirection.rtl,
                maxLines: 6,
                style: GoogleFonts.cairo(color: AppColors.darkBrown),
                decoration: InputDecoration(
                  hintText: 'اكتب الرد هنا...',
                  hintStyle: GoogleFonts.cairo(color: AppColors.copper.withValues(alpha: 0.6)),
                  filled: true,
                  fillColor: AppColors.cream,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء', style: GoogleFonts.cairo(color: AppColors.darkBrown)))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final text = controller.text.trim();
                        if (text.isEmpty) return;
                        Navigator.pop(context);
                        final success = await AdminService.respondToSuggestion(suggestion['id'], text);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(success ? 'تم إرسال الرد ✓' : 'حدث خطأ', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                              backgroundColor: success ? AppColors.darkBrown : AppColors.error,
                            ),
                          );
                          if (success) _load();
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.darkBrown, foregroundColor: AppColors.lightBeige),
                      child: Text('إرسال', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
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
        backgroundColor: AppColors.paperWhite,
        elevation: 0,
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('المقترحات والدعم', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : _suggestions.isEmpty
              ? Center(child: Text('لا توجد تذاكر', style: GoogleFonts.cairo(fontSize: 16, color: AppColors.mediumBrown)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.copper,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _suggestions.length,
                    itemBuilder: (context, index) {
                      final s = _suggestions[index];
                      final user = s['user'] ?? {};
                      final hasResponse = s['admin_response'] != null;
                      
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => TicketThreadScreen(ticketId: s['id'] as int, isAdmin: true)));
                          _load();
                        },
                        child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: hasResponse ? AppColors.cream : AppColors.lightBeige,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.darkBeige.withValues(alpha: 0.3)),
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
                                      color: hasResponse ? AppColors.copper : AppColors.error,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      hasResponse ? 'تم الرد ✓' : 'جديد',
                                      style: GoogleFonts.cairo(fontSize: 10, color: AppColors.onAccent, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Text(_formatDate(s['created_at']), style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: Text(
                                  s['title'] ?? '',
                                  style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                width: double.infinity,
                                child: Text(
                                  s['content'] ?? '',
                                  style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6),
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text('من: @${user['username'] ?? '...'}', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.mediumBrown)),
                              const SizedBox(height: 8),
                              if (hasResponse) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.paperWhite,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('ردك:', style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Text(
                                        s['admin_response'],
                                        style: GoogleFonts.cairo(fontSize: 12, color: AppColors.darkBrown, height: 1.5),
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
                                child: ElevatedButton.icon(
                                  onPressed: () => _showResponseDialog(s),
                                  icon: const Icon(Icons.reply, size: 16),
                                  label: Text(hasResponse ? 'تعديل الرد' : 'الرد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.darkBrown,
                                    foregroundColor: AppColors.lightBeige,
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ));
                    },
                  ),
                ),
    );
  }
}
