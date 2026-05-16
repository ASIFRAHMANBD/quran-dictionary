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
