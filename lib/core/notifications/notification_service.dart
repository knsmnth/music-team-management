import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../router/app_router.dart';
import '../theme/app_theme.dart';

/// Provider exposing global NotificationService instance
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationService {
  bool _hasPermission = true;

  bool get hasPermission => _hasPermission;

  /// Request OS-level Push Notification Permissions
  Future<bool> requestPermissions() async {
    // Simulates OS-level permission dialog request
    _hasPermission = true;
    return true;
  }

  /// Simulate a background/foreground push notification for role assignment
  void simulateAssignmentNotification({
    required String eventId,
    required String eventTitle,
    required String roleName,
    required String userName,
    Duration delay = const Duration(seconds: 2),
  }) {
    Timer(delay, () {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        _showNotificationBanner(
          context: context,
          title: 'New Service Assignment 🔔',
          body: '$userName assigned as $roleName for $eventTitle',
          targetRoute: '/calendar/$eventId',
        );
      }
    });
  }

  /// Show an urgent in-app reminder banner when a scheduled event within 3 days lacks a setlist.
  void showSetlistReminderBanner({
    required String eventId,
    required String eventTitle,
    required String countdownText,
  }) {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      _showNotificationBanner(
        context: context,
        title: 'Setlist Reminder: $eventTitle 🎶',
        body: '$eventTitle is $countdownText and still has no setlist. Tap to create it.',
        targetRoute: '/calendar/$eventId/setlist',
        icon: Icons.queue_music_rounded,
        accentColor: const Color(0xFFF59E0B),
        actionLabel: 'Create Setlist',
      );
    }
  }

  /// Show an in-app banner to Music Directors/Admins when a new member signs up and needs a role.
  void showNewMemberBanner({
    required String memberId,
    required String memberName,
  }) {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      final route = memberId.isNotEmpty
          ? '/settings?assignMemberId=${Uri.encodeComponent(memberId)}'
          : '/settings';
      _showNotificationBanner(
        context: context,
        title: 'New Member Joined',
        body: '$memberName created an account and needs a team role assignment.',
        targetRoute: route,
        icon: Icons.person_add_alt_1_rounded,
        accentColor: const Color(0xFF6366F1),
        actionLabel: 'Assign Role',
      );
    }
  }

  /// Show an in-app banner when a user's roles have been assigned or updated by a Music Director.
  void showRoleAssignedBanner({
    required String title,
    required String body,
  }) {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      _showNotificationBanner(
        context: context,
        title: title,
        body: body,
        targetRoute: '/profile',
        icon: Icons.verified_user_rounded,
        accentColor: const Color(0xFF10B981),
        actionLabel: 'View Profile',
      );
    }
  }

  /// Show in-app notification banner at top of screen
  void _showNotificationBanner({
    required BuildContext context,
    required String title,
    required String body,
    required String targetRoute,
    IconData icon = Icons.notifications_active_rounded,
    Color accentColor = AppTheme.primaryColor,
    String actionLabel = 'Tap to view',
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(top: 10, left: 16, right: 16),
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              messenger.hideCurrentSnackBar();
              handleRouteTap(targetRoute);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(19, 91, 236, 0.25),
                    blurRadius: 15,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: accentColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.textLight : AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          body,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.textSlate,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    actionLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Deep link into any route via GoRouter when notification is tapped
  void handleRouteTap(String route) {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      if (route.startsWith('/settings')) {
        context.push(route);
      } else {
        context.go(route);
      }
    }
  }

  /// Deep link into Event Detail via GoRouter when notification is tapped
  void handleNotificationTap(String eventId) {
    handleRouteTap('/calendar/$eventId');
  }
}
