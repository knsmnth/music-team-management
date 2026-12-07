import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../core/responsive/adaptive_modal.dart';
import '../../../../core/responsive/responsive_breakpoints.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/providers/notification_providers.dart';

class NotificationCenterModal extends ConsumerWidget {
  const NotificationCenterModal({super.key});

  static void show(BuildContext context) {
    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 560,
      builder: (_) => const NotificationCenterModal(),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notificationsAsync = ref.watch(userNotificationsProvider);
    final user = ref.watch(authProvider);

    final isDialog = context.isTabletOrLarger;
    return Container(
      height: adaptiveModalHeight(context, phoneFactor: 0.78, maxDesktopHeight: 640),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141C2F) : Colors.white,
        borderRadius: isDialog
            ? BorderRadius.circular(24)
            : const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag Handle (phones only)
          if (!isDialog)
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            )
          else
            const SizedBox(height: 8),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'Notifications',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    notificationsAsync.when(
                      data: (items) {
                        final unread = items.where((n) => !n.isRead).length;
                        if (unread == 0) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$unread new',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.done_all_rounded, size: 20),
                      tooltip: 'Mark all as read',
                      onPressed: () async {
                        if (user != null) {
                          await ref.read(notificationRepositoryProvider).markAllAsRead(user.id, userName: user.name);
                          ref.read(notificationsRefreshTriggerProvider.notifier).state++;
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                      tooltip: 'Clear all',
                      onPressed: () async {
                        if (user != null) {
                          await ref.read(notificationRepositoryProvider).clearAllNotifications(user.id, userName: user.name);
                          ref.read(notificationsRefreshTriggerProvider.notifier).state++;
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Content List
          Expanded(
            child: notificationsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator.adaptive()),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text('Error loading notifications: $err', style: GoogleFonts.plusJakartaSans(color: const Color(0xFFEF4444))),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF23304A) : const Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.notifications_none_rounded, size: 48, color: AppTheme.textSlate),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No notifications yet',
                          style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "You're all caught up! You'll be alerted when assigned to service events.",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _buildNotificationCard(context, ref, item, isDark);
                  },
                );
              },
            ),
          ),

          // 29-Day Auto-Expiry Footnote
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
              border: Border(top: BorderSide(color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.auto_delete_outlined, size: 14, color: AppTheme.textSlate),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Notifications automatically expire after 29 days.',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  _NotificationStyle _styleFor(NotificationItem item) {
    switch (item.type) {
      case NotificationType.scheduleCreated:
        return const _NotificationStyle(
          color: Color(0xFF6366F1),
          icon: Icons.calendar_month_rounded,
          actionLabel: 'View Schedule →',
        );
      case NotificationType.setlistReminder:
        return const _NotificationStyle(
          color: Color(0xFFF59E0B),
          icon: Icons.notification_important_rounded,
          actionLabel: 'Create Setlist Now →',
        );
      case NotificationType.setlistAction:
        final hasSetlistId = item.setlistId != null && item.setlistId!.isNotEmpty;
        return _NotificationStyle(
          color: const Color(0xFF10B981),
          icon: Icons.queue_music_rounded,
          actionLabel: hasSetlistId ? 'Open Setlist →' : 'Create Setlist →',
        );
      case NotificationType.newMemberRegistered:
        return const _NotificationStyle(
          color: Color(0xFF6366F1),
          icon: Icons.person_add_alt_1_rounded,
          actionLabel: 'Assign Role →',
        );
      case NotificationType.roleAssigned:
        return const _NotificationStyle(
          color: Color(0xFF10B981),
          icon: Icons.verified_user_rounded,
          actionLabel: 'View Profile →',
        );
      case NotificationType.general:
        return const _NotificationStyle(
          color: AppTheme.primaryColor,
          icon: Icons.notifications_rounded,
          actionLabel: 'View Details →',
        );
      case NotificationType.eventAssignment:
        return const _NotificationStyle(
          color: AppTheme.primaryColor,
          icon: Icons.event_available_rounded,
          actionLabel: 'View Service Event →',
        );
    }
  }

  String? _routeFor(NotificationItem item) {
    if (item.type == NotificationType.newMemberRegistered) {
      final target = item.targetUserId;
      if (target != null && target.isNotEmpty) {
        return '/settings?assignMemberId=${Uri.encodeComponent(target)}';
      }
      return '/settings';
    }
    if (item.type == NotificationType.roleAssigned) {
      return '/profile';
    }
    if (item.type == NotificationType.setlistAction &&
        item.setlistId != null &&
        item.setlistId!.isNotEmpty) {
      return '/setlists/${item.setlistId}';
    }
    if (item.eventId != null && item.eventId!.isNotEmpty) {
      final isMakeSetlistPrompt = item.type == NotificationType.setlistReminder ||
          (item.type == NotificationType.setlistAction &&
              (item.setlistId == null || item.setlistId!.isEmpty));
      return isMakeSetlistPrompt
          ? '/calendar/${item.eventId}/setlist'
          : '/calendar/${item.eventId}';
    }
    return null;
  }

  Widget _buildNotificationCard(BuildContext context, WidgetRef ref, NotificationItem item, bool isDark) {
    final style = _styleFor(item);
    final primaryColor = style.color;
    final iconData = style.icon;
    final targetRoute = _routeFor(item);

    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        await ref.read(notificationRepositoryProvider).deleteNotification(item.id);
        ref.read(notificationsRefreshTriggerProvider.notifier).state++;
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            // Mark as read
            if (!item.isRead) {
              await ref.read(notificationRepositoryProvider).markAsRead(item.id);
              ref.read(notificationsRefreshTriggerProvider.notifier).state++;
            }

            if (context.mounted) {
              Navigator.pop(context); // Close sheet
              if (targetRoute != null) {
                if (targetRoute == '/profile' || targetRoute == '/dashboard') {
                  context.go(targetRoute);
                } else {
                  context.push(targetRoute);
                }
              }
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: item.isRead
                  ? (isDark ? const Color(0xFF141C2F) : Colors.white)
                  : (isDark ? const Color(0xFF23304A).withValues(alpha: 0.5) : AppTheme.primaryColor.withValues(alpha: 0.05)),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: item.isRead
                    ? (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0))
                    : primaryColor.withValues(alpha: 0.4),
                width: item.isRead ? 1.0 : 1.5,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Badge
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconData, color: primaryColor, size: 22),
                ),
                const SizedBox(width: 12),

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isDark ? AppTheme.textLight : AppTheme.textDark,
                              ),
                            ),
                          ),
                          Text(
                            _formatTimestamp(item.createdAt),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: AppTheme.textSlate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.message,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                          height: 1.3,
                        ),
                      ),
                      if (item.type == NotificationType.eventAssignment &&
                          item.eventId != null &&
                          item.eventId!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _NotificationAvailabilityControls(
                          notification: item,
                          isDark: isDark,
                        ),
                      ],
                      if (targetRoute != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              style.actionLabel,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Delete Button & Unread Indicator
                Column(
                  children: [
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 16, color: AppTheme.textSlate),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Delete notification',
                      onPressed: () async {
                        await ref.read(notificationRepositoryProvider).deleteNotification(item.id);
                        ref.read(notificationsRefreshTriggerProvider.notifier).state++;
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationStyle {
  final Color color;
  final IconData icon;
  final String actionLabel;

  const _NotificationStyle({
    required this.color,
    required this.icon,
    required this.actionLabel,
  });
}

class _NotificationAvailabilityControls extends ConsumerWidget {
  final NotificationItem notification;
  final bool isDark;

  const _NotificationAvailabilityControls({
    required this.notification,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final eventId = notification.eventId;
    if (user == null || eventId == null || eventId.isEmpty) {
      return const SizedBox.shrink();
    }

    final eventAsync = ref.watch(eventByIdProvider(eventId));
    final event = eventAsync.value;
    if (event == null) {
      return const SizedBox.shrink();
    }

    final isConfirmed = event.hasConfirmed(user.id) || event.hasConfirmed(user.name);
    final isDeclined = event.hasDeclined(user.id) || event.hasDeclined(user.name);

    Future<void> handleResponse(bool isAvailable) async {
      final repo = ref.read(eventRepositoryProvider);

      TeamRole? matchingRole;
      for (final entry in event.assignedMembers.entries) {
        final assignedHere = entry.value.any(
          (m) =>
              m.id == user.id ||
              (m.name.trim().isNotEmpty &&
                  m.name.trim().toLowerCase() == user.name.trim().toLowerCase()),
        );
        if (assignedHere || user.roles.contains(entry.key)) {
          matchingRole = entry.key;
          break;
        }
      }

      if (matchingRole != null) {
        await repo.setRoleAvailability(event.id, matchingRole, user, isAvailable);
      } else {
        await repo.setAssignmentAvailability(
          event.id,
          user.id,
          isAvailable,
          userName: user.name,
        );
      }

      if (!notification.isRead) {
        await ref.read(notificationRepositoryProvider).markAsRead(notification.id);
      }

      ref.read(eventsRefreshTriggerProvider.notifier).state++;
      ref.invalidate(eventByIdProvider(event.id));
      ref.invalidate(eventsStreamProvider);
      ref.read(notificationsRefreshTriggerProvider.notifier).state++;
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        ElevatedButton.icon(
          onPressed: () => handleResponse(true),
          icon: const Icon(Icons.check_circle_rounded, size: 13),
          label: const Text('Available'),
          style: ElevatedButton.styleFrom(
            backgroundColor: isConfirmed
                ? const Color(0xFF10B981)
                : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
            foregroundColor: isConfirmed
                ? Colors.white
                : (isDark ? AppTheme.textLight : AppTheme.textDark),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
        ElevatedButton.icon(
          onPressed: () => handleResponse(false),
          icon: const Icon(Icons.cancel_rounded, size: 13),
          label: const Text('Unavailable'),
          style: ElevatedButton.styleFrom(
            backgroundColor: isDeclined
                ? const Color(0xFFEF4444)
                : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
            foregroundColor: isDeclined
                ? Colors.white
                : (isDark ? AppTheme.textLight : AppTheme.textDark),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
