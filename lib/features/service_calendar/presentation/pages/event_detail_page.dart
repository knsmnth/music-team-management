import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/responsive/adaptive_modal.dart';
import '../../../../core/responsive/responsive_breakpoints.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/pending_role_access_gate.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../notifications/domain/providers/notification_providers.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/domain/providers/profile_provider.dart';
import '../../../profile/domain/providers/team_role_provider.dart';
import '../../../setlists/data/repositories/setlist_repository_impl.dart';
import '../../../setlists/domain/entities/setlist.dart';
import '../../../setlists/domain/services/youtube_metadata_service.dart';
import '../../data/repositories/event_repository_impl.dart';
import '../../domain/entities/event.dart';

class EventDetailPage extends ConsumerWidget {
  final String eventId;

  const EventDetailPage({
    super.key,
    required this.eventId,
  });

  void _openEditRosterModal(BuildContext context, WidgetRef ref, Event event) {
    final profilesAsync = ref.read(allProfilesProvider);
    final availableProfiles = profilesAsync.value ?? [];

    Map<TeamRole, List<UserProfile>> rosterCopy = Map.from(event.assignedMembers);

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 600,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final liveRoles = ref.read(allTeamRolesProvider).value ?? TeamRole.values;
            final availableRolesToAdd = (liveRoles.where((r) => !rosterCopy.containsKey(r)).toList())
              ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));

            return Container(
              height: adaptiveModalHeight(context, phoneFactor: 0.75, maxDesktopHeight: 640),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141C2F) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Edit Team Roster',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.textLight : AppTheme.textDark,
                            ),
                          ),
                          Text(
                            'Music Director Roster Management Mode',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Add Role Button
                  if (availableRolesToAdd.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) {
                                return AlertDialog(
                                  backgroundColor: isDark ? const Color(0xFF141C2F) : Colors.white,
                                  title: Text('Select Role to Add', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                                  content: SizedBox(
                                    width: double.maxFinite,
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      itemCount: availableRolesToAdd.length,
                                      separatorBuilder: (_, __) => const Divider(height: 1),
                                      itemBuilder: (context, index) {
                                        final role = availableRolesToAdd[index];
                                        return ListTile(
                                          title: Text(role.displayName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                                          onTap: () {
                                            setModalState(() {
                                              rosterCopy[role] = [];
                                            });
                                            Navigator.pop(context);
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                          icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                          label: const Text('+ Add Duty Position to Roster'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryColor,
                            side: const BorderSide(color: AppTheme.primaryColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ),

                  // Role List (Drag and Drop Reordering)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final roleKeys = rosterCopy.keys.toList();

                        return ReorderableListView.builder(
                          itemCount: roleKeys.length,
                          onReorder: (oldIndex, newIndex) {
                            setModalState(() {
                              if (newIndex > oldIndex) newIndex -= 1;
                              final movedRole = roleKeys.removeAt(oldIndex);
                              roleKeys.insert(newIndex, movedRole);

                              final Map<TeamRole, List<UserProfile>> reorderedMap = {};
                              for (final r in roleKeys) {
                                reorderedMap[r] = rosterCopy[r] ?? [];
                              }
                              rosterCopy = reorderedMap;
                            });
                          },
                          itemBuilder: (context, index) {
                            final role = roleKeys[index];
                            final assigned = rosterCopy[role] ?? [];
                            final hasMembers = assigned.isNotEmpty;
                            final hasUnavailableMember = hasMembers && assigned.any((m) => event.isMemberDeclined(m));

                            return Container(
                              key: ValueKey('roster_${role.name}'),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: hasUnavailableMember
                                    ? (isDark ? const Color(0xFF451A03).withValues(alpha: 0.4) : const Color(0xFFFEF3C7))
                                    : (isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: hasUnavailableMember
                                      ? const Color(0xFFF59E0B)
                                      : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                                  width: hasUnavailableMember ? 1.5 : 1.0,
                                ),
                              ),
                              child: ListTile(
                                leading: ReorderableDragStartListener(
                                  index: index,
                                  child: const Icon(Icons.drag_handle_rounded, color: AppTheme.textSlate, size: 20),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            title: Row(
                              children: [
                                Text(
                                  role.displayName,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: hasUnavailableMember ? const Color(0xFFD97706) : AppTheme.textSlate,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (hasUnavailableMember) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'Needs Reassignment',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFFD97706),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasMembers ? assigned.map((m) => m.name).join(', ') : 'Unassigned (Tap to assign)',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14,
                                    fontWeight: hasMembers ? FontWeight.bold : FontWeight.normal,
                                    color: hasMembers ? (isDark ? AppTheme.textLight : AppTheme.textDark) : const Color(0xFF94A3B8),
                                  ),
                                ),
                                if (hasUnavailableMember)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFD97706)),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Member marked Unavailable — Please reassign!',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFFD97706),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ElevatedButton(
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) {
                                        return AlertDialog(
                                          backgroundColor: isDark ? const Color(0xFF141C2F) : Colors.white,
                                          title: Text('Assign ${role.displayName}', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                                          content: SizedBox(
                                            width: double.maxFinite,
                                            child: ListView.separated(
                                              shrinkWrap: true,
                                              itemCount: availableProfiles.length,
                                              separatorBuilder: (_, __) => const Divider(height: 1),
                                              itemBuilder: (context, idx) {
                                                final profile = availableProfiles[idx];
                                                final isSelected = assigned.any((p) => p.id == profile.id);
                                                final isProfileUnavailable = event.isMemberDeclined(profile);

                                                return ListTile(
                                                  leading: UserAvatarView(
                                                    avatarUrl: profile.profileImageUrl,
                                                    name: profile.name,
                                                    radius: 18,
                                                  ),
                                                  title: Row(
                                                    children: [
                                                      Text(
                                                        profile.name,
                                                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
                                                      ),
                                                      if (isProfileUnavailable) ...[
                                                        const SizedBox(width: 8),
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                          decoration: BoxDecoration(
                                                            color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                                                            borderRadius: BorderRadius.circular(4),
                                                          ),
                                                          child: Text(
                                                            'Unavailable',
                                                            style: GoogleFonts.plusJakartaSans(
                                                              fontSize: 10,
                                                              color: const Color(0xFFEF4444),
                                                              fontWeight: FontWeight.bold,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  subtitle: Text(
                                                    profile.roles.map((r) => r.displayName).join(', '),
                                                    style: GoogleFonts.plusJakartaSans(fontSize: 11),
                                                  ),
                                                  trailing: isSelected ? const Icon(Icons.check_circle, color: AppTheme.primaryColor) : null,
                                                  onTap: () {
                                                    setModalState(() {
                                                      if (isSelected) {
                                                        rosterCopy[role]!.removeWhere((p) => p.id == profile.id);
                                                      } else {
                                                        rosterCopy[role] = [profile];
                                                      }
                                                    });
                                                    Navigator.pop(context);
                                                  },
                                                );
                                              },
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: hasUnavailableMember
                                        ? const Color(0xFFF59E0B)
                                        : AppTheme.primaryColor.withValues(alpha: 0.15),
                                    foregroundColor: hasUnavailableMember ? Colors.white : AppTheme.primaryColor,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  child: Text(
                                    hasUnavailableMember ? 'Reassign Now' : (hasMembers ? 'Reassign' : 'Assign'),
                                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 11),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
                                  onPressed: () {
                                    setModalState(() {
                                      rosterCopy.remove(role);
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

                  // Save Roster Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final updatedEvent = event.copyWith(assignedMembers: rosterCopy);
                        final repo = ref.read(eventRepositoryProvider);
                        await repo.createOrUpdateEvent(updatedEvent, isNewSchedule: false);
                        ref.read(eventsRefreshTriggerProvider.notifier).state++;
                        ref.read(notificationsRefreshTriggerProvider.notifier).state++;
                        ref.invalidate(eventByIdProvider(event.id));
                        ref.invalidate(eventsStreamProvider);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Updated roster assignments for ${event.title}!', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                              backgroundColor: const Color(0xFF10B981),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Save Roster Changes', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authProvider);
    if (currentUser != null && !currentUser.hasAssignedRole) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Service Details',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/dashboard');
              }
            },
          ),
        ),
        body: const PendingRoleAccessGate(featureTitle: 'Service Details'),
      );
    }

    final eventAsync = ref.watch(eventByIdProvider(eventId));
    final setlistAsync = ref.watch(setlistByEventIdProvider(eventId));
    final allProfilesAsync = ref.watch(allProfilesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Service Details',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/calendar');
            }
          },
        ),
        actions: [
          if (eventAsync.value != null)
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final event = eventAsync.value!;
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) {
                      final isDark = Theme.of(context).brightness == Brightness.dark;
                      return AlertDialog(
                        backgroundColor: isDark ? const Color(0xFF141C2F) : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        title: Row(
                          children: [
                            const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF10B981), size: 24),
                            const SizedBox(width: 8),
                            Text(
                              'Complete Service?',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: isDark ? AppTheme.textLight : AppTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                        content: Text(
                          'Are you sure "${event.title}" is finished? It will be marked as done and removed from the active schedule.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: AppTheme.textSlate,
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text('Cancel', style: GoogleFonts.plusJakartaSans(color: AppTheme.textSlate)),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => Navigator.pop(context, true),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: Text(
                              'Complete Service',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      );
                    },
                  );

                  if (confirmed == true) {
                    final repo = ref.read(eventRepositoryProvider);
                    await repo.deleteEvent(event.id);
                    ref.read(eventsRefreshTriggerProvider.notifier).state++;

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Marked "${event.title}" as Completed & removed from schedule! 🎉',
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                          ),
                          backgroundColor: const Color(0xFF10B981),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/calendar');
                      }
                    }
                  }
                },
                icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: const Text('Complete Service'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? AppTheme.textLight : AppTheme.textDark,
                  side: BorderSide(color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ),
        ],
      ),
      body: eventAsync.when(
        data: (event) {
          final eventTitle = event?.title ?? 'Sunday Worship Service';
          final location = event?.location ?? 'Main Sanctuary';
          final dateTime = event?.dateTime ?? DateTime.now();
          final startTime = event?.startTime ?? '9:00 AM';
          final endTime = event?.endTime ?? '11:30 AM';
          final formattedDate = DateFormat('EEEE, MMMM d, yyyy').format(dateTime);

          final isConfirmed = event?.isConfirmed ?? false;
          final statusLabel = event?.effectiveStatus ?? 'Scheduled';

          final canEditRoster = currentUser != null && currentUser.isMusicDirector;

          final declinedCount = event?.declinedUserIds.length ?? 0;

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final gutter = ResponsiveBreakpoints.gutterForWidth(width);
              final isSplitDetail = width >= ResponsiveBreakpoints.splitWide;

              final primaryColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cardColorDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isConfirmed
                                  ? const Color(0xFF10B981).withValues(alpha: 0.15)
                                  : const Color(0xFFF59E0B).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              statusLabel,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isConfirmed ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                              ),
                            ),
                          ),
                          Text(
                            '$startTime - $endTime',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSlate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        eventTitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 15, color: AppTheme.primaryColor),
                          const SizedBox(width: 8),
                          Text(
                            formattedDate,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              color: AppTheme.textSlate,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, size: 16, color: Color(0xFFEF4444)),
                          const SizedBox(width: 8),
                          Text(
                            location,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              color: AppTheme.textSlate,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Setlist Section Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Service Setlist',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                      ),
                    ),
                    if (currentUser?.canCreateSetlist == true)
                      TextButton.icon(
                        onPressed: () {
                          context.push('/calendar/$eventId/setlist');
                        },
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: const Text('Edit Setlist'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Live Attached Setlist Viewer
                setlistAsync.when(
                  data: (setlist) {
                    if (setlist == null || setlist.categories.isEmpty || setlist.songCount == 0) {
                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.cardColorDark : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(Icons.queue_music_rounded, size: 36, color: Color(0xFF94A3B8)),
                              const SizedBox(height: 8),
                              Text(
                                'No setlist created for this service yet.',
                                style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.textSlate),
                              ),
                              const SizedBox(height: 12),
                              if (currentUser?.canCreateSetlist == true)
                                ElevatedButton.icon(
                                  onPressed: () {
                                    context.push('/calendar/$eventId/setlist');
                                  },
                                  icon: const Icon(Icons.playlist_add_rounded, size: 18),
                                  label: const Text('Create Setlist (Fast & Slow Songs)'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primaryColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        if (setlist.videoAttachments.isNotEmpty)
                          _buildEventReferenceVideosSection(context, setlist.videoAttachments, isDark),
                        ...setlist.categories.map((category) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.cardColorDark : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                              ),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    child: Row(
                                      children: [
                                        Text(category.icon, style: const TextStyle(fontSize: 18)),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            category.name,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${category.songs.length} Songs',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(height: 1),
                                  if (category.songs.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Text('No songs in this section', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                                    )
                                  else
                                    ...category.songs.asMap().entries.map((entry) {
                                      final idx = entry.key;
                                      final song = entry.value;
                                      return ListTile(
                                        dense: true,
                                        leading: CircleAvatar(
                                          radius: 12,
                                          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                                          child: Text(
                                            '${idx + 1}',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.primaryColor,
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          song.title,
                                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                        subtitle: Text(
                                          '${song.artist} • Key of ${song.originalKey}',
                                          style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate),
                                        ),
                                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF94A3B8)),
                                        onTap: () {
                                          context.push('/songs/${song.id}', extra: song);
                                        },
                                      );
                                    }),
                                ],
                              ),
                            ),
                          );
                        }),
                        if (setlist.id.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: OutlinedButton.icon(
                              onPressed: () {
                                context.push('/setlists/${setlist.id}');
                              },
                              icon: const Icon(Icons.music_note_rounded, size: 16),
                              label: const Text('Open Full Interactive Setlist & Chords'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryColor,
                                side: const BorderSide(color: AppTheme.primaryColor),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                minimumSize: const Size(double.infinity, 42),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                ],
              );

              final rosterColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                // Team Role Assignments Header & Edit Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Team Role Assignments',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                    ),
                    if (canEditRoster && event != null)
                      ElevatedButton.icon(
                        onPressed: () => _openEditRosterModal(context, ref, event),
                        icon: const Icon(Icons.edit_rounded, size: 14),
                        label: const Text('Edit Roster'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                          foregroundColor: AppTheme.primaryColor,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          textStyle: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Alert Banner if any assigned member is Unavailable
                if (declinedCount > 0 && canEditRoster)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$declinedCount team member(s) marked Unavailable! Tap "Edit Roster" to reassign their role.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (event != null && event.assignedMembers.isNotEmpty)
                  ...event.assignedMembers.entries.map((entry) {
                    final role = entry.key;
                    final members = entry.value;
                    final isAssigned = members.isNotEmpty;

                    final isUserAssignedToRole = currentUser != null &&
                        members.any((m) =>
                            m.id == currentUser.id ||
                            m.name.trim().toLowerCase() == currentUser.name.trim().toLowerCase());

                    // Check confirmation & availability status
                    final allRoleMembersConfirmed = isAssigned && members.every((m) => event.isMemberConfirmed(m));
                    final hasDeclinedMember = isAssigned && members.any((m) => event.isMemberDeclined(m));

                    final isCurrentUserConfirmed = currentUser != null &&
                        (event.hasConfirmed(currentUser.id) || event.hasConfirmed(currentUser.name));
                    final isCurrentUserDeclined = currentUser != null &&
                        (event.hasDeclined(currentUser.id) || event.hasDeclined(currentUser.name));

                    final freshMembers = members.map((m) {
                      return allProfilesAsync.value?.firstWhere(
                            (p) => p.id == m.id || p.name.trim().toLowerCase() == m.name.trim().toLowerCase(),
                            orElse: () => m,
                          ) ?? m;
                    }).toList();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.cardColorDark : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: hasDeclinedMember
                              ? const Color(0xFFEF4444).withValues(alpha: 0.5)
                              : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (isAssigned) ...[
                                Wrap(
                                  spacing: 4,
                                  children: freshMembers.map((m) => UserAvatarView(
                                    avatarUrl: m.profileImageUrl,
                                    name: m.name,
                                    radius: 16,
                                  )).toList(),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      role.displayName,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        color: AppTheme.textSlate,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isAssigned ? freshMembers.map((m) => m.name).join(', ') : 'Unassigned',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14,
                                        fontWeight: isAssigned ? FontWeight.bold : FontWeight.normal,
                                        color: isAssigned
                                            ? (isDark ? AppTheme.textLight : AppTheme.textDark)
                                            : const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Status Badge
                              if (hasDeclinedMember)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Unavailable',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFEF4444),
                                    ),
                                  ),
                                )
                              else if (allRoleMembersConfirmed)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Confirmed',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF10B981),
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF64748B).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    isAssigned ? 'Pending' : 'Unassigned',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textSlate,
                                    ),
                                  ),
                                ),
                            ],
                          ),

                          // Two-Option Response Buttons for Assigned User
                          if (isUserAssignedToRole) ...[
                            const SizedBox(height: 10),
                            const Divider(height: 1),
                            const SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.end,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Text(
                                  'Your Availability:',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final repo = ref.read(eventRepositoryProvider);
                                    await repo.setRoleAvailability(
                                      event.id,
                                      role,
                                      currentUser,
                                      true,
                                    );
                                    ref.read(eventsRefreshTriggerProvider.notifier).state++;
                                    ref.invalidate(eventByIdProvider(event.id));
                                    ref.invalidate(eventsStreamProvider);
                                  },
                                  icon: const Icon(Icons.check_circle_rounded, size: 14),
                                  label: const Text('Available'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isCurrentUserConfirmed
                                        ? const Color(0xFF10B981)
                                        : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                                    foregroundColor: isCurrentUserConfirmed
                                        ? Colors.white
                                        : (isDark ? AppTheme.textLight : AppTheme.textDark),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    elevation: isCurrentUserConfirmed ? 2 : 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                    textStyle: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final repo = ref.read(eventRepositoryProvider);
                                    await repo.setRoleAvailability(
                                      event.id,
                                      role,
                                      currentUser,
                                      false,
                                    );
                                    ref.read(eventsRefreshTriggerProvider.notifier).state++;
                                    ref.invalidate(eventByIdProvider(event.id));
                                    ref.invalidate(eventsStreamProvider);
                                  },
                                  icon: const Icon(Icons.cancel_rounded, size: 14),
                                  label: const Text('Unavailable'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isCurrentUserDeclined
                                        ? const Color(0xFFEF4444)
                                        : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                                    foregroundColor: isCurrentUserDeclined
                                        ? Colors.white
                                        : (isDark ? AppTheme.textLight : AppTheme.textDark),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    elevation: isCurrentUserDeclined ? 2 : 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                    textStyle: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  })
                else
                  Text(
                    'No team roles assigned yet.',
                    style: GoogleFonts.plusJakartaSans(color: AppTheme.textSlate),
                  ),
                ],
              );

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.all(gutter),
                child: ResponsiveCenter(
                  maxWidth: isSplitDetail
                      ? ResponsiveBreakpoints.maxCanvasWidth
                      : ResponsiveBreakpoints.maxReadingWidth,
                  child: isSplitDetail
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: primaryColumn),
                            const SizedBox(width: 24),
                            Expanded(flex: 5, child: rosterColumn),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            primaryColumn,
                            const SizedBox(height: 24),
                            rosterColumn,
                          ],
                        ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading event: $err')),
      ),
    );
  }

  Widget _buildEventReferenceVideosSection(
    BuildContext context,
    List<SetlistVideoAttachment> videos,
    bool isDark,
  ) {
    if (videos.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.smart_display_rounded, color: Color(0xFFFF0000), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Reference Audio & YouTube Videos',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF0000).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${videos.length}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFFF0000),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 6),
            ...videos.map((video) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: video.thumbnailUrl != null && video.thumbnailUrl!.isNotEmpty
                      ? Image.network(
                          video.thumbnailUrl!,
                          width: 48,
                          height: 36,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 48,
                            height: 36,
                            color: const Color(0xFFFF0000).withValues(alpha: 0.1),
                            child: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFF0000), size: 22),
                          ),
                        )
                      : Container(
                          width: 48,
                          height: 36,
                          color: const Color(0xFFFF0000).withValues(alpha: 0.1),
                          child: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFFF0000), size: 22),
                        ),
                ),
                title: Text(
                  video.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'Added by ${video.addedBy}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppTheme.textSlate,
                  ),
                ),
                trailing: const Icon(Icons.open_in_new_rounded, size: 16, color: Color(0xFFFF0000)),
                onTap: () async {
                  final ok = await YoutubeMetadataService.openVideo(video.url);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not open video URL: ${video.url}'),
                        backgroundColor: const Color(0xFFEF4444),
                      ),
                    );
                  }
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}
