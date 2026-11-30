import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../utils/app_colors.dart';
import 'ticket_thread_screen.dart';

class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  List<dynamic> _tickets = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${AppConstants.apiUrl}/me/tickets'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && mounted) {
        setState(() {
          _tickets = jsonDecode(utf8.decode(response.bodyBytes));
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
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
        iconTheme:  IconThemeData(color: AppColors.darkBrown),
        title: Text('تذاكري', style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.darkBrown)),
        centerTitle: true,
      ),
      body: _isLoading
          ?  Center(child: CircularProgressIndicator(color: AppColors.copper))
          : _tickets.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.support_agent, size: 80, color: AppColors.copper.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text('لا توجد تذاكر', style: GoogleFonts.cairo(fontSize: 16, color: AppColors.mediumBrown, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.copper,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _tickets.length,
                    itemBuilder: (context, index) {
                      final t = _tickets[index];
                      final hasResponse = t['admin_response'] != null;
                      
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => TicketThreadScreen(ticketId: t['id'] as int, isAdmin: false)));
                          _load();
                        },
                        child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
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
                                      color: hasResponse ? AppColors.copper : AppColors.darkBeige,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      hasResponse ? 'تم الرد ✓' : 'قيد المعالجة',
                                      style: GoogleFonts.cairo(fontSize: 10, color: AppColors.onAccent, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Text(_formatDate(t['created_at']), style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: Text(
                                  t['title'] ?? '',
                                  style: GoogleFonts.amiri(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.darkBrown),
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                width: double.infinity,
                                child: Text(
                                  t['content'] ?? '',
                                  style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6),
                                  textDirection: TextDirection.rtl,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              if (hasResponse) ...[
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.paperWhite,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.copper.withValues(alpha: 0.3)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Text('رد الإدارة', style: GoogleFonts.cairo(fontSize: 11, color: AppColors.copper, fontWeight: FontWeight.bold)),
                                          const SizedBox(width: 4),
                                           Icon(Icons.support_agent, size: 14, color: AppColors.copper),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        t['admin_response'],
                                        style: GoogleFonts.cairo(fontSize: 13, color: AppColors.darkBrown, height: 1.6),
                                        textDirection: TextDirection.rtl,
                                        textAlign: TextAlign.right,
                                      ),
                                      if (t['responded_at'] != null) ...[
                                        const SizedBox(height: 4),
                                        Text(_formatDate(t['responded_at']), style: GoogleFonts.cairo(fontSize: 10, color: AppColors.copper)),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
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
