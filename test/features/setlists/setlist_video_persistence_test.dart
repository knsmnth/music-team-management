import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';

void main() {
  group('Setlist Video Persistence & Database Synchronization Tests', () {
    test('Setlist assigns UUID and serializes video attachments to database payload correctly', () {
      final setlist = Setlist.initial(eventId: '00000000-0000-4000-a000-000000000001').copyWith(
        id: '00000000-0000-4000-a000-000000000099',
        title: 'Sunday Worship Setlist',
        videoAttachments: [
          SetlistVideoAttachment(
            id: 'vid_001',
            url: 'https://www.youtube.com/watch?v=1ojKGZ7UOtk',
            title: 'Way Maker - Elevation Worship',
            thumbnailUrl: 'https://img.youtube.com/vi/1ojKGZ7UOtk/hqdefault.jpg',
            videoId: '1ojKGZ7UOtk',
            addedBy: 'Pastor Alex',
            createdAt: DateTime(2026, 8, 28, 10, 0),
          ),
          SetlistVideoAttachment(
            id: 'vid_002',
            url: 'https://youtu.be/g3s_NqYF4tQ',
            title: 'Goodness of God',
            thumbnailUrl: 'https://img.youtube.com/vi/g3s_NqYF4tQ/hqdefault.jpg',
            videoId: 'g3s_NqYF4tQ',
            addedBy: 'Sarah Smith',
            createdAt: DateTime(2026, 8, 28, 10, 15),
          ),
        ],
      );

      final json = setlist.toJson();
      expect(json['id'], equals('00000000-0000-4000-a000-000000000099'));
      expect(json['video_attachments'], isA<List>());
      expect((json['video_attachments'] as List).length, equals(2));

      // Test deserialization preserves both videos with all fields
      final restored = Setlist.fromJson(json);
      expect(restored.videoAttachments.length, equals(2));
      expect(restored.videoAttachments[0].title, equals('Way Maker - Elevation Worship'));
      expect(restored.videoAttachments[0].videoId, equals('1ojKGZ7UOtk'));
      expect(restored.videoAttachments[1].title, equals('Goodness of God'));
      expect(restored.videoAttachments[1].videoId, equals('g3s_NqYF4tQ'));
    });

    test('Setlist.fromJson supports multiple JSON key aliases for video attachments', () {
      final legacyJson = {
        'id': '00000000-0000-4000-a000-000000000001',
        'title': 'Test Setlist',
        'youtube_videos': [
          {
            'id': 'vid_alias_1',
            'url': 'https://www.youtube.com/watch?v=1ojKGZ7UOtk',
            'title': 'Alias Title',
            'created_at': DateTime.now().toIso8601String(),
          }
        ]
      };

      final parsed = Setlist.fromJson(legacyJson);
      expect(parsed.videoAttachments.length, equals(1));
      expect(parsed.videoAttachments.first.title, equals('Alias Title'));
    });
  });
}
