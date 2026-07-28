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
          eventId: eventId,
          title: 'New Service Assignment 🔔',
          body: '$userName assigned as $roleName for $eventTitle',
        );
      }
    });
  }

  /// Show simulated push notification banner at top of screen
  void _showNotificationBanner({
    required BuildContext context,
    required String eventId,
    required String title,
    required String body,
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
              handleNotificationTap(eventId);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.5),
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
                      color: AppTheme.primaryColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppTheme.primaryColor,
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
                    'Tap to view',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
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

  /// Deep link into Event Detail via GoRouter when notification is tapped
  void handleNotificationTap(String eventId) {
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      context.go('/calendar/$eventId');
    }
  }
}
