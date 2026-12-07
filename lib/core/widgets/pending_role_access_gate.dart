import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../features/auth/domain/providers/auth_provider.dart';
import '../services/realtime_sync_service.dart';
import '../theme/app_theme.dart';

/// Full-pane gate displayed on restricted sections (Calendar, Setlists) when
/// a newly registered user has not yet been assigned a team role by a Music
/// Director or Admin.
class PendingRoleAccessGate extends ConsumerStatefulWidget {
  final String featureTitle;
  final String? description;

  const PendingRoleAccessGate({
    super.key,
    required this.featureTitle,
    this.description,
  });

  @override
  ConsumerState<PendingRoleAccessGate> createState() =>
      _PendingRoleAccessGateState();
}

class _PendingRoleAccessGateState extends ConsumerState<PendingRoleAccessGate> {
  bool _isChecking = false;

  Future<void> _checkRoleStatus() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      await ref.read(realtimeSyncServiceProvider).syncNow();
      if (!mounted) return;
      final updatedUser = ref.read(authProvider);
      if (updatedUser != null && updatedUser.hasAssignedRole) {
        final roleNames = updatedUser.roles.map((r) => r.displayName).toList()
          ..sort();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Role assigned (${roleNames.join(', ')})! Access unlocked.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Still waiting for a Music Director to assign your role.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final warningColor = AppTheme.warningColor(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.cardDecoration(context, borderRadius: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: warningColor.withValues(alpha: isDark ? 0.18 : 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_clock_rounded,
                    size: 44,
                    color: warningColor,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '${widget.featureTitle} Locked',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.description ??
                      'Your account is waiting for a Music Director or Admin to assign your team role. Once assigned, your profile will refresh automatically and unlock access based on your role.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    height: 1.45,
                    color: AppTheme.secondaryTextColor(context),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isChecking ? null : _checkRoleStatus,
                    icon: _isChecking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      _isChecking ? 'Checking Role Status...' : 'Check Role Status',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/songs'),
                    icon: const Icon(Icons.library_music_rounded, size: 18),
                    label: const Text('Open Song Library'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
