import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/services/chord_transposer.dart';

class QuickChordToolbar extends StatefulWidget {
  final String selectedKey;
  final ValueChanged<String> onInsertToken;

  const QuickChordToolbar({
    super.key,
    required this.selectedKey,
    required this.onInsertToken,
  });

  @override
  State<QuickChordToolbar> createState() => _QuickChordToolbarState();
}

class _QuickChordToolbarState extends State<QuickChordToolbar> {
  late List<String> _chords;
  final Set<String> _deletedDefaultChords = {};
  final List<String> _addedChords = [];
  bool _isDeleteMode = false;

  @override
  void initState() {
    super.initState();
    _rebuildChordsList();
  }

  @override
  void didUpdateWidget(QuickChordToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedKey != widget.selectedKey) {
      _rebuildChordsList();
    }
  }

  void _rebuildChordsList() {
    final diatonic = _getDiatonicChords(widget.selectedKey)
        .where((c) => !_deletedDefaultChords.contains(c))
        .toList();
    _chords = [...diatonic, ..._addedChords];
  }

  List<String> _getDiatonicChords(String key) {
    final cleanKey = key.trim().isEmpty ? 'C' : key.trim();
    final cI = ChordTransposer.transposeKey(cleanKey, 0);
    final cII = '${ChordTransposer.transposeChord(cI, 2)}m';
    final cIII = '${ChordTransposer.transposeChord(cI, 4)}m';
    final cIV = ChordTransposer.transposeChord(cI, 5);
    final cV = ChordTransposer.transposeChord(cI, 7);
    final cVI = '${ChordTransposer.transposeChord(cI, 9)}m';

    // Common worship slash chords
    final cVoverVII = '${ChordTransposer.transposeChord(cI, 7)}/${ChordTransposer.transposeChord(cI, 11)}';
    final cIoverIII = '$cI/${ChordTransposer.transposeChord(cI, 4)}';

    return [cI, cIV, cV, cVI, cII, cIII, cVoverVII, cIoverIII];
  }

  void _removeChord(String chord) {
    setState(() {
      _deletedDefaultChords.add(chord);
      _addedChords.remove(chord);
      _chords.remove(chord);
      if (_chords.isEmpty) {
        _isDeleteMode = false;
      }
    });
  }

  Future<void> _showAddChordDialog(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Add Chord to Bar',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter a chord to add into your quick chord bar line-up:',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? AppTheme.textLight : AppTheme.textDark,
              ),
              decoration: InputDecoration(
                hintText: 'e.g. Dsus4, Cmaj7, G/B, F#m7',
                hintStyle: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF94A3B8),
                  fontWeight: FontWeight.normal,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                Navigator.of(context).pop(text);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Add to Bar'),
          ),
        ],
      ),
    );

    if (result != null && result.trim().isNotEmpty) {
      final chord = result.trim();
      setState(() {
        if (!_chords.contains(chord)) {
          _addedChords.add(chord);
          _chords.add(chord);
        }
      });
      // Insert immediately into cursor position
      widget.onInsertToken('[$chord]');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
          bottom: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Row(
        children: [
          // Scrollable Chord Chips list
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              physics: const BouncingScrollPhysics(),
              children: [
                // Section Tag Helpers
                _SectionTagChip(
                  label: '+ Verse',
                  onTap: () => widget.onInsertToken('\n[Verse 1]\n'),
                  isDark: isDark,
                ),
                const SizedBox(width: 6),
                _SectionTagChip(
                  label: '+ Chorus',
                  onTap: () => widget.onInsertToken('\n[Chorus]\n'),
                  isDark: isDark,
                ),
                const SizedBox(width: 6),
                _SectionTagChip(
                  label: '+ Bridge',
                  onTap: () => widget.onInsertToken('\n[Bridge]\n'),
                  isDark: isDark,
                ),
                const SizedBox(width: 8),
                Container(
                  width: 1,
                  height: 24,
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                ),
                const SizedBox(width: 8),

                // Active Chords in the Bar (with 'x' delete badge if in delete mode)
                ..._chords.map((chord) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: _ChordChip(
                      chord: chord,
                      isDeleteMode: _isDeleteMode,
                      onTap: () {
                        if (_isDeleteMode) {
                          _removeChord(chord);
                        } else {
                          widget.onInsertToken('[$chord]');
                        }
                      },
                      onDelete: () => _removeChord(chord),
                      isDark: isDark,
                    ),
                  );
                }),

                // "+ Add" button to add a new chord into the bar
                InkWell(
                  onTap: () => _showAddChordDialog(context),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.6),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded, size: 16, color: AppTheme.primaryColor),
                        const SizedBox(width: 2),
                        Text(
                          'Add',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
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
          ),

          // Delete / Edit Mode Button at the end on the right
          Container(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                setState(() {
                  _isDeleteMode = !_isDeleteMode;
                });
              },
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: _isDeleteMode
                      ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                      : (isDark ? const Color(0xFF1E293B) : Colors.white),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isDeleteMode
                        ? const Color(0xFFEF4444)
                        : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isDeleteMode ? Icons.check_rounded : Icons.delete_outline_rounded,
                      size: 16,
                      color: _isDeleteMode
                          ? const Color(0xFFEF4444)
                          : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                    ),
                    if (_isDeleteMode) ...[
                      const SizedBox(width: 4),
                      Text(
                        'Done',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChordChip extends StatelessWidget {
  final String chord;
  final bool isDeleteMode;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool isDark;

  const _ChordChip({
    required this.chord,
    required this.isDeleteMode,
    required this.onTap,
    required this.onDelete,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: EdgeInsets.symmetric(
                horizontal: isDeleteMode ? 14 : 11,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: isDeleteMode
                    ? const Color(0xFFEF4444).withValues(alpha: 0.12)
                    : (isDark ? const Color(0xFF1E293B) : Colors.white),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDeleteMode
                      ? const Color(0xFFEF4444).withValues(alpha: 0.6)
                      : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                  width: isDeleteMode ? 1.2 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  chord,
                  style: GoogleFonts.robotoMono(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDeleteMode
                        ? const Color(0xFFEF4444)
                        : (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7)),
                  ),
                ),
              ),
            ),
            if (isDeleteMode)
              Positioned(
                top: -5,
                right: -5,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 10,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTagChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isDark;

  const _SectionTagChip({
    required this.label,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: isDark ? 0.15 : 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppTheme.primaryColor.withValues(alpha: isDark ? 0.35 : 0.2),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
