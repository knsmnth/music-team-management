import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/supabase_notification_data_source.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final SupabaseNotificationDataSource _dataSource;

  NotificationRepositoryImpl(this._dataSource);

  @override
  Future<List<NotificationItem>> getNotificationsForUser(String userId, {String? userName}) async {
    return await _dataSource.getNotificationsForUser(userId, userName: userName);
  }

  @override
  Future<void> sendNotification(NotificationItem notification) async {
    await _dataSource.insertNotification(notification);
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _dataSource.markAsRead(notificationId);
  }

  @override
  Future<void> markAllAsRead(String userId, {String? userName}) async {
    await _dataSource.markAllAsRead(userId, userName: userName);
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    await _dataSource.deleteNotification(notificationId);
  }

  @override
  Future<void> clearAllNotifications(String userId, {String? userName}) async {
    await _dataSource.clearAll(userId, userName: userName);
  }

  @override
  Future<void> purgeExpiredNotifications() async {
    await _dataSource.purgeExpired();
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final dataSource = ref.watch(supabaseNotificationDataSourceProvider);
  return NotificationRepositoryImpl(dataSource);
});
