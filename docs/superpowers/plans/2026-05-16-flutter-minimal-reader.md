# Flutter Minimal Reader + Concordance Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A fully-offline Android Flutter app: surah reader (Arabic + English) with tap-a-word concordance showing every verse sharing that root.

**Architecture:** Plain Flutter, no DB. JSON copied from `app/data/` into Flutter assets. A `DataRepository` loads/parses/caches JSON in memory; parsing is pure (injected asset loader) so unit tests need no asset bundle. Three screens: surah list → reader → concordance bottom sheet.

**Tech Stack:** Flutter 3.41.6 (stable), Dart, `flutter_test` (built-in). No third-party packages.

---

## Project Layout

```
flutter_app/
  pubspec.yaml
  assets/data/
    surah_list.json
    roots_index.json
    verses_text.json
    translations/en.sahih.json
    surahs/1.json .. 114.json
  lib/
    main.dart
    data/data_repository.dart
    models/models.dart
    screens/surah_list_screen.dart
    screens/reader_screen.dart
    widgets/verse_tile.dart
    widgets/root_sheet.dart
  test/
    models_test.dart
    data_repository_test.dart
    verse_tile_test.dart
```

Source data lives at repo root `app/data/`. The Flutter project is the new
top-level `flutter_app/` directory in the same repo.

---

### Task 1: Scaffold Flutter project and bundle assets

**Files:**
- Create: `flutter_app/` (via `flutter create`)
- Modify: `flutter_app/pubspec.yaml`
- Copy: `app/data/*` → `flutter_app/assets/data/`

- [ ] **Step 1: Create the project**

Run from repo root (`/Users/asif/Documents/project/Practics/quran-bil-quran`):

```bash
flutter create --org com.quranbilquran --platforms android flutter_app
```

Expected: project created, no errors.

- [ ] **Step 2: Copy data assets**

```bash
mkdir -p flutter_app/assets/data/translations
cp app/data/surah_list.json flutter_app/assets/data/
cp app/data/roots_index.json flutter_app/assets/data/
cp app/data/verses_text.json flutter_app/assets/data/
cp app/data/translations/en.sahih.json flutter_app/assets/data/translations/
cp -R app/data/surahs flutter_app/assets/data/surahs
```

- [ ] **Step 3: Declare assets in pubspec.yaml**

In `flutter_app/pubspec.yaml`, under the `flutter:` section, replace the
default `# assets:` block with:

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/data/surah_list.json
    - assets/data/roots_index.json
    - assets/data/verses_text.json
    - assets/data/translations/en.sahih.json
    - assets/data/surahs/
```

(A directory entry ending in `/` bundles every file in it — all 114 surah files.)

- [ ] **Step 4: Verify it builds**

Run: `cd flutter_app && flutter pub get && flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add flutter_app
git commit -m "feat: scaffold Flutter app with bundled Quran data assets"
```

---

### Task 2: Data models with JSON parsing

**Files:**
- Create: `flutter_app/lib/models/models.dart`
- Test: `flutter_app/test/models_test.dart`

- [ ] **Step 1: Write the failing test**

`flutter_app/test/models_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/models/models.dart';

