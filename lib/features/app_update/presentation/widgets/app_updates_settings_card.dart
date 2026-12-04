import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/app_update_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/providers/app_update_provider.dart';
import 'update_available_dialog.dart';

/// Settings card inside `ProfilePage` for viewing installed version, toggling
/// startup auto-checks, and downloading/installing Google Drive updates on Android.
class AppUpdatesSettingsCard extends ConsumerWidget {
  const AppUpdatesSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appUpdateProvider);
    final notifier = ref.read(appUpdateProvider.notifier);
    final isAndroidInAppInstallSupported =
        ref.watch(appInstallerChannelProvider).isAndroidInAppInstallSupported;
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    final hasUpdate = isAndroidInAppInstallSupported && state.hasAvailableUpdate;
    final latest = state.latestVersion;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Row(
            children: [
              Text(
                'App Updates',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
              if (hasUpdate) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'NEW',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppTheme.surfaceColor(context),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: hasUpdate
                  ? accent.withValues(alpha: 0.5)
                  : AppTheme.borderColor(context),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: (hasUpdate
                                ? accent
                                : AppTheme.successColor(context))
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        hasUpdate
                            ? Icons.system_update_rounded
                            : Icons.verified_outlined,
                        size: 20,
                        color: hasUpdate
                            ? accent
                            : AppTheme.successColor(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Version ${state.installedVersion} (Build ${state.installedBuildNumber})',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppTheme.primaryTextColor(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isAndroidInAppInstallSupported
                                ? _buildStatusSubtitle(state)
                                : (kIsWeb
                                    ? 'Web App updates automatically on refresh'
                                    : 'Managed via TestFlight / App Store'),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: isAndroidInAppInstallSupported &&
                                      state.status == AppUpdateStatus.error
                                  ? AppTheme.dangerColor(context)
                                  : AppTheme.secondaryTextColor(context),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isAndroidInAppInstallSupported) ...[
                      if (state.status == AppUpdateStatus.checking)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (!hasUpdate &&
                          state.status != AppUpdateStatus.downloading &&
                          state.status != AppUpdateStatus.awaitingPermission)
                        TextButton(
                          onPressed: () => notifier.checkForUpdates(),
                          style: TextButton.styleFrom(
                            backgroundColor: accent.withValues(alpha: 0.14),
                            foregroundColor: accent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          child: const Text('Check for Updates'),
                        ),
                    ],
                  ],
                ),
              ),
              if (isAndroidInAppInstallSupported) ...[
                if (state.status == AppUpdateStatus.downloading) ...[
                  Divider(height: 1, color: AppTheme.dividerColor(context)),
                  _buildDownloadingTile(state, notifier),
                ] else if (state.status == AppUpdateStatus.awaitingPermission) ...[
                  Divider(height: 1, color: AppTheme.dividerColor(context)),
                  _buildPermissionTile(notifier),
                ] else if (hasUpdate && latest != null) ...[
                  Divider(height: 1, color: AppTheme.dividerColor(context)),
                  _buildAvailableUpdateTile(
                    context: context,
                    isDark: isDark,
                    state: state,
                    notifier: notifier,
                  ),
                ],
                Divider(height: 1, color: AppTheme.dividerColor(context)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.autorenew_rounded,
                          size: 20,
                          color: isDark
                              ? const Color(0xFFA78BFA)
                              : const Color(0xFF7C3AED),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Auto-check for updates',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: AppTheme.primaryTextColor(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Check for updates on app launch',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                color: AppTheme.secondaryTextColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: state.autoCheckEnabled,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppTheme.primaryColor,
                        onChanged: notifier.setAutoCheckEnabled,
                      ),
                    ],
                  ),
                ),
                if (state.status == AppUpdateStatus.error) ...[
                  Divider(height: 1, color: AppTheme.dividerColor(context)),
                  ListTile(
                    leading: Icon(
                      Icons.open_in_new_rounded,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                    title: Text(
                      'Open in Google Drive',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: AppTheme.primaryTextColor(context),
                      ),
                    ),
                    subtitle: Text(
                      'Download directly from the APP Update folder',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                    onTap: notifier.openDriveFallback,
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _buildStatusSubtitle(AppUpdateState state) {
    switch (state.status) {
      case AppUpdateStatus.checking:
        return 'Checking Google Drive for updates...';
      case AppUpdateStatus.downloading:
        return 'Downloading ${state.latestVersion?.displayLabel ?? 'update'}...';
      case AppUpdateStatus.awaitingPermission:
        return 'Waiting for Android "Install unknown apps" permission';
      case AppUpdateStatus.readyToInstall:
        return 'Update downloaded and ready to install';
      case AppUpdateStatus.error:
        return state.errorMessage ?? 'Could not check for updates';
      case AppUpdateStatus.updateAvailable:
        return 'Update available: ${state.latestVersion?.displayLabel ?? ''}';
      case AppUpdateStatus.upToDate:
      case AppUpdateStatus.idle:
        if (state.hasAvailableUpdate && state.latestVersion != null) {
          return 'Update available: ${state.latestVersion!.displayLabel}';
        }
        if (state.status == AppUpdateStatus.upToDate &&
            state.latestVersion == null) {
          return 'Up to date • No releases in Drive folder yet';
        }
        if (state.lastCheckedAt != null) {
          final formatted =
              DateFormat('MMM d, h:mm a').format(state.lastCheckedAt!.toLocal());
          return state.status == AppUpdateStatus.upToDate
              ? 'Up to date • Checked $formatted'
              : 'Last checked $formatted';
        }
        return AppUpdateConfig.isConfigured
            ? 'Tap Check for Updates to scan Google Drive'
            : 'Google Drive update folder ID not configured yet';
    }
  }

  Widget _buildDownloadingTile(
    AppUpdateState state,
    AppUpdateNotifier notifier,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Downloading ${state.latestVersion?.displayLabel ?? 'update'}',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              TextButton(
                onPressed: notifier.cancelDownload,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: state.totalBytes > 0 ? state.downloadProgress : null,
            borderRadius: BorderRadius.circular(6),
            minHeight: 7,
            color: AppTheme.primaryColor,
          ),
          const SizedBox(height: 6),
          Text(
            state.totalBytes > 0
                ? '${formatUpdateBytes(state.receivedBytes)} / ${formatUpdateBytes(state.totalBytes)} (${(state.downloadProgress * 100).round()}%)'
                : '${formatUpdateBytes(state.receivedBytes)} downloaded...',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: AppTheme.textSlate,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionTile(AppUpdateNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enable "Install unknown apps" for Bansay to install the downloaded APK.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: const Color(0xFFD97706),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: notifier.openInstallPermissionSettings,
                  child: const Text('Open Settings'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: notifier.retryInstallAfterPermission,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Install APK'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableUpdateTile({
    required BuildContext context,
    required bool isDark,
    required AppUpdateState state,
    required AppUpdateNotifier notifier,
  }) {
    final latest = state.latestVersion!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'New Version Ready: ${latest.displayLabel}',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppTheme.accentColor(context),
            ),
          ),
          if (latest.releaseNotes.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              latest.releaseNotes,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                height: 1.4,
                color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: notifier.downloadAndInstallUpdate,
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    state.downloadedApkPath != null
                        ? 'Install ${latest.displayLabel}'
                        : 'Update to v${latest.version}',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Open in Google Drive',
                onPressed: notifier.openDriveFallback,
                icon: const Icon(Icons.open_in_new_rounded),
              ),
              IconButton(
                tooltip: 'Re-check for updates',
                onPressed: state.status == AppUpdateStatus.checking
                    ? null
                    : () => notifier.checkForUpdates(),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
