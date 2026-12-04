import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/setlists/domain/services/youtube_metadata_service.dart';
import 'package:worship_management/features/song_library/data/datasources/music_metadata_remote_data_source.dart';
import 'package:worship_management/features/song_library/domain/services/song_language_helper.dart';
import 'package:dio/dio.dart';

void main() {
  group('YouTube Metadata & Attachment Tests', () {
    test('extractVideoId extracts 11-char ID from standard and short YouTube URLs', () {
      expect(
        YoutubeMetadataService.extractVideoId('https://www.youtube.com/watch?v=1ojKGZ7UOtk'),
        equals('1ojKGZ7UOtk'),
      );
      expect(
        YoutubeMetadataService.extractVideoId('https://youtu.be/1ojKGZ7UOtk?si=abc123xyz'),
        equals('1ojKGZ7UOtk'),
      );
      expect(
        YoutubeMetadataService.extractVideoId('https://www.youtube.com/shorts/1ojKGZ7UOtk'),
        equals('1ojKGZ7UOtk'),
      );
      expect(
        YoutubeMetadataService.extractVideoId('invalid-url-string'),
        isNull,
      );
    });

    test('getThumbnailUrl produces valid high-quality YouTube image link', () {
      final thumbnail = YoutubeMetadataService.getThumbnailUrl('1ojKGZ7UOtk');
      expect(thumbnail, equals('https://img.youtube.com/vi/1ojKGZ7UOtk/hqdefault.jpg'));
    });

    test('SetlistVideoAttachment serialization and deserialization works correctly', () {
      final attachment = SetlistVideoAttachment(
        id: 'vid_123',
        url: 'https://www.youtube.com/watch?v=1ojKGZ7UOtk',
        title: 'Way Maker Live Worship',
        thumbnailUrl: 'https://img.youtube.com/vi/1ojKGZ7UOtk/hqdefault.jpg',
        videoId: '1ojKGZ7UOtk',
        addedBy: 'Music Director',
        createdAt: DateTime(2026, 8, 28, 12, 0),
      );

      final json = attachment.toJson();
      expect(json['id'], equals('vid_123'));
      expect(json['url'], equals('https://www.youtube.com/watch?v=1ojKGZ7UOtk'));
      expect(json['title'], equals('Way Maker Live Worship'));
      expect(json['video_id'], equals('1ojKGZ7UOtk'));

      final parsed = SetlistVideoAttachment.fromJson(json);
      expect(parsed.id, equals(attachment.id));
      expect(parsed.url, equals(attachment.url));
      expect(parsed.title, equals(attachment.title));
      expect(parsed.videoId, equals(attachment.videoId));
    });

    test('Setlist entity integrates videoAttachments properly', () {
      final setlist = Setlist.initial(eventId: 'event_001').copyWith(
        videoAttachments: [
          SetlistVideoAttachment(
            id: 'vid_001',
            url: 'https://www.youtube.com/watch?v=1ojKGZ7UOtk',
            title: 'Sunday Reference 1',
            createdAt: DateTime.now(),
          ),
        ],
      );

      final json = setlist.toJson();
      expect(json['video_attachments'], isA<List>());
      expect((json['video_attachments'] as List).length, equals(1));

      final restored = Setlist.fromJson(json);
      expect(restored.videoAttachments.length, equals(1));
      expect(restored.videoAttachments.first.title, equals('Sunday Reference 1'));
    });
  });

  group('Online Songs Pagination & A-Z Catalog Tests', () {
    late MusicMetadataRemoteDataSource remoteDataSource;

    setUp(() {
      remoteDataSource = MusicMetadataRemoteDataSourceImpl(Dio());
    });

    test('searchOnlineSongs returns songs sorted alphabetically A to Z', () async {
      final songs = await remoteDataSource.searchOnlineSongs('', page: 1, limit: 10);
      expect(songs, isNotEmpty);

      // Verify sorted order
      for (int i = 0; i < songs.length - 1; i++) {
        expect(
          songs[i].title.toLowerCase().compareTo(songs[i + 1].title.toLowerCase()) <= 0,
          isTrue,
        );
      }
    });

    test('searchOnlineSongs filters by startsWith letter correctly', () async {
      final songsStartingWithG = await remoteDataSource.searchOnlineSongs('', startsWith: 'G');
      expect(songsStartingWithG, isNotEmpty);
      for (final s in songsStartingWithG) {
        expect(s.title.toUpperCase().startsWith('G'), isTrue);
      }
    });

    test('searchOnlineSongs pagination slices correctly', () async {
      final page1 = await remoteDataSource.searchOnlineSongs('', page: 1, limit: 5);
      final page2 = await remoteDataSource.searchOnlineSongs('', page: 2, limit: 5);

      expect(page1.length, equals(5));
      expect(page2.length, equals(5));

      // Elements from page 1 and page 2 should be distinct
      final page1Ids = page1.map((s) => s.id).toSet();
      for (final song in page2) {
        expect(page1Ids.contains(song.id), isFalse);
      }
    });

    test('searchOnlineSongs returns rich curated songs for Tagalog, Bisaya, and English categories', () async {
      final tagalogSongs = await remoteDataSource.searchOnlineSongs(
        '',
        page: 1,
        limit: 50,
        language: SongLanguageHelper.tagalog,
      );
      expect(tagalogSongs.length, greaterThanOrEqualTo(12));
      for (final song in tagalogSongs) {
        expect(SongLanguageHelper.resolveLanguage(song), equals(SongLanguageHelper.tagalog));
      }

      final bisayaSongs = await remoteDataSource.searchOnlineSongs(
        '',
        page: 1,
        limit: 50,
        language: SongLanguageHelper.bisaya,
      );
      expect(bisayaSongs.length, greaterThanOrEqualTo(12));
      for (final song in bisayaSongs) {
        expect(SongLanguageHelper.resolveLanguage(song), equals(SongLanguageHelper.bisaya));
      }

      final englishSongs = await remoteDataSource.searchOnlineSongs(
        '',
        page: 1,
        limit: 50,
        language: SongLanguageHelper.english,
      );
      expect(englishSongs.length, greaterThanOrEqualTo(25));
      for (final song in englishSongs) {
        expect(SongLanguageHelper.resolveLanguage(song), equals(SongLanguageHelper.english));
      }

      final counts = remoteDataSource.getCuratedLanguageCounts();
      expect(counts[SongLanguageHelper.tagalog], equals(tagalogSongs.length));
      expect(counts[SongLanguageHelper.bisaya], equals(bisayaSongs.length));
      expect(counts[SongLanguageHelper.english], equals(englishSongs.length));
      expect(
        counts['All'],
        equals(tagalogSongs.length + bisayaSongs.length + englishSongs.length),
      );
    });

    test('searchOnlineSongs finds specific Tagalog, Bisaya, and English titles when searching', () async {
      final lilim = await remoteDataSource.searchOnlineSongs(
        'Lilim',
        language: SongLanguageHelper.tagalog,
      );
      expect(lilim.any((s) => s.title == 'Lilim'), isTrue);

      final walayRason = await remoteDataSource.searchOnlineSongs(
        'Walay Rason',
        language: SongLanguageHelper.bisaya,
      );
      expect(walayRason.any((s) => s.title == 'Walay Rason'), isTrue);

      final wayMaker = await remoteDataSource.searchOnlineSongs(
        'Way Maker',
        language: SongLanguageHelper.english,
      );
      expect(wayMaker.any((s) => s.title == 'Way Maker'), isTrue);
    });
  });
}
