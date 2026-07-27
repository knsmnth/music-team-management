import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SongDetailPage extends StatelessWidget {
  final String songId;

  const SongDetailPage({
    super.key,
    required this.songId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Song Detail (ID: $songId)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/songs');
            }
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Key: G (Default)',
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Transposer & Chord Sheet Placeholder',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            const Expanded(
              child: SingleChildScrollView(
                child: Text(
                  '[G] Amazing Grace! [C] How sweet the [G] sound\n'
                  'That saved a [D] wretch like me!\n'
                  '[G] I once was lost, but [C] now am [G] found;\n'
                  'Was blind, but [D] now I [G] see.',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 16,
                    height: 1.8,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
