import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/providers/app_update_provider.dart';

/// Shared helper to format byte counts as `X.X MB` or `X KB`.
String formatUpdateBytes(int bytes) {
  if (bytes <= 0) return '0 KB';
  const kb = 1024;
  const mb = 1024 * 1024;
  if (bytes >= mb) {
    return '${(bytes / mb).toStringAsFixed(1)} MB';
  }
  return '${(bytes / kb).toStringAsFixed(0)} KB';
}

/// Modal shown when Google Drive auto-detection finds a newer release.
class UpdateAvailableDialog extends ConsumerWidget {
  const UpdateAvailableDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const UpdateAvailableDialog(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateProvider);
    final notifier = ref.read(appUpdateProvider.notifier);
    final latest = state.latestVersion;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (latest == null) {
      return const SizedBox.shrink();
    }

    final isDownloading = state.status == AppUpdateStatus.downloading;
    final isAwaitingPermission = state.status == AppUpdateStatus.awaitingPermission;
    final hasError = state.status == AppUpdateStatus.error && state.errorMessage != null;
    final canDismiss = !latest.forceUpdate && !isDownloading;

    return PopScope(
      canPop: canDismiss,
      child: AlertDialog(
        backgroundColor: isDark ? AppTheme.cardColorDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.system_update_rounded,
                color: AppTheme.primaryColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    latest.forceUpdate ? 'Required Update' : 'Update Available',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Google Drive Release',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.textSlate,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'v${state.installedVersion} (${state.installedBuildNumber})',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.textSlate,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        latest.displayLabel,
                        textAlign: TextAlign.end,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (latest.releaseNotes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  "What's New",
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  latest.releaseNotes,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    height: 1.45,
                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                  ),
                ),
              ],
              if (isDownloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: state.totalBytes > 0 ? state.downloadProgress : null,
                  borderRadius: BorderRadius.circular(6),
                  minHeight: 8,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(height: 8),
                Text(
                  state.totalBytes > 0
                      ? 'Downloading ${formatUpdateBytes(state.receivedBytes)} / ${formatUpdateBytes(state.totalBytes)} (${(state.downloadProgress * 100).round()}%)'
                      : 'Downloading APK (${formatUpdateBytes(state.receivedBytes)})...',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.textSlate,
                  ),
                ),
              ],
              if (isAwaitingPermission) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Please allow "Install unknown apps" for Bansay in Android Settings, then tap "Install APK" to finish updating.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: const Color(0xFF92400E),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              if (hasError) ...[
                const SizedBox(height: 14),
                Text(
                  state.errorMessage!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: const Color(0xFFEF4444),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (isDownloading)
            TextButton(
              onPressed: notifier.cancelDownload,
              child: const Text('Cancel'),
            )
          else ...[
            if (!latest.forceUpdate)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Later'),
              ),
            if (isAwaitingPermission) ...[
              TextButton(
                onPressed: notifier.openInstallPermissionSettings,
                child: const Text('Open Settings'),
              ),
              ElevatedButton(
                onPressed: notifier.retryInstallAfterPermission,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Install APK'),
              ),
            ] else ...[
              if (hasError)
                TextButton(
                  onPressed: notifier.openDriveFallback,
                  child: const Text('Open in Drive'),
                ),
              ElevatedButton.icon(
                onPressed: notifier.downloadAndInstallUpdate,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text(
                  hasError
                      ? 'Retry'
                      : (state.downloadedApkPath != null
                          ? 'Install Update'
                          : 'Update Now'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
