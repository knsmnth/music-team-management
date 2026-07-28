import 'package:flutter_riverpod/flutter_riverpod.dart';

/// TransposerNotifier holds the currently transposed musical key for a song
class TransposerNotifier extends FamilyNotifier<String, String> {
  static const List<String> _keys = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'
  ];

  @override
  String build(String arg) {
    return arg; // Initialize with original key passed as family parameter
  }

  /// Shift transposed key up by 1 semitone
  void transposeUp() {
    state = _shiftKey(state, 1);
  }

  /// Shift transposed key down by 1 semitone
  void transposeDown() {
    state = _shiftKey(state, -1);
  }

  String _shiftKey(String currentKey, int delta) {
    final parts = currentKey.split(' ');
    final rootNote = parts.first;
    final index = _keys.indexOf(rootNote);
    if (index == -1) return currentKey;

    final newIndex = (index + delta) % _keys.length;
    final normalizedIndex = newIndex < 0 ? newIndex + _keys.length : newIndex;
    final suffix = currentKey.contains('m') && !currentKey.contains('Maj')
        ? 'm'
        : (currentKey.contains('Maj') ? ' Maj' : '');

    return '${_keys[normalizedIndex]}$suffix';
  }
}

final transposerProvider =
    NotifierProvider.family<TransposerNotifier, String, String>(
  TransposerNotifier.new,
);
