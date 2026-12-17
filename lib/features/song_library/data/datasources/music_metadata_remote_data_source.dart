import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/song.dart';
import '../../domain/services/chord_transposer.dart';
import '../../domain/services/song_artwork_helper.dart';
import '../../domain/services/song_language_helper.dart';
import '../models/song_model.dart';

abstract class MusicMetadataRemoteDataSource {
  Future<List<SongModel>> searchOnlineSongs(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
    String? language,
  });
  Future<SongModel?> fetchSongDetails(String title, String artist);
  Map<String, int> getCuratedLanguageCounts({String query = ''});
}

class MusicMetadataRemoteDataSourceImpl implements MusicMetadataRemoteDataSource {
  final Dio dio;

  MusicMetadataRemoteDataSourceImpl(this.dio);

  static final Set<String> _curatedNormalizedTitles = _curatedWorshipCatalog
      .map((s) => s.title.trim().toLowerCase())
      .toSet();

  /// Returns true if [song] originates from the curated Online Catalog.
  static bool isInCuratedCatalog(Song song) {
    if (song.id.startsWith('online_curated_')) return true;
    return _curatedNormalizedTitles.contains(song.title.trim().toLowerCase());
  }

  static const List<SongModel> _curatedWorshipCatalog = [
    // 0 - 9
    SongModel(
      id: 'online_curated_000',
      title: '10,000 Reasons (Bless the Lord)',
      artist: 'Matt Redman',
      originalKey: 'G',
      bpm: 73,
      timeSignature: '4/4',
      genre: 'Praise',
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
      ccliNumber: '6016351',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    // A
    SongModel(
      id: 'online_curated_a01',
      title: 'Above All',
      artist: 'Paul Baloche / Lenny LeBlanc',
      originalKey: 'A',
      bpm: 65,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Above All}
{artist: Paul Baloche}
{key: A}

[Verse 1]
[A]Above all [D]powers, [E]above all [A]kings
Above all [D]nature and [E]all created [A]things
Above all [F#m]wisdom and [E]all the ways of [D]man [A/C#]
[Bm]You were here be[D/A]fore the world be[E/G#]gan [E]

[Chorus]
[A]Crucified, [Bm]laid behind the [E]stone
You lived to [A]die, rejected and a[Bm]lone
Like a [F#m]rose, [E]trampled on the [D]ground [A/C#]
You took the [Bm]fall [A/C#] and thought of [D]me [E]
Above [A]all''',
      ccliNumber: '2672885',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_a02',
      title: 'Agnus Dei',
      artist: 'Michael W. Smith',
      originalKey: 'A',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Agnus Dei}
{artist: Michael W. Smith}
{key: A}

[Verse]
[A]Alleluia, [D]alleluia
For the [A]Lord God Almighty [E]reigns
[A]Alleluia, [D]alleluia
For the [A]Lord God Almighty [E]reigns
[D]Allelu[A]ia

[Chorus]
[E]Ho[A]ly, [D]Holy
Are You [A]Lord God Almighty
[D]Worthy is the Lamb, [D]worthy is the Lamb
You are [A]Holy, [D]Holy
Are You [A]Lord God Almighty
[D]Worthy is the Lamb, [D]worthy is the Lamb
[A]Amen''',
      ccliNumber: '626713',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_a03',
      title: 'All Hail King Jesus',
      artist: 'Bethel Music / Jeremy Riddle',
      originalKey: 'E',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: All Hail King Jesus}
{artist: Bethel Music}
{key: E}

[Verse 1]
There was a [E]moment when the sky went [A]black
And the [C#m]darkness thought it [B]won
Through the [E]veil of tears the Savior [A]died
The [C#m]Father saw His [B]Son

[Chorus]
All hail King [E]Jesus, all hail the [B]Lord of Heaven and Earth
All hail King [C#m]Jesus, all hail the [A]Savior of the world''',
      ccliNumber: '7097216',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_a04',
      title: 'Amazing Grace (My Chains Are Gone)',
      artist: 'Chris Tomlin',
      originalKey: 'G',
      bpm: 60,
      timeSignature: '3/4',
      genre: 'Grace',
      content: '''{title: Amazing Grace (My Chains Are Gone)}
{artist: Chris Tomlin}
{key: G}

[Verse 1]
A[G]mazing grace, how [C/G]sweet the [G]sound
That saved a [D/G]wretch like me
I [G]once was lost, but [C/G]now I'm [G]found
Was blind, but [D/G]now I [G]see

[Chorus]
My chains are [C/G]gone, I've been set [G/B]free
My God, my [C/G]Savior has ransomed [G/B]me
And like a [C/G]flood His mercy [Em7]rains
Unending [Am7]love, [D7]amazing [G]grace''',
      ccliNumber: '4768151',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    // B
    SongModel(
      id: 'online_curated_b01',
      title: 'Battle Belongs',
      artist: 'Phil Wickham',
      originalKey: 'Db',
      bpm: 81,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: Battle Belongs}
{artist: Phil Wickham}
{key: Db}

[Verse 1]
When [Db]all I see is the battle, You see my victory
When [Gb]all I see is a mountain, You put a path through the sea
When [Bbm]all I see is the ashes, You see the beauty [Gb]there

[Chorus]
So when I [Gb]fight, I'll fight on my [Db]knees
With my [Ab]hands lifted high
O [Gb]God, the battle belongs to [Db]You''',
      ccliNumber: '7148126',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_b02',
      title: 'Blessed Be Your Name',
      artist: 'Matt Redman',
      originalKey: 'B',
      bpm: 116,
      timeSignature: '4/4',
      genre: 'Rock',
      content: '''{title: Blessed Be Your Name}
{artist: Matt Redman}
{key: B}

[Verse 1]
[B]Blessed be Your [F#]name in the land that is [G#m]plentiful
Where Your streams of a[E]bundance flow, blessed be Your [B]name

[Chorus]
Every blessing You [B]pour out I'll [F#]turn back to praise
When the darkness [G#m]closes in, Lord, [E]still I will say
Blessed be the [B]name of the [F#]Lord''',
      ccliNumber: '3798438',
      thumbnailUrl: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_b03',
      title: 'Build My Life',
      artist: 'Housefires / Pat Barrett',
      originalKey: 'G',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Build My Life}
{artist: Housefires}
{key: G}

[Verse 1]
[G]Worthy of every [C]song we could ever sing
[G/B]Worthy of all the [C]praise we could ever bring
[G]Worthy of every [C]breath we could ever breathe
We live for [G/B]You [C]

[Chorus]
[C]Holy, there is no one [Am7]like You
There is none be[G]side You
Open up my [Em7]eyes in wonder
And [C]show me who You are and [Am7]fill me
With Your heart and [G]lead me
In Your love to [Em7]those around me''',
      ccliNumber: '7070345',
      thumbnailUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
    ),
    // C
    SongModel(
      id: 'online_curated_c01',
      title: 'Cornerstone',
      artist: 'Hillsong Worship',
      originalKey: 'C',
      bpm: 71,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Cornerstone}
{artist: Hillsong Worship}
{key: C}

[Verse 1]
My [C]hope is built on nothing less
Than [F]Jesus' blood and [G]righteousness
I [Am]dare not trust the sweetest frame
But [F]wholly [G]trust in Jesus' [C]Name

[Chorus]
Christ a[F]lone, Corner[Am]stone [G]
Weak made [F]strong in the [Am]Savior's [G]love
Through the [C/E]storm, [F]He is [Am]Lord
Lord of [G]all [C]''',
      ccliNumber: '6158927',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    // D
    SongModel(
      id: 'online_curated_d01',
      title: 'Do It Again',
      artist: 'Elevation Worship',
      originalKey: 'Bb',
      bpm: 86,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: Do It Again}
{artist: Elevation Worship}
{key: Bb}

[Verse 1]
[Bb]Walking around these walls, I thought by [Eb]now they'd fall
But You have [Gm]never failed me [Eb]yet
[Bb]Waiting for change to come, knowing the [Eb]battle's won
For You have [Gm]never failed me [Eb]yet

[Chorus]
[Bb/D]Your promise still [Eb]stands, great is Your [Bb/D]faithfulness, [Eb]faithfulness
[Bb/D]I'm still in Your [Eb]hands, this is my [Gm]confidence
You've [F]never failed me [Bb]yet''',
      ccliNumber: '7067555',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    // E
    SongModel(
      id: 'online_curated_e01',
      title: 'Ever Be',
      artist: 'Bethel Music / Kalley Heiligenthal',
      originalKey: 'D',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Ever Be}
{artist: Bethel Music}
{key: D}

[Verse 1]
Your [D]love is devoted like a [G]ring of solid gold
Like a [Bm]vow that is tested like a [A]covenant of old

[Chorus]
Your praise will [G]ever be on my [D]lips, ever be on my [Bm]lips
Your praise will [G]ever be on my [D]lips, ever be on my [A]lips''',
      ccliNumber: '7030065',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    // F
    SongModel(
      id: 'online_curated_f01',
      title: 'Forever (We Sing Hallelujah)',
      artist: 'Kari Jobe / Brian Johnson',
      originalKey: 'G',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Forever (We Sing Hallelujah)}
{artist: Kari Jobe}
{key: G}

[Verse 1]
The [G]moon and stars they wept, the [D]morning sun was dead
The [Em]Savior of the world was [C]fallen
His [G]body on the cross, His [D]blood poured out for us
The [Em]weight of every curse up[C]on Him

[Chorus]
For[G]ever He is glorified, for[D]ever He is lifted high
For[Em]ever He is risen, He is a[C]live, He is alive!''',
      ccliNumber: '7001228',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    // G
    SongModel(
      id: 'online_curated_g01',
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
I will [Fm]sing of the [Db]goodness [Eb]of [Ab]God''',
      ccliNumber: '7117726',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_g02',
      title: 'Graves Into Gardens',
      artist: 'Elevation Worship / Brandon Lake',
      originalKey: 'B',
      bpm: 70,
      timeSignature: '6/8',
      genre: 'Rock',
      content: '''{title: Graves Into Gardens}
{artist: Elevation Worship}
{key: B}

[Chorus]
Oh there's [B]nothing better than You
There's [G#m]nothing better than You
Lord there's [E]nothing, nothing is better than [B]You''',
      ccliNumber: '7138219',
      thumbnailUrl: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_g03',
      title: 'Great Are You Lord',
      artist: 'All Sons & Daughters',
      originalKey: 'A',
      bpm: 72,
      timeSignature: '6/8',
      genre: 'Worship',
      content: '''{title: Great Are You Lord}
{artist: All Sons & Daughters}
{key: A}

[Verse]
You give [D]life, You are [F#m]love
You bring [E]light to the darkness
You give [D]hope, You re[F#m]store
Every [E]heart that is broken
[D]Great are [F#m]You, [E]Lord

[Chorus]
It's Your [D]breath in our [F#m]lungs
So we [E]pour out our praise, we pour out our praise
It's Your [D]breath in our [F#m]lungs
So we [E]pour out our praise to You only''',
      ccliNumber: '6460220',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    // H
    SongModel(
      id: 'online_curated_h01',
      title: 'Heart of Worship',
      artist: 'Matt Redman',
      originalKey: 'D',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Heart of Worship}
{artist: Matt Redman}
{key: D}

[Chorus]
I'm coming [D]back to the heart of [A/C#]worship
And it's [Em7]all about You, [G]it's all about [A]You, Jesus
I'm [D]sorry, Lord, for the thing I've [A/C#]made it
When it's [Em7]all about You, [G]it's all about [A]You, [D]Jesus''',
      ccliNumber: '2296522',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_h02',
      title: 'Holy Forever',
      artist: 'Chris Tomlin / Bethel Music',
      originalKey: 'Db',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Holy Forever}
{artist: Chris Tomlin}
{key: Db}

[Chorus]
Hear the [Gb]sound of voices [Db]singing to the [Bbm]King of [Ab]Kings
Hear the [Gb]sound of praise [Db]rising, Holy [Bbm]Forev[Ab]er
And the [Gb]angels cry, [Bbm]Holy
All cre[Ab]ation cries, [Db/F]Holy
You are [Gb]lifted high, [Bbm]Holy
Holy [Ab]forever''',
      ccliNumber: '7201044',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_h03',
      title: 'How Great Is Our God',
      artist: 'Chris Tomlin',
      originalKey: 'G',
      bpm: 78,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: How Great Is Our God}
{artist: Chris Tomlin}
{key: G}

[Chorus]
How [G]great is our God, sing with me
How [Em7]great is our God, and all will see
How [C]great, how [D]great is our [G]God''',
      ccliNumber: '4348399',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    // I
    SongModel(
      id: 'online_curated_i01',
      title: 'I Speak Jesus',
      artist: 'Charity Gayle',
      originalKey: 'E',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: I Speak Jesus}
{artist: Charity Gayle}
{key: E}

[Chorus]
'Cause Your [E]name is power, Your name is healing
Your [C#m]name is life
Break every [A]stronghold, shine through the [B]shadows
Burn like a [E]fire''',
      ccliNumber: '7137994',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    // J
    SongModel(
      id: 'online_curated_j01',
      title: 'Jesus Paid It All',
      artist: 'Kristian Stanfill / Passion',
      originalKey: 'B',
      bpm: 76,
      timeSignature: '3/4',
      genre: 'Grace',
      content: '''{title: Jesus Paid It All}
{artist: Kristian Stanfill}
{key: B}

[Chorus]
[B]Jesus paid it [G#m]all, [B/F#]all to Him I [F#]owe
[B]Sin had left a [E]crimson stain, He [B/F#]washed it [F#]white as [B]snow''',
      ccliNumber: '4689508',
      thumbnailUrl: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
    // K
    SongModel(
      id: 'online_curated_k01',
      title: 'King of Kings',
      artist: 'Hillsong Worship',
      originalKey: 'D',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: King of Kings}
{artist: Hillsong Worship}
{key: D}

[Chorus]
Praise the [D]Father, praise the [G]Son
Praise the [Bm]Spirit, three in [A]one
God of [D]Glory, Majesty [G]
Praise for[Bm]ever to the [A]King of [D]Kings''',
      ccliNumber: '7127647',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    // L
    SongModel(
      id: 'online_curated_l01',
      title: 'Living Hope',
      artist: 'Phil Wickham',
      originalKey: 'Eb',
      bpm: 71,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: Living Hope}
{artist: Phil Wickham}
{key: Eb}

[Chorus]
Halle[Ab]lujah, [Eb]praise the One who [Bb]set me [Cm]free
Halle[Ab]lujah, [Eb]death has lost its [Bb]grip on me
You have [Ab]broken every [Eb]chain
There's sal[Bb]vation in Your [Cm]Name
Jesus [Ab]Christ, my [Bb]living [Eb]hope''',
      ccliNumber: '7106807',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_l02',
      title: 'Lion and the Lamb',
      artist: 'Bethel Music / Leeland',
      originalKey: 'B',
      bpm: 104,
      timeSignature: '4/4',
      genre: 'Rock',
      content: '''{title: Lion and the Lamb}
{artist: Bethel Music}
{key: B}

[Chorus]
Our God is the [B]Lion, the Lion of Judah
He's roaring with [E]power and fighting our battles
And [G#m]every knee will [F#]bow before [E]Him
Our God is the [G#m]Lamb, the Lamb that was [F#]slain
For the sins of the [E]world, His blood breaks the chains
And [G#m]every knee will [F#]bow before the [E]Lion and the Lamb''',
      ccliNumber: '7038282',
      thumbnailUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
    ),
    // M
    SongModel(
      id: 'online_curated_m01',
      title: 'Mighty to Save',
      artist: 'Hillsong Worship / Reuben Morgan',
      originalKey: 'A',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: Mighty to Save}
{artist: Hillsong Worship}
{key: A}

[Chorus]
[D]Savior, He can move the [A]mountains
My God is [F#m]mighty to save, He is [E]mighty to save
[D]Forever, Author of Sal[A]vation
He rose and [F#m]conquered the grave, Jesus [E]conquered the grave''',
      ccliNumber: '4591782',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    // N
    SongModel(
      id: 'online_curated_n01',
      title: 'No Longer Slaves',
      artist: 'Bethel Music / Jonathan David Helser',
      originalKey: 'Bb',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Grace',
      content: '''{title: No Longer Slaves}
{artist: Bethel Music}
{key: Bb}

[Chorus]
I'm no longer a [Eb]slave to fear [F]
I am a [Bb]child of God [Gm]
I'm no longer a [Eb]slave to fear [F]
I am a [Bb]child of God''',
      ccliNumber: '7030123',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    // O
    SongModel(
      id: 'online_curated_o01',
      title: 'Oceans (Where Feet May Fail)',
      artist: 'Hillsong UNITED',
      originalKey: 'D',
      bpm: 66,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Oceans (Where Feet May Fail)}
{artist: Hillsong UNITED}
{key: D}

[Chorus]
[G]And I will [D]call upon Your [A]name
[G]And keep my [D]eyes above the [A]waves
When oceans [G]rise, my soul will [D]rest in Your em[A]brace
For I am [G]Yours and [A]You are [Bm]mine''',
      ccliNumber: '6428767',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_o02',
      title: 'O Praise the Name (Anástasis)',
      artist: 'Hillsong Worship',
      originalKey: 'C',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: O Praise the Name}
{artist: Hillsong Worship}
{key: C}

[Chorus]
O praise the [C]Name of the Lord our [F]God
O praise His [Am]Name for[G]evermore
For endless [C/E]days we will sing Your [F]praise
Oh [Am]Lord, oh [G]Lord our [C]God''',
      ccliNumber: '7037787',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    // P
    SongModel(
      id: 'online_curated_p01',
      title: 'Praise You Anywhere',
      artist: 'Brandon Lake',
      originalKey: 'Db',
      bpm: 110,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: Praise You Anywhere}
{artist: Brandon Lake}
{key: Db}

[Chorus]
I'll praise You on the [Gb]mountain, I'll praise You in the [Db]valley
I'll praise You in the [Bbm]fire, I'll praise You in the [Ab]dark
I'm gonna praise You [Gb]anywhere, anywhere, [Db]anywhere!''',
      ccliNumber: '7219967',
      thumbnailUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
    ),
    // Q
    SongModel(
      id: 'online_curated_q01',
      title: 'Quiet Waters (Psalm 23)',
      artist: 'Shane & Shane',
      originalKey: 'G',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Acoustic',
      content: '''{title: Quiet Waters}
{artist: Shane & Shane}
{key: G}

[Chorus]
[G]The Lord is my Shepherd, [C]I shall not want
[Em]He leads me beside [D]quiet waters
[G]He restores my soul, [C]He leads my way
[Em]For His Name's sake, [D]all my days''',
      ccliNumber: '7112345',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    // R
    SongModel(
      id: 'online_curated_r01',
      title: 'Reckless Love',
      artist: 'Cory Asbury / Bethel Music',
      originalKey: 'Gb',
      bpm: 68,
      timeSignature: '6/8',
      genre: 'Worship',
      content: '''{title: Reckless Love}
{artist: Cory Asbury}
{key: Gb}

[Chorus]
Oh, the [Ebm]overwhelming, [Db]never-ending, [B]reckless love of [Gb]God
Oh, it [Ebm]chases me down, [Db]fights 'til I'm found, [B]leaves the ninety-[Gb]nine
I couldn't [Ebm]earn it, and I don't de[Db]serve it, still You [B]give Yourself a[Gb]way
Oh, the [Ebm]overwhelming, [Db]never-ending, [B]reckless love of [Gb]God''',
      ccliNumber: '7089641',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_r02',
      title: 'Revelation Song',
      artist: 'Kari Jobe / Gateway Worship',
      originalKey: 'D',
      bpm: 62,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Revelation Song}
{artist: Kari Jobe}
{key: D}

[Chorus]
[D]Holy, Holy, [Am7]Holy is the [C]Lord God Al[G]mighty
Who was and [D]is and is to [Am7]come
With all cre[C]ation I sing praise to the [G]King of Kings
You are my [D]everything and [Am7]I will adore [C]You [G]''',
      ccliNumber: '4447960',
      thumbnailUrl: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
    // S
    SongModel(
      id: 'online_curated_s01',
      title: 'Same God',
      artist: 'Elevation Worship / Jonsal Barrientes',
      originalKey: 'Db',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Same God}
{artist: Elevation Worship}
{key: Db}

[Chorus]
[Db]O God, my God, I need You
[Bbm]O God, my God, I need You now
[Gb]How I need You [Db]now
O [Db]Rock, O Rock of ages
I'm [Bbm]standing on Your faithfulness
On Your [Gb]faithfulness [Db]''',
      ccliNumber: '7183537',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    // T
    SongModel(
      id: 'online_curated_t01',
      title: 'The Blessing',
      artist: 'Kari Jobe / Cody Carnes / Elevation',
      originalKey: 'B',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: The Blessing}
{artist: Kari Jobe}
{key: B}

[Chorus]
[B]Amen, [G#m]Amen, [E]A[F#]men
[B]Amen, [G#m]Amen, [E]A[F#]men''',
      ccliNumber: '7147007',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    // U
    SongModel(
      id: 'online_curated_u01',
      title: 'Unstoppable God',
      artist: 'Elevation Worship',
      originalKey: 'G',
      bpm: 128,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{title: Unstoppable God}
{artist: Elevation Worship}
{key: G}

[Chorus]
[G]Unstoppable God, [D]let Your glory go on and on
[Em]Impossible things, in Your [C]Name they shall be done
[G]Unstoppable God!''',
      ccliNumber: '7011436',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    // V
    SongModel(
      id: 'online_curated_v01',
      title: 'Voice of Truth',
      artist: 'Casting Crowns',
      originalKey: 'D',
      bpm: 76,
      timeSignature: '4/4',
      genre: 'Acoustic',
      content: '''{title: Voice of Truth}
{artist: Casting Crowns}
{key: D}

[Chorus]
But the [G]Voice of Truth tells me a [D]different story
The [G]Voice of Truth says do not be a[D]fraid
And the [G]Voice of Truth says this is for My [D]glory
Out of [Em]all the voices [G]calling out to [A]me
I will choose to [G]listen to the [D]Voice of Truth''',
      ccliNumber: '4196620',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    // W
    SongModel(
      id: 'online_curated_w01',
      title: 'Way Maker',
      artist: 'Sinach / Leeland',
      originalKey: 'E',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Way Maker}
{artist: Sinach}
{key: E}

[Chorus]
You are [A]Way Maker, Miracle Worker, [E]Promise Keeper
Light in the darkness, [B]my God, that is who You [C#m]are''',
      ccliNumber: '7115744',
      thumbnailUrl: 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_w02',
      title: 'What a Beautiful Name',
      artist: 'Hillsong Worship / Brooke Ligertwood',
      originalKey: 'D',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: What a Beautiful Name}
{artist: Hillsong Worship}
{key: D}

[Chorus 1]
What a beautiful Name it [D]is, what a beautiful Name it [A]is
The Name of [Bm]Jesus [A]Christ my [G]King
What a beautiful Name it [D/F#]is, nothing compares to [A]this
What a beautiful Name it [Bm]is, the [A]Name of [G]Jesus''',
      ccliNumber: '7068424',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_w03',
      title: 'Worthy Is the Lamb',
      artist: 'Hillsong Worship / Darlene Zschech',
      originalKey: 'G',
      bpm: 66,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Worthy Is the Lamb}
{artist: Hillsong Worship}
{key: G}

[Chorus]
[C]Worthy is the [G/B]Lamb seated [Am7]on the [D]throne
[C]Crown You now with [G/B]many crowns, You [Am7]reign victo[D]rious
[G]High and lifted [D/F#]up, [C/E]Jesus, Son of [D]God
The [C]Darling of [G/B]Heaven crucified, [Am7]worthy [D]is the [G]Lamb''',
      ccliNumber: '3217555',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    // X
    SongModel(
      id: 'online_curated_x01',
      title: 'X (Christ) Be Magnified',
      artist: 'Cody Carnes / Cory Asbury',
      originalKey: 'A',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Christ Be Magnified}
{artist: Cody Carnes}
{key: A}

[Chorus]
[A]Oh Christ be magnified, let [D]His praise arise
[F#m]Christ be magnified in [E]me
[A]Oh Christ be magnified, from the [D]altar to the skies
[F#m]Christ be magnified in [E]me [A]''',
      ccliNumber: '7139866',
      thumbnailUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
    ),
    // Y
    SongModel(
      id: 'online_curated_y01',
      title: 'Yahweh (Holy Is Your Name)',
      artist: 'Elevation Worship / Chris Brown',
      originalKey: 'B',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{title: Yahweh}
{artist: Elevation Worship}
{key: B}

[Chorus]
[B]Yahweh, Yahweh, [G#m]Holy is Your [F#]Name
[E]I will bow down, [B]I will praise You
[B]Yahweh, Yahweh, [G#m]forever You will [F#]reign
[E]Holy is Your [B]Name''',
      ccliNumber: '7160001',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    // Z
    SongModel(
      id: 'online_curated_z01',
      title: 'Zion (Relentless / Aftermath)',
      artist: 'Hillsong UNITED',
      originalKey: 'C',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Contemporary',
      content: '''{title: Zion}
{artist: Hillsong UNITED}
{key: C}

[Chorus]
[C]With everything, with [G]everything
[Am]We will shout for Your [F]glory
[C]With everything, with [G]everything
[Am]We will shout for Your [F]glory [C]''',
      ccliNumber: '6428450',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),

    // =========================================================================
    // TAGALOG WORSHIP CATALOG (12 Beloved Filipino Worship Songs)
    // =========================================================================
    SongModel(
      id: 'online_curated_tl_01',
      title: 'Banal Mong Tahanan',
      artist: 'Musikatha',
      originalKey: 'G',
      bpm: 66,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Banal Mong Tahanan}
{artist: Musikatha}
{key: G}

[Verse]
Ang [G]puso ko'y dinu[Bm]dulog sa [C]Iyo
Nagpa[Am]pakumbaba, nagsusuma[D]mo
[G]Paging dapating [Bm]Mo ikaw ay [C]mamasdan
[Am]Makaniig Ka at sa [D]Iyo ay pumisan

[Chorus]
Loobin [G]Mong ang buhay ko'y maging [Bm]banal Mong tahanan
Luk[C]lukan ng Iyong wagas na pag[D]sinta
Daluyan [G]ng walang hanggang mga [Bm]papuri't pagsamba
Magha[C]ri Ka O Diyos nga[D]yon at kailan[G]man''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_02',
      title: 'Dakilang Katapatan',
      artist: 'Papuri Singers / Arnel de Pano',
      originalKey: 'C',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Dakilang Katapatan}
{artist: Papuri Singers}
{key: C}

[Verse]
Sadyang kay [C]buti ng ating [Em]Panginoon
Magta[F]tatapat sa habang pana[G]hon
Maging sa [C]kabila ng ating [Em]pagkukulang
Bi[F]yaya Niya'y patuloy na la[G]an

[Chorus]
Dakila [C]Ka, O [Em]Diyos, tapat Ka [F]ngang tunay
Magmu[Dm]la pa sa ugat ng a[G]ming lahi
Mundo'y magu[C]naw man, maaasa[Em]han Kang lagi
Maging hang[F]gang wakas nitong bu[G]hay, Kaya O [C]Diyos Kita'y laging pupurihin''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_03',
      title: 'Diyos Ay Pag-Ibig',
      artist: 'Papuri Singers',
      originalKey: 'G',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Diyos Ay Pag-Ibig}
{artist: Papuri Singers}
{key: G}

[Verse]
Pag-i[G]big ang siyang pumukaw
Sa [Em]ating puso at kaluluwa
Ang siyang nag[C]dulot sa ating buhay
Ng gin[Am]tong aral at pag-a[D]sa

[Chorus]
Sikapin [G]sa ating pagsuyo
Ating i[Em]kalat sa buong mundo
Pag-ibig [C]ni Hesus ang siyang suma[Am]kop
Sa ba[D]wat pusong uhaw sa pagsu[G]yo''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_04',
      title: 'Ikaw Ang Lahat Sa Akin',
      artist: 'Faithmusic Manila',
      originalKey: 'D',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Ikaw Ang Lahat Sa Akin}
{artist: Faithmusic Manila}
{key: D}

[Chorus]
Ikaw [D]ang lahat sa [A/C#]akin
Ikaw [Bm]ang kalakasan [G]ko
Sa ba[D]wat araw ng aking [A]buhay
Pupu[G]rihin at sasambahin [A]Kita, O [D]Diyos''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_05',
      title: 'Karapat-dapat',
      artist: 'Victory Worship',
      originalKey: 'E',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Karapat-dapat}
{artist: Victory Worship}
{key: E}

[Chorus]
Karapat-[E]dapat Kang sambahin
Karapat-[B]dapat Kang purihin
[C#m]Panginoon ng lahat ng [A]nilalang
Ita[E]taas ang Iyong [B]ngalan
Magpakailan[A]man''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_06',
      title: 'Kasama Natin Ang Diyos',
      artist: 'Musikatha',
      originalKey: 'D',
      bpm: 118,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{language: Tagalog}
{title: Kasama Natin Ang Diyos}
{artist: Musikatha}
{key: D}

[Chorus]
Kasa[D]ma natin ang Diyos, hindi [G]ako mangangamba
Hindi [Bm]ako mababalisa, kasa[A]ma natin ang Diyos
Kasa[D]ma natin ang Diyos, hindi [G]ako malulungkot
Hindi [Bm]ako matatakot, kasa[A]ma natin ang [D]Diyos''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_07',
      title: 'Kay Buti-Buti Mo Panginoon',
      artist: 'Pastor Boy Baldomaro',
      originalKey: 'C',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Kay Buti-Buti Mo Panginoon}
{artist: Pastor Boy Baldomaro}
{key: C}

[Verse]
Kay buti-[C]buti Mo, [Em]Panginoon
Sa lahat ng [F]oras, sa bawat [G]araw
Ika'y [C]laging tapat kung [Em]magmahal
Ang Iyong ka[F]awaan ay magpawalang [G]hanggan

[Chorus]
Pinu[F]puri, sina[G]samba Kita
Dakilang [Em]Diyos at Pangino[Am]on
Tunay [Dm]ngang Ika'y walang katu[G]lad
Tunay [Dm]ngang Ika'y di nagba[G]bago
Mabuting [F]Diyos na sa [G]ami'y nagmama[C]hal''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_08',
      title: 'Lilim',
      artist: 'Victory Worship',
      originalKey: 'C',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Lilim}
{artist: Victory Worship}
{key: C}

[Verse]
Pangi[C]noon ang nais ko
Kaganda[F]han Mo ay pagmasdan
Ang pag-[Am]ibig Mo sa buhay ko
Ay hin[G]di magbabago

[Chorus]
Sa [C]lilim Mo ako'y magpapahinga
Sa piling [F]Mo'y walang pangangamba
Ikaw [Am]ang Diyos na laging tapat
Sa bu[G]hay ko'y sapat na [C]sapat''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_09',
      title: 'Pupurihin Ka Sa Awit',
      artist: 'Musikatha',
      originalKey: 'G',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Pupurihin Ka Sa Awit}
{artist: Musikatha}
{key: G}

[Chorus]
Pupuri[G]hin Ka sa awit, itata[C]as ang aking tinig
Ita[Am]tanghal sa buhay ko'y tanging [D]Ikaw, O Diyos
Higit pa [G]sa kalangitan ang Iyong ka[C]luwalhatian
Kada[Am]kilaan Mo'y di mapapanta[D]yan, O [G]Diyos''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_10',
      title: 'Sa Presensya Mo',
      artist: 'Rommel Guevara',
      originalKey: 'D',
      bpm: 66,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Sa Presensya Mo}
{artist: Rommel Guevara}
{key: D}

[Chorus]
Sa presen[D]sya Mo'y may kagalakan
Sa presen[G]sya Mo'y may kapayapaan
Sa presen[Bm]sya Mo'y nararanasan
Ang wagas na pag-[A]ibig Mo, Pangi[D]noon''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_11',
      title: 'Sukdulang Biyaya',
      artist: 'Musikatha',
      originalKey: 'A',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Grace',
      content: '''{language: Tagalog}
{title: Sukdulang Biyaya}
{artist: Musikatha}
{key: A}

[Chorus]
Buhay [A]ko'y inalay Mo sa krus ng Kal[D]baryo
Dugo [F#m]Mo ang naghugas sa kasala[E]nan ko
Sukdu[A]lang biyaya, walang hanggang pag-[D]ibig
Salamat [Bm]Panginoon sa buhay na [E]walang hang[A]gan''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_tl_12',
      title: 'Tapat Kailanman',
      artist: 'Musikatha',
      originalKey: 'G',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Tagalog}
{title: Tapat Kailanman}
{artist: Musikatha}
{key: G}

[Chorus]
Tapat Ka [G]nga, O Panginoon
Sa ba[C]wat pangako Mo
Hindi Ka [Em]nagbabago, noon, nga[D]yon, magpakailanman
Ikaw ang [C]Diyos na tapat kailan[G]man''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),

    // =========================================================================
    // BISAYA / CEBUANO WORSHIP CATALOG (12 Beloved Bisaya Worship Songs)
    // =========================================================================
    SongModel(
      id: 'online_curated_ceb_01',
      title: 'Daygon Ikaw',
      artist: 'Victory Band',
      originalKey: 'G',
      bpm: 112,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{language: Bisaya}
{title: Daygon Ikaw}
{artist: Victory Band}
{key: G}

[Chorus]
Daygon I[G]kaw, O Ginoo nga labing gam[C]hanan
Daygon I[Em]kaw sa tibuok nakong kasingka[D]sing
Magada[G]yeg ako kanimo sa tanang pana[C]hon
Kay I[Am]kaw ang akong [D]Diyos nga tinu[G]od''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_02',
      title: 'Ginoo Ikaw Lamang',
      artist: 'Bisaya Worship',
      originalKey: 'D',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Ginoo Ikaw Lamang}
{artist: Bisaya Worship}
{key: D}

[Chorus]
Ginoo I[D]kaw lamang ang akong gisaligan
Sa matag [G]adlaw sa akong kinabuhi
Wala nay [Bm]lain pa nga makalabaw Kani[A]mo
Ginoo I[G]kaw lamang ang akong [A]simba[D]hon''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_03',
      title: 'Gugma Mo',
      artist: 'Victory Band',
      originalKey: 'C',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Gugma Mo}
{artist: Victory Band}
{key: C}

[Chorus]
Ang gugma [C]Mo, Ginoo, walay katapusan
Ang grasya [F]Mo naghatag ug kagawasan
Sa matag [Am]pitik niining kasingkasing ko
Maga[G]dayeg ako sa dakong gugma [C]Mo''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_04',
      title: 'Himayaon Ka',
      artist: 'Bisaya Praise',
      originalKey: 'E',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{language: Bisaya}
{title: Himayaon Ka}
{artist: Bisaya Praise}
{key: E}

[Chorus]
Himaya[E]on Ka, O Diyos sa kahitas-an
Bayawon [B]Ka sa among mga pagdayeg
[C#m]Hari sa tanang mga hari
Himaya[A]on Ka karon ug hangtud sa [B]kahangturan''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_05',
      title: 'Ikaw Ang Kusog',
      artist: 'Victory Band',
      originalKey: 'G',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Ikaw Ang Kusog}
{artist: Victory Band}
{key: G}

[Chorus]
Ikaw ang [G]kusog sa akong kinabuhi
Ikaw ang [C]kalipay nga walay katapusan
Sa oras [Em]sa kalisod, Ikaw ang akong [D]dalangpanan
Ginoo I[C]kaw ang akong [D]kusog ug [G]kalipay''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_06',
      title: 'Kalipay Ko',
      artist: 'Bisaya Worship',
      originalKey: 'D',
      bpm: 116,
      timeSignature: '4/4',
      genre: 'Praise',
      content: '''{language: Bisaya}
{title: Kalipay Ko}
{artist: Bisaya Worship}
{key: D}

[Chorus]
Kalipay [D]ko ang pagdayeg Kanimo
Kalipay [G]ko ang pagsimba sa Ngalan Mo
Mag-awit [Bm]ako ug magmaya sa presensya [A]Mo
Kay I[G]kaw ang akong Ginoo ug [A]Manlulu[D]was''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_07',
      title: 'Kanimo Lamang',
      artist: 'Victory Band',
      originalKey: 'C',
      bpm: 66,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Kanimo Lamang}
{artist: Victory Band}
{key: C}

[Chorus]
Kanimo [C]lamang ihalad ang kinabuhi ko
Kanimo [F]lamang ang tibuok kong pagdayeg
O Gi[Am]noo, dawata kining kasingkasing ko
Mag-ala[G]gad Kanimo sa tibuok kong [C]kinabuhi''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_08',
      title: 'Kasingkasing Ko',
      artist: 'Cebuano Worship',
      originalKey: 'G',
      bpm: 68,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Kasingkasing Ko}
{artist: Cebuano Worship}
{key: G}

[Chorus]
Kasingka[G]sing ko nag-awit ug pagdayeg
Ngadto Ka[C]nimo, O Diyos nga mahigugmaon
Sa matag [Em]adlaw, imong gihatag ang [D]grasya
Salamat [C]Ginoo sa Imong dakong [G]gugma''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_09',
      title: 'Pagkaanindot',
      artist: 'Jerome Suson / Victory Band',
      originalKey: 'A',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Pagkaanindot}
{artist: Jerome Suson / Victory Band}
{key: A}

[Chorus]
Pagka-anin[A]dot sa presensya Mo, Ginoo
Pagka-anin[D]dot nga magsimba Kanimo
Wala nay [F#m]lain pang kalipay nga ikatandi
Sa kaa[E]yo ug gugma Mo, O [A]Diyos''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_10',
      title: 'Salamat Ginoo',
      artist: 'Bisaya Worship',
      originalKey: 'G',
      bpm: 74,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Salamat Ginoo}
{artist: Bisaya Worship}
{key: G}

[Chorus]
Salamat [G]Ginoo sa kinabuhi nga gihatag Mo
Salamat [C]Ginoo sa Imong walay katapusang grasya
Magada[Em]yeg ug magpasalamat ako Kani[D]mo
Sa tanang [C]kaayo nga Imong gi[D]buhat ka[G]nako''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_11',
      title: 'Takus Ka',
      artist: 'Victory Band',
      originalKey: 'E',
      bpm: 70,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Takus Ka}
{artist: Victory Band}
{key: E}

[Chorus]
Takus [E]Ka, O Ginoo, nga daygon ug simbahon
Takus [B]Ka nga bayawon sa tibuok kalibutan
[C#m]Ikaw ang Diyos nga labaw sa tanan
Takus [A]Ka, O Hesus, magpakailan[E]man''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    SongModel(
      id: 'online_curated_ceb_12',
      title: 'Walay Rason',
      artist: 'Victory Band',
      originalKey: 'C',
      bpm: 72,
      timeSignature: '4/4',
      genre: 'Worship',
      content: '''{language: Bisaya}
{title: Walay Rason}
{artist: Victory Band}
{key: C}

[Verse]
Walay [C]rason nga dili Ka daygon
Walay [F]rason nga dili Ka simbahon
Kay ang [Am]Imong gugma kanako
Nagpa[G]dayon hangtud karon

[Chorus]
Ikaw [C]lamang ang akong gisaligan
Ikaw [F]ang akong kalipay ug kusog
Walay [Am]makalabaw sa Imong kaayo
O Gi[G]noo, daygon I[C]kaw''',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
  ];

  @override
  Map<String, int> getCuratedLanguageCounts({String query = ''}) {
    final cleanQuery = query.trim().toLowerCase();
    final counts = <String, int>{
      'All': 0,
      SongLanguageHelper.tagalog: 0,
      SongLanguageHelper.bisaya: 0,
      SongLanguageHelper.english: 0,
    };

    for (final song in _curatedWorshipCatalog) {
      final matchesQuery = cleanQuery.isEmpty ||
          song.title.toLowerCase().contains(cleanQuery) ||
          song.artist.toLowerCase().contains(cleanQuery) ||
          song.content.toLowerCase().contains(cleanQuery);
      if (!matchesQuery) continue;

      counts['All'] = (counts['All'] ?? 0) + 1;
      final lang = SongLanguageHelper.resolveLanguage(song);
      counts[lang] = (counts[lang] ?? 0) + 1;
    }

    return counts;
  }

  @override
  Future<List<SongModel>> searchOnlineSongs(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
    String? language,
  }) async {
    final cleanQuery = query.trim().toLowerCase();
    final cleanStartsWith = startsWith?.trim().toUpperCase();
    final normalizedLanguage =
        (language != null && language.trim().isNotEmpty && language.toLowerCase() != 'all')
            ? (SongLanguageHelper.normalizeLanguage(language) ?? language.trim())
            : null;

    // 1. Filter our rich multilingual curated catalog (Tagalog, Bisaya, English)
    final allFiltered = <SongModel>[];
    for (final song in _curatedWorshipCatalog) {
      final matchesQuery = cleanQuery.isEmpty ||
          song.title.toLowerCase().contains(cleanQuery) ||
          song.artist.toLowerCase().contains(cleanQuery) ||
          (song.genre?.toLowerCase().contains(cleanQuery) ?? false) ||
          song.content.toLowerCase().contains(cleanQuery);

      final matchesLetter = cleanStartsWith == null ||
          cleanStartsWith.isEmpty ||
          (cleanStartsWith == '#'
              ? RegExp(r'^[^a-zA-Z]').hasMatch(song.title.trim())
              : song.title.trim().toUpperCase().startsWith(cleanStartsWith));

      final matchesLang = normalizedLanguage == null ||
          SongLanguageHelper.matchesLanguage(song, normalizedLanguage);

      if (matchesQuery && matchesLetter && matchesLang) {
        allFiltered.add(song);
      }
    }

    // 2. Query external LRCLIB open-source API if query is provided
    if (cleanQuery.isNotEmpty) {
      final queriesToTry = <String>[query.trim()];
      if (normalizedLanguage == SongLanguageHelper.tagalog &&
          !cleanQuery.contains('tagalog') &&
          !cleanQuery.contains('filipino')) {
        queriesToTry.add('${query.trim()} tagalog');
      } else if (normalizedLanguage == SongLanguageHelper.bisaya &&
          !cleanQuery.contains('bisaya') &&
          !cleanQuery.contains('cebuano')) {
        queriesToTry.add('${query.trim()} bisaya');
      }

      final externalDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 3),
        ),
      );

      for (int qIdx = 0; qIdx < queriesToTry.length; qIdx++) {
        // Skip secondary query if we already have plenty of matches
        if (qIdx > 0 && allFiltered.length >= 5) break;

        try {
          final response = await externalDio.get(
            'https://lrclib.net/api/search',
            queryParameters: {'q': queriesToTry[qIdx]},
          );

          if (response.statusCode == 200 && response.data is List) {
            final list = response.data as List<dynamic>;
            for (final item in list) {
              final trackName = item['trackName'] as String? ?? '';
              final artistName = item['artistName'] as String? ?? '';
              final rawLyrics = item['plainLyrics'] as String? ?? '';
              final id = 'lrclib_${item['id'] ?? trackName.hashCode}';

              if (trackName.isEmpty || artistName.isEmpty) continue;

              final exists = allFiltered.any((s) =>
                  s.title.toLowerCase() == trackName.toLowerCase() &&
                  s.artist.toLowerCase() == artistName.toLowerCase());
              if (exists) continue;

              final rawContent = rawLyrics.isNotEmpty
                  ? _formatRawLyricsToChordPro(trackName, artistName, rawLyrics)
                  : '[C]Lyrics loading for $trackName...';

              final candidate = SongModel(
                id: id,
                title: trackName,
                artist: artistName,
                originalKey: 'C',
                bpm: 72,
                timeSignature: '4/4',
                genre: 'Worship',
                content: rawContent,
                transposeOffset: 0,
                thumbnailUrl: SongArtworkHelper.pickCuratedUrl(
                  title: trackName,
                  genre: 'Worship',
                ),
              );

              final detectedLang = SongLanguageHelper.resolveLanguage(candidate);
              if (normalizedLanguage != null &&
                  detectedLang.toLowerCase() != normalizedLanguage.toLowerCase()) {
                continue;
              }

              final taggedContent = SongLanguageHelper.applyLanguageDirective(
                rawContent,
                detectedLang,
              );

              allFiltered.add(
                SongModel(
                  id: candidate.id,
                  title: candidate.title,
                  artist: candidate.artist,
                  originalKey: candidate.originalKey,
                  bpm: candidate.bpm,
                  timeSignature: candidate.timeSignature,
                  genre: candidate.genre,
                  content: taggedContent,
                  transposeOffset: 0,
                  thumbnailUrl: candidate.thumbnailUrl,
                ),
              );
            }
          }
        } catch (_) {
          // Fallback gracefully on timeout/offline
        }
      }
    }

    // 3. Sort Alphabetically by Title (A to Z, numbers first)
    allFiltered.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

    // 4. Apply Pagination
    final startIndex = (page - 1) * limit;
    if (startIndex >= allFiltered.length) {
      return [];
    }

    final endIndex = (startIndex + limit) > allFiltered.length
        ? allFiltered.length
        : startIndex + limit;

    return allFiltered.sublist(startIndex, endIndex);
  }

  @override
  Future<SongModel?> fetchSongDetails(String title, String artist) async {
    final list = await searchOnlineSongs('$title $artist', limit: 1);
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