void main() {
  test('SurahMeta.fromJson parses fields', () {
    final m = SurahMeta.fromJson({
      'number': 1,
      'name_ar': 'الفاتحة',
      'name_en': 'Al-Fatihah',
      'name_translation': 'The Opener',
      'verses_count': 7,
      'revelation_place': 'makkah',
    });
    expect(m.number, 1);
    expect(m.nameAr, 'الفاتحة');
    expect(m.nameEn, 'Al-Fatihah');
    expect(m.nameTranslation, 'The Opener');
    expect(m.versesCount, 7);
    expect(m.revelationPlace, 'makkah');
  });

  test('Verse.fromJson parses words; word root may be null', () {
    final v = Verse.fromJson({
      'k': '1:5',
      'a': 5,
      'words': [
        {'t': 'بِسْمِ', 'r': 'سمو'},
        {'t': 'إِيَّاكَ'},
      ],
    });
    expect(v.key, '1:5');
    expect(v.ayah, 5);
    expect(v.words.length, 2);
    expect(v.words[0].text, 'بِسْمِ');
    expect(v.words[0].root, 'سمو');
    expect(v.words[1].text, 'إِيَّاكَ');
    expect(v.words[1].root, isNull);
  });

  test('RootEntry.fromJson parses index entry', () {
    final r = RootEntry.fromJson('سمو', {
      'b': 'smw',
      'm': 'The root relates to ism (name).',
      'f': 352,
      'v': ['1:1', '2:19'],
    });
    expect(r.root, 'سمو');
    expect(r.buckwalter, 'smw');
    expect(r.meaning, 'The root relates to ism (name).');
    expect(r.freq, 352);
    expect(r.verses, ['1:1', '2:19']);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd flutter_app && flutter test test/models_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:flutter_app/models/models.dart'`.

- [ ] **Step 3: Write minimal implementation**

`flutter_app/lib/models/models.dart`:

```dart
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd flutter_app && flutter test test/models_test.dart`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add flutter_app/lib/models/models.dart flutter_app/test/models_test.dart
git commit -m "feat: add data models with JSON parsing"
```

---

### Task 3: DataRepository

**Files:**
- Create: `flutter_app/lib/data/data_repository.dart`
- Test: `flutter_app/test/data_repository_test.dart`

Design: the repository takes an injected `AssetLoader`
(`typedef AssetLoader = Future<String> Function(String path)`). In the app
this is `rootBundle.loadString`. In tests it returns fixture strings. This
keeps parsing pure and testable without an asset bundle.

- [ ] **Step 1: Write the failing test**

`flutter_app/test/data_repository_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/data/data_repository.dart';

void main() {
  // Fixture JSON keyed by asset path.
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

    // Second call returns cached value (loader would still succeed,
    // but result must be identical instance list contents).
    final again = await repo.surah(1);
    expect(again, same(verses));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd flutter_app && flutter test test/data_repository_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:flutter_app/data/data_repository.dart'`.

- [ ] **Step 3: Write minimal implementation**

`flutter_app/lib/data/data_repository.dart`:

```dart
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd flutter_app && flutter test test/data_repository_test.dart`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add flutter_app/lib/data/data_repository.dart flutter_app/test/data_repository_test.dart
git commit -m "feat: add DataRepository with injected asset loader"
```

---

### Task 4: VerseTile widget + tap-word callback

**Files:**
- Create: `flutter_app/lib/widgets/verse_tile.dart`
- Test: `flutter_app/test/verse_tile_test.dart`

`VerseTile` renders one verse: Arabic words RTL (each word with a root is
tappable), then the English line LTR. It does not know about repositories or
sheets — it takes data + an `onWordTap(root)` callback. This keeps it isolated.

- [ ] **Step 1: Write the failing test**

`flutter_app/test/verse_tile_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/models/models.dart';
import 'package:flutter_app/widgets/verse_tile.dart';

void main() {
  testWidgets('renders arabic + english; tapping rooted word fires callback',
      (tester) async {
    String? tapped;
    final verse = Verse(key: '1:1', ayah: 1, words: [
      Word(text: 'بِسْمِ', root: 'سمو'),
      Word(text: 'إِيَّاكَ'),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VerseTile(
          verse: verse,
          english: 'In the name of Allah',
          onWordTap: (root) => tapped = root,
        ),
      ),
    ));

    expect(find.text('بِسْمِ'), findsOneWidget);
    expect(find.text('إِيَّاكَ'), findsOneWidget);
    expect(find.text('In the name of Allah'), findsOneWidget);

    await tester.tap(find.text('بِسْمِ'));
    expect(tapped, 'سمو');

    // Word without a root: tapping does not change `tapped`.
    tapped = null;
    await tester.tap(find.text('إِيَّاكَ'));
    expect(tapped, isNull);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd flutter_app && flutter test test/verse_tile_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:flutter_app/widgets/verse_tile.dart'`.

- [ ] **Step 3: Write minimal implementation**

`flutter_app/lib/widgets/verse_tile.dart`:

```dart
import 'package:flutter/material.dart';
import '../models/models.dart';

class VerseTile extends StatelessWidget {
  final Verse verse;
  final String? english;
  final void Function(String root) onWordTap;

  const VerseTile({
    super.key,
    required this.verse,
    required this.english,
    required this.onWordTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${verse.key}',
              style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: verse.words.map((w) {
                final r = w.root;
                final text = Text(
                  w.text,
                  style: const TextStyle(fontSize: 24, height: 1.8),
                );
                if (r == null) return text;
                return InkWell(onTap: () => onWordTap(r), child: text);
              }).toList(),
            ),
          ),
          if (english != null && english!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(english!,
                style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd flutter_app && flutter test test/verse_tile_test.dart`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add flutter_app/lib/widgets/verse_tile.dart flutter_app/test/verse_tile_test.dart
git commit -m "feat: add VerseTile widget with tap-word callback"
```

---

### Task 5: RootSheet (concordance bottom sheet)

**Files:**
- Create: `flutter_app/lib/widgets/root_sheet.dart`
- Test: extend `flutter_app/test/verse_tile_test.dart` is NOT used; add a focused widget test in a new file `flutter_app/test/root_sheet_test.dart`

`RootSheet` shows a `RootEntry` header (root, Buckwalter, freq, meaning) and a
scrollable list of its verses (verse key + full Arabic text supplied by the
caller via a `verseText` lookup function). Tapping a result calls
`onSelectVerse(verseKey)`. It owns no navigation or repository — caller wires
those.

- [ ] **Step 1: Write the failing test**

`flutter_app/test/root_sheet_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/models/models.dart';
import 'package:flutter_app/widgets/root_sheet.dart';

void main() {
  testWidgets('shows header + verses; tap result fires onSelectVerse',
      (tester) async {
    String? picked;
    final entry = RootEntry(
      root: 'سمو',
      buckwalter: 'smw',
      meaning: 'name root',
      freq: 2,
      verses: ['1:1', '2:19'],
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RootSheet(
          entry: entry,
          verseText: (k) => k == '1:1' ? 'بسم الله' : 'او كصيب',
          onSelectVerse: (k) => picked = k,
        ),
      ),
    ));

    expect(find.text('سمو'), findsOneWidget);
    expect(find.textContaining('smw'), findsOneWidget);
    expect(find.text('name root'), findsOneWidget);
    expect(find.text('بسم الله'), findsOneWidget);

    await tester.tap(find.text('او كصيب'));
    expect(picked, '2:19');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd flutter_app && flutter test test/root_sheet_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:flutter_app/widgets/root_sheet.dart'`.

- [ ] **Step 3: Write minimal implementation**

`flutter_app/lib/widgets/root_sheet.dart`:

```dart
import 'package:flutter/material.dart';
import '../models/models.dart';

class RootSheet extends StatelessWidget {
  final RootEntry entry;
  final String? Function(String verseKey) verseText;
  final void Function(String verseKey) onSelectVerse;

  const RootSheet({
    super.key,
    required this.entry,
    required this.verseText,
    required this.onSelectVerse,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.root,
                    style: theme.textTheme.headlineSmall,
                    textDirection: TextDirection.rtl),
                Text('${entry.buckwalter} · ${entry.freq} occurrences',
                    style: theme.textTheme.labelMedium),
                const SizedBox(height: 8),
                Text(entry.meaning, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: entry.verses.length,
              itemBuilder: (context, i) {
                final vk = entry.verses[i];
                return ListTile(
                  dense: true,
                  leading: Text(vk, style: theme.textTheme.labelSmall),
                  title: Text(
                    verseText(vk) ?? vk,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 18),
                  ),
                  onTap: () => onSelectVerse(vk),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd flutter_app && flutter test test/root_sheet_test.dart`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add flutter_app/lib/widgets/root_sheet.dart flutter_app/test/root_sheet_test.dart
git commit -m "feat: add RootSheet concordance bottom sheet"
```

---

### Task 6: ReaderScreen

**Files:**
- Create: `flutter_app/lib/screens/reader_screen.dart`
- Test: `flutter_app/test/reader_screen_test.dart`

`ReaderScreen` takes a `DataRepository`, a surah number, and an optional
`scrollToVerseKey`. It loads the surah, renders `VerseTile`s, and on word tap
shows `RootSheet` in a modal bottom sheet. Selecting a concordance result
pushes a new `ReaderScreen` for the target surah scrolled to that verse.

The test uses a `DataRepository` built with a fixture loader (same pattern as
Task 3) so no asset bundle is needed.

- [ ] **Step 1: Write the failing test**

`flutter_app/test/reader_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/data/data_repository.dart';
import 'package:flutter_app/screens/reader_screen.dart';

void main() {
  final fixtures = <String, String>{
    'assets/data/surah_list.json':
        '[{"number":1,"name_ar":"الفاتحة","name_en":"Al-Fatihah",'
            '"name_translation":"The Opener","verses_count":1,'
            '"revelation_place":"makkah"}]',
    'assets/data/roots_index.json':
        '{"سمو":{"b":"smw","m":"name root","f":1,"v":["1:1"]}}',
    'assets/data/verses_text.json': '{"1:1":"بِسْمِ"}',
    'assets/data/translations/en.sahih.json':
        '{"1:1":"In the name of Allah"}',
    'assets/data/surahs/1.json':
        '[{"k":"1:1","a":1,"words":[{"t":"بِسْمِ","r":"سمو"}]}]',
  };
  Future<String> loader(String p) async => fixtures[p]!;

  testWidgets('renders verses; tapping word opens RootSheet', (tester) async {
    final repo = DataRepository(loader);
    await repo.init();

    await tester.pumpWidget(MaterialApp(
      home: ReaderScreen(repo: repo, surahNumber: 1),
    ));
    await tester.pumpAndSettle();

    expect(find.text('بِسْمِ'), findsWidgets);
    expect(find.text('In the name of Allah'), findsOneWidget);

    await tester.tap(find.text('بِسْمِ').first);
    await tester.pumpAndSettle();

    // RootSheet header visible.
    expect(find.text('name root'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd flutter_app && flutter test test/reader_screen_test.dart`
Expected: FAIL — `Target of URI doesn't exist: '.../reader_screen.dart'`.

- [ ] **Step 3: Write minimal implementation**

`flutter_app/lib/screens/reader_screen.dart`:

```dart
import 'package:flutter/material.dart';
import '../data/data_repository.dart';
import '../models/models.dart';
import '../widgets/verse_tile.dart';
import '../widgets/root_sheet.dart';

class ReaderScreen extends StatefulWidget {
  final DataRepository repo;
  final int surahNumber;
  final String? scrollToVerseKey;

  const ReaderScreen({
    super.key,
    required this.repo,
    required this.surahNumber,
    this.scrollToVerseKey,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late Future<List<Verse>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.surah(widget.surahNumber);
  }

  SurahMeta get _meta => widget.repo.surahs().firstWhere(
        (s) => s.number == widget.surahNumber,
        orElse: () => SurahMeta(
          number: widget.surahNumber,
          nameAr: '',
          nameEn: 'Surah ${widget.surahNumber}',
          nameTranslation: '',
          versesCount: 0,
          revelationPlace: '',
        ),
      );

  void _showRoot(String root) {
    final entry = widget.repo.root(root);
    if (entry == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => RootSheet(
        entry: entry,
        verseText: widget.repo.verseText,
        onSelectVerse: (vk) {
          Navigator.pop(context); // close sheet
          final surah = int.parse(vk.split(':')[0]);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ReaderScreen(
                repo: widget.repo,
                surahNumber: surah,
                scrollToVerseKey: vk,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    return Scaffold(
      appBar: AppBar(title: Text('${meta.nameEn} · ${meta.nameAr}')),
      body: FutureBuilder<List<Verse>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return const Center(child: Text('Could not load this surah.'));
          }
          final verses = snap.data!;
          return ListView.separated(
            itemCount: verses.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final v = verses[i];
              return VerseTile(
                verse: v,
                english: widget.repo.translation(v.key),
                onWordTap: _showRoot,
              );
            },
          );
        },
      ),
    );
  }
}
```

(Note: `scrollToVerseKey` is accepted and threaded through navigation; actual
auto-scroll positioning is intentionally minimal for v1 — the target surah
opens at top. Auto-scroll-to-verse is deferred to a follow-up.)

- [ ] **Step 4: Run test to verify it passes**

Run: `cd flutter_app && flutter test test/reader_screen_test.dart`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add flutter_app/lib/screens/reader_screen.dart flutter_app/test/reader_screen_test.dart
git commit -m "feat: add ReaderScreen with concordance sheet wiring"
```

---

### Task 7: SurahListScreen

**Files:**
- Create: `flutter_app/lib/screens/surah_list_screen.dart`
- Test: `flutter_app/test/surah_list_screen_test.dart`

- [ ] **Step 1: Write the failing test**

`flutter_app/test/surah_list_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/data/data_repository.dart';
import 'package:flutter_app/screens/surah_list_screen.dart';

void main() {
  final fixtures = <String, String>{
    'assets/data/surah_list.json':
        '[{"number":1,"name_ar":"الفاتحة","name_en":"Al-Fatihah",'
            '"name_translation":"The Opener","verses_count":7,'
            '"revelation_place":"makkah"}]',
    'assets/data/roots_index.json': '{}',
    'assets/data/verses_text.json': '{}',
    'assets/data/translations/en.sahih.json': '{}',
  };
  Future<String> loader(String p) async => fixtures[p]!;

  testWidgets('lists surahs', (tester) async {
    final repo = DataRepository(loader);
    await repo.init();

    await tester.pumpWidget(MaterialApp(
      home: SurahListScreen(repo: repo),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Al-Fatihah'), findsOneWidget);
    expect(find.text('الفاتحة'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd flutter_app && flutter test test/surah_list_screen_test.dart`
Expected: FAIL — `Target of URI doesn't exist: '.../surah_list_screen.dart'`.

- [ ] **Step 3: Write minimal implementation**

`flutter_app/lib/screens/surah_list_screen.dart`:

```dart
import 'package:flutter/material.dart';
import '../data/data_repository.dart';
import 'reader_screen.dart';

class SurahListScreen extends StatelessWidget {
  final DataRepository repo;
  const SurahListScreen({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    final surahs = repo.surahs();
    return Scaffold(
      appBar: AppBar(title: const Text('Quran bil-Quran')),
      body: ListView.separated(
        itemCount: surahs.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final s = surahs[i];
          return ListTile(
            leading: CircleAvatar(child: Text('${s.number}')),
            title: Text(s.nameEn),
            subtitle: Text('${s.nameTranslation} · ${s.versesCount} verses'),
            trailing: Text(s.nameAr,
                style: const TextStyle(fontSize: 20),
                textDirection: TextDirection.rtl),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    ReaderScreen(repo: repo, surahNumber: s.number),
              ),
            ),
          );
        },
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd flutter_app && flutter test test/surah_list_screen_test.dart`
Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add flutter_app/lib/screens/surah_list_screen.dart flutter_app/test/surah_list_screen_test.dart
git commit -m "feat: add SurahListScreen"
```

---

### Task 8: App entrypoint with init + error state

**Files:**
- Modify: `flutter_app/lib/main.dart` (replace generated content)
- Test: `flutter_app/test/app_test.dart`

`main.dart` builds the real `DataRepository` with `rootBundle.loadString`,
runs `init()`, shows a loading spinner while initializing, an error screen on
failure, and `SurahListScreen` on success.

- [ ] **Step 1: Write the failing test**

`flutter_app/test/app_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/main.dart';
import 'package:flutter_app/data/data_repository.dart';

void main() {
  final fixtures = <String, String>{
    'assets/data/surah_list.json':
        '[{"number":1,"name_ar":"الفاتحة","name_en":"Al-Fatihah",'
            '"name_translation":"The Opener","verses_count":7,'
            '"revelation_place":"makkah"}]',
    'assets/data/roots_index.json': '{}',
    'assets/data/verses_text.json': '{}',
    'assets/data/translations/en.sahih.json': '{}',
  };

  testWidgets('shows surah list after successful init', (tester) async {
    final repo = DataRepository((p) async => fixtures[p]!);
    await tester.pumpWidget(QuranApp(repo: repo));
    await tester.pumpAndSettle();
    expect(find.text('Al-Fatihah'), findsOneWidget);
  });

  testWidgets('shows error screen when init fails', (tester) async {
    final repo = DataRepository((p) async => throw Exception('boom'));
    await tester.pumpWidget(QuranApp(repo: repo));
    await tester.pumpAndSettle();
    expect(find.textContaining('Failed to load'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd flutter_app && flutter test test/app_test.dart`
Expected: FAIL — `QuranApp` undefined / URI issues.

- [ ] **Step 3: Write minimal implementation**

Replace `flutter_app/lib/main.dart` entirely with:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'data/data_repository.dart';
import 'screens/surah_list_screen.dart';

void main() {
  runApp(QuranApp(repo: DataRepository(rootBundle.loadString)));
}

class QuranApp extends StatelessWidget {
  final DataRepository repo;
  const QuranApp({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quran bil-Quran',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: _Boot(repo: repo),
    );
  }
}

class _Boot extends StatefulWidget {
  final DataRepository repo;
  const _Boot({required this.repo});
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  late Future<void> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.init();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 12),
                    const Text('Failed to load Quran data.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(
                          () => _future = widget.repo.init()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return SurahListScreen(repo: widget.repo);
      },
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `cd flutter_app && flutter test test/app_test.dart`
Expected: All tests PASS.

- [ ] **Step 5: Full check + commit**

```bash
cd flutter_app && flutter analyze && flutter test
```
Expected: `No issues found!` and all tests pass.

```bash
git add flutter_app/lib/main.dart flutter_app/test/app_test.dart
git commit -m "feat: wire app entrypoint with init + error/retry state"
```

---

### Task 9: Manual device smoke check

**Files:** none (verification only)

- [ ] **Step 1: Run on Android**

```bash
cd flutter_app && flutter run -d android
```

(Requires an Android emulator running or a device attached. If none is
available, run `flutter build apk --debug` instead and confirm it builds.)

- [ ] **Step 2: Verify the three flows by hand**

1. App opens → surah list shows 114 surahs.
2. Tap Al-Fatihah → reader shows 7 verses, Arabic RTL + English below.
3. Tap an Arabic word (e.g. ٱلرَّحْمَـٰنِ) → bottom sheet shows root رحم,
   Buckwalter, meaning, and a long verse list. Tap a result → reader opens
   for that surah.

Expected: all three work, no crash, Arabic renders correctly.

- [ ] **Step 3: Commit any device-specific fixes**

If a font or rendering fix was needed, commit it:

```bash
git add -A
git commit -m "fix: device rendering adjustments"
```

(If no changes were needed, skip this commit.)

---

## Self-Review Notes

- **Spec coverage:** surah list (Task 7), reader Arabic+English (Tasks 4,6),
  concordance tap-word→root→verses (Tasks 4,5,6), bundled offline data
  (Task 1), DataRepository API (Task 3), models (Task 2), error handling
  (Task 6 surah load fail, Task 8 init fail + retry), tests
  unit+widget (every task). Auto-scroll-to-verse from the spec is explicitly
  deferred and noted in Task 6 — the navigation jump itself is implemented.
- **Placeholder scan:** none — every code/test step has full content.
- **Type consistency:** `DataRepository` API (`surahs()`, `surah(n)`,
  `root()`, `translation()`, `verseText()`, `versesForRoot()`) defined in
  Task 3 and used unchanged in Tasks 6–8. Models from Task 2 used unchanged.
  `AssetLoader` typedef consistent across Tasks 3,6,7,8.
```
