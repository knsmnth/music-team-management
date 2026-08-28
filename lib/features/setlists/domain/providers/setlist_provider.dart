import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../song_library/domain/entities/song.dart';
import '../../data/repositories/setlist_repository_impl.dart';
import '../entities/setlist.dart';

class SetlistNotifier extends FamilyNotifier<Setlist, String> {
  @override
  Setlist build(String arg) {
    // Try to preload existing setlist if available from repository
    Future.microtask(() async {
      if (arg.isNotEmpty) {
        final existing = await ref.read(setlistRepositoryProvider).getSetlistByEventId(arg) ??
            await ref.read(setlistRepositoryProvider).getSetlistById(arg);
        if (existing != null) {
          state = existing;
        }
      }
    });

    return Setlist.initial(eventId: arg);
  }

  void loadSetlist(Setlist setlist) {
    state = setlist;
  }

  void updateTitle(String title) {
    state = state.copyWith(title: title);
  }

  void updateEvent(String eventId, String eventTitle, DateTime? eventDate) {
    state = state.copyWith(
      eventId: eventId,
      eventTitle: eventTitle,
      eventDate: eventDate,
    );
  }

  void addCategory(String name, {String icon = '🎵', int? colorHex}) {
    final newCategory = SetlistCategory(
      id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      icon: icon,
      songs: const [],
      colorHex: colorHex,
    );
    state = state.copyWith(
      categories: [...state.categories, newCategory],
    );
  }

  void reorderCategories(int oldIndex, int newIndex) {
    var index = newIndex;
    if (oldIndex < index) index -= 1;
    final list = [...state.categories];
    if (oldIndex >= 0 && oldIndex < list.length && index >= 0 && index <= list.length) {
      final item = list.removeAt(oldIndex);
      list.insert(index, item);
      state = state.copyWith(categories: list);
    }
  }

  void removeCategory(String categoryId) {
    final updated = state.categories.where((c) => c.id != categoryId).toList();
    state = state.copyWith(categories: updated);
  }

  void addSongToCategory(String categoryId, Song song, {String? youtubeUrl}) {
    final updatedSong = (youtubeUrl != null && youtubeUrl.isNotEmpty)
        ? song.copyWith(youtubeUrl: youtubeUrl)
        : song;

    final updatedCategories = state.categories.map((cat) {
      if (cat.id == categoryId) {
        return cat.copyWith(songs: [...cat.songs, updatedSong]);
      }
      return cat;
    }).toList();

    state = state.copyWith(categories: updatedCategories);
  }

  void removeSongFromCategory(String categoryId, int index) {
    final updatedCategories = state.categories.map((cat) {
      if (cat.id == categoryId && index >= 0 && index < cat.songs.length) {
        final list = [...cat.songs]..removeAt(index);
        return cat.copyWith(songs: list);
      }
      return cat;
    }).toList();

    state = state.copyWith(categories: updatedCategories);
  }

  void reorderSongsInCategory(String categoryId, int oldIndex, int newIndex) {
    final updatedCategories = state.categories.map((cat) {
      if (cat.id == categoryId) {
        var index = newIndex;
        if (oldIndex < index) index -= 1;
        final list = [...cat.songs];
        final item = list.removeAt(oldIndex);
        list.insert(index, item);
        return cat.copyWith(songs: list);
      }
      return cat;
    }).toList();

    state = state.copyWith(categories: updatedCategories);
  }

  void addVideoAttachment(SetlistVideoAttachment attachment) {
    state = state.copyWith(
      videoAttachments: [...state.videoAttachments, attachment],
    );
  }

  void removeVideoAttachment(String attachmentId) {
    state = state.copyWith(
      videoAttachments: state.videoAttachments.where((v) => v.id != attachmentId).toList(),
    );
  }

  Future<Setlist> saveSetlist({String? createdBy}) async {
    final setlistToSave = state.copyWith(
      createdBy: createdBy ?? state.createdBy,
      updatedAt: DateTime.now(),
    );
    final saved = await ref.read(setlistRepositoryProvider).saveSetlist(setlistToSave);
    state = saved;
    ref.read(setlistsRefreshTriggerProvider.notifier).state++;
    return saved;
  }

  // Backwards compatibility methods
  void addFastSong(Song song, {String? youtubeUrl}) {
    final fastCat = state.categories.firstWhere(
      (c) => c.name.toLowerCase().contains('fast'),
      orElse: () => state.categories.first,
    );
    addSongToCategory(fastCat.id, song, youtubeUrl: youtubeUrl);
  }

  void addSlowSong(Song song, {String? youtubeUrl}) {
    final slowCat = state.categories.firstWhere(
      (c) => c.name.toLowerCase().contains('slow'),
      orElse: () => state.categories.last,
    );
    addSongToCategory(slowCat.id, song, youtubeUrl: youtubeUrl);
  }

  void removeFastSong(int index) {
    final fastCat = state.categories.firstWhere(
      (c) => c.name.toLowerCase().contains('fast'),
      orElse: () => state.categories.first,
    );
    removeSongFromCategory(fastCat.id, index);
  }

  void removeSlowSong(int index) {
    final slowCat = state.categories.firstWhere(
      (c) => c.name.toLowerCase().contains('slow'),
      orElse: () => state.categories.last,
    );
    removeSongFromCategory(slowCat.id, index);
  }

  void reorderFastSongs(int oldIndex, int newIndex) {
    final fastCat = state.categories.firstWhere(
      (c) => c.name.toLowerCase().contains('fast'),
      orElse: () => state.categories.first,
    );
    reorderSongsInCategory(fastCat.id, oldIndex, newIndex);
  }

  void reorderSlowSongs(int oldIndex, int newIndex) {
    final slowCat = state.categories.firstWhere(
      (c) => c.name.toLowerCase().contains('slow'),
      orElse: () => state.categories.last,
    );
    reorderSongsInCategory(slowCat.id, oldIndex, newIndex);
  }
}

final setlistProvider = NotifierProvider.family<SetlistNotifier, Setlist, String>(
  SetlistNotifier.new,
);

