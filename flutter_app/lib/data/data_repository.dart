import 'dart:convert';
import '../models/models.dart';

typedef AssetLoader = Future<String> Function(String path);

class DataRepository {
  final AssetLoader _load;
  DataRepository(this._load);

  List<SurahMeta> _surahs = [];
  Map<String, RootEntry> _roots = {};
  Map<String, String> _verseText = {};
  Map<String, String> _translations = {};
  final Map<int, List<Verse>> _surahCache = {};

  Future<void> init() async {
    final surahRaw = jsonDecode(
        await _load('assets/data/surah_list.json')) as List<dynamic>;
    _surahs = surahRaw
        .map((e) => SurahMeta.fromJson(e as Map<String, dynamic>))
        .toList();

    final rootsRaw = jsonDecode(
        await _load('assets/data/roots_index.json')) as Map<String, dynamic>;
    _roots = rootsRaw.map((k, v) =>
        MapEntry(k, RootEntry.fromJson(k, v as Map<String, dynamic>)));

    _verseText = (jsonDecode(await _load('assets/data/verses_text.json'))
            as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v as String));

    _translations = (jsonDecode(
                await _load('assets/data/translations/en.sahih.json'))
            as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, v as String));
  }

  List<SurahMeta> surahs() => _surahs;

  RootEntry? root(String r) => _roots[r];

  String? translation(String verseKey) => _translations[verseKey];

  String? verseText(String verseKey) => _verseText[verseKey];

  List<String> versesForRoot(String r) => _roots[r]?.verses ?? const [];

  Future<List<Verse>> surah(int n) async {
    final cached = _surahCache[n];
    if (cached != null) return cached;
    final raw = jsonDecode(await _load('assets/data/surahs/$n.json'))
        as List<dynamic>;
    final verses = raw
        .map((e) => Verse.fromJson(e as Map<String, dynamic>))
        .toList();
    _surahCache[n] = verses;
    return verses;
  }
}
