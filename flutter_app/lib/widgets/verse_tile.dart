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
          Text(verse.key,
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
