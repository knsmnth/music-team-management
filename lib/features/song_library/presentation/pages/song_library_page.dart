import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SongLibraryPage extends StatelessWidget {
  const SongLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock songs list
    final songs = [
      {'id': '1', 'title': 'Amazing Grace', 'artist': 'Chris Tomlin', 'key': 'G'},
      {'id': '2', 'title': '10,000 Reasons', 'artist': 'Matt Redman', 'key': 'C'},
      {'id': '3', 'title': 'What a Beautiful Name', 'artist': 'Hillsong Worship', 'key': 'D'},
      {'id': '4', 'title': 'Goodness of God', 'artist': 'Bethel Music', 'key': 'Ab'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Song Library'),
      ),
      body: ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final song = songs[index];
          return Card(
            child: ListTile(
              title: Text(
                song['title']!,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(song['artist']!),
              trailing: CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                child: Text(
                  song['key']!,
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              onTap: () {
                // Navigate to the song detail view
                context.go('/songs/${song['id']}');
              },
            ),
          );
        },
      ),
    );
  }
}
