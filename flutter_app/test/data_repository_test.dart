import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/data/data_repository.dart';

void main() {
  final fixtures = <String, String>{
    'assets/data/surah_list.json':
        '[{"number":1,"name_ar":"الفاتحة","name_en":"Al-Fatihah",'
            '"name_translation":"The Opener","verses_count":7,'
            '"revelation_place":"makkah"}]',
    'assets/data/roots_index.json':
        '{"سمو":{"b":"smw","m":"name root","f":2,"v":["1:1","2:19"]}}',
    'assets/data/verses_text.json':
        '{"1:1":"بسم الله","2:19":"او كصيب"}',
    'assets/data/translations/en.sahih.json':
        '{"1:1":"In the name of Allah","1:2":"All praise"}',
    'assets/data/surahs/1.json':
        '[{"k":"1:1","a":1,"words":[{"t":"بِسْمِ","r":"سمو"},'
            '{"t":"إِيَّاكَ"}]}]',
  };

  Future<String> loader(String path) async {
    final v = fixtures[path];
    if (v == null) throw Exception('missing asset: $path');
    return v;
  }

  test('init loads eager files; lookups work', () async {
    final repo = DataRepository(loader);
    await repo.init();

    expect(repo.surahs().length, 1);
    expect(repo.surahs().first.nameEn, 'Al-Fatihah');

    expect(repo.root('سمو')!.buckwalter, 'smw');
    expect(repo.root('سمو')!.verses, ['1:1', '2:19']);
    expect(repo.root('غير_موجود'), isNull);

    expect(repo.translation('1:1'), 'In the name of Allah');
    expect(repo.translation('9:9'), isNull);

    expect(repo.verseText('2:19'), 'او كصيب');
    expect(repo.versesForRoot('سمو'), ['1:1', '2:19']);
  });

  test('surah(n) lazy-loads and caches; word root may be null', () async {
    final repo = DataRepository(loader);
    await repo.init();

    final verses = await repo.surah(1);
    expect(verses.length, 1);
    expect(verses.first.words[0].root, 'سمو');
    expect(verses.first.words[1].root, isNull);

    final again = await repo.surah(1);
    expect(again, same(verses));
  });
}
