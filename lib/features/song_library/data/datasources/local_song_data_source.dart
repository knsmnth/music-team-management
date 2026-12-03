import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'local_song_data_source_interface.dart';
import 'local_song_data_source_stub.dart'
    if (dart.library.io) 'local_song_data_source_io.dart' as platform_ds;

export 'local_song_data_source_interface.dart';
export 'local_song_data_source_stub.dart'
    if (dart.library.io) 'local_song_data_source_io.dart';

final localSongDataSourceProvider = Provider<LocalSongDataSource>((ref) {
  return platform_ds.createLocalSongDataSourceFromRef(ref);
});
