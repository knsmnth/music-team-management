import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';

class AlphabetScrollIndexer extends StatefulWidget {
  final String? selectedLetter;
  final ValueChanged<String> onLetterSelected;
  final List<String> availableLetters;

  const AlphabetScrollIndexer({
    super.key,
    this.selectedLetter,
    required this.onLetterSelected,
    this.availableLetters = const [
      '#',
      'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
      'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z'
    ],
  });

  @override
  State<AlphabetScrollIndexer> createState() => _AlphabetScrollIndexerState();
}

class _AlphabetScrollIndexerState extends State<AlphabetScrollIndexer> {
  final GlobalKey _barKey = GlobalKey();
  bool _isDragging = false;
  String? _activeDraggedLetter;
  double _dragBubbleOffsetY = 0.0;

  void _handleTouch(Offset localPosition, double totalHeight) {
    if (widget.availableLetters.isEmpty || totalHeight <= 0) return;

    final itemHeight = totalHeight / widget.availableLetters.length;
    final clampedY = localPosition.dy.clamp(0.0, totalHeight - 1.0);
    final index = (clampedY / itemHeight).floor().clamp(0, widget.availableLetters.length - 1);
    final letter = widget.availableLetters[index];

    if (_activeDraggedLetter != letter) {
      HapticFeedback.selectionClick();
      setState(() {
        _activeDraggedLetter = letter;
        _dragBubbleOffsetY = (index * itemHeight) + (itemHeight / 2);
      });
      widget.onLetterSelected(letter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerRight,
          children: [
            // Alphabet Strip Container
            GestureDetector(
              key: _barKey,
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (details) {
                setState(() => _isDragging = true);
                _handleTouch(details.localPosition, constraints.maxHeight);
              },
              onVerticalDragUpdate: (details) {
                _handleTouch(details.localPosition, constraints.maxHeight);
              },
              onVerticalDragEnd: (_) {
                setState(() {
                  _isDragging = false;
                  _activeDraggedLetter = null;
                });
              },
              onVerticalDragCancel: () {
                setState(() {
                  _isDragging = false;
                  _activeDraggedLetter = null;
                });
              },
              onTapDown: (details) {
                _handleTouch(details.localPosition, constraints.maxHeight);
              },
              onTapUp: (_) {
                Future.delayed(const Duration(milliseconds: 400), () {
                  if (mounted && !_isDragging) {
                    setState(() => _activeDraggedLetter = null);
                  }
                });
              },
              child: Container(
                width: 24,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF141C2F).withValues(alpha: 0.75)
                      : Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF23304A).withValues(alpha: 0.5)
                        : const Color(0xFFE2E8F0).withValues(alpha: 0.8),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: widget.availableLetters.map((letter) {
                    final isSelected = widget.selectedLetter == letter || _activeDraggedLetter == letter;

                    return Container(
                      height: (constraints.maxHeight - 16) / widget.availableLetters.length,
                      alignment: Alignment.center,
                      child: Text(
                        letter,
                        style: TextStyle(
                          fontSize: isSelected ? 10.5 : 9.0,
                          fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                          color: isSelected
                              ? AppTheme.primaryColor
                              : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Floating Magnified Letter Indicator Bubble during touch/drag
            if (_isDragging && _activeDraggedLetter != null)
              Positioned(
                right: 36,
                top: (_dragBubbleOffsetY - 28).clamp(0.0, constraints.maxHeight - 56),
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withValues(alpha: 0.45),
                        blurRadius: 16,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _activeDraggedLetter!,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
