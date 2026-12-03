import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'local_song_data_source_interface.dart';

LocalSongDataSource createLocalSongDataSourceFromRef(Ref ref) {
  throw UnimplementedError(
    'localSongDataSourceProvider must be overridden on Web',
  );
}

Future<LocalSongDataSource> initNativeLocalSongDataSource() async {
  throw UnsupportedError('Native Isar is not supported on Web');
}
