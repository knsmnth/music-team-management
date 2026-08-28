import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';

void main() {
  group('Setlist Backend & Video Persistence Tests', () {
    test('Setlist correctly serializes and deserializes video_attachments with YouTube metadata', () {
      final video = SetlistVideoAttachment(
        id: 'vid_12345',
        url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        title: 'Sunday Rehearsal Guide - Lead Guitar',
        thumbnailUrl: 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
        videoId: 'dQw4w9WgXcQ',
        addedBy: 'Worship Leader',
        createdAt: DateTime.parse('2026-08-28T10:00:00.000Z'),
      );

      final song = Song(
        id: 'song_1',
        title: 'Way Maker',
        artist: 'Sinach',
        originalKey: 'E',
        bpm: 68,
        timeSignature: '4/4',
        content: '[E]You are here, moving in our [B]midst',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final category = SetlistCategory(
        id: 'cat_fast',
        name: 'Fast Songs (Praise)',
        icon: '⚡',
        songs: [song],
      );

      final setlist = Setlist(
        id: '11111111-2222-3333-4444-555555555555',
        eventId: '99999999-8888-7777-6666-555555555555',
        eventTitle: 'Youth Night Worship Service',
        eventDate: DateTime.parse('2026-08-30T18:00:00.000Z'),
        title: 'Youth Night Worship Song List',
        status: 'Ready',
        createdBy: 'John Doe',
        categories: [category],
        videoAttachments: [video],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Verify JSON representation for Supabase
      final json = setlist.toJson();
      expect(json['id'], equals('11111111-2222-3333-4444-555555555555'));
      expect(json['event_id'], equals('99999999-8888-7777-6666-555555555555'));
      expect(json['event_title'], equals('Youth Night Worship Service'));
      expect(json['video_attachments'], isA<List>());
      expect((json['video_attachments'] as List).length, equals(1));

      final firstVideoJson = (json['video_attachments'] as List).first as Map<String, dynamic>;
      expect(firstVideoJson['url'], equals('https://www.youtube.com/watch?v=dQw4w9WgXcQ'));
      expect(firstVideoJson['title'], equals('Sunday Rehearsal Guide - Lead Guitar'));
      expect(firstVideoJson['video_id'], equals('dQw4w9WgXcQ'));

      // Verify reconstitution from Supabase JSON response
      final reconstructed = Setlist.fromJson(json);
      expect(reconstructed.id, equals(setlist.id));
      expect(reconstructed.eventId, equals(setlist.eventId));
      expect(reconstructed.title, equals('Youth Night Worship Song List'));
      expect(reconstructed.videoAttachments.length, equals(1));
      expect(reconstructed.videoAttachments.first.title, equals('Sunday Rehearsal Guide - Lead Guitar'));
      expect(reconstructed.videoAttachments.first.videoId, equals('dQw4w9WgXcQ'));
      expect(reconstructed.songCount, equals(1));
      expect(reconstructed.categories.first.songs.first.title, equals('Way Maker'));
    });

    test('Setlist handles empty or missing video_attachments gracefully without crashing', () {
      final jsonWithoutVideos = {
        'id': '11111111-2222-3333-4444-555555555555',
        'event_id': '99999999-8888-7777-6666-555555555555',
        'event_title': 'Sunday Worship',
        'title': 'Sunday Setlist',
        'status': 'Draft',
        'created_by': 'Pastor',
        'categories': [],
      };

      final setlist = Setlist.fromJson(jsonWithoutVideos);
      expect(setlist.videoAttachments, isEmpty);
      expect(setlist.songCount, equals(0));
    });
  });
}
