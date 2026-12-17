import '../../data/datasources/music_metadata_remote_data_source.dart';
import '../entities/song.dart';

enum SongSource {
  custom,
  online,
}

class SongSourceHelper {
  SongSourceHelper._();

  static const String filterAll = 'All';
  static const String filterCustom = 'Custom';
  static const String filterOnline = 'Online';

  static SongSource resolveSource(Song song) {
    if (song.id.startsWith('custom_')) {
      return SongSource.custom;
    }
    if (MusicMetadataRemoteDataSourceImpl.isInCuratedCatalog(song)) {
      return SongSource.online;
    }
    return SongSource.custom;
  }

  static bool isCustom(Song song) => resolveSource(song) == SongSource.custom;

  static String label(Song song) =>
      isCustom(song) ? filterCustom : filterOnline;
}
