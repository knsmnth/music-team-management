import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../data/repositories/song_repository_impl.dart';
import '../domain/entities/song.dart';
import '../domain/providers/song_library_providers.dart';
import '../domain/services/chord_transposer.dart';
import 'widgets/chord_pro_view.dart';
import 'widgets/quick_chord_toolbar.dart';

class AddEditSongScreen extends ConsumerStatefulWidget {
  final Song? existingSong;

  const AddEditSongScreen({
    super.key,
    this.existingSong,
  });

  @override
  ConsumerState<AddEditSongScreen> createState() => _AddEditSongScreenState();
}

class _AddEditSongScreenState extends ConsumerState<AddEditSongScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _artistController;
  late final TextEditingController _bpmController;
  late final TextEditingController _ccliController;
  late final TextEditingController _contentController;

  late TabController _tabController;

  String _selectedKey = 'C';
  String _selectedGenre = 'Worship';
  String _selectedTimeSignature = '4/4';
  int _previewTransposeOffset = 0;

  bool _isSaving = false;

  static const List<String> _musicalKeys = [
    'C', 'C#', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'
  ];

  static const List<String> _genres = [
    'Worship', 'Praise', 'Grace', 'Acoustic', 'Rock', 'Hymn', 'Gospel', 'Contemporary'
  ];

  static const List<String> _timeSignatures = [
    '4/4', '6/8', '3/4', '2/4', '12/8'
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.existingSong;

    _titleController = TextEditingController(text: s?.title ?? '');
    _artistController = TextEditingController(text: s?.artist ?? '');
    _bpmController = TextEditingController(text: s?.bpm != null ? '${s!.bpm}' : '');
    _ccliController = TextEditingController(text: s?.ccliNumber ?? '');
    _contentController = TextEditingController(
      text: s?.content ?? _getInitialTemplate(),
    );

    if (s != null) {
      _selectedKey = s.originalKey.isNotEmpty ? s.originalKey : 'C';
      _selectedGenre = (s.genre != null && s.genre!.isNotEmpty) ? s.genre! : 'Worship';
      _selectedTimeSignature = s.timeSignature.isNotEmpty ? s.timeSignature : '4/4';
    }

    _tabController = TabController(length: 2, vsync: this);

    // Ensure live preview and tabs always sync when switching tabs or typing
    _tabController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });

    _contentController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  String _getInitialTemplate() {
    return '''[Verse 1]
[C]Your love is amazing, [G]steady and strong
[Am]Holding my life when the [F]journey is long

[Chorus]
[F]Great is Your [C]faithfulness, [G]Lord unto [Am]me
[F]Your grace and Your [C]mercy are [G]all that I [C]see

[Bridge]
[Am]I will praise You in the [F]morning
[C]I will praise You through the [G]night''';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _bpmController.dispose();
    _ccliController.dispose();
    _contentController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _insertTokenAtCursor(String token) {
    final text = _contentController.text;
    final selection = _contentController.selection;

    int start = selection.start;
    int end = selection.end;

    if (start < 0 || end < 0) {
      // If no cursor active, append to end
      start = text.length;
      end = text.length;
    }

    final newText = text.replaceRange(start, end, token);
    _contentController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + token.length),
    );

    setState(() {});
  }

  Future<void> _saveSong() async {
    if (!_formKey.currentState!.validate()) {
      _tabController.animateTo(0);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final now = DateTime.now();
      final bpmVal = int.tryParse(_bpmController.text.trim());

      final generatedId = widget.existingSong?.id ?? 'custom_${now.microsecondsSinceEpoch}';

      final song = Song(
        id: generatedId,
        title: _titleController.text.trim(),
        artist: _artistController.text.trim(),
        originalKey: _selectedKey,
        bpm: bpmVal,
        timeSignature: _selectedTimeSignature,
        genre: _selectedGenre,
        content: _contentController.text.trim(),
        transposeOffset: widget.existingSong?.transposeOffset ?? 0,
        ccliNumber: _ccliController.text.trim().isNotEmpty ? _ccliController.text.trim() : null,
        createdAt: widget.existingSong?.createdAt ?? now,
        updatedAt: now,
        isLocal: true,
      );

      final repo = ref.read(songRepositoryProvider);
      await repo.addSongToLibrary(song);
      ref.read(libraryRefreshTriggerProvider.notifier).state++;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.existingSong != null
                        ? 'Updated "${song.title}" in Song Library! 🎵'
                        : 'Added "${song.title}" to Song Library! 🎉',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save song: $e'),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEditing = widget.existingSong != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Song' : 'Create Custom Song',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveSong,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_rounded, size: 18),
              label: Text(
                'Save',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: const Color(0xFF94A3B8),
          tabs: const [
            Tab(icon: Icon(Icons.edit_note_rounded), text: 'Edit ChordPro'),
            Tab(icon: Icon(Icons.preview_rounded), text: 'Live Preview'),
          ],
        ),
      ),
      body: Form(
        key: _formKey,
        child: TabBarView(
          controller: _tabController,
          children: [
            // TAB 1: Metadata + ChordPro Editor
            _buildEditorTab(isDark),

            // TAB 2: Live Preview with Transposer
            _buildPreviewTab(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildEditorTab(bool isDark) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Title & Artist Row
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Song Title *',
                    hintText: 'e.g. Walay Rason',
                    prefixIcon: const Icon(Icons.music_note_rounded, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter song title' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _artistController,
                  decoration: InputDecoration(
                    labelText: 'Artist / Author *',
                    hintText: 'e.g. Victory Band',
                    prefixIcon: const Icon(Icons.person_rounded, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter artist name' : null,
                ),
                const SizedBox(height: 14),

                // 2. Key, Genre, BPM, Time Signature Row
                Row(
                  children: [
                    // Key Dropdown
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedKey,
                        decoration: InputDecoration(
                          labelText: 'Key',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: _musicalKeys
                            .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedKey = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Genre Dropdown
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedGenre,
                        decoration: InputDecoration(
                          labelText: 'Genre',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: _genres
                            .map((g) => DropdownMenuItem(value: g, child: Text(g, style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedGenre = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    // BPM
                    Expanded(
                      child: TextFormField(
                        controller: _bpmController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'BPM',
                          hintText: 'e.g. 72',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Time Signature
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedTimeSignature,
                        decoration: InputDecoration(
                          labelText: 'Time',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: _timeSignatures
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedTimeSignature = val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    // CCLI
                    Expanded(
                      child: TextFormField(
                        controller: _ccliController,
                        decoration: InputDecoration(
                          labelText: 'CCLI #',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. ChordPro Lyrics & Chords Text Area
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Lyrics & Chords (ChordPro)',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Tap chips to insert [Chords]',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _contentController,
                  maxLines: 18,
                  style: GoogleFonts.robotoMono(
                    fontSize: 14,
                    height: 1.4,
                    color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: '[Verse 1]\n[C]Amazing [G]grace how [Am]sweet the [F]sound...',
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter lyrics and chords' : null,
                ),
              ],
            ),
          ),
        ),

        // Docked Quick Chord Toolbar above keyboard
        QuickChordToolbar(
          selectedKey: _selectedKey,
          onInsertToken: _insertTokenAtCursor,
        ),
      ],
    );
  }

  Widget _buildPreviewTab(bool isDark) {
    final previewKey = ChordTransposer.transposeKey(_selectedKey, _previewTransposeOffset);
    final rawText = _contentController.text.trim();
    final contentToPreview = rawText.isNotEmpty
        ? rawText
        : 'No lyrics or chords entered yet. Tap "Edit ChordPro" to start typing.';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header info
          Text(
            _titleController.text.isNotEmpty ? _titleController.text : 'Untitled Song',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isDark ? AppTheme.textLight : AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _artistController.text.isNotEmpty ? _artistController.text : 'Unknown Artist',
            style: GoogleFonts.plusJakartaSans(fontSize: 14, color: const Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Chip(label: Text('Original Key: $_selectedKey', style: const TextStyle(fontSize: 12))),
              Chip(label: Text(_selectedGenre, style: const TextStyle(fontSize: 12))),
              if (_bpmController.text.isNotEmpty)
                Chip(label: Text('${_bpmController.text} BPM', style: const TextStyle(fontSize: 12))),
              Chip(label: Text('$_selectedTimeSignature Time', style: const TextStyle(fontSize: 12))),
            ],
          ),
          const SizedBox(height: 16),

          // Transposer Test Bar in Live Preview
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preview Transposition',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      _previewTransposeOffset == 0
                          ? 'Key: $_selectedKey'
                          : 'Shifted ${_previewTransposeOffset > 0 ? "+$_previewTransposeOffset" : _previewTransposeOffset} semitones',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                      onPressed: () {
                        setState(() {
                          _previewTransposeOffset = (_previewTransposeOffset - 1).clamp(-11, 11);
                        });
                      },
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 36),
                      alignment: Alignment.center,
                      child: Text(
                        previewKey,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                      onPressed: () {
                        setState(() {
                          _previewTransposeOffset = (_previewTransposeOffset + 1).clamp(-11, 11);
                        });
                      },
                    ),
                    if (_previewTransposeOffset != 0)
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        tooltip: 'Reset',
                        onPressed: () {
                          setState(() {
                            _previewTransposeOffset = 0;
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Live ChordPro Rendering Container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            child: ChordProView(
              content: contentToPreview,
              originalKey: _selectedKey,
              transposeOffset: _previewTransposeOffset,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
