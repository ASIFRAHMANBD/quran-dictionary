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
