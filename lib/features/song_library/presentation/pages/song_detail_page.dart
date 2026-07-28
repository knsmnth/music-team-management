import 'package:flutter/material.dart';
import '../song_detail_screen.dart';

class SongDetailPage extends StatelessWidget {
  final String songId;

  const SongDetailPage({
    super.key,
    required this.songId,
  });

  @override
  Widget build(BuildContext context) {
    return SongDetailScreen(songId: songId);
  }
}
