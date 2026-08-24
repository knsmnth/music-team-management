import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/services/chord_transposer.dart';
import '../models/song_model.dart';

abstract class MusicMetadataRemoteDataSource {
  Future<List<SongModel>> searchOnlineSongs(String query);
  Future<SongModel?> fetchSongDetails(String title, String artist);
}

class MusicMetadataRemoteDataSourceImpl implements MusicMetadataRemoteDataSource {
  final Dio dio;

  MusicMetadataRemoteDataSourceImpl(this.dio);

  static const List<SongModel> _curatedWorshipCatalog = [
    SongModel(
      id: 'online_curated_001',
      title: 'Way Maker',
      artist: 'Sinach / Leeland',
      originalKey: 'E',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Way Maker}
{artist: Sinach / Leeland}
{key: E}

[Verse 1]
[E]You are here, moving in our [B]midst
I worship [C#m]You, I worship [A]You
[E]You are here, working in this [B]place
I worship [C#m]You, I worship [A]You

[Chorus]
(You are) [E]Way Maker, Miracle Worker, [B]Promise Keeper
Light in the darkness, [C#m]my God, that is who You [A]are
[E]Way Maker, Miracle Worker, [B]Promise Keeper
Light in the darkness, [C#m]my God, that is who You [A]are

[Verse 2]
[E]You are here, touching every [B]heart
I worship [C#m]You, I worship [A]You
[E]You are here, healing every [B]heart
I worship [C#m]You, I worship [A]You

[Bridge]
[E]Even when I don't see it, You're working
[B]Even when I don't feel it, You're working
[C#m]You never stop, You never stop working
[A]You never stop, You never stop working''',
      transposeOffset: 0,
      ccliNumber: '7115744',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_002',
      title: 'Oceans (Where Feet May Fail)',
      artist: 'Hillsong UNITED',
      originalKey: 'D',
      bpm: 66,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Oceans (Where Feet May Fail)}
{artist: Hillsong UNITED}
{key: D}

[Verse 1]
[Bm]You call me out up[A/C#]on the [D]waters
The great un[A]known where feet may [G]fail
[Bm]And there I find You [A/C#]in the [D]mystery
In oceans [A]deep, my faith will [G]stand

[Chorus]
[G]And I will [D]call upon Your [A]name
[G]And keep my [D]eyes above the [A]waves
When oceans [G]rise, my soul will [D]rest in Your em[A]brace
For I am [G]Yours and [A]You are [Bm]mine

[Verse 2]
[Bm]Your grace abounds in [A/C#]deepest [D]waters
Your sovereign [A]hand will be my [G]guide
[Bm]Where feet may fail and [A/C#]fear sur[D]rounds me
You've never [A]failed and You won't start [G]now

[Bridge]
[Bm]Spirit lead me where my [G]trust is without borders
Let me [D]walk upon the waters wher[A]ever You would call me
[Bm]Take me deeper than my [G]feet could ever wander
And my [D]faith will be made stronger in the [A]presence of my Savior''',
      transposeOffset: 0,
      ccliNumber: '6428767',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_003',
      title: 'Praise The Lord',
      artist: 'Maranatha! Praise Band',
      originalKey: 'C',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Praise The Lord}
{artist: Maranatha! Praise Band}
{key: C}

[Verse 1]
[C]Praise the Lord, [G]praise the Lord
[Am]Praise to Jesus [F]Christ
[C]From whom all [G]blessings [C]flow
[C]Let's open up our [G]hearts
[Am]Let the living [F]waters give our [G]lives a [C]start

[Chorus]
[F]Praise His name, [C]praise His name
[G]Praise His holy [Am]name
And [F]you will never [G]be the [C]same
[F]Let's open up our [C]hearts
[G]Let the living [Am]waters give our [F]lives a [G]start

[Bridge]
[C]Praise the Lord (praise the Lord)
[Am]Praise the Lord (praise the Lord)
[F]Praise to Jesus [G]Christ
[C]From whom all [G]blessings [C]flow''',
      transposeOffset: 0,
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_004',
      title: 'Living Hope',
      artist: 'Phil Wickham',
      originalKey: 'Eb',
      bpm: 71,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: Living Hope}
{artist: Phil Wickham}
{key: Eb}

[Verse 1]
[Eb]How great the chasm that lay be[Ab]tween us
How high the [Eb]mountain I could not [Bb]climb
In desper[Eb]ation, I turned to [Ab]heaven
And spoke Your [Eb]Name into the [Bb]night
Then through the [Ab]darkness, Your loving[Eb]kindness
Tore through the [Cm]shadows of my [Bb]soul
The work is [Eb]finished, the end is [Ab]written
Jesus [Eb]Christ, my [Bb]living [Eb]hope

[Chorus]
Halle[Ab]lujah, [Eb]praise the One who [Bb]set me [Cm]free
Halle[Ab]lujah, [Eb]death has lost its [Bb]grip on me
You have [Ab]broken every [Eb]chain
There's sal[Bb]vation in Your [Cm]Name
Jesus [Ab]Christ, my [Bb]living [Eb]hope''',
      transposeOffset: 0,
      ccliNumber: '7106807',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_005',
      title: 'Goodness of God',
      artist: 'Bethel Music / Jenn Johnson',
      originalKey: 'Ab',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Acoustic',
      content: '''{title: Goodness of God}
{artist: Bethel Music}
{key: Ab}

[Verse 1]
[Ab]I love You Lord, for Your [Db]mercy never [Ab]fails me
All my [Fm]days, I've been [Db]held in Your [Eb]hands
From the moment that I [Fm]wake up [Db]until I lay my [Ab]head
I will [Fm]sing of the [Db]goodness [Eb]of [Ab]God

[Chorus]
All my [Db]life You have been [Ab]faithful
All my [Db]life You have been so, so [Ab]good [Eb]
With every [Db]breath that I am [Ab]able
I will [Fm]sing of the [Db]goodness [Eb]of [Ab]God

[Bridge]
Your goodness is [Db]running after, it's [Eb]running after [Ab]me
Your goodness is [Db]running after, it's [Eb]running after [Ab]me
With my [Ab]life laid down, I'm sur[Eb]rendered now, I [Fm]give You everything
Your goodness is [Db]running after, it's [Eb]running after [Ab]me''',
      transposeOffset: 0,
      ccliNumber: '7117726',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_006',
      title: '10,000 Reasons (Bless the Lord)',
      artist: 'Matt Redman',
      originalKey: 'G',
      bpm: 73,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: 10,000 Reasons}
{artist: Matt Redman}
{key: G}

[Chorus]
Bless the [C]Lord, O my [G]soul, [D/F#]O my [Em]soul
[C]Worship His [G]holy [Dsus4]Name [D]
Sing like [C]never be[Em]fore, [C] [D] [Em]O my soul
I'll [C]worship Your [D]holy [G]Name

[Verse 1]
The [C]sun comes [G]up, it's a [D]new day [Em]dawning
[C]It's time to [G]sing Your [D]song a[Em]gain
What[C]ever may [G]pass, and what[D]ever lies be[Em]fore me
[C2]Let me be [G]singing when the [Dsus4]evening [G]comes''',
      transposeOffset: 0,
      ccliNumber: '6016351',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_007',
      title: 'Graves Into Gardens',
      artist: 'Elevation Worship / Brandon Lake',
      originalKey: 'B',
      bpm: 70,
      timeSignature: '6/8',
      genre: 'Rock',
      content: '''{title: Graves Into Gardens}
{artist: Elevation Worship}
{key: B}

[Verse 1]
I [B]searched the world, but it couldn't fill me
A man's [E/B]empty praise and treasures that [B]fade
Are never enough
Then [B]You came along and You put me back together
And [E/B]every desire is now satisfied [B]here in Your love

[Chorus]
Oh there's [B]nothing better than You
There's [G#m]nothing better than You
Lord there's [E]nothing, nothing is better than [B]You

[Bridge]
You turn [B]mourning to dancing
You give [B]beauty for ashes
You turn [G#m]shame into glory
You're the [E]only one who [B]can''',
      transposeOffset: 0,
      ccliNumber: '7138219',
      thumbnailUrl: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
  ];

  @override
  Future<List<SongModel>> searchOnlineSongs(String query) async {
    final cleanQuery = query.trim().toLowerCase();
    final results = <SongModel>[];

    // 1. Search in our rich curated catalog first
    for (final song in _curatedWorshipCatalog) {
      if (cleanQuery.isEmpty ||
          song.title.toLowerCase().contains(cleanQuery) ||
          song.artist.toLowerCase().contains(cleanQuery) ||
          (song.genre?.toLowerCase().contains(cleanQuery) ?? false)) {
        results.add(song);
      }
    }

    // 2. Query LRCLIB API for live open-source lyrics & metadata
    if (cleanQuery.isNotEmpty) {
      try {
        final externalDio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
          ),
        );

        final response = await externalDio.get(
          'https://lrclib.net/api/search',
          queryParameters: {'q': query.trim()},
        );

        if (response.statusCode == 200 && response.data is List) {
          final list = response.data as List<dynamic>;
          for (final item in list.take(10)) {
            final trackName = item['trackName'] as String? ?? '';
            final artistName = item['artistName'] as String? ?? '';
            final rawLyrics = item['plainLyrics'] as String? ?? '';
            final id = 'lrclib_${item['id'] ?? trackName.hashCode}';

            if (trackName.isEmpty || artistName.isEmpty) continue;

            // Check if already in curated results
            final exists = results.any((s) =>
                s.title.toLowerCase() == trackName.toLowerCase() &&
                s.artist.toLowerCase() == artistName.toLowerCase());

            if (!exists) {
              final chordProContent = rawLyrics.isNotEmpty
                  ? _formatRawLyricsToChordPro(trackName, artistName, rawLyrics)
                  : '[C]Lyrics loading for $trackName...';

              results.add(SongModel(
                id: id,
                title: trackName,
                artist: artistName,
                originalKey: 'C',
                bpm: 72,
                timeSignature: '4/4',
                genre: 'Worship',
                content: chordProContent,
                transposeOffset: 0,
                thumbnailUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
              ));
            }
          }
        }
      } catch (_) {
        // Fallback gracefully to curated results on network timeout or offline
      }
    }

    return results;
  }

  @override
  Future<SongModel?> fetchSongDetails(String title, String artist) async {
    final list = await searchOnlineSongs('$title $artist');
    return list.isNotEmpty ? list.first : null;
  }

  String _formatRawLyricsToChordPro(String title, String artist, String rawLyrics) {
    final buffer = StringBuffer();
    buffer.writeln('{title: $title}');
    buffer.writeln('{artist: $artist}');
    buffer.writeln('{key: C}\n');

    final chordProBody = ChordTransposer.autoGenerateChordPro(rawLyrics, defaultKey: 'C');
    buffer.write(chordProBody);

    return buffer.toString();
  }
}

final musicMetadataRemoteDataSourceProvider = Provider<MusicMetadataRemoteDataSource>((ref) {
  final dio = ref.watch(dioProvider);
  return MusicMetadataRemoteDataSourceImpl(dio);
});
