# Flutter Minimal Reader + Concordance — Design

**Date:** 2026-05-16
**Status:** Approved (pending spec review)

## Goal

A simple, fully-offline Android Flutter app that ports the *minimal* slice of the
Quran bil-Quran web app: a surah reader with Arabic + English, plus the core
"Mufharis" concordance — tap any Arabic word to see every verse sharing its root.

Out of scope: tafsir, semantic families, convergence map, graph visualization,
search bar, settings. These belong to later iterations.

## Platform & Constraints

- **Target:** Android only.
- **Network:** none. All data bundled as Flutter assets. Works fully offline.
- **Data is read-only and static.** No DB, no sync, no API.

## Data

Reuse the existing precomputed JSON from `app/data/` (no pipeline changes).
Files copied into the Flutter project's assets:

| File | Size | Purpose |
|------|------|---------|
| `surah_list.json` | 20K | Surah list screen |
| `surahs/{1..114}.json` | 2.9M | Verse text + per-word roots (lazy per surah) |
| `roots_index.json` | 740K | Concordance: root → meaning, Buckwalter, freq, verse keys |
| `verses_text.json` | 1.3M | Full verse text by key (for concordance result list) |
| `translations/en.sahih.json` | 928K | English translation per verse |

Total bundle ≈ 5.9 MB. Acceptable for Android.

### Data shapes (as found in `app/data/`)

- `surah_list.json`: `[{number, name_ar, name_en, name_translation, verses_count, revelation_place}, ...]`
- `surahs/{n}.json`: `[{k:"1:1", a:1, words:[{t:"بِسْمِ", r:"سمو"}, ...]}, ...]` — `r` (root) may be absent on some words.
- `roots_index.json`: `{ "سمو": {b:"smw", m:"<meaning>", f:352, v:["1:1", ...]}, ... }`
- `verses_text.json`: `{ "1:1": "<arabic verse text>", ... }`
- `translations/en.sahih.json`: `{ "1:1": "In the name of Allāh...", ... }`

## Architecture

Approach A (chosen): plain Flutter, JSON from assets, in-memory cache, no DB.

```
Assets (JSON)  ──►  DataRepository  ──►  Screens/Widgets
```

### DataRepository

Single class. Loads + parses + caches in memory.

- `Future<void> init()` — load `surah_list.json`, `roots_index.json`,
  `verses_text.json`, `en.sahih.json` once at app startup.
- `List<SurahMeta> surahs()` — cached list.
- `Future<List<Verse>> surah(int n)` — lazy-load + cache `surahs/{n}.json`.
- `RootEntry? root(String r)` — lookup from cached `roots_index`.
- `String? translation(String verseKey)` — cached.
- `String? verseText(String verseKey)` — cached from `verses_text.json`.
- `List<String> versesForRoot(String r)` — `root(r).verses`.

Eagerly loaded files (~3 MB) sit in memory for the session. Surah files load
on demand. This is simple and well within Android memory limits.

### Models

- `SurahMeta { int number; String nameAr; String nameEn; String nameTranslation; int versesCount; String revelationPlace; }`
- `Verse { String key; int ayah; List<Word> words; }`
- `Word { String text; String? root; }`
- `RootEntry { String root; String buckwalter; String meaning; int freq; List<String> verses; }`

### Screens

1. **SurahListScreen** — scrollable `ListView` of `SurahMeta`. Each row:
   number, Arabic name, English name, verse count. Tap → `ReaderScreen`.
2. **ReaderScreen(surahNumber)** — `AppBar` with surah name. Body: list of
   `VerseTile`. Loads `surah(n)` + per-verse translation.
   - Supports scroll-to-verse when arriving from a concordance jump.
3. **RootSheet** — modal bottom sheet. Header: root (Arabic), Buckwalter,
   frequency, meaning. Body: scrollable list of verses for the root —
   each shows verse key + full Arabic text (`verseText`). Tap a result →
   close sheet, navigate to `ReaderScreen` of that surah, scroll to verse.

### Widgets

- `VerseTile` — verse key + ayah number, Arabic words rendered RTL with each
  word tappable (`GestureDetector`/`InkWell`), English line below in LTR.
  Tapping a word with a root opens `RootSheet`. Words without a root are not
  tappable.

### RTL / Typography

- Arabic rendered with `Directionality(TextDirection.rtl)` and an Arabic-capable
  font (system default acceptable for v1; bundle a Quran/Arabic font only if
  default rendering is poor on test device).
- English rendered LTR below the Arabic.

## Navigation

`Navigator` (Material routes):
`SurahListScreen` → `ReaderScreen` → (bottom sheet) `RootSheet` → `ReaderScreen`
(new route or replace, scrolled to target verse).

## Error Handling

- Asset load failure at `init()` → full-screen error state with retry.
- Missing translation/verseText for a key → render Arabic only, no crash.
- Word with no root → not tappable (no sheet).
- Empty/malformed surah file → reader shows an inline "could not load" message,
  app stays usable.

## Testing

- **Unit:** `DataRepository` parsing — feed sample JSON fixtures, assert models
  (`SurahMeta`, `Verse`/`Word`, `RootEntry`). Cover: word missing `r`,
  missing translation key, root lookup.
- **Widget:** tap an Arabic word in `VerseTile` → `RootSheet` appears with the
  expected root + at least one verse result. Tap a result → navigates to the
  correct surah.

## Project Layout (new Flutter project)

```
flutter_app/
  pubspec.yaml            # assets declared here
  assets/data/...         # copied JSON from app/data/
  lib/
    main.dart
    data/data_repository.dart
    models/models.dart
    screens/surah_list_screen.dart
    screens/reader_screen.dart
    widgets/verse_tile.dart
    widgets/root_sheet.dart
  test/
    data_repository_test.dart
    verse_tile_test.dart
```

Exact app directory name confirmed at planning time.

## Explicitly Deferred (not in this build)

Tafsir, semantic families, furuq/mufradat lexicons, convergence map, root
graph, global search, theming/settings, iOS build.
