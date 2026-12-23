import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/responsive/adaptive_modal.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_theme.dart';
import '../../setlists/domain/services/youtube_metadata_service.dart';
import '../data/repositories/song_repository_impl.dart';
import '../domain/entities/song.dart';
import '../domain/providers/song_library_providers.dart';
import '../domain/services/chord_transposer.dart';
import '../domain/services/song_artwork_helper.dart';
import '../domain/services/song_language_helper.dart';
import '../domain/services/song_youtube_helper.dart';
import 'widgets/chord_pro_view.dart';
import 'widgets/quick_chord_toolbar.dart';
import 'widgets/song_cover_image.dart';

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
  final FocusNode _contentFocusNode = FocusNode();

  late TabController _tabController;

  String _selectedKey = 'C';
  String _selectedGenre = 'Worship';
  String _selectedLanguage = SongLanguageHelper.english;
  String _selectedTimeSignature = '4/4';
  int _previewTransposeOffset = 0;
  String? _selectedThumbnailUrl;
  List<SongYoutubeLink> _youtubeLinks = [];
  final ImagePicker _imagePicker = ImagePicker();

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
    final initialRaw = s != null
        ? SongLanguageHelper.stripLanguageDirective(s.content)
        : '';
    final strippedInitial = SongYoutubeHelper.extractAndStripRawYoutubeUrls(
      initialRaw,
      fallbackTitle: (s?.title.isNotEmpty ?? false) ? s!.title : 'YouTube Reference',
    );
    _contentController = TextEditingController(
      text: strippedInitial.cleanedContent,
    );

    if (s != null) {
      _selectedKey = s.originalKey.isNotEmpty ? s.originalKey : 'C';
      _selectedGenre = (s.genre != null && s.genre!.isNotEmpty) ? s.genre! : 'Worship';
      _selectedLanguage = SongLanguageHelper.resolveLanguage(s);
      _selectedTimeSignature = s.timeSignature.isNotEmpty ? s.timeSignature : '4/4';
      _selectedThumbnailUrl = s.thumbnailUrl;
      final mergedLinks = <SongYoutubeLink>[
        ...SongYoutubeHelper.extractLinks(s),
        ...strippedInitial.extractedLinks,
      ];
      final seenKeys = <String>{};
      _youtubeLinks = mergedLinks.where((l) => seenKeys.add(l.dedupeKey)).toList();
    }

    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _bpmController.dispose();
    _ccliController.dispose();
    _contentController.dispose();
    _contentFocusNode.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _insertTokenAtCursor(String rawToken) {
    final text = _contentController.text;
    final selection = _contentController.selection;
    final hasSelection = selection.isValid && selection.start >= 0;
    final start = hasSelection ? selection.start : text.length;
    final end = hasSelection ? selection.end : text.length;

    var token = rawToken;
    // Avoid prepending an extra blank line when inserting a section tag at
    // the start of the editor or on an already empty line.
    if (token.startsWith('\n') && (start == 0 || text[start - 1] == '\n')) {
      token = token.substring(1);
    }

    final newText = text.replaceRange(start, end, token);
    _contentController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
    _contentFocusNode.requestFocus();
  }

  void _showChordsDetectedSnackBar() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Detected & formatted pasted chords and lyrics!',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    if (raw.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Clipboard is empty'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    final converted = ChordTransposer.convertPastedToChordPro(raw);
    final stripped = _extractAndMergeYoutubeFromText(converted);
    _insertTokenAtCursor(stripped);

    if (stripped != raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n')) {
      _showChordsDetectedSnackBar();
    }
  }

  String _extractAndMergeYoutubeFromText(String rawText) {
    final fallbackTitle = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : 'YouTube Reference';
    final result = SongYoutubeHelper.extractAndStripRawYoutubeUrls(
      rawText,
      fallbackTitle: fallbackTitle,
    );
    if (result.extractedLinks.isNotEmpty) {
      final seen = _youtubeLinks.map((l) => l.dedupeKey).toSet();
      final newLinks = result.extractedLinks
          .where((l) => seen.add(l.dedupeKey))
          .toList();
      if (newLinks.isNotEmpty) {
        setState(() {
          _youtubeLinks = [..._youtubeLinks, ...newLinks];
        });
      }
    }
    return result.cleanedContent;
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
    final cleanedEditorText = _extractAndMergeYoutubeFromText(
      _contentController.text.trim(),
    );
    if (cleanedEditorText != _contentController.text.trim()) {
      _contentController.text = cleanedEditorText;
    }
    final content = SongLanguageHelper.applyLanguageDirective(
      cleanedEditorText,
      _selectedLanguage,
    );

    try {
      final repo = ref.read(songRepositoryProvider);
      final now = DateTime.now();

      final resolvedThumbnail = (_selectedThumbnailUrl != null &&
              _selectedThumbnailUrl!.trim().isNotEmpty)
          ? _selectedThumbnailUrl!.trim()
          : SongArtworkHelper.pickCuratedUrl(
              title: title,
              genre: _selectedGenre,
            );

      final baseSong = (widget.existingSong != null)
          ? widget.existingSong!.copyWith(
              title: title,
              artist: artist,
              bpm: bpm,
              originalKey: _selectedKey,
              genre: _selectedGenre,
              timeSignature: _selectedTimeSignature,
              ccliNumber: ccli.isNotEmpty ? ccli : null,
              thumbnailUrl: resolvedThumbnail,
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
              thumbnailUrl: resolvedThumbnail,
              content: content,
              createdAt: now,
              updatedAt: now,
              isLocal: true,
            );

      final songToSave = SongYoutubeHelper.withLinks(baseSong, _youtubeLinks);

      final saveResult = await repo.addSongToLibraryWithStatus(songToSave);

      ref.read(libraryRefreshTriggerProvider.notifier).state++;
      ref.invalidate(allSongsProvider);
      ref.invalidate(filteredSongsProvider);

      if (mounted) {
        final isEdit = widget.existingSong != null;
        final snackMessage = saveResult.syncedToCloud
            ? (isEdit
                ? 'Song updated in Team Library!'
                : 'Custom song added to Team Library!')
            : 'Saved locally only — ${saveResult.syncError ?? 'could not sync to Team Library.'}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  saveResult.syncedToCloud
                      ? Icons.check_circle_rounded
                      : Icons.cloud_off_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    snackMessage,
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: saveResult.syncedToCloud
                ? const Color(0xFF10B981)
                : const Color(0xFFD97706),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: saveResult.syncedToCloud ? 3 : 5),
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSideBySide =
            constraints.maxWidth >= ResponsiveBreakpoints.editorSplit;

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
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 18),
                  label: Text(
                    'Save',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
            bottom: isSideBySide
                ? PreferredSize(
                    preferredSize: const Size.fromHeight(1),
                    child: Divider(height: 1, color: AppTheme.dividerColor(context)),
                  )
                : TabBar(
                    controller: _tabController,
                    indicatorColor: AppTheme.primaryColor,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                    labelStyle: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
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
          body: isSideBySide
              ? ResponsiveCenter(
                  maxWidth: 1400,
                  expandHeight: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceColor(context),
                                border: Border(
                                  bottom: BorderSide(
                                    color: AppTheme.dividerColor(context),
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.edit_note_rounded,
                                    size: 18,
                                    color: AppTheme.accentColor(context),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Edit ChordPro',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryTextColor(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(child: _buildEditTab(isDark)),
                          ],
                        ),
                      ),
                      VerticalDivider(
                        width: 1,
                        color: AppTheme.dividerColor(context),
                      ),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceColor(context),
                                border: Border(
                                  bottom: BorderSide(
                                    color: AppTheme.dividerColor(context),
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.preview_rounded,
                                    size: 18,
                                    color: AppTheme.accentColor(context),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Live Preview',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryTextColor(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(child: _buildPreviewTab(isDark)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildEditTab(isDark),
                    _buildPreviewTab(isDark),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildEditTab(bool isDark) {
    final isCompactPhone = context.isCompactPhone;
    final keyDropdown = DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: _selectedKey,
      decoration: InputDecoration(
        labelText: 'Key',
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: _musicalKeys
          .map(
            (k) => DropdownMenuItem(
              value: k,
              child: Text(k, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _selectedKey = val);
      },
    );
    final genreDropdown = DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: _selectedGenre,
      decoration: InputDecoration(
        labelText: 'Genre',
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: _genres
          .map(
            (g) => DropdownMenuItem(
              value: g,
              child: Text(
                g,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _selectedGenre = val);
      },
    );
    final languageDropdown = DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: _selectedLanguage,
      decoration: InputDecoration(
        labelText: 'Language',
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: SongLanguageHelper.languageOptions
          .map(
            (lang) => DropdownMenuItem(
              value: lang,
              child: Text(
                lang,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _selectedLanguage = val);
      },
    );

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            physics: const BouncingScrollPhysics(),
            child: ResponsiveCenter(
              maxWidth: 780,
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

                    // 2. Key, Genre, Language (responsive wrap for compact phones)
                    if (isCompactPhone) ...[
                      Row(
                        children: [
                          Expanded(flex: 2, child: keyDropdown),
                          const SizedBox(width: 8),
                          Expanded(flex: 3, child: genreDropdown),
                        ],
                      ),
                      const SizedBox(height: 10),
                      languageDropdown,
                    ] else
                      Row(
                        children: [
                          Expanded(flex: 2, child: keyDropdown),
                          const SizedBox(width: 8),
                          Expanded(flex: 3, child: genreDropdown),
                          const SizedBox(width: 8),
                          Expanded(flex: 3, child: languageDropdown),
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
                          isExpanded: true,
                          initialValue: _selectedTimeSignature,
                          decoration: InputDecoration(
                            labelText: 'Time',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: _timeSignatures
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(t, overflow: TextOverflow.ellipsis),
                                ),
                              )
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
                  const SizedBox(height: 14),

                  // 2b. Song Cover Photo Picker Card
                  _buildCoverPhotoCard(isDark),
                  const SizedBox(height: 12),

                  // 2c. Reference YouTube Links Card
                  _buildYoutubeLinksCard(isDark),
                  const SizedBox(height: 20),

                  // 3. ChordPro Lyrics & Chords Header with Paste & Font Zoom Controls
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
                      // Quick Paste & Auto-Format Chords Button
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: _pasteFromClipboard,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: AppTheme.primaryColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.content_paste_rounded,
                                  size: 13,
                                  color: AppTheme.primaryColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Paste',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Quick Font Zoom Controls
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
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
                      Flexible(
                        child: Text(
                          '✌️ Pinch with 2 fingers to zoom font',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)).withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Tap chips to insert [Chords]',
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)).withValues(alpha: 0.5),
                          ),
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
                      focusNode: _contentFocusNode,
                      maxLines: 18,
                      inputFormatters: [
                        _ChordPasteAutoConvertFormatter(
                          onAutoConverted: _showChordsDetectedSnackBar,
                        ),
                      ],
                      onChanged: (value) {
                        final stripped = _extractAndMergeYoutubeFromText(value);
                        if (stripped != value) {
                          _contentController.value = TextEditingValue(
                            text: stripped,
                            selection: TextSelection.collapsed(
                              offset: stripped.length,
                            ),
                          );
                        }
                      },
                      style: TextStyle(
                        fontFamily: 'RobotoMono',
                        fontSize: _editorFontSize,
                        height: 1.4,
                        color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        hintText: '[Verse 1]\n[C]Amazing [G]grace how [Am]sweet the [F]sound...\n\nOr paste lyrics with chords above — auto-detected!',
                        hintStyle: AppTheme.placeholderHintStyle(
                          context,
                          fontSize: _editorFontSize,
                          fontFamily: 'RobotoMono',
                        ),
                        filled: true,
                        fillColor: isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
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
        ),

        // Docked Quick Chord Toolbar above keyboard
        QuickChordToolbar(
          selectedKey: _selectedKey,
          onInsertToken: _insertTokenAtCursor,
        ),
      ],
    );
  }

  Future<void> _pickCoverFromGallery() async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        imageQuality: 75,
      );
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        final base64Str = base64Encode(bytes);
        setState(() {
          _selectedThumbnailUrl = 'data:image/jpeg;base64,$base64Str';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not select photo: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openPresetCoverPicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 540,
      builder: (sheetContext) {
        return Container(
          height: adaptiveModalHeight(context, phoneFactor: 0.65, maxDesktopHeight: 580),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141C2F) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Choose Worship Cover',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.25,
                  ),
                  itemCount: SongArtworkHelper.presetCovers.length,
                  itemBuilder: (context, index) {
                    final preset = SongArtworkHelper.presetCovers[index];
                    final isSelected = _selectedThumbnailUrl == preset.url;
                    return InkWell(
                      onTap: () {
                        setState(() => _selectedThumbnailUrl = preset.url);
                        Navigator.pop(sheetContext);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.primaryColor
                                : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                            width: isSelected ? 2.5 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SongCoverImage(
                              thumbnailUrl: preset.url,
                              title: preset.label,
                              size: 140,
                              borderRadius: 0,
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                color: Colors.black.withValues(alpha: 0.55),
                                child: Text(
                                  preset.label,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openImageUrlDialog() {
    final controller = TextEditingController(
      text: (_selectedThumbnailUrl != null &&
              _selectedThumbnailUrl!.startsWith('http'))
          ? _selectedThumbnailUrl
          : '',
    );
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Cover Image URL',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'https://example.com/cover.jpg',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final url = controller.text.trim();
              if (url.isNotEmpty) {
                setState(() => _selectedThumbnailUrl = url);
              }
              Navigator.pop(dialogContext);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverPhotoCard(bool isDark) {
    final hasCustom = _selectedThumbnailUrl != null && _selectedThumbnailUrl!.trim().isNotEmpty;
    final previewTitle = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : 'Worship Song';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          SongCoverImage(
            thumbnailUrl: _selectedThumbnailUrl,
            title: previewTitle,
            genre: _selectedGenre,
            youtubeUrl: _youtubeLinks.isNotEmpty
                ? _youtubeLinks.first.url
                : widget.existingSong?.youtubeUrl,
            size: 56,
            borderRadius: 10,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Song Cover Photo',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasCustom
                      ? 'Custom photo selected'
                      : 'Auto-selected from $_selectedGenre covers',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppTheme.textSlate,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _CoverActionChip(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: _pickCoverFromGallery,
                    ),
                    _CoverActionChip(
                      icon: Icons.collections_outlined,
                      label: 'Presets',
                      onTap: _openPresetCoverPicker,
                    ),
                    _CoverActionChip(
                      icon: Icons.link_rounded,
                      label: 'URL',
                      onTap: _openImageUrlDialog,
                    ),
                    if (hasCustom)
                      _CoverActionChip(
                        icon: Icons.refresh_rounded,
                        label: 'Auto',
                        onTap: () => setState(() => _selectedThumbnailUrl = null),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYoutubeLinksCard(bool isDark) {
    final borderColor = isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0);
    final surfaceColor = isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.ondemand_video_rounded,
                size: 18,
                color: Color(0xFFEF4444),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Reference YouTube Links',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                    ),
                    if (_youtubeLinks.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_youtubeLinks.length}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _openAddYoutubeLinkModal,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.add_rounded,
                        size: 14,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'Add Link',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_youtubeLinks.isEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Add YouTube links here — they auto-sync to Setlist Builder when this song is picked.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: AppTheme.textSlate,
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Column(
              children: _youtubeLinks.asMap().entries.map((entry) {
                final index = entry.key;
                final link = entry.value;
                return Padding(
                  padding: EdgeInsets.only(bottom: index == _youtubeLinks.length - 1 ? 0 : 8),
                  child: InkWell(
                    onTap: () => YoutubeMetadataService.openVideo(link.url),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0B1120) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: SizedBox(
                              width: 56,
                              height: 36,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (link.thumbnailUrl != null)
                                    Image.network(
                                      link.thumbnailUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: const Color(0xFF0F172A),
                                        child: const Icon(
                                          Icons.play_arrow_rounded,
                                          color: Color(0xFFEF4444),
                                          size: 20,
                                        ),
                                      ),
                                    )
                                  else
                                    Container(
                                      color: const Color(0xFF0F172A),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        color: Color(0xFFEF4444),
                                        size: 20,
                                      ),
                                    ),
                                  Center(
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.55),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  link.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  link.url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    color: AppTheme.textSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppTheme.textSlate,
                            ),
                            tooltip: 'Remove YouTube link',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: () {
                              setState(() {
                                _youtubeLinks = List<SongYoutubeLink>.from(_youtubeLinks)
                                  ..removeAt(index);
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  void _openAddYoutubeLinkModal() {
    final urlController = TextEditingController();
    final titleController = TextEditingController();
    bool isFetching = false;
    String? errorText;
    String? previewVideoId;

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 520,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final isDark = Theme.of(modalContext).brightness == Brightness.dark;
            final bottomInset = MediaQuery.of(modalContext).viewInsets.bottom;

            return Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141C2F) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.black12,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.ondemand_video_rounded,
                            color: Color(0xFFEF4444),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Add YouTube Reference Link',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.textLight : AppTheme.textDark,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: urlController,
                      autofocus: true,
                      onChanged: (val) {
                        setModalState(() {
                          errorText = null;
                          previewVideoId = SongYoutubeHelper.extractVideoId(val);
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'YouTube URL *',
                        hintText: 'https://youtu.be/... or youtube.com/watch?v=...',
                        hintStyle: AppTheme.placeholderHintStyle(context),
                        prefixIcon: const Icon(Icons.link_rounded, size: 18),
                        errorText: errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (previewVideoId != null) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Image.network(
                            YoutubeMetadataService.getThumbnailUrl(previewVideoId!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xFF0F172A),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.ondemand_video_rounded,
                                color: Color(0xFFEF4444),
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Title (Optional)',
                        hintText: 'e.g. Official Live, Key of G Guide',
                        hintStyle: AppTheme.placeholderHintStyle(context),
                        prefixIcon: const Icon(Icons.title_rounded, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isFetching ? null : () => Navigator.pop(sheetContext),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isFetching
                                ? null
                                : () async {
                                    final rawUrl = urlController.text.trim();
                                    if (rawUrl.isEmpty) {
                                      setModalState(() => errorText = 'Please enter a YouTube URL');
                                      return;
                                    }
                                    final videoId = SongYoutubeHelper.extractVideoId(rawUrl);
                                    final parsedUri = Uri.tryParse(rawUrl);
                                    if (videoId == null &&
                                        (parsedUri == null || !parsedUri.hasScheme)) {
                                      setModalState(
                                        () => errorText = 'Please enter a valid YouTube link',
                                      );
                                      return;
                                    }

                                    setModalState(() => isFetching = true);
                                    final customTitle = titleController.text.trim();
                                    final fallbackTitle = _titleController.text.trim().isNotEmpty
                                        ? _titleController.text.trim()
                                        : 'YouTube Reference';
                                    final resolvedTitle = customTitle.isNotEmpty
                                        ? customTitle
                                        : await YoutubeMetadataService.fetchVideoTitle(
                                            rawUrl,
                                            defaultTitle: fallbackTitle,
                                          );

                                    final newLink = SongYoutubeHelper.fromRawUrl(
                                      rawUrl,
                                      title: resolvedTitle,
                                      fallbackTitle: fallbackTitle,
                                    );

                                    if (!mounted) return;
                                    setState(() {
                                      final exists = _youtubeLinks.any(
                                        (l) => l.dedupeKey == newLink.dedupeKey,
                                      );
                                      if (!exists) {
                                        _youtubeLinks = [..._youtubeLinks, newLink];
                                      }
                                    });
                                    if (sheetContext.mounted) {
                                      Navigator.pop(sheetContext);
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isFetching
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    'Add Link',
                                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPreviewTab(bool isDark) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _titleController,
        _artistController,
        _bpmController,
        _contentController,
      ]),
      builder: (context, _) {
        final previewKey =
            ChordTransposer.transposeKey(_selectedKey, _previewTransposeOffset);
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
            child: ResponsiveCenter(
              maxWidth: 780,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header info
                  Text(
                    _titleController.text.isNotEmpty
                        ? _titleController.text
                        : 'Untitled Song',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _artistController.text.isNotEmpty
                        ? _artistController.text
                        : 'Unknown Artist',
                    style: TextStyle(
                      fontSize: 14,
                      color: (isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF64748B))
                          .withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Chip(
                        label: Text(
                          'Original Key: $_selectedKey',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Chip(
                        label: Text(
                          _selectedGenre,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      if (_bpmController.text.isNotEmpty)
                        Chip(
                          label: Text(
                            '${_bpmController.text} BPM',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      Chip(
                        label: Text(
                          '$_selectedTimeSignature Time',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Transposer Test Bar in Live Preview
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF141C2F)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF23304A)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Preview Transposition',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppTheme.textLight
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                _previewTransposeOffset == 0
                                    ? 'Key: $_selectedKey'
                                    : 'Shifted ${_previewTransposeOffset > 0 ? "+$_previewTransposeOffset" : _previewTransposeOffset} semitones',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.remove_circle_outline_rounded,
                                size: 20,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                setState(() {
                                  _previewTransposeOffset =
                                      (_previewTransposeOffset - 1)
                                          .clamp(-11, 11);
                                });
                              },
                            ),
                            Container(
                              constraints: const BoxConstraints(minWidth: 30),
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
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                                size: 20,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () {
                                setState(() {
                                  _previewTransposeOffset =
                                      (_previewTransposeOffset + 1)
                                          .clamp(-11, 11);
                                });
                              },
                            ),
                            if (_previewTransposeOffset != 0)
                              IconButton(
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                constraints: const BoxConstraints(
                                  minWidth: 34,
                                  minHeight: 34,
                                ),
                                padding: EdgeInsets.zero,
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
                      color: isDark
                          ? const Color(0xFF141C2F)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF23304A)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: ChordProView(
                      content: contentToPreview,
                      originalKey: _selectedKey,
                      transposeOffset: _previewTransposeOffset,
                      fontSize: _editorFontSize,
                      autoGenerateChords: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Automatically detects and converts pasted chords-over-lyrics charts or
/// parenthesized chords into ChordPro `[Chord]` markup on multi-character paste.
class _ChordPasteAutoConvertFormatter extends TextInputFormatter {
  final VoidCallback? onAutoConverted;

  _ChordPasteAutoConvertFormatter({this.onAutoConverted});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldText = oldValue.text;
    final newText = newValue.text;
    if (newText == oldText || newText.length - oldText.length <= 1) {
      return newValue;
    }

    final minLen = oldText.length < newText.length ? oldText.length : newText.length;
    var prefixLen = 0;
    while (prefixLen < minLen && oldText[prefixLen] == newText[prefixLen]) {
      prefixLen++;
    }

    var suffixLen = 0;
    while (prefixLen + suffixLen < minLen &&
        oldText[oldText.length - 1 - suffixLen] ==
            newText[newText.length - 1 - suffixLen]) {
      suffixLen++;
    }

    final inserted = newText.substring(prefixLen, newText.length - suffixLen);
    if (inserted.length <= 1) {
      return newValue;
    }

    final normalizedInserted = inserted
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\t', '    ');

    if (!normalizedInserted.contains('\n') &&
        !ChordTransposer.hasInlineOrOverLyricChords(normalizedInserted)) {
      return newValue;
    }

    final converted = ChordTransposer.convertPastedToChordPro(inserted);
    if (converted == normalizedInserted) {
      return newValue;
    }

    final updatedText =
        '${newText.substring(0, prefixLen)}$converted${newText.substring(newText.length - suffixLen)}';

    if (onAutoConverted != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onAutoConverted!());
    }

    return TextEditingValue(
      text: updatedText,
      selection: TextSelection.collapsed(offset: prefixLen + converted.length),
    );
  }
}

class _CoverActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CoverActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0B1120) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? const Color(0xFF23304A) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppTheme.primaryColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? AppTheme.textLight : AppTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
