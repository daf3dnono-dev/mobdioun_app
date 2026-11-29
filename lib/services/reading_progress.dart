import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// تقدّم القراءة محلياً على الجهاز: آخر ٦ نصوص مع نسبة القراءة.
class ReadingProgress {
  static const _key = 'reading_progress_v1';

  static Future<List<Map<String, dynamic>>> _all() async {
    final p = await SharedPreferences.getInstance();
    try {
      return (jsonDecode(p.getString(_key) ?? '[]') as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(Map text, double pct) async {
    final list = await _all();
    list.removeWhere((e) => e['id'] == text['id']);
    final author = text['author'];
    list.insert(0, {
      'id': text['id'],
      'title': (text['title'] ?? '').toString(),
      'preview': (text['content'] ?? '').toString().replaceAll('\n', ' ').trim().substring(0, ((text['content'] ?? '').toString().trim().length).clamp(0, 70)),
      'author': author is Map ? (author['full_name'] ?? author['username'] ?? '') : '',
      'pct': pct,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(list.take(6).toList()));
  }

  static Future<double> pctFor(int id) async {
    for (final e in await _all()) {
      if (e['id'] == id) return (e['pct'] as num).toDouble();
    }
    return 0;
  }

  /// أحدث نص لم يُكمل (بين ٥٪ و ٩٥٪)
  static Future<Map<String, dynamic>?> lastUnfinished() async {
    for (final e in await _all()) {
      final pct = (e['pct'] as num).toDouble();
      if (pct >= 0.05 && pct < 0.95) return e;
    }
    return null;
  }
}
