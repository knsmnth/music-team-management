import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/notification_item.dart';

abstract class SupabaseNotificationDataSource {
  Future<List<NotificationItem>> getNotificationsForUser(String userId, {String? userName});
  Future<void> insertNotification(NotificationItem item);
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead(String userId, {String? userName});
  Future<void> deleteNotification(String id);
  Future<void> clearAll(String userId, {String? userName});
  Future<void> purgeExpired();
}

class SupabaseNotificationDataSourceImpl implements SupabaseNotificationDataSource {
  final SupabaseClient? client;

  SupabaseNotificationDataSourceImpl(this.client);

  static final List<NotificationItem> _fallbackNotifications = [];

  @override
  Future<List<NotificationItem>> getNotificationsForUser(String userId, {String? userName}) async {
    final cutoff = DateTime.now().subtract(const Duration(days: 29)).toIso8601String();

    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase
          .from('notifications')
          .select()
          .gte('created_at', cutoff)
          .order('created_at', ascending: false);

      final list = (response as List<dynamic>)
          .map((j) => NotificationItem.fromJson(Map<String, dynamic>.from(j)))
          .where((item) {
            if (item.isExpired) return false;
            if (item.userId == userId) return true;
            if (userName != null && item.userId.trim().toLowerCase() == userName.trim().toLowerCase()) return true;
            return false;
          })
          .toList();

      // Sync with in-memory list
      _fallbackNotifications.clear();
      _fallbackNotifications.addAll(list);

      return list;
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Fallback to in-memory: $e');
      return _fallbackNotifications.where((item) {
        if (item.isExpired) return false;
        if (item.userId == userId) return true;
        if (userName != null && item.userId.trim().toLowerCase() == userName.trim().toLowerCase()) return true;
        return false;
      }).toList();
    }
  }

  @override
  Future<void> insertNotification(NotificationItem item) async {
    // Add to in-memory list first
    _fallbackNotifications.removeWhere((n) => n.id == item.id);
    _fallbackNotifications.insert(0, item);

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('notifications').upsert(item.toJson(), onConflict: 'id');
      debugPrint('[SupabaseNotificationDataSource] Dispatched notification: ${item.title}');
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Error inserting notification: $e');
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    final idx = _fallbackNotifications.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      _fallbackNotifications[idx] = _fallbackNotifications[idx].copyWith(isRead: true);
    }

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('notifications').update({'is_read': true}).eq('id', id);
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Error marking notification read: $e');
    }
  }

  @override
  Future<void> markAllAsRead(String userId, {String? userName}) async {
    for (int i = 0; i < _fallbackNotifications.length; i++) {
      final item = _fallbackNotifications[i];
      if (item.userId == userId || (userName != null && item.userId.toLowerCase() == userName.toLowerCase())) {
        _fallbackNotifications[i] = item.copyWith(isRead: true);
      }
    }

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('notifications').update({'is_read': true}).eq('user_id', userId);
      if (userName != null && userName != userId) {
        await supabase.from('notifications').update({'is_read': true}).eq('user_id', userName);
      }
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Error marking all notifications read: $e');
    }
  }

  @override
  Future<void> deleteNotification(String id) async {
    _fallbackNotifications.removeWhere((n) => n.id == id);

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('notifications').delete().eq('id', id);
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Error deleting notification $id: $e');
    }
  }

  @override
  Future<void> clearAll(String userId, {String? userName}) async {
    _fallbackNotifications.removeWhere((n) =>
        n.userId == userId ||
        (userName != null && n.userId.trim().toLowerCase() == userName.trim().toLowerCase()));

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('notifications').delete().eq('user_id', userId);
      if (userName != null && userName != userId) {
        await supabase.from('notifications').delete().eq('user_id', userName);
      }
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Error clearing notifications: $e');
    }
  }

  @override
  Future<void> purgeExpired() async {
    _fallbackNotifications.removeWhere((n) => n.isExpired);

    try {
      final cutoff = DateTime.now().subtract(const Duration(days: 29)).toIso8601String();
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('notifications').delete().lt('created_at', cutoff);
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Error purging expired: $e');
    }
  }
}

final supabaseNotificationDataSourceProvider = Provider<SupabaseNotificationDataSource>((ref) {
  SupabaseClient? client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    client = null;
  }
  return SupabaseNotificationDataSourceImpl(client);
});
