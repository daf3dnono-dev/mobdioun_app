import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// "انضم في نوفمبر 2026" or null when the date is missing/invalid.
String? joinDateLabel(dynamic createdAt) {
  if (createdAt == null) return null;
  final d = DateTime.tryParse(createdAt.toString());
  if (d == null) return null;
  final l = d.toLocal();
  return 'انضم في ${_months[l.month - 1]} ${l.year}';
}

class JoinDateRow extends StatelessWidget {
  final dynamic createdAt;
  const JoinDateRow({super.key, required this.createdAt});

  @override
  Widget build(BuildContext context) {
    final label = joinDateLabel(createdAt);
    if (label == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.mediumBrown)),
          const SizedBox(width: 4),
          const Icon(Icons.calendar_month_outlined, size: 14, color: AppColors.copper),
        ],
      ),
    );
  }
}
