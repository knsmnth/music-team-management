import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/utils/uuid_helper.dart';
import '../../../service_calendar/data/models/event_model.dart';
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
          .order('created_at', ascending: false)
          .timeout(SupabaseConfig.requestTimeout);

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

      return _deduplicateNotifications(list, preferredUserId: userId);
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Fallback to in-memory: $e');
      final fallback = _fallbackNotifications.where((item) {
        if (item.isExpired) return false;
        if (item.userId == userId) return true;
        if (userName != null && item.userId.trim().toLowerCase() == userName.trim().toLowerCase()) return true;
        return false;
      }).toList();
      return _deduplicateNotifications(fallback, preferredUserId: userId);
    }
  }

  List<NotificationItem> _deduplicateNotifications(
    List<NotificationItem> items, {
    required String preferredUserId,
  }) {
    final deduped = <String, NotificationItem>{};
    for (final item in items) {
      final extraKey = item.type == NotificationType.roleAssigned
          ? item.id
          : (item.targetUserId ?? '');
      final key =
          '${item.type.valueName}|${item.eventId ?? ''}|${item.setlistId ?? ''}|$extraKey|${item.title}';
      final existing = deduped[key];
      if (existing == null ||
          (existing.userId != preferredUserId && item.userId == preferredUserId)) {
        deduped[key] = item;
      }
    }
    return deduped.values.toList();
  }

  NotificationItem _normalizeForStorage(NotificationItem item) {
    final validId = UuidHelper.deterministicUuid(item.id);
    final validEventId = (item.eventId != null && item.eventId!.isNotEmpty)
        ? EventModel.sanitizeUuid(item.eventId!)
        : null;
    final validSetlistId = UuidHelper.isValidUuid(item.setlistId) ? item.setlistId : null;

    return item.copyWith(
      id: validId,
      eventId: validEventId,
      setlistId: validSetlistId,
    );
  }

  @override
  Future<void> insertNotification(NotificationItem item) async {
    final normalized = _normalizeForStorage(item);

    // Add to in-memory list first, preserving existing read state if deduplicated
    final existingIdx = _fallbackNotifications.indexWhere((n) => n.id == normalized.id);
    final itemToStore = existingIdx >= 0
        ? normalized.copyWith(isRead: _fallbackNotifications[existingIdx].isRead)
        : normalized;
    _fallbackNotifications.removeWhere((n) => n.id == normalized.id);
    _fallbackNotifications.insert(0, itemToStore);

    try {
      final supabase = client ?? Supabase.instance.client;
      final payload = itemToStore.toJson();
      try {
        await supabase
            .from('notifications')
            .upsert(payload, onConflict: 'id')
            .timeout(SupabaseConfig.requestTimeout);
      } on PostgrestException catch (pgError) {
        // Fallback if target_user_id column migration has not been applied yet
        if (payload.containsKey('target_user_id') &&
            pgError.message.toLowerCase().contains('target_user_id')) {
          final legacyPayload = Map<String, dynamic>.from(payload)
            ..remove('target_user_id');
          await supabase
              .from('notifications')
              .upsert(legacyPayload, onConflict: 'id')
              .timeout(SupabaseConfig.requestTimeout);
        } else {
          rethrow;
        }
      }
      debugPrint('[SupabaseNotificationDataSource] Dispatched notification: ${itemToStore.title}');
    } catch (e) {
      debugPrint('[SupabaseNotificationDataSource] Error inserting notification: $e');
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    final validId = UuidHelper.deterministicUuid(id);
    final idx = _fallbackNotifications.indexWhere((n) => n.id == id || n.id == validId);
    if (idx >= 0) {
      _fallbackNotifications[idx] = _fallbackNotifications[idx].copyWith(isRead: true);
    }

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', validId)
          .timeout(SupabaseConfig.requestTimeout);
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
    final validId = UuidHelper.deterministicUuid(id);
    _fallbackNotifications.removeWhere((n) => n.id == id || n.id == validId);

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase
          .from('notifications')
          .delete()
          .eq('id', validId)
          .timeout(SupabaseConfig.requestTimeout);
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
