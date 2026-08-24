import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/chord_transposer.dart';

/// Transpose offset state in semitones (-11 to +11) keyed by Song ID
class SongTransposeOffsetNotifier extends FamilyNotifier<int, String> {
  @override
  int build(String arg) => 0;

  void transposeUp() {
    state = (state + 1) > 11 ? -11 : state + 1;
  }

  void transposeDown() {
    state = (state - 1) < -11 ? 11 : state - 1;
  }

  void reset() {
    state = 0;
  }

  void setOffset(int offset) {
    state = offset.clamp(-11, 11);
  }
}

final songTransposeOffsetProvider =
    NotifierProvider.family<SongTransposeOffsetNotifier, int, String>(
  SongTransposeOffsetNotifier.new,
);

/// TransposerNotifier holds the currently transposed musical key for a song
class TransposerNotifier extends FamilyNotifier<String, String> {
  int _offset = 0;

  @override
  String build(String arg) {
    _offset = 0;
    return arg; // Initialize with original key passed as family parameter
  }

  int get offset => _offset;

  /// Shift transposed key up by 1 semitone
  void transposeUp() {
    _offset += 1;
    state = ChordTransposer.transposeKey(arg, _offset);
  }

  /// Shift transposed key down by 1 semitone
  void transposeDown() {
    _offset -= 1;
    state = ChordTransposer.transposeKey(arg, _offset);
  }

  void reset() {
    _offset = 0;
    state = arg;
  }
}

final transposerProvider =
    NotifierProvider.family<TransposerNotifier, String, String>(
  TransposerNotifier.new,
);
