import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/profile/data/models/user_profile_model.dart';
import '../../features/profile/domain/entities/user_profile.dart';
import 'local_user_cache_stub.dart'
    if (dart.library.io) 'local_user_cache_io.dart' as file_cache;

class LocalUserCacheService {
  static const String _cacheFileName = 'active_user_profile.json';
  static const String _webStorageKey = 'bansay_active_user_profile';

  /// Saves the active user profile to persistent device or browser storage.
  static Future<void> cacheUserProfile(UserProfile profile) async {
    try {
      final jsonStr = jsonEncode(UserProfileModel.fromEntity(profile).toJson());
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_webStorageKey, jsonStr);
      } else {
        await file_cache.writeAppDocFile(_cacheFileName, jsonStr);
      }
      debugPrint('[LocalUserCacheService] Cached profile: ${profile.name}');
    } catch (e) {
      debugPrint('[LocalUserCacheService] Error caching profile: $e');
    }
  }

  /// Restores the last active user profile from persistent device or browser storage.
  static Future<UserProfile?> getCachedUserProfile() async {
    try {
      String? content;
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        content = prefs.getString(_webStorageKey);
      } else {
        content = await file_cache.readAppDocFile(_cacheFileName);
      }

      if (content != null && content.trim().isNotEmpty) {
        final jsonMap = jsonDecode(content) as Map<String, dynamic>;
        final profile = UserProfileModel.fromJson(jsonMap);
        debugPrint('[LocalUserCacheService] Restored profile: ${profile.name}');
        return profile;
      }
    } catch (e) {
      debugPrint('[LocalUserCacheService] Error restoring cached profile: $e');
    }
    return null;
  }

  /// Clears the cached profile on logout.
  static Future<void> clearCache() async {
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_webStorageKey);
      } else {
        await file_cache.deleteAppDocFile(_cacheFileName);
      }
    } catch (_) {}
  }
}
