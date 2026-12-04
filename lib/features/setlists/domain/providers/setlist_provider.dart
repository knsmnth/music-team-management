import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../song_library/domain/entities/song.dart';
import '../../../song_library/domain/services/song_youtube_helper.dart';
import '../../data/repositories/setlist_repository_impl.dart';
import '../entities/setlist.dart';
import '../services/youtube_metadata_service.dart';

class SetlistNotifier extends FamilyNotifier<Setlist, String> {
  final Set<String> _dismissedVideoKeys = {};

  String _videoKey(String? videoId, String url) =>
      (videoId != null && videoId.trim().isNotEmpty)
          ? videoId.trim()
          : SongYoutubeHelper.normalizeUrl(url).trim().toLowerCase();

  String _dismissalKey({
    String? songId,
    String? songTitle,
    String? videoId,
    required String url,
  }) {
    final normalizedTitle = songTitle?.trim().toLowerCase() ?? '';
    final songPart = normalizedTitle.isNotEmpty
        ? normalizedTitle
        : (songId?.trim().toLowerCase() ?? '');
    return '$songPart::${_videoKey(videoId, url)}';
  }

  @override
  Setlist build(String arg) {
    _dismissedVideoKeys.clear();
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

  void addSongToCategory(
    String categoryId,
    Song song, {
    String? youtubeUrl,
    List<Song> librarySongs = const [],
  }) {
    final updatedSong = (youtubeUrl != null && youtubeUrl.trim().isNotEmpty)
        ? SongYoutubeHelper.addLink(
            song,
            SongYoutubeHelper.fromRawUrl(
              youtubeUrl,
              title: song.title,
            ),
          )
        : song;

    final updatedCategories = state.categories.map((cat) {
      if (cat.id == categoryId) {
        return cat.copyWith(songs: [...cat.songs, updatedSong]);
      }
      return cat;
    }).toList();

    // Auto-detect any YouTube links saved on the song (or its My Library match)
    // and add them to Setlist Reference Media.
    final songLinks = SongYoutubeHelper.extractLinksWithLibrary(
      updatedSong,
      librarySongs,
    );
    final updatedVideos = [...state.videoAttachments];

    for (final link in songLinks) {
      final alreadyExists = updatedVideos.any((existing) {
        final sameVideo =
            _videoKey(existing.videoId, existing.url) ==
                _videoKey(link.videoId, link.url);
        final sameSong = existing.matchesSong(updatedSong);
        return sameVideo && sameSong;
      });
      if (!alreadyExists) {
        updatedVideos.add(
          YoutubeMetadataService.createAttachmentSync(
            url: link.url,
            title: link.title,
            songId: updatedSong.id,
            songTitle: updatedSong.title,
          ),
        );
      }
    }

    state = state.copyWith(
      categories: updatedCategories,
      videoAttachments: updatedVideos,
    );
  }

  /// Live-syncs any YouTube reference links saved on lineup songs (including
  /// links found via ID or title+artist matching in [librarySongs]) into
  /// Reference Media, while respecting links the user manually dismissed.
  void syncLibraryYoutubeLinks(List<Song> librarySongs) {
    final lineupSongs = state.allSongs;
    if (lineupSongs.isEmpty) return;

    final updatedVideos = [...state.videoAttachments];
    bool addedAny = false;

    for (final song in lineupSongs) {
      final links = SongYoutubeHelper.extractLinksWithLibrary(song, librarySongs);
      for (final link in links) {
        final dismissKey = _dismissalKey(
          songId: song.id,
          songTitle: song.title,
          videoId: link.videoId,
          url: link.url,
        );
        if (_dismissedVideoKeys.contains(dismissKey)) continue;

        final alreadyExists = updatedVideos.any((existing) {
          final sameVideo =
              _videoKey(existing.videoId, existing.url) ==
                  _videoKey(link.videoId, link.url);
          final sameSong = existing.matchesSong(song);
          return sameVideo && sameSong;
        });

        if (!alreadyExists) {
          updatedVideos.add(
            YoutubeMetadataService.createAttachmentSync(
              url: link.url,
              title: link.title,
              songId: song.id,
              songTitle: song.title,
            ),
          );
          addedAny = true;
        }
      }
    }

    if (addedAny) {
      state = state.copyWith(videoAttachments: updatedVideos);
    }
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

  /// Updates the transposed key offset for a single song inside this setlist only.
  void updateSongTransposeOffset(
    String categoryId,
    int songIndex,
    int transposeOffset,
  ) {
    state = state.withSongTransposeOffset(
      categoryId: categoryId,
      songIndex: songIndex,
      transposeOffset: transposeOffset,
    );
  }

  /// Clears all songs, custom categories, reference videos, and draft title.
  void clearSetlist({bool keepEvent = false}) {
    _dismissedVideoKeys.clear();
    final fresh = Setlist.initial(
      eventId: keepEvent ? state.eventId : '',
      eventTitle: keepEvent ? state.eventTitle : '',
      eventDate: keepEvent ? state.eventDate : null,
    );
    state = state.copyWith(
      eventId: keepEvent ? state.eventId : '',
      eventTitle: keepEvent ? state.eventTitle : '',
      title: keepEvent && state.eventTitle.isNotEmpty
          ? '${state.eventTitle} Song List'
          : '',
      categories: fresh.categories,
      videoAttachments: const [],
      updatedAt: DateTime.now(),
    );
  }

  void addVideoAttachment(SetlistVideoAttachment attachment) {
    _dismissedVideoKeys.remove(
      _dismissalKey(
        songId: attachment.songId,
        songTitle: attachment.songTitle,
        videoId: attachment.videoId,
        url: attachment.url,
      ),
    );
    state = state.copyWith(
      videoAttachments: [...state.videoAttachments, attachment],
    );
  }

  void removeVideoAttachment(String attachmentId) {
    for (final v in state.videoAttachments) {
      if (v.id == attachmentId) {
        _dismissedVideoKeys.add(
          _dismissalKey(
            songId: v.songId,
            songTitle: v.songTitle,
            videoId: v.videoId,
            url: v.url,
          ),
        );
      }
    }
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

