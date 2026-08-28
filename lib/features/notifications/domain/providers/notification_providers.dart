import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../entities/notification_item.dart';

final notificationsRefreshTriggerProvider = StateProvider<int>((ref) => 0);

/// Live provider fetching unexpired notifications for the active user
final userNotificationsProvider = FutureProvider<List<NotificationItem>>((ref) async {
  ref.watch(notificationsRefreshTriggerProvider);
  final user = ref.watch(authProvider);
  if (user == null) return [];

  final repo = ref.watch(notificationRepositoryProvider);
  final items = await repo.getNotificationsForUser(user.id, userName: user.name);

  // Return unexpired notifications sorted newest first
  return items.where((n) => !n.isExpired).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
});

/// Count of unread notifications for badge display
final unreadNotificationCountProvider = Provider<int>((ref) {
  final notificationsAsync = ref.watch(userNotificationsProvider);
  return notificationsAsync.when(
    data: (items) => items.where((n) => !n.isRead).length,
    loading: () => 0,
    error: (_, __) => 0,
  );
});
