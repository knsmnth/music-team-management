import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/core/utils/uuid_helper.dart';
import 'package:worship_management/features/song_library/data/models/song_model.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/services/song_source_helper.dart';

void main() {
  group('SongModel.toSupabaseJson', () {
    test('omits unsupported thumbnail_url and maps custom_ IDs to deterministic UUIDs', () {
      const model = SongModel(
        id: 'custom_123456',
        title: 'Brand New Team Song',
        artist: 'Bansay Worship',
        originalKey: 'G',
        bpm: 72,
        timeSignature: '4/4',
        genre: 'Worship',
        content: '[G]Praise the Lord',
        thumbnailUrl: 'https://example.com/cover.jpg',
      );

      final json = model.toSupabaseJson();

      expect(json.containsKey('thumbnail_url'), isFalse);
      expect(json['id'], equals(UuidHelper.deterministicUuid('custom_123456')));
      expect(UuidHelper.isValidUuid(json['id'] as String), isTrue);
      expect(json['title'], equals('Brand New Team Song'));
      expect(json['original_key'], equals('G'));
    });

    test('maps online_curated_ IDs to deterministic UUIDs', () {
      const model = SongModel(
        id: 'online_curated_000',
        title: '10,000 Reasons (Bless the Lord)',
        artist: 'Matt Redman',
        content: '[G]Bless the Lord',
      );

      final json = model.toSupabaseJson();
      expect(json['id'], equals(UuidHelper.deterministicUuid('online_curated_000')));
      expect(UuidHelper.isValidUuid(json['id'] as String), isTrue);
    });
  });

  group('SongSourceHelper', () {
    test('classifies custom songs vs online catalog songs even after Supabase UUID assignment', () {
      const customLocal = Song(
        id: 'custom_999',
        title: 'Our Church Anthem',
        artist: 'Local Team',
        content: '[C]Lyrics',
      );
      const customFromSupabase = Song(
        id: '11111111-2222-4333-8444-555555555555',
        title: 'Our Church Anthem',
        artist: 'Local Team',
        content: '[C]Lyrics',
      );
      const onlineFromSupabase = Song(
        id: '1b7705ea-3c40-4691-bb8c-33a6e9e23901',
        title: 'Way Maker',
        artist: 'Sinach / Leeland',
        content: '[E]You are here',
      );

      expect(SongSourceHelper.resolveSource(customLocal), SongSource.custom);
      expect(SongSourceHelper.label(customLocal), 'Custom');

      expect(SongSourceHelper.resolveSource(customFromSupabase), SongSource.custom);
      expect(SongSourceHelper.label(customFromSupabase), 'Custom');

      expect(SongSourceHelper.resolveSource(onlineFromSupabase), SongSource.online);
      expect(SongSourceHelper.label(onlineFromSupabase), 'Online');
    });
  });
}
