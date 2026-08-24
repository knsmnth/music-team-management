import 'package:flutter/material.dart';
import '../../domain/entities/song.dart';
import '../add_edit_song_screen.dart';

class AddEditSongPage extends StatelessWidget {
  final Song? existingSong;

  const AddEditSongPage({
    super.key,
    this.existingSong,
  });

  @override
  Widget build(BuildContext context) {
    return AddEditSongScreen(
      existingSong: existingSong,
    );
  }
}
