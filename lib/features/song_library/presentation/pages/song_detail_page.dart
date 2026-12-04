import 'package:flutter/material.dart';
import '../../../setlists/domain/entities/setlist.dart';
import '../../domain/entities/song.dart';
import '../song_detail_screen.dart';

export '../song_detail_screen.dart'
    show SetlistSongQueueEntry, SongDetailRouteArgs;

class SongDetailPage extends StatelessWidget {
  final String songId;
  final Song? initialSong;
  final String? setlistTransposeScopeKey;
  final String? setlistTitle;
  final Future<void> Function(int newOffset)? onTransposeChanged;
  final List<SetlistSongQueueEntry>? setlistQueue;
  final int initialQueueIndex;
  final String? pickerCategoryName;
  final void Function(Song songWithKey)? onAddToSetlistCategory;
  final List<SetlistVideoAttachment>? setlistVideoAttachments;

  const SongDetailPage({
    super.key,
    required this.songId,
    this.initialSong,
    this.setlistTransposeScopeKey,
    this.setlistTitle,
    this.onTransposeChanged,
    this.setlistQueue,
    this.initialQueueIndex = 0,
    this.pickerCategoryName,
    this.onAddToSetlistCategory,
    this.setlistVideoAttachments,
  });

  @override
  Widget build(BuildContext context) {
    return SongDetailScreen(
      songId: songId,
      initialSong: initialSong,
      setlistTransposeScopeKey: setlistTransposeScopeKey,
      setlistTitle: setlistTitle,
      onTransposeChanged: onTransposeChanged,
      setlistQueue: setlistQueue,
      initialQueueIndex: initialQueueIndex,
      pickerCategoryName: pickerCategoryName,
      onAddToSetlistCategory: onAddToSetlistCategory,
      setlistVideoAttachments: setlistVideoAttachments,
    );
  }
}
