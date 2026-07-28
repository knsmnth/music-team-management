import 'package:flutter/foundation.dart';
import '../../../song_library/domain/entities/song.dart';

@immutable
class Setlist {
  final String eventId;
  final List<Song> fastSongs;
  final List<Song> slowSongs;

  const Setlist({
    required this.eventId,
    required this.fastSongs,
    required this.slowSongs,
  });

  Setlist copyWith({
    String? eventId,
    List<Song>? fastSongs,
    List<Song>? slowSongs,
  }) {
    return Setlist(
      eventId: eventId ?? this.eventId,
      fastSongs: fastSongs ?? this.fastSongs,
      slowSongs: slowSongs ?? this.slowSongs,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Setlist &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          listEquals(fastSongs, other.fastSongs) &&
          listEquals(slowSongs, other.slowSongs);

  @override
  int get hashCode =>
      eventId.hashCode ^ fastSongs.hashCode ^ slowSongs.hashCode;
}
