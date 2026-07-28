import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../song_library/data/dummy_song_data.dart';
import '../../../song_library/domain/entities/song.dart';
import '../entities/setlist.dart';

class SetlistNotifier extends FamilyNotifier<Setlist, String> {
  @override
  Setlist build(String arg) {
    return Setlist(
      eventId: arg,
      fastSongs: [
        DummySongData.songList[0], // Way Maker
      ],
      slowSongs: [
        DummySongData.songList[1], // Goodness of God
      ],
    );
  }

  void addFastSong(Song song, {String? youtubeUrl}) {
    final updatedSong = (youtubeUrl != null && youtubeUrl.isNotEmpty)
        ? song.copyWith(youtubeUrl: youtubeUrl)
        : song;
    state = state.copyWith(
      fastSongs: [...state.fastSongs, updatedSong],
    );
  }

  void addSlowSong(Song song, {String? youtubeUrl}) {
    final updatedSong = (youtubeUrl != null && youtubeUrl.isNotEmpty)
        ? song.copyWith(youtubeUrl: youtubeUrl)
        : song;
    state = state.copyWith(
      slowSongs: [...state.slowSongs, updatedSong],
    );
  }

  void removeFastSong(int index) {
    if (index >= 0 && index < state.fastSongs.length) {
      final list = [...state.fastSongs]..removeAt(index);
      state = state.copyWith(fastSongs: list);
    }
  }

  void removeSlowSong(int index) {
    if (index >= 0 && index < state.slowSongs.length) {
      final list = [...state.slowSongs]..removeAt(index);
      state = state.copyWith(slowSongs: list);
    }
  }

  void reorderFastSongs(int oldIndex, int newIndex) {
    var index = newIndex;
    if (oldIndex < index) index -= 1;
    final list = [...state.fastSongs];
    final item = list.removeAt(oldIndex);
    list.insert(index, item);
    state = state.copyWith(fastSongs: list);
  }

  void reorderSlowSongs(int oldIndex, int newIndex) {
    var index = newIndex;
    if (oldIndex < index) index -= 1;
    final list = [...state.slowSongs];
    final item = list.removeAt(oldIndex);
    list.insert(index, item);
    state = state.copyWith(slowSongs: list);
  }
}

final setlistProvider = NotifierProvider.family<SetlistNotifier, Setlist, String>(
  SetlistNotifier.new,
);
