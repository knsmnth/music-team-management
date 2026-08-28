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

  double _editorFontSize = 14.0;
  double _baseFontSize = 14.0;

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

    if (!selection.isValid || selection.start < 0) {
      _contentController.text = '$text$token';
      _contentController.selection = TextSelection.collapsed(
        offset: _contentController.text.length,
      );
      return;
    }

    final newText = text.replaceRange(selection.start, selection.end, token);
    _contentController.text = newText;
    _contentController.selection = TextSelection.collapsed(
      offset: selection.start + token.length,
    );
  }

  Future<void> _saveSong() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    final title = _titleController.text.trim();
    final artist = _artistController.text.trim();
    final bpm = int.tryParse(_bpmController.text.trim());
    final ccli = _ccliController.text.trim();
    final content = _contentController.text.trim();

    try {
      final repo = ref.read(songRepositoryProvider);
      final now = DateTime.now();

      final songToSave = (widget.existingSong != null)
          ? widget.existingSong!.copyWith(
              title: title,
              artist: artist,
              bpm: bpm,
              originalKey: _selectedKey,
              genre: _selectedGenre,
              timeSignature: _selectedTimeSignature,
              ccliNumber: ccli.isNotEmpty ? ccli : null,
              content: content,
              updatedAt: now,
            )
          : Song(
              id: 'custom_${now.microsecondsSinceEpoch}',
              title: title,
              artist: artist,
              bpm: bpm,
              originalKey: _selectedKey,
              genre: _selectedGenre,
              timeSignature: _selectedTimeSignature,
              ccliNumber: ccli.isNotEmpty ? ccli : null,
              content: content,
              createdAt: now,
              updatedAt: now,
              isLocal: true,
            );

      await repo.addSongToLibrary(songToSave);

      ref.read(libraryRefreshTriggerProvider.notifier).state++;
      ref.invalidate(allSongsProvider);
      ref.invalidate(filteredSongsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  widget.existingSong != null
                      ? 'Song updated successfully!'
                      : 'Custom song added to your Library!',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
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
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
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
          unselectedLabelColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(
              icon: Icon(Icons.edit_note_rounded, size: 20),
              text: 'Edit ChordPro',
            ),
            Tab(
              icon: Icon(Icons.preview_rounded, size: 20),
              text: 'Live Preview',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildEditTab(isDark),
          _buildPreviewTab(isDark),
        ],
      ),
    );
  }

  Widget _buildEditTab(bool isDark) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            physics: const BouncingScrollPhysics(),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Title & Artist Row
                  TextFormField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'Song Title *',
                      hintText: 'e.g. Walay Rason',
                      hintStyle: AppTheme.placeholderHintStyle(context),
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
                      hintStyle: AppTheme.placeholderHintStyle(context),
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
                            hintStyle: AppTheme.placeholderHintStyle(context),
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
                            hintText: 'e.g. 1234567',
                            hintStyle: AppTheme.placeholderHintStyle(context),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 3. ChordPro Lyrics & Chords Header with Font Size Zoom Controls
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
                      // Quick Font Zoom Controls
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: _editorFontSize > 11.0
                                  ? () => setState(() => _editorFontSize = (_editorFontSize - 1.5).clamp(11.0, 32.0))
                                  : null,
                              borderRadius: BorderRadius.circular(4),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                child: Text(
                                  'A-',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _editorFontSize > 11.0 ? AppTheme.primaryColor : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                '${_editorFontSize.round()}pt',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: _editorFontSize < 32.0
                                  ? () => setState(() => _editorFontSize = (_editorFontSize + 1.5).clamp(11.0, 32.0))
                                  : null,
                              borderRadius: BorderRadius.circular(4),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                child: Text(
                                  'A+',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _editorFontSize < 32.0 ? AppTheme.primaryColor : const Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '✌️ Pinch with 2 fingers to zoom font',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)).withValues(alpha: 0.5),
                        ),
                      ),
                      Text(
                        'Tap chips to insert [Chords]',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)).withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // 4. Two-Finger Pinch-to-Zoom GestureDetector on ChordPro Editor
                  GestureDetector(
                    onScaleStart: (details) {
                      _baseFontSize = _editorFontSize;
                    },
                    onScaleUpdate: (details) {
                      if (details.pointerCount >= 2) {
                        final newSize = (_baseFontSize * details.scale).clamp(11.0, 32.0);
                        if ((newSize - _editorFontSize).abs() > 0.25) {
                          setState(() {
                            _editorFontSize = newSize;
                          });
                        }
                      }
                    },
                    child: TextFormField(
                      controller: _contentController,
                      maxLines: 18,
                      style: TextStyle(
                        fontFamily: 'RobotoMono',
                        fontSize: _editorFontSize,
                        height: 1.4,
                        color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        hintText: '[Verse 1]\n[C]Amazing [G]grace how [Am]sweet the [F]sound...',
                        hintStyle: AppTheme.placeholderHintStyle(
                          context,
                          fontSize: _editorFontSize,
                          fontFamily: 'RobotoMono',
                        ),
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
                  ),
                ],
              ),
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

    return GestureDetector(
      onScaleStart: (details) {
        _baseFontSize = _editorFontSize;
      },
      onScaleUpdate: (details) {
        if (details.pointerCount >= 2) {
          final newSize = (_baseFontSize * details.scale).clamp(11.0, 32.0);
          if ((newSize - _editorFontSize).abs() > 0.25) {
            setState(() {
              _editorFontSize = newSize;
            });
          }
        }
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header info
            Text(
              _titleController.text.isNotEmpty ? _titleController.text : 'Untitled Song',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.textLight : AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _artistController.text.isNotEmpty ? _artistController.text : 'Unknown Artist',
              style: TextStyle(
                fontSize: 14,
                color: (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)).withValues(alpha: 0.6),
              ),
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
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        _previewTransposeOffset == 0
                            ? 'Key: $_selectedKey'
                            : 'Shifted ${_previewTransposeOffset > 0 ? "+$_previewTransposeOffset" : _previewTransposeOffset} semitones',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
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
                          style: const TextStyle(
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
                fontSize: _editorFontSize,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
