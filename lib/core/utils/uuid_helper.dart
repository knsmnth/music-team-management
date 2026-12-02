/// Utility helpers for normalizing and deterministically deriving RFC 4122 UUIDs
/// so non-UUID client identifiers persist cleanly to Supabase UUID columns.
class UuidHelper {
  UuidHelper._();

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Returns true when [value] is a well-formed UUID string.
  static bool isValidUuid(String? value) {
    if (value == null || value.isEmpty) return false;
    return _uuidRegex.hasMatch(value);
  }

  /// Returns [rawId] if already a valid UUID, otherwise derives a deterministic
  /// 128-bit RFC 4122 v4-formatted UUID from [rawId] so upserts remain idempotent.
  static String deterministicUuid(String rawId) {
    if (isValidUuid(rawId)) return rawId;

    final h1 = _hash32('$rawId#p1', 0x1505);
    final h2 = _hash32('$rawId#p2', 0x811c9dc5);
    final h3 = _hash32('$rawId#p3', 0x9e3779b9);
    final h4 = _hash32('$rawId#p4', 0x45d9f3b);

    final words = [h1, h2, h3, h4];
    final bytes = List<int>.filled(16, 0);
    for (int w = 0; w < 4; w++) {
      final word = words[w];
      bytes[w * 4] = (word >> 24) & 0xff;
      bytes[w * 4 + 1] = (word >> 16) & 0xff;
      bytes[w * 4 + 2] = (word >> 8) & 0xff;
      bytes[w * 4 + 3] = word & 0xff;
    }

    // Set RFC 4122 version (4) and variant (10xx) bits
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  static int _hash32(String input, int seed) {
    int hash = seed & 0xffffffff;
    for (final unit in input.codeUnits) {
      hash = (((hash << 5) + hash) + unit) & 0xffffffff;
      hash ^= (hash >> 16);
    }
    return hash;
  }
}
