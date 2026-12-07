import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/responsive/adaptive_modal.dart';
import '../../../../core/responsive/responsive_breakpoints.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../app_update/domain/providers/app_update_provider.dart';
import '../../../app_update/presentation/widgets/app_updates_settings_card.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../notifications/domain/providers/notification_providers.dart';
import '../../../notifications/domain/services/role_assignment_notification_service.dart';
import '../../../profile/data/datasources/supabase_profile_data_source.dart';
import '../../../profile/data/datasources/supabase_team_role_data_source.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/domain/providers/profile_provider.dart';
import '../../../profile/domain/providers/team_role_provider.dart';
import '../../../profile/presentation/widgets/profile_photo_editor.dart';
import '../../../service_calendar/data/repositories/event_repository_impl.dart';

/// Dedicated, redesigned Settings screen with grouped inset sections,
/// instant Appearance (System / Light / Dark) controls, Music Director tools,
/// Account & Security actions, App Updates, Feedback, and Sign Out.
class SettingsPage extends ConsumerStatefulWidget {
  final String? initialAssignMemberId;

  const SettingsPage({
    super.key,
    this.initialAssignMemberId,
  });

  /// Opens [SettingsPage] fullscreen reliably across both cold starts and
  /// hot-reloaded router instances (where a newly added `/settings` route may
  /// not yet exist in a cached [GoRouter] table).
  static Future<void> open(
    BuildContext context, {
    String? initialAssignMemberId,
  }) async {
    final router = GoRouter.maybeOf(context);
    final hasSettingsRoute = router != null &&
        router.configuration.routes.any(
          (route) => route is GoRoute && route.path == '/settings',
        );

    if (hasSettingsRoute) {
      final path = (initialAssignMemberId != null &&
              initialAssignMemberId.isNotEmpty)
          ? '/settings?assignMemberId=${Uri.encodeComponent(initialAssignMemberId)}'
          : '/settings';
      await router.push(path);
      return;
    }

    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/settings'),
        builder: (_) => SettingsPage(
          initialAssignMemberId: initialAssignMemberId,
        ),
      ),
    );
  }

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _handledInitialAssign = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(appUpdateProvider.notifier).initializeAndAutoCheck();
        _maybeOpenInitialMemberAssignment();
      }
    });
  }

  void _maybeOpenInitialMemberAssignment() {
    if (_handledInitialAssign) return;
    final targetId = widget.initialAssignMemberId?.trim();
    if (targetId == null || targetId.isEmpty) return;

    final user = ref.read(authProvider);
    if (user?.canAssignRoles != true) return;

    _handledInitialAssign = true;
    ref.invalidate(allProfilesProvider);
    _openManageMemberRolesModal(preselectMemberId: targetId);
  }

  void _openAccountInfoModal(UserProfile user) {
    final nameController = TextEditingController(text: user.name);
    String? pendingImageUrl = user.profileImageUrl;
    bool photoModified = false;
    bool isSaving = false;

    showAdaptiveModalSheet<void>(
      context: context,
      maxDialogWidth: 540,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = AppTheme.isDarkMode(context);
            final accent = AppTheme.accentColor(context);
            final hasPhoto =
                pendingImageUrl != null && pendingImageUrl!.trim().isNotEmpty;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor(context),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  border: isDark
                      ? const Border(
                          top: BorderSide(color: AppTheme.borderDark),
                        )
                      : null,
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppTheme.borderColor(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Edit Profile',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryTextColor(context),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: isSaving
                                  ? null
                                  : () => Navigator.of(sheetContext).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Live Avatar Preview & Change Photo Controls
                        Center(
                          child: Column(
                            children: [
                              Semantics(
                                button: true,
                                label: 'Change profile photo',
                                child: InkWell(
                                  onTap: isSaving
                                      ? null
                                      : () async {
                                          final result =
                                              await ProfilePhotoEditor
                                                  .pickPhotoUrl(
                                            context,
                                            currentImageUrl: pendingImageUrl,
                                          );
                                          if (result.changed &&
                                              context.mounted) {
                                            setModalState(() {
                                              pendingImageUrl = result.imageUrl;
                                              photoModified = true;
                                            });
                                          }
                                        },
                                  customBorder: const CircleBorder(),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      UserAvatarView(
                                        avatarUrl: pendingImageUrl,
                                        name: nameController.text.trim().isEmpty
                                            ? user.name
                                            : nameController.text.trim(),
                                        radius: 42,
                                        fontSize: 28,
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color: AppTheme.primaryColor,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color:
                                                  AppTheme.surfaceColor(context),
                                              width: 2.5,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: isSaving
                                        ? null
                                        : () async {
                                            final result =
                                                await ProfilePhotoEditor
                                                    .pickPhotoUrl(
                                              context,
                                              currentImageUrl: pendingImageUrl,
                                            );
                                            if (result.changed &&
                                                context.mounted) {
                                              setModalState(() {
                                                pendingImageUrl =
                                                    result.imageUrl;
                                                photoModified = true;
                                              });
                                            }
                                          },
                                    icon: Icon(
                                      Icons.photo_camera_outlined,
                                      size: 16,
                                      color: accent,
                                    ),
                                    label: Text(
                                      'Change Photo',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: accent.withValues(alpha: 0.45),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                  if (hasPhoto)
                                    TextButton.icon(
                                      onPressed: isSaving
                                          ? null
                                          : () {
                                              setModalState(() {
                                                pendingImageUrl = null;
                                                photoModified = true;
                                              });
                                            },
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                        color: AppTheme.dangerColor(context),
                                      ),
                                      label: Text(
                                        'Remove',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.dangerColor(context),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Profile Details Fields
                        TextField(
                          controller: nameController,
                          enabled: !isSaving,
                          onChanged: (_) => setModalState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          readOnly: true,
                          controller: TextEditingController(text: user.email),
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Assigned Roles: ${user.roles.isEmpty ? 'General Member' : user.roles.map((r) => r.displayName).join(', ')}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.secondaryTextColor(context),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: isSaving
                                    ? null
                                    : () => Navigator.of(sheetContext).pop(),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: isSaving
                                    ? null
                                    : () async {
                                        final newName =
                                            nameController.text.trim();
                                        if (newName.isEmpty) return;

                                        setModalState(() => isSaving = true);
                                        var updated = user.copyWith(
                                          name: newName,
                                        );
                                        if (photoModified) {
                                          final trimmedUrl =
                                              pendingImageUrl?.trim() ?? '';
                                          updated = trimmedUrl.isEmpty
                                              ? updated.copyWith(
                                                  clearProfileImageUrl: true,
                                                )
                                              : updated.copyWith(
                                                  profileImageUrl: trimmedUrl,
                                                );
                                        }

                                        ref
                                            .read(authProvider.notifier)
                                            .updateActiveProfile(updated);
                                        await ref
                                            .read(
                                              supabaseProfileDataSourceProvider,
                                            )
                                            .upsertProfile(updated);
                                        ref
                                            .read(
                                              profilesRefreshTriggerProvider
                                                  .notifier,
                                            )
                                            .state++;
                                        ref
                                            .read(
                                              eventsRefreshTriggerProvider
                                                  .notifier,
                                            )
                                            .state++;
                                        if (sheetContext.mounted) {
                                          Navigator.of(sheetContext).pop();
                                        }
                                        if (mounted) {
                                          ScaffoldMessenger.of(this.context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Profile updated successfully!',
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                                child: isSaving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Save Changes'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openChangePasswordModal(UserProfile user) {
    showDialog<void>(
      context: context,
      builder: (_) => _ChangePasswordDialog(userEmail: user.email),
    );
  }

  void _openFeedbackModal(UserProfile user) {
    String feedbackCategory = 'Bug Report';
    final commentsController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              title: Text(
                'App Status & Feedback',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryTextColor(context),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Report issues or share ideas. Messages are sent to laragakeanasamantha@gmail.com',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: feedbackCategory,
                    dropdownColor: AppTheme.elevatedSurfaceColor(context),
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      'Bug Report',
                      'Feature Request',
                      'Setlist Issue',
                      'General Feedback',
                    ]
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setStateModal(() => feedbackCategory = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentsController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Describe the issue or suggestions...',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(this.context);
                    final subject = Uri.encodeComponent(
                      '[Music Team App] $feedbackCategory from ${user.name}',
                    );
                    final body = Uri.encodeComponent(
                      'User: ${user.name} (${user.email})\nCategory: $feedbackCategory\n\nDetails:\n${commentsController.text}',
                    );
                    final emailUri = Uri.parse(
                      'mailto:laragakeanasamantha@gmail.com?subject=$subject&body=$body',
                    );

                    Navigator.of(dialogContext).pop();
                    try {
                      await launchUrl(emailUri);
                    } catch (_) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Feedback logged! Target: laragakeanasamantha@gmail.com',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Send Report'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openManageMemberRolesModal({String? preselectMemberId}) {
    bool didTriggerPreselect = false;

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 600,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final isDark = AppTheme.isDarkMode(context);
            final accent = AppTheme.accentColor(context);
            final profilesAsync = ref.watch(allProfilesProvider);
            final rawProfiles = profilesAsync.value ?? [];
            final profiles = List<UserProfile>.from(rawProfiles)
              ..sort((a, b) {
                final aUnassigned = !a.hasAssignedRole;
                final bUnassigned = !b.hasAssignedRole;
                if (aUnassigned != bUnassigned) {
                  return aUnassigned ? -1 : 1;
                }
                return a.name.toLowerCase().compareTo(b.name.toLowerCase());
              });

            if (!didTriggerPreselect &&
                preselectMemberId != null &&
                preselectMemberId.isNotEmpty &&
                profiles.isNotEmpty) {
              final matched = profiles
                  .where((p) => p.id == preselectMemberId)
                  .firstOrNull;
              if (matched != null) {
                didTriggerPreselect = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _openToggleMemberRoleDialog(matched);
                  }
                });
              }
            }

            return Container(
              height: adaptiveModalHeight(context, phoneFactor: 0.8, maxDesktopHeight: 660),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor(context),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: isDark
                    ? const Border(top: BorderSide(color: AppTheme.borderDark))
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.borderColor(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Assign Member Duties',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryTextColor(context),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                  Text(
                    'Music Director / Admin Duty Assignment Panel (Unassigned First)',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: profilesAsync.isLoading && profiles.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : ListView.separated(
                            itemCount: profiles.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final member = profiles[index];
                              final isSelf =
                                  member.id == ref.read(authProvider)?.id;

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                leading: UserAvatarView(
                                  avatarUrl: member.profileImageUrl,
                                  name: member.name,
                                  radius: 20,
                                ),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        member.name,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryTextColor(context),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (!member.hasAssignedRole) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.warningColor(context)
                                              .withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'Needs Role',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color:
                                                AppTheme.warningColor(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (isSelf) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'You',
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
                                subtitle: Text(
                                  member.roles.isNotEmpty
                                      ? member.roles
                                          .map((r) => r.displayName)
                                          .join(', ')
                                      : 'Unassigned (No Duty)',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: member.roles.isEmpty
                                        ? AppTheme.warningColor(context)
                                        : AppTheme.secondaryTextColor(context),
                                  ),
                                ),
                                trailing: TextButton(
                                  onPressed: () =>
                                      _openToggleMemberRoleDialog(member),
                                  child: const Text('Edit Duties'),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openToggleMemberRoleDialog(UserProfile member) {
    final rawRoles = ref.read(allTeamRolesProvider).value ?? TeamRole.values;
    final liveRoles = List<TeamRole>.from(rawRoles)
      ..sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
    final currentRoles = Set<TeamRole>.from(member.roles);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final accent = AppTheme.accentColor(context);
            return AlertDialog(
              title: Text(
                'Edit Duties for ${member.name}',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryTextColor(context),
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: liveRoles.map((role) {
                    final isChecked = currentRoles.contains(role);
                    return CheckboxListTile(
                      title: Text(
                        role.displayName,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryTextColor(context),
                        ),
                      ),
                      subtitle: role.isDepartmental
                          ? Text(
                              'Departmental Presentation',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                color: accent,
                              ),
                            )
                          : (role.isCustom
                              ? Text(
                                  'Custom Role',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    color: const Color(0xFFA78BFA),
                                  ),
                                )
                              : null),
                      value: isChecked,
                      onChanged: (val) {
                        setStateDialog(() {
                          if (val == true) {
                            currentRoles.add(role);
                          } else {
                            currentRoles.remove(role);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final previousRoles = Set<TeamRole>.from(member.roles);
                    final updatedMember = member.copyWith(roles: currentRoles);
                    final activeActor = ref.read(authProvider);
                    if (member.id == activeActor?.id) {
                      ref
                          .read(authProvider.notifier)
                          .updateActiveProfile(updatedMember);
                    }
                    await ref
                        .read(supabaseProfileDataSourceProvider)
                        .upsertProfile(updatedMember);
                    await ref
                        .read(roleAssignmentNotificationServiceProvider)
                        .notifyUserOfRoleAssignment(
                          updatedMember: updatedMember,
                          previousRoles: previousRoles,
                          assignedBy: activeActor,
                        );
                    ref.read(profilesRefreshTriggerProvider.notifier).state++;
                    ref.read(notificationsRefreshTriggerProvider.notifier).state++;
                    ref.invalidate(allProfilesProvider);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (mounted) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text('Updated duties for ${member.name}!'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  child: const Text('Save Duties'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openManageTeamRolesModal() {
    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 600,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final isDark = AppTheme.isDarkMode(context);
            final accent = AppTheme.accentColor(context);
            final teamRolesAsync = ref.watch(allTeamRolesProvider);
            final roles = teamRolesAsync.value ?? TeamRole.values;

            return Container(
              height: adaptiveModalHeight(context, phoneFactor: 0.85, maxDesktopHeight: 680),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor(context),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: isDark
                    ? const Border(top: BorderSide(color: AppTheme.borderDark))
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.borderColor(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Manage Available Roles',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryTextColor(context),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                  Text(
                    'Add or delete roles available for event rosters and member duty assignments',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openAddNewRoleDialog(sheetContext),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        'Add New Role to Roster',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      itemCount: roles.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final role = roles[index];
                        final roleColor =
                            role.isCustom ? const Color(0xFFA78BFA) : accent;

                        return ListTile(
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: roleColor.withValues(alpha: 0.15),
                            child: Icon(
                              role.isCustom
                                  ? Icons.auto_awesome_rounded
                                  : Icons.work_outline_rounded,
                              size: 16,
                              color: roleColor,
                            ),
                          ),
                          title: Text(
                            role.displayName,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppTheme.primaryTextColor(context),
                            ),
                          ),
                          subtitle: Text(
                            role.isCustom
                                ? 'Custom Role • Available on Roster'
                                : 'Standard Role • System Default',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: role.isCustom
                                  ? const Color(0xFFA78BFA)
                                  : AppTheme.secondaryTextColor(context),
                            ),
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: AppTheme.dangerColor(context),
                              size: 20,
                            ),
                            tooltip: 'Delete "${role.displayName}"',
                            onPressed: () =>
                                _confirmDeleteRole(sheetContext, role),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton.icon(
                      onPressed: () async {
                        final ds = ref.read(supabaseTeamRoleDataSourceProvider);
                        await ds.restoreDefaultRoles();
                        ref.read(teamRolesRefreshTriggerProvider.notifier).state++;
                        ref.invalidate(allTeamRolesProvider);
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Restored standard default roles'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.restore_rounded, size: 16),
                      label: Text(
                        'Restore Default Roles',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openAddNewRoleDialog(BuildContext parentContext) {
    final roleNameController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Add New Team Role',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryTextColor(dialogContext),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter the name of the role (e.g. Percussionist, Violinist, Sound Engineer, Usher).',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppTheme.secondaryTextColor(dialogContext),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: roleNameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Role Title *',
                  hintText: 'e.g. Violinist',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final input = roleNameController.text.trim();
                if (input.isEmpty) return;

                Navigator.of(dialogContext).pop();
                final ds = ref.read(supabaseTeamRoleDataSourceProvider);
                final createdRole = await ds.addTeamRole(input);

                ref.read(teamRolesRefreshTriggerProvider.notifier).state++;
                ref.invalidate(allTeamRolesProvider);

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Added "${createdRole.displayName}" to roster & profile duties!',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Add Role'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteRole(
    BuildContext parentContext,
    TeamRole role,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.delete_outline_rounded,
              color: AppTheme.dangerColor(dialogContext),
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'Delete Role',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppTheme.primaryTextColor(dialogContext),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${role.displayName}" from available roster roles?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.secondaryTextColor(dialogContext),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final ds = ref.read(supabaseTeamRoleDataSourceProvider);
      await ds.deleteTeamRole(role);

      ref.read(teamRolesRefreshTriggerProvider.notifier).state++;
      ref.invalidate(allTeamRolesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed "${role.displayName}" from roster roles'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.logout_rounded,
                color: AppTheme.dangerColor(dialogContext),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Log Out',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: AppTheme.primaryTextColor(dialogContext),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to log out of your account?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.secondaryTextColor(dialogContext),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          const SnackBar(
            content: Text('Logged out successfully'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go('/dashboard'),
              ),
        title: Text(
          'Settings',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final gutter = ResponsiveBreakpoints.gutterForWidth(
            constraints.maxWidth,
          );
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 36),
            child: ResponsiveCenter(
              maxWidth: ResponsiveBreakpoints.maxReadingWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
            // 1. Compact Account Summary Banner
            _AccountSummaryCard(
              user: user,
              onEditPhoto: () =>
                  ProfilePhotoEditor.showEditPhotoModal(context, ref, user),
              onEditAccount: () => _openAccountInfoModal(user),
            ),
            const SizedBox(height: 22),

            // 2. Appearance Section (Visual Theme Mode Switcher)
            const _SectionLabel(title: 'APPEARANCE'),
            const SizedBox(height: 8),
            _GroupedSettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isDark
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              size: 20,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Theme Mode',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: AppTheme.primaryTextColor(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Choose how Bansay looks on this device',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: AppTheme.secondaryTextColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _ThemeModeSelector(
                        selected: themeMode,
                        onSelected: (mode) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(mode),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // 3. Music Director Controls (Authorized Users Only)
            if (user.canAssignRoles) ...[
              _SectionLabel(
                title: 'MUSIC DIRECTOR CONTROLS',
                accentColor: accent,
              ),
              const SizedBox(height: 8),
              _GroupedSettingsCard(
                children: [
                  _SettingsTile(
                    icon: Icons.manage_accounts_rounded,
                    iconColor: accent,
                    title: 'Assign Team Member Duties',
                    subtitle: 'Set roles & positions for members',
                    onTap: _openManageMemberRolesModal,
                  ),
                  const _InsetDivider(),
                  _SettingsTile(
                    icon: Icons.badge_rounded,
                    iconColor: const Color(0xFFA78BFA),
                    title: 'Manage Available Team Roles',
                    subtitle: 'Add or remove roster roles',
                    onTap: _openManageTeamRolesModal,
                  ),
                ],
              ),
              const SizedBox(height: 22),
            ],

            // 4. Account & Security
            const _SectionLabel(title: 'ACCOUNT & SECURITY'),
            const SizedBox(height: 8),
            _GroupedSettingsCard(
              children: [
                _SettingsTile(
                  icon: Icons.person_outline_rounded,
                  iconColor: accent,
                  title: 'Account Information',
                  subtitle: 'Name, email & assigned roles',
                  onTap: () => _openAccountInfoModal(user),
                ),
                const _InsetDivider(),
                _SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  iconColor: const Color(0xFFA78BFA),
                  title: 'Change Password',
                  subtitle: 'Update your sign-in password',
                  onTap: () => _openChangePasswordModal(user),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // 5. App Updates
            const AppUpdatesSettingsCard(),
            const SizedBox(height: 18),

            // 6. Support & Feedback
            const _SectionLabel(title: 'SUPPORT'),
            const SizedBox(height: 8),
            _GroupedSettingsCard(
              children: [
                _SettingsTile(
                  icon: Icons.bug_report_outlined,
                  iconColor: isDark
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFFD97706),
                  title: 'Report App Status & Feedback',
                  subtitle: 'Send feedback or bug report',
                  onTap: () => _openFeedbackModal(user),
                ),
              ],
            ),
            const SizedBox(height: 26),

            // 7. Sign Out
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: AppTheme.dangerColor(context),
                ),
                label: Text(
                  'Log Out',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppTheme.dangerColor(context),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor:
                      const Color(0xFFEF4444).withValues(alpha: isDark ? 0.12 : 0.07),
                  side: BorderSide(
                    color: const Color(0xFFEF4444)
                        .withValues(alpha: isDark ? 0.32 : 0.35),
                    width: 1.1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
          );
        },
      ),
    );
  }
}

class _AccountSummaryCard extends StatelessWidget {
  final UserProfile user;
  final VoidCallback onEditPhoto;
  final VoidCallback onEditAccount;

  const _AccountSummaryCard({
    required this.user,
    required this.onEditPhoto,
    required this.onEditAccount,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentColor(context);
    final roleCount = user.roles.length + (user.isAdmin ? 1 : 0);

    return Material(
      color: AppTheme.surfaceColor(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppTheme.borderColor(context)),
      ),
      child: InkWell(
        onTap: onEditAccount,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Change profile photo',
                child: InkWell(
                  onTap: onEditPhoto,
                  customBorder: const CircleBorder(),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      UserAvatarView(
                        avatarUrl: user.profileImageUrl,
                        name: user.name,
                        radius: 26,
                        fontSize: 18,
                      ),
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.surfaceColor(context),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryTextColor(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        roleCount > 0
                            ? '$roleCount ${roleCount == 1 ? 'Active Role' : 'Active Roles'}'
                            : 'Pending Role Assignment',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppTheme.secondaryTextColor(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeModeSelector extends StatelessWidget {
  final ThemeMode selected;
  final ValueChanged<ThemeMode> onSelected;

  const _ThemeModeSelector({
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final options = [
      (mode: ThemeMode.system, label: 'System', icon: Icons.brightness_auto_rounded),
      (mode: ThemeMode.light, label: 'Light', icon: Icons.light_mode_rounded),
      (mode: ThemeMode.dark, label: 'Dark', icon: Icons.dark_mode_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = selected == opt.mode;
          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label: '${opt.label} theme',
              child: InkWell(
                onTap: () => onSelected(opt.mode),
                borderRadius: BorderRadius.circular(9),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isDark ? AppTheme.primaryColor : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: isSelected && !isDark
                        ? AppTheme.cardShadow
                        : const [],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          opt.icon,
                          size: 15,
                          color: isSelected
                              ? (isDark ? Colors.white : AppTheme.primaryColor)
                              : AppTheme.secondaryTextColor(context),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            opt.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: isSelected
                                  ? (isDark ? Colors.white : AppTheme.primaryColor)
                                  : AppTheme.secondaryTextColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final Color? accentColor;

  const _SectionLabel({
    required this.title,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: accentColor ?? AppTheme.secondaryTextColor(context),
        ),
      ),
    );
  }
}

class _GroupedSettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _GroupedSettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceColor(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppTheme.borderColor(context)),
      ),
      child: Column(children: children),
    );
  }
}

class _InsetDivider extends StatelessWidget {
  const _InsetDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 62,
      endIndent: 14,
      color: AppTheme.dividerColor(context),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppTheme.primaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.secondaryTextColor(context),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  final String userEmail;

  const _ChangePasswordDialog({required this.userEmail});

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isUpdating = false;
  bool _isSendingRecovery = false;
  String? _errorText;

  @override
  void dispose() {
    _currentPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _handleUpdatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isUpdating = true;
      _errorText = null;
    });

    final error = await ref.read(authProvider.notifier).changePassword(
          currentPassword: _currentPassController.text,
          newPassword: _newPassController.text,
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isUpdating = false;
        _errorText = error;
      });
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password changed successfully!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleSendRecoveryEmail() async {
    setState(() {
      _isSendingRecovery = true;
      _errorText = null;
    });

    final error = await ref
        .read(authProvider.notifier)
        .sendPasswordResetEmail(widget.userEmail);

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isSendingRecovery = false;
        _errorText = error;
      });
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Password recovery email sent to ${widget.userEmail}. Check your inbox.',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isUpdating || _isSendingRecovery;

    return AlertDialog(
      title: Text(
        'Change Password',
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryTextColor(context),
        ),
      ),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorText != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      _errorText!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.dangerColor(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _currentPassController,
                  obscureText: _obscureCurrent,
                  enabled: !busy,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Current Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureCurrent
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                    ),
                  ),
                  validator: (v) => v == null || v.isEmpty
                      ? 'Current password is required'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _newPassController,
                  obscureText: _obscureNew,
                  enabled: !busy,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureNew = !_obscureNew),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'New password is required';
                    }
                    if (v.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    if (v == _currentPassController.text) {
                      return 'New password must be different from current';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _confirmPassController,
                  obscureText: _obscureConfirm,
                  enabled: !busy,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleUpdatePassword(),
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Please confirm your new password';
                    }
                    if (v != _newPassController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: busy ? null : _handleSendRecoveryEmail,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: _isSendingRecovery
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.mail_outline_rounded, size: 16),
                    label: Text(
                      'Forgot current password? Send recovery email',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: busy ? null : _handleUpdatePassword,
          child: _isUpdating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Update Password'),
        ),
      ],
    );
  }
}
