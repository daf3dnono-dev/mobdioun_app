import 'package:shared_preferences/shared_preferences.dart';

/// كلمات يخفي العضو النصوص التي تحتويها من فيده (محلياً على جهازه).
class MutedWords {
  static const _key = 'muted_words_v1';
  static List<String> _cache = [];
  static bool _loaded = false;

  static Future<List<String>> list() async {
    final p = await SharedPreferences.getInstance();
    _cache = p.getStringList(_key) ?? [];
    _loaded = true;
    return List.of(_cache);
  }

  static Future<void> add(String w) async {
    w = w.trim();
    if (w.isEmpty) return;
    final l = await list();
    if (!l.contains(w) && l.length < 50) l.add(w);
    await (await SharedPreferences.getInstance()).setStringList(_key, l);
    _cache = l;
  }

  static Future<void> remove(String w) async {
    final l = await list();
    l.remove(w);
    await (await SharedPreferences.getInstance()).setStringList(_key, l);
    _cache = l;
  }

  /// يحذف النصوص التي تحتوي أي كلمة مكتومة (في العنوان أو المحتوى)
  static Future<List<dynamic>> filter(List<dynamic> texts) async {
    if (!_loaded) await list();
    if (_cache.isEmpty) return texts;
    final words = _cache.map((w) => w.toLowerCase()).toList();
    return texts.where((t) {
      final s = '${t['title'] ?? ''} ${t['content'] ?? ''}'.toLowerCase();
      return !words.any(s.contains);
    }).toList();
  }
}
