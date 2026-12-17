import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/domain/providers/auth_provider.dart';
import '../../features/notifications/domain/entities/notification_item.dart';
import '../../features/notifications/domain/providers/notification_providers.dart';
import '../../features/profile/domain/entities/user_profile.dart';
import '../../features/profile/domain/providers/profile_provider.dart';
import '../../features/service_calendar/data/repositories/event_repository_impl.dart';
import '../../features/setlists/data/repositories/setlist_repository_impl.dart';
import '../../features/song_library/domain/providers/song_library_providers.dart';
import '../notifications/notification_service.dart';

/// Manages Supabase Realtime subscriptions for the currently signed-in user's
/// `profiles` row and `notifications` rows, plus manual/lifecycle refresh.
class RealtimeSyncService {
  final Ref _ref;
  RealtimeChannel? _channel;
  String? _subscribedUserId;
  DateTime? _lastRoleBannerAt;

  RealtimeSyncService(this._ref);

  SupabaseClient? _safeSupabaseClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Ensures Realtime listeners are attached for [user], or torn down when null.
  void syncForUser(UserProfile? user) {
    final userId = user?.id.trim();
    if (userId == null || userId.isEmpty) {
      dispose();
      return;
    }

    if (_subscribedUserId == userId && _channel != null) {
      return;
    }

    _teardownChannel();

    final client = _safeSupabaseClient();
    if (client == null) return;

    _subscribedUserId = userId;
    final channel = client.channel('bansay_user_sync_$userId');

    // 1. Listen for profile updates (e.g., Music Director assigns/updates roles)
    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'profiles',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'id',
        value: userId,
      ),
      callback: (payload) {
        unawaited(_handleProfileChange(payload));
      },
    );

    // 2. Listen for new notifications for this user
    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'notifications',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'user_id',
        value: userId,
      ),
      callback: (payload) {
        _handleNotificationInsert(payload);
      },
    );

    // 3. Listen for shared Team Library song changes across all team devices
    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'songs',
      callback: (_) {
        _ref.read(libraryRefreshTriggerProvider.notifier).state++;
      },
    );

    channel.subscribe();
    _channel = channel;
  }

  Future<void> _handleProfileChange(PostgresChangePayload payload) async {
    final previousUser = _ref.read(authProvider);
    final updatedUser = await _ref.read(authProvider.notifier).refreshCurrentUser();
    refreshDependentProviders();

    if (previousUser != null &&
        updatedUser != null &&
        !setEquals(previousUser.roles, updatedUser.roles)) {
      _maybeShowRoleAssignedBannerFromProfile(updatedUser);
    }
  }

  void _handleNotificationInsert(PostgresChangePayload payload) {
    _ref.read(notificationsRefreshTriggerProvider.notifier).state++;

    final record = payload.newRecord;
    if (record.isEmpty) return;

    try {
      final item = NotificationItem.fromJson(Map<String, dynamic>.from(record));
      final notifService = _ref.read(notificationServiceProvider);
      if (item.type == NotificationType.newMemberRegistered) {
        _ref.read(profilesRefreshTriggerProvider.notifier).state++;
        notifService.showNewMemberBanner(
          memberId: item.targetUserId ?? '',
          memberName: item.title.replaceFirst('New Member Joined: ', ''),
        );
      } else if (item.type == NotificationType.roleAssigned) {
        _lastRoleBannerAt = DateTime.now();
        unawaited(_ref.read(authProvider.notifier).refreshCurrentUser());
        refreshDependentProviders();
        notifService.showRoleAssignedBanner(
          title: item.title,
          body: item.message,
        );
      }
    } catch (e) {
      debugPrint('[RealtimeSyncService] Error parsing realtime notification: $e');
    }
  }

  void _maybeShowRoleAssignedBannerFromProfile(UserProfile updatedUser) {
    final now = DateTime.now();
    if (_lastRoleBannerAt != null &&
        now.difference(_lastRoleBannerAt!).inSeconds < 3) {
      return;
    }
    _lastRoleBannerAt = now;

    final roleNames = updatedUser.roles.map((r) => r.displayName).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final body = roleNames.isNotEmpty
        ? 'Your team role(s): ${roleNames.join(', ')}. Access has been unlocked.'
        : 'Your team role status was updated.';
    _ref.read(notificationServiceProvider).showRoleAssignedBanner(
          title: roleNames.isNotEmpty ? 'Role Assigned!' : 'Team Roles Updated',
          body: body,
        );
  }

  /// Refreshes profile, notifications, events, and setlists when app resumes or
  /// when role permissions change.
  Future<void> syncNow() async {
    final previousUser = _ref.read(authProvider);
    final updatedUser = await _ref.read(authProvider.notifier).refreshCurrentUser();
    refreshDependentProviders();

    if (previousUser != null &&
        updatedUser != null &&
        !setEquals(previousUser.roles, updatedUser.roles)) {
      _maybeShowRoleAssignedBannerFromProfile(updatedUser);
    }
  }

  void refreshDependentProviders() {
    _ref.read(notificationsRefreshTriggerProvider.notifier).state++;
    _ref.read(profilesRefreshTriggerProvider.notifier).state++;
    _ref.read(eventsRefreshTriggerProvider.notifier).state++;
    _ref.read(setlistsRefreshTriggerProvider.notifier).state++;
    _ref.read(libraryRefreshTriggerProvider.notifier).state++;
  }

  void _teardownChannel() {
    final channel = _channel;
    _channel = null;
    _subscribedUserId = null;
    if (channel != null) {
      try {
        _safeSupabaseClient()?.removeChannel(channel);
      } catch (_) {}
    }
  }

  void dispose() {
    _teardownChannel();
  }
}

final realtimeSyncServiceProvider = Provider<RealtimeSyncService>((ref) {
  final service = RealtimeSyncService(ref);
  ref.onDispose(service.dispose);
  return service;
});
