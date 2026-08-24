import 'package:flutter/material.dart';
import '../../domain/entities/song.dart';
import '../song_detail_screen.dart';

class SongDetailPage extends StatelessWidget {
  final String songId;
  final Song? initialSong;

  const SongDetailPage({
    super.key,
    required this.songId,
    this.initialSong,
  });

  @override
  Widget build(BuildContext context) {
    return SongDetailScreen(
      songId: songId,
      initialSong: initialSong,
    );
  }
}
