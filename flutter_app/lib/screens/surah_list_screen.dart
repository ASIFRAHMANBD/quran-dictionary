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
        separatorBuilder: (_, _) => const Divider(height: 1),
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
