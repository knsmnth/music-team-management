import '../domain/entities/song.dart';

class DummySongData {
  static const List<String> filterCategories = [
    'All',
    'Worship',
    'Praise',
    'Grace',
    'Acoustic',
    'Rock',
  ];

  static final List<Song> songList = [
    Song(
      id: 'song_001',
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

[Bridge]
[E]Even when I don't see it, You're working
[B]Even when I don't feel it, You're working
[C#m]You never stop, You never stop working
[A]You never stop, You never stop working''',
      ccliNumber: '7115744',
      youtubeUrl: 'https://youtube.com/watch?v=example1',
      thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=300',
      updatedAt: DateTime(2026, 7, 20),
    ),
    Song(
      id: 'song_002',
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
      youtubeUrl: 'https://youtube.com/watch?v=example2',
      thumbnailUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=300',
      updatedAt: DateTime(2026, 7, 18),
    ),
    Song(
      id: 'song_003',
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

[Chorus]
Halle[Ab]lujah, [Eb]praise the One who [Bb]set me [Cm]free
Halle[Ab]lujah, [Eb]death has lost its [Bb]grip on me
You have [Ab]broken every [Eb]chain
There's sal[Bb]vation in Your [Cm]Name
Jesus [Ab]Christ, my [Bb]living [Eb]hope''',
      ccliNumber: '7106807',
      youtubeUrl: 'https://youtube.com/watch?v=example3',
      thumbnailUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=300',
      updatedAt: DateTime(2026, 7, 15),
    ),
    Song(
      id: 'song_004',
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
      youtubeUrl: 'https://youtube.com/watch?v=example4',
      thumbnailUrl: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&q=80&w=300',
      updatedAt: DateTime(2026, 7, 12),
    ),
  ];
}
