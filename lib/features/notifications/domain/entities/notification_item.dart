import 'package:flutter/foundation.dart';

enum NotificationType {
  eventAssignment,
  scheduleCreated,
  setlistAction,
  setlistReminder,
  newMemberRegistered,
  roleAssigned,
  general;

  static NotificationType fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'schedulecreated':
      case 'schedule_created':
      case 'schedule':
        return NotificationType.scheduleCreated;
      case 'setlistreminder':
      case 'setlist_reminder':
      case 'reminder':
        return NotificationType.setlistReminder;
      case 'setlistaction':
      case 'setlist_action':
      case 'setlist':
        return NotificationType.setlistAction;
      case 'newmemberregistered':
      case 'new_member_registered':
      case 'newmember':
        return NotificationType.newMemberRegistered;
      case 'roleassigned':
      case 'role_assigned':
      case 'roleupdated':
        return NotificationType.roleAssigned;
      case 'general':
        return NotificationType.general;
      case 'eventassignment':
      case 'event_assignment':
      case 'event':
      default:
        return NotificationType.eventAssignment;
    }
  }

  String get valueName {
    switch (this) {
      case NotificationType.scheduleCreated:
        return 'scheduleCreated';
      case NotificationType.setlistReminder:
        return 'setlistReminder';
      case NotificationType.setlistAction:
        return 'setlistAction';
      case NotificationType.newMemberRegistered:
        return 'newMemberRegistered';
      case NotificationType.roleAssigned:
        return 'roleAssigned';
      case NotificationType.general:
        return 'general';
      case NotificationType.eventAssignment:
        return 'eventAssignment';
    }
  }
}

@immutable
class NotificationItem {
  final String id;
  final String userId;
  final String title;
  final String message;
  final NotificationType type;
  final String? eventId;
  final String? setlistId;
  final String? targetUserId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    this.type = NotificationType.eventAssignment,
    this.eventId,
    this.setlistId,
    this.targetUserId,
    this.isRead = false,
    required this.createdAt,
  });

  /// Automatically marks notifications older than 29 days as expired
  bool get isExpired {
    final difference = DateTime.now().difference(createdAt);
    return difference.inDays >= 29;
  }

  NotificationItem copyWith({
    String? id,
    String? userId,
    String? title,
    String? message,
    NotificationType? type,
    String? eventId,
    String? setlistId,
    String? targetUserId,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      eventId: eventId ?? this.eventId,
      setlistId: setlistId ?? this.setlistId,
      targetUserId: targetUserId ?? this.targetUserId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? json['userId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      type: NotificationType.fromString(json['type'] as String?),
      eventId: json['event_id'] as String? ?? json['eventId'] as String?,
      setlistId: json['setlist_id'] as String? ?? json['setlistId'] as String?,
      targetUserId: json['target_user_id'] as String? ?? json['targetUserId'] as String?,
      isRead: json['is_read'] as bool? ?? json['isRead'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'type': type.valueName,
      'event_id': eventId,
      'setlist_id': setlistId,
      if (targetUserId != null) 'target_user_id': targetUserId,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          title == other.title &&
          message == other.message &&
          type == other.type &&
          eventId == other.eventId &&
          setlistId == other.setlistId &&
          targetUserId == other.targetUserId &&
          isRead == other.isRead &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^
      userId.hashCode ^
      title.hashCode ^
      message.hashCode ^
      type.hashCode ^
      eventId.hashCode ^
      setlistId.hashCode ^
      targetUserId.hashCode ^
      isRead.hashCode ^
      createdAt.hashCode;
}
