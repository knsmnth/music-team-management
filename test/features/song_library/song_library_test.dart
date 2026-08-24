import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/song_library/data/models/song_model.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';

void main() {
  group('Song Entity & Model Tests', () {
    test('Song model parses from JSON matching Supabase schema correctly', () {
      final json = {
        'id': 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        'title': 'Way Maker',
        'artist': 'Sinach',
        'original_key': 'E',
        'bpm': 68,
        'time_signature': '4/4',
        'genre': 'Worship',
        'content': '[E]You are here, moving in our [B]midst',
        'transpose_offset': 0,
        'ccli_number': '7115744',
        'created_at': '2026-08-24T12:00:00Z',
        'updated_at': '2026-08-24T12:00:00Z',
      };

      final model = SongModel.fromJson(json);

      expect(model.id, equals('a1b2c3d4-e5f6-7890-abcd-ef1234567890'));
      expect(model.title, equals('Way Maker'));
      expect(model.artist, equals('Sinach'));
      expect(model.originalKey, equals('E'));
      expect(model.bpm, equals(68));
      expect(model.timeSignature, equals('4/4'));
      expect(model.genre, equals('Worship'));
      expect(model.content, equals('[E]You are here, moving in our [B]midst'));
      expect(model.ccliNumber, equals('7115744'));
      expect(model.hasChords, isTrue);
    });

    test('Song model generates Supabase JSON matching column constraints', () {
      const song = Song(
        id: 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        title: 'Living Hope',
        artist: 'Phil Wickham',
        originalKey: 'Eb',
        bpm: 71,
        timeSignature: '4/4',
        genre: 'Praise',
        content: '[Eb]How great the chasm',
        transposeOffset: 2,
        ccliNumber: '7106807',
      );

      final model = SongModel.fromEntity(song);
      final json = model.toSupabaseJson();

      expect(json['title'], equals('Living Hope'));
      expect(json['artist'], equals('Phil Wickham'));
      expect(json['original_key'], equals('Eb'));
      expect(json['bpm'], equals(71));
      expect(json['time_signature'], equals('4/4'));
      expect(json['genre'], equals('Praise'));
      expect(json['content'], equals('[Eb]How great the chasm'));
      expect(json['transpose_offset'], equals(2));
      expect(json['ccli_number'], equals('7106807'));
    });
  });
}
