import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../features/profile/data/models/user_profile_model.dart';
import '../../features/profile/domain/entities/user_profile.dart';

class LocalUserCacheService {
  static const String _cacheFileName = 'active_user_profile.json';

  /// Saves the active user profile to persistent device disk storage
  static Future<void> cacheUserProfile(UserProfile profile) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheFileName');
      final jsonStr = jsonEncode(UserProfileModel.fromEntity(profile).toJson());
      await file.writeAsString(jsonStr, flush: true);
      debugPrint('[LocalUserCacheService] Cached profile: ${profile.name}');
    } catch (e) {
      debugPrint('[LocalUserCacheService] Error caching profile: $e');
    }
  }

  /// Restores the last active user profile from persistent device disk storage
  static Future<UserProfile?> getCachedUserProfile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheFileName');
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.trim().isNotEmpty) {
          final jsonMap = jsonDecode(content) as Map<String, dynamic>;
          final profile = UserProfileModel.fromJson(jsonMap);
          debugPrint('[LocalUserCacheService] Restored profile: ${profile.name}');
          return profile;
        }
      }
    } catch (e) {
      debugPrint('[LocalUserCacheService] Error restoring cached profile: $e');
    }
    return null;
  }

  /// Clears the cached profile on logout
  static Future<void> clearCache() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheFileName');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
