import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// غلاف مُولَّد تلقائياً للنص (تدرّج ثابت حسب رقم النص) يظهر أعلى النصوص الطويلة.
class GeneratedCover extends StatelessWidget {
  final int id;
  final String title;
  final String type;
  const GeneratedCover({super.key, required this.id, required this.title, required this.type});

  static const _palettes = <List<Color>>[
    [Color(0xFF3D1F1A), Color(0xFFA8673D)],
    [Color(0xFF1F3D3A), Color(0xFF5FA39B)],
    [Color(0xFF2A1F3D), Color(0xFF8E6FC9)],
    [Color(0xFF3D2A1F), Color(0xFFD08A4E)],
    [Color(0xFF1F2A3D), Color(0xFF5E8FD6)],
    [Color(0xFF3D1F2F), Color(0xFFC96F93)],
  ];

  @override
  Widget build(BuildContext context) {
    final p = _palettes[id.abs() % _palettes.length];
    return Container(
      width: double.infinity,
      height: 150,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment(-1 + (id % 3) * 0.5, -1),
          end: Alignment.bottomRight,
          colors: p,
        ),
      ),
      child: Stack(children: [
        Positioned(left: 0, top: 0, child: Icon(Icons.format_quote, size: 44, color: Colors.white.withValues(alpha: 0.25))),
        Align(
          alignment: Alignment.bottomRight,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(type, style: GoogleFonts.cairo(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiri(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white, height: 1.3)),
          ]),
        ),
      ]),
    );
  }
}
