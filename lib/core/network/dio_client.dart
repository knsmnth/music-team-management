import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Global Riverpod Provider exposing configured Dio client instance
final dioProvider = Provider<Dio>((ref) {
  return DioClient.createDio();
});

class DioClient {
  static const String baseUrl = 'https://api.worshipmanagement.org/v1';

  static Dio createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Logging & Mock Interceptor
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // If hitting mock search songs endpoint, intercept with simulated network response
          if (options.path.contains('/songs/search') || options.path.contains('jsonplaceholder')) {
            final query = options.queryParameters['q'] as String? ?? '';
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: _getMockOnlineSongsJson(query),
              ),
            );
          }
          if (options.path.contains('/events/upcoming')) {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: _getMockOnlineEventsJson(),
              ),
            );
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) {
          return handler.next(error);
        },
      ),
    );

    return dio;
  }

  static List<Map<String, dynamic>> _getMockOnlineSongsJson(String query) {
    final allOnlineSongs = [
      {
        'id': 'online_001',
        'title': 'Oceans (Where Feet May Fail)',
        'artist': 'Hillsong UNITED',
        'defaultKey': 'D Maj',
        'lyricsWithChords': '[D]You call me out upon the [A]waters\nThe great un[G]known where feet may [D]fail',
        'themes': ['Worship', 'Grace', 'Faith'],
        'youtubeUrl': 'https://youtube.com/watch?v=online1',
        'thumbnailUrl': 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=300',
        'updatedAt': DateTime.now().toIso8601String(),
      },
      {
        'id': 'online_002',
        'title': 'King of Kings',
        'artist': 'Hillsong Worship',
        'defaultKey': 'D Maj',
        'lyricsWithChords': '[D]In the darkness we were [G]waiting\nWithout [A]hope without [D]light',
        'themes': ['Praise', 'Worship'],
        'youtubeUrl': 'https://youtube.com/watch?v=online2',
        'thumbnailUrl': 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&q=80&w=300',
        'updatedAt': DateTime.now().toIso8601String(),
      },
      {
        'id': 'online_003',
        'title': 'Cornerstone',
        'artist': 'Hillsong Worship',
        'defaultKey': 'C Maj',
        'lyricsWithChords': '[C]My hope is built on nothing [F]less\nThan [G]Jesus\' blood and [C]righteousness',
        'themes': ['Faith', 'Worship'],
        'youtubeUrl': 'https://youtube.com/watch?v=online3',
        'thumbnailUrl': 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&q=80&w=300',
        'updatedAt': DateTime.now().toIso8601String(),
      },
      {
        'id': 'online_004',
        'title': 'Living Hope',
        'artist': 'Phil Wickham',
        'defaultKey': 'Eb Maj',
        'lyricsWithChords': '[Eb]How great the chasm that lay be[Ab]tween us\nHow high the [Eb]mountain I could not [Bb]climb',
        'themes': ['Grace', 'Praise'],
        'youtubeUrl': 'https://youtube.com/watch?v=online4',
        'thumbnailUrl': 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=300',
        'updatedAt': DateTime.now().toIso8601String(),
      },
    ];

    if (query.trim().isEmpty) return allOnlineSongs;

    final cleanQuery = query.toLowerCase();
    return allOnlineSongs.where((s) {
      final title = (s['title'] as String).toLowerCase();
      final artist = (s['artist'] as String).toLowerCase();
      final themes = (s['themes'] as List<String>).map((t) => t.toLowerCase()).toList();
      return title.contains(cleanQuery) ||
          artist.contains(cleanQuery) ||
          themes.any((t) => t.contains(cleanQuery));
    }).toList();
  }

  static List<Map<String, dynamic>> _getMockOnlineEventsJson() {
    return [
      {
        'id': 'remote_event_001',
        'title': 'Sunday Worship Service',
        'dateTime': DateTime(2026, 8, 2, 9, 0).toIso8601String(),
        'location': 'Main Sanctuary',
        'assignedMembers': {},
        'fastSongs': [],
        'slowSongs': [],
        'youtubeLinks': [],
        'seenUserIds': [],
        'confirmedUserIds': [],
      }
    ];
  }
}
