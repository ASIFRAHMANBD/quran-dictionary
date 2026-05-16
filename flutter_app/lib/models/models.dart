class SurahMeta {
  final int number;
  final String nameAr;
  final String nameEn;
  final String nameTranslation;
  final int versesCount;
  final String revelationPlace;

  SurahMeta({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.nameTranslation,
    required this.versesCount,
    required this.revelationPlace,
  });

  factory SurahMeta.fromJson(Map<String, dynamic> j) => SurahMeta(
        number: j['number'] as int,
        nameAr: j['name_ar'] as String,
        nameEn: j['name_en'] as String,
        nameTranslation: j['name_translation'] as String? ?? '',
        versesCount: j['verses_count'] as int,
        revelationPlace: j['revelation_place'] as String? ?? '',
      );
}

class Word {
  final String text;
  final String? root;
  Word({required this.text, this.root});

  factory Word.fromJson(Map<String, dynamic> j) =>
      Word(text: j['t'] as String, root: j['r'] as String?);
}

class Verse {
  final String key;
  final int ayah;
  final List<Word> words;
  Verse({required this.key, required this.ayah, required this.words});

  factory Verse.fromJson(Map<String, dynamic> j) => Verse(
        key: j['k'] as String,
        ayah: j['a'] as int,
        words: (j['words'] as List<dynamic>)
            .map((w) => Word.fromJson(w as Map<String, dynamic>))
            .toList(),
      );
}

class RootEntry {
  final String root;
  final String buckwalter;
  final String meaning;
  final int freq;
  final List<String> verses;

  RootEntry({
    required this.root,
    required this.buckwalter,
    required this.meaning,
    required this.freq,
    required this.verses,
  });

  factory RootEntry.fromJson(String root, Map<String, dynamic> j) => RootEntry(
        root: root,
        buckwalter: j['b'] as String? ?? '',
        meaning: j['m'] as String? ?? '',
        freq: j['f'] as int? ?? 0,
        verses:
            (j['v'] as List<dynamic>? ?? []).map((e) => e as String).toList(),
      );
}
