import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../profile/data/datasources/supabase_profile_data_source.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../entities/notification_item.dart';
import '../repositories/notification_repository.dart';

/// Dispatches onboarding notifications to Music Directors/Admins when a new
/// member registers, and role-assignment notifications to members when their
/// duties are assigned or updated.
class RoleAssignmentNotificationService {
  static const String localAdminId = '00000000-0000-4000-a000-000000000000';

  final NotificationRepository notificationRepository;
  final SupabaseProfileDataSource profileDataSource;

  const RoleAssignmentNotificationService({
    required this.notificationRepository,
    required this.profileDataSource,
  });

  /// Notifies all Music Directors and Admins once per newly registered
  /// unassigned member so they can assign their team role(s).
  Future<void> notifyMusicDirectorsOfNewMember(UserProfile newMember) async {
    if (newMember.id.trim().isEmpty || newMember.hasAssignedRole) return;

    List<UserProfile> allProfiles = const [];
    try {
      allProfiles = await profileDataSource.getAllProfiles();
    } catch (e) {
      debugPrint('[RoleAssignmentNotificationService] Failed to fetch profiles: $e');
    }

    final recipients = <String, UserProfile>{};
    for (final profile in allProfiles) {
      if (profile.canAssignRoles && profile.id.trim() != newMember.id.trim()) {
        final key = _identityKey(profile);
        if (key.isNotEmpty) {
          recipients[key] = profile;
        }
      }
    }

    // Ensure the built-in System Admin account also receives the notification
    // even if no separate row exists for it in public.profiles.
    if (!recipients.containsKey(localAdminId) &&
        newMember.id.trim() != localAdminId) {
      recipients[localAdminId] = UserProfile(
        id: localAdminId,
        name: 'System Admin',
        email: 'admin@church.org',
        roles: {TeamRole.musicDirector},
      );
    }

    if (recipients.isEmpty) return;

    final memberName =
        newMember.name.trim().isNotEmpty ? newMember.name.trim() : newMember.email;
    final emailSuffix =
        newMember.email.trim().isNotEmpty ? ' (${newMember.email.trim()})' : '';

    await Future.wait(
      recipients.values.map((recipient) {
        final targetId = recipient.id.trim().isNotEmpty
            ? recipient.id.trim()
            : recipient.name.trim();
        final notification = NotificationItem(
          id: 'notif_new_member_${newMember.id.trim()}_${_identityKey(recipient)}',
          userId: targetId,
          title: 'New Member Joined: $memberName',
          message:
              '$memberName$emailSuffix created an account and needs a team role assignment.',
          type: NotificationType.newMemberRegistered,
          targetUserId: newMember.id.trim(),
          createdAt: DateTime.now(),
        );
        return notificationRepository
            .sendNotification(notification)
            .catchError((_) {});
      }),
    );
  }

  /// Notifies [updatedMember] when a Music Director or Admin assigns or updates
  /// their team roles. Does nothing if the role set did not change.
  Future<void> notifyUserOfRoleAssignment({
    required UserProfile updatedMember,
    required Set<TeamRole> previousRoles,
    UserProfile? assignedBy,
  }) async {
    if (setEquals(previousRoles, updatedMember.roles)) return;

    final targetUserId = updatedMember.id.trim().isNotEmpty
        ? updatedMember.id.trim()
        : updatedMember.name.trim();
    if (targetUserId.isEmpty) return;

    final actor = (assignedBy != null && assignedBy.name.trim().isNotEmpty)
        ? assignedBy.name.trim()
        : 'Music Director';

    final roleNames = updatedMember.roles.map((r) => r.displayName).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final String title;
    final String message;
    if (roleNames.isNotEmpty) {
      title = previousRoles.isEmpty
          ? 'Role Assigned!'
          : 'Team Roles Updated';
      message =
          '$actor assigned your role(s): ${roleNames.join(', ')}. Your profile and app access have been updated.';
    } else {
      title = 'Team Roles Updated';
      message =
          '$actor updated your team role status to Pending Assignment.';
    }

    final notification = NotificationItem(
      id: 'notif_role_assigned_${targetUserId}_${DateTime.now().microsecondsSinceEpoch}',
      userId: targetUserId,
      title: title,
      message: message,
      type: NotificationType.roleAssigned,
      targetUserId: targetUserId,
      createdAt: DateTime.now(),
    );

    await notificationRepository
        .sendNotification(notification)
        .catchError((_) {});
  }

  String _identityKey(UserProfile user) {
    if (user.id.trim().isNotEmpty) return user.id.trim();
    return user.name.trim().toLowerCase();
  }
}

final roleAssignmentNotificationServiceProvider =
    Provider<RoleAssignmentNotificationService>((ref) {
  return RoleAssignmentNotificationService(
    notificationRepository: ref.watch(notificationRepositoryProvider),
    profileDataSource: ref.watch(supabaseProfileDataSourceProvider),
  );
});
