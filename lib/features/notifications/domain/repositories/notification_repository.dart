import '../entities/notification_item.dart';

abstract class NotificationRepository {
  /// Fetches unexpired notifications for a given user
  Future<List<NotificationItem>> getNotificationsForUser(String userId, {String? userName});

  /// Dispatches a new notification to a team member
  Future<void> sendNotification(NotificationItem notification);

  /// Marks a specific notification as read
  Future<void> markAsRead(String notificationId);

  /// Marks all notifications for a user as read
  Future<void> markAllAsRead(String userId, {String? userName});

  /// Deletes a single notification by ID
  Future<void> deleteNotification(String notificationId);

  /// Clears all notifications for a user
  Future<void> clearAllNotifications(String userId, {String? userName});

  /// Purges notifications older than 29 days
  Future<void> purgeExpiredNotifications();
}
