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
          Navigator.pop(context);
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
            separatorBuilder: (_, _) => const Divider(height: 1),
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
