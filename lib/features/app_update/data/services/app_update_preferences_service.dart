import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Persisted preferences for the in-app Google Drive update checker.
@immutable
class AppUpdatePreferences {
  final bool autoCheckEnabled;
  final DateTime? lastCheckedAt;

  const AppUpdatePreferences({
    this.autoCheckEnabled = true,
    this.lastCheckedAt,
  });

  factory AppUpdatePreferences.fromJson(Map<String, dynamic> json) {
    final rawDate = json['lastCheckedAt'] as String?;
    return AppUpdatePreferences(
      autoCheckEnabled: json['autoCheckEnabled'] as bool? ?? true,
      lastCheckedAt: rawDate != null ? DateTime.tryParse(rawDate) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'autoCheckEnabled': autoCheckEnabled,
      'lastCheckedAt': lastCheckedAt?.toIso8601String(),
    };
  }

  AppUpdatePreferences copyWith({
    bool? autoCheckEnabled,
    DateTime? lastCheckedAt,
  }) {
    return AppUpdatePreferences(
      autoCheckEnabled: autoCheckEnabled ?? this.autoCheckEnabled,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    );
  }
}

/// Reads and writes [AppUpdatePreferences] to local app documents storage.
class AppUpdatePreferencesService {
  static const String _fileName = 'app_update_preferences.json';

  Future<AppUpdatePreferences> load() async {
    if (kIsWeb) return const AppUpdatePreferences();
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_fileName');
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.trim().isNotEmpty) {
          final jsonMap = jsonDecode(content) as Map<String, dynamic>;
          return AppUpdatePreferences.fromJson(jsonMap);
        }
      }
    } catch (e) {
      debugPrint('[AppUpdatePreferencesService] Error loading preferences: $e');
    }
    return const AppUpdatePreferences();
  }

  Future<void> save(AppUpdatePreferences prefs) async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_fileName');
      await file.writeAsString(jsonEncode(prefs.toJson()), flush: true);
    } catch (e) {
      debugPrint('[AppUpdatePreferencesService] Error saving preferences: $e');
    }
  }
}
