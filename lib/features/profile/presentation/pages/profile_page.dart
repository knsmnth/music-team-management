import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/responsive/responsive_breakpoints.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../app_update/domain/providers/app_update_provider.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../notifications/data/repositories/notification_repository_impl.dart';
import '../../../notifications/domain/entities/notification_item.dart';
import '../../../notifications/domain/providers/notification_providers.dart';
import '../../../notifications/presentation/widgets/notification_center_modal.dart';
import '../../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/providers/personal_hub_provider.dart';
import '../widgets/profile_photo_editor.dart';

enum _ProfileSectionFilter { all, schedule, todos, reminders }

/// Personal Profile Hub showing the user's own live church data
/// (My Schedule, Needs To Do, Reminders) auto-synced from schedules, setlists,
/// and notifications, with a dedicated Settings button in the top-right AppBar.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  _ProfileSectionFilter _selectedFilter = _ProfileSectionFilter.all;
  final Set<String> _updatingEventIds = <String>{};

  Future<void> _respondToAssignment(
    MyScheduledEvent scheduled,
    bool isAvailable,
  ) async {
    final user = ref.read(authProvider);
    if (user == null) return;

    setState(() => _updatingEventIds.add(scheduled.event.id));
    try {
      await ref.read(eventRepositoryProvider).setAssignmentAvailability(
            scheduled.event.id,
            user.id,
            isAvailable,
            userName: user.name,
          );
      ref.read(eventsRefreshTriggerProvider.notifier).state++;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAvailable
                  ? 'Confirmed availability for ${scheduled.event.title}!'
                  : 'Marked unavailable for ${scheduled.event.title}.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update availability. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _updatingEventIds.remove(scheduled.event.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final hasUpdate = ref.watch(appUpdateProvider).hasAvailableUpdate;
    final myUpcoming = ref.watch(myUpcomingEventsProvider);
    final churchTodos = ref.watch(myChurchTodosProvider);
    final reminderNotifications = ref.watch(myReminderNotificationsProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final upcomingCountdowns =
        myUpcoming.where((e) => e.daysUntil >= 0 && e.daysUntil <= 7).toList();

    final openTodosCount = churchTodos.length;
    final activeRemindersCount =
        upcomingCountdowns.length + reminderNotifications.length;

    final showSchedule = _selectedFilter == _ProfileSectionFilter.all ||
        _selectedFilter == _ProfileSectionFilter.schedule;
    final showTodos = _selectedFilter == _ProfileSectionFilter.all ||
        _selectedFilter == _ProfileSectionFilter.todos;
    final showReminders = _selectedFilter == _ProfileSectionFilter.all ||
        _selectedFilter == _ProfileSectionFilter.reminders;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My Profile',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor(context),
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.borderColor(context)),
              ),
              child: IconButton(
                tooltip: 'Settings',
                icon: Badge(
                  isLabelVisible: hasUpdate,
                  child: Icon(
                    Icons.settings_outlined,
                    size: 22,
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
                onPressed: () => SettingsPage.open(context),
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final gutter = ResponsiveBreakpoints.gutterForWidth(width);
          final isSplitHub = width >= ResponsiveBreakpoints.splitWide &&
              _selectedFilter == _ProfileSectionFilter.all;

          final identitySection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProfileIdentityCard(
                user: user,
                scheduleCount: myUpcoming.length,
                todoCount: openTodosCount,
                reminderCount: activeRemindersCount,
                activeFilter: _selectedFilter,
                onEditPhoto: () =>
                    ProfilePhotoEditor.showEditPhotoModal(context, ref, user),
                onSelectFilter: (filter) => setState(() {
                  _selectedFilter = _selectedFilter == filter
                      ? _ProfileSectionFilter.all
                      : filter;
                }),
              ),
              if (_selectedFilter != _ProfileSectionFilter.all) ...[
                const SizedBox(height: 12),
                _ActiveFilterResetRow(
                  filter: _selectedFilter,
                  onReset: () => setState(
                    () => _selectedFilter = _ProfileSectionFilter.all,
                  ),
                ),
              ],
            ],
          );

          final scheduleSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HubSectionHeader(
                title: 'My Schedule',
                subtitle: 'Upcoming services you are assigned to',
                actionLabel: 'Calendar',
                actionIcon: Icons.calendar_month_rounded,
                onAction: () => context.go('/calendar'),
              ),
              const SizedBox(height: 10),
              if (myUpcoming.isEmpty)
                _HubEmptyCard(
                  icon: Icons.event_available_rounded,
                  title: 'No upcoming assignments yet',
                  subtitle:
                      'Services where you are rostered will appear here automatically.',
                  actionLabel: 'Open Calendar',
                  onAction: () => context.go('/calendar'),
                )
              else
                ...(_selectedFilter == _ProfileSectionFilter.all
                        ? myUpcoming.take(3)
                        : myUpcoming)
                    .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _MyScheduleCard(
                      scheduled: item,
                      onTap: () => context.push('/calendar/${item.event.id}'),
                    ),
                  ),
                ),
              if (_selectedFilter == _ProfileSectionFilter.all &&
                  myUpcoming.length > 3)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(
                      () => _selectedFilter = _ProfileSectionFilter.schedule,
                    ),
                    child: Text('View all ${myUpcoming.length} scheduled'),
                  ),
                ),
            ],
          );

          final todosSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _HubSectionHeader(
                title: 'Needs To Do',
                subtitle: 'Pending replies & setlist preparation',
              ),
              const SizedBox(height: 10),
              if (churchTodos.isEmpty)
                const _HubEmptyCard(
                  icon: Icons.task_alt_rounded,
                  title: 'All caught up!',
                  subtitle:
                      'No pending availability replies or missing setlists right now.',
                )
              else
                ...churchTodos.map(
                  (todo) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ChurchTodoCard(
                      todo: todo,
                      isBusy:
                          _updatingEventIds.contains(todo.scheduledEvent.event.id),
                      onConfirm: () =>
                          _respondToAssignment(todo.scheduledEvent, true),
                      onDecline: () =>
                          _respondToAssignment(todo.scheduledEvent, false),
                      onOpenSetlist: () => context.push(
                        '/calendar/${todo.scheduledEvent.event.id}/setlist',
                      ),
                      onOpenEvent: () => context.push(
                        '/calendar/${todo.scheduledEvent.event.id}',
                      ),
                    ),
                  ),
                ),
            ],
          );

          final remindersSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HubSectionHeader(
                title: 'Reminders',
                subtitle: 'Upcoming service countdowns & schedule alerts',
                actionLabel: 'Notifications',
                actionIcon: Icons.notifications_outlined,
                onAction: () => NotificationCenterModal.show(context),
              ),
              const SizedBox(height: 10),
              if (upcomingCountdowns.isEmpty && reminderNotifications.isEmpty)
                _HubEmptyCard(
                  icon: Icons.notifications_none_rounded,
                  title: 'No active reminders',
                  subtitle:
                      'Upcoming services within 7 days and schedule alerts will show up here.',
                  actionLabel: 'Open Notifications',
                  onAction: () => NotificationCenterModal.show(context),
                )
              else ...[
                ...upcomingCountdowns.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ServiceCountdownReminderCard(
                      scheduled: item,
                      onTap: () => context.push('/calendar/${item.event.id}'),
                    ),
                  ),
                ),
                ...reminderNotifications.map(
                  (notif) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _NotificationReminderCard(
                      notification: notif,
                      onTap: () async {
                        if (!notif.isRead) {
                          await ref
                              .read(notificationRepositoryProvider)
                              .markAsRead(notif.id);
                          ref
                              .read(notificationsRefreshTriggerProvider.notifier)
                              .state++;
                        }
                        if (!context.mounted) return;
                        if (notif.eventId != null && notif.eventId!.isNotEmpty) {
                          context.push('/calendar/${notif.eventId}');
                        } else if (notif.setlistId != null &&
                            notif.setlistId!.isNotEmpty) {
                          context.push('/setlists/${notif.setlistId}');
                        }
                      },
                    ),
                  ),
                ),
              ],
            ],
          );

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
            child: ResponsiveCenter(
              maxWidth: isSplitHub
                  ? ResponsiveBreakpoints.maxHubWidth
                  : ResponsiveBreakpoints.maxReadingWidth,
              child: isSplitHub
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              identitySection,
                              const SizedBox(height: 20),
                              remindersSection,
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              scheduleSection,
                              const SizedBox(height: 20),
                              todosSection,
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        identitySection,
                        const SizedBox(height: 18),
                        if (showSchedule) ...[
                          scheduleSection,
                          const SizedBox(height: 20),
                        ],
                        if (showTodos) ...[
                          todosSection,
                          const SizedBox(height: 20),
                        ],
                        if (showReminders) remindersSection,
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileIdentityCard extends StatelessWidget {
  final UserProfile user;
  final int scheduleCount;
  final int todoCount;
  final int reminderCount;
  final _ProfileSectionFilter activeFilter;
  final VoidCallback onEditPhoto;
  final ValueChanged<_ProfileSectionFilter> onSelectFilter;

  const _ProfileIdentityCard({
    required this.user,
    required this.scheduleCount,
    required this.todoCount,
    required this.reminderCount,
    required this.activeFilter,
    required this.onEditPhoto,
    required this.onSelectFilter,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(context, borderRadius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                        radius: 30,
                        fontSize: 20,
                      ),
                      Positioned(
                        bottom: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(5),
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
                            size: 12,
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
                        fontSize: 18,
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
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (user.isAdmin)
                const _RoleChip(
                  label: 'System Admin',
                  icon: Icons.admin_panel_settings_rounded,
                  backgroundColor: Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                ),
              if (user.roles.isEmpty && !user.isAdmin)
                _RoleChip(
                  label: 'Pending Duty Assignment',
                  backgroundColor: isDark
                      ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
                      : const Color(0xFFFEF3C7),
                  foregroundColor: AppTheme.warningColor(context),
                ),
              ...user.roles.map(
                (role) => _RoleChip(
                  label: role.displayName,
                  backgroundColor: accent.withValues(alpha: isDark ? 0.16 : 0.12),
                  foregroundColor: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: AppTheme.dividerColor(context)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _KpiStatPill(
                  label: 'Schedule',
                  count: scheduleCount,
                  icon: Icons.event_note_rounded,
                  color: accent,
                  isSelected: activeFilter == _ProfileSectionFilter.schedule,
                  onTap: () => onSelectFilter(_ProfileSectionFilter.schedule),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiStatPill(
                  label: 'To-Do',
                  count: todoCount,
                  icon: Icons.checklist_rounded,
                  color: AppTheme.warningColor(context),
                  isSelected: activeFilter == _ProfileSectionFilter.todos,
                  onTap: () => onSelectFilter(_ProfileSectionFilter.todos),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiStatPill(
                  label: 'Reminders',
                  count: reminderCount,
                  icon: Icons.notifications_active_outlined,
                  color: isDark
                      ? const Color(0xFFA78BFA)
                      : const Color(0xFF7C3AED),
                  isSelected: activeFilter == _ProfileSectionFilter.reminders,
                  onTap: () => onSelectFilter(_ProfileSectionFilter.reminders),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiStatPill extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _KpiStatPill({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.16)
              : AppTheme.elevatedSurfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color.withValues(alpha: 0.6) : Colors.transparent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 15, color: color),
                Text(
                  '$count',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.secondaryTextColor(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const _RoleChip({
    required this.label,
    this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterResetRow extends StatelessWidget {
  final _ProfileSectionFilter filter;
  final VoidCallback onReset;

  const _ActiveFilterResetRow({
    required this.filter,
    required this.onReset,
  });

  String get _label {
    switch (filter) {
      case _ProfileSectionFilter.schedule:
        return 'Filtered to Schedule';
      case _ProfileSectionFilter.todos:
        return 'Filtered to To-Do';
      case _ProfileSectionFilter.reminders:
        return 'Filtered to Reminders';
      case _ProfileSectionFilter.all:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentColor(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            _label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.secondaryTextColor(context),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onReset,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Show all',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.close_rounded, size: 13, color: accent),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HubSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const _HubSectionHeader({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentColor(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryTextColor(context),
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton.icon(
            onPressed: onAction,
            icon: Icon(actionIcon ?? Icons.arrow_forward_rounded, size: 16, color: accent),
            label: Text(
              actionLabel!,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
      ],
    );
  }
}

class _HubEmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _HubEmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentColor(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(context, borderRadius: 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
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
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: onAction,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        actionLabel!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MyScheduleCard extends StatelessWidget {
  final MyScheduledEvent scheduled;
  final VoidCallback onTap;

  const _MyScheduleCard({
    required this.scheduled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    final event = scheduled.event;
    final monthStr = DateFormat('MMM').format(event.dateTime).toUpperCase();
    final dayStr = DateFormat('dd').format(event.dateTime);

    final Color statusBg;
    final Color statusFg;
    final String statusLabel;

    if (scheduled.isConfirmed) {
      statusBg = isDark
          ? const Color(0xFF10B981).withValues(alpha: 0.18)
          : const Color(0xFFDCFCE7);
      statusFg = AppTheme.successColor(context);
      statusLabel = 'Confirmed';
    } else if (scheduled.isDeclined) {
      statusBg = isDark
          ? const Color(0xFFEF4444).withValues(alpha: 0.18)
          : const Color(0xFFFEE2E2);
      statusFg = AppTheme.dangerColor(context);
      statusLabel = 'Unavailable';
    } else {
      statusBg = isDark
          ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
          : const Color(0xFFFEF3C7);
      statusFg = AppTheme.warningColor(context);
      statusLabel = 'Needs Reply';
    }

    return Material(
      color: AppTheme.surfaceColor(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppTheme.borderColor(context)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.14 : 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      monthStr,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                    Text(
                      dayStr,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryTextColor(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusLabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${event.startTime} • ${event.location}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: scheduled.myRoles
                          .map(
                            (r) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.elevatedSurfaceColor(context),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                r.displayName,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryTextColor(context),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChurchTodoCard extends StatelessWidget {
  final MyChurchTodo todo;
  final bool isBusy;
  final VoidCallback onConfirm;
  final VoidCallback onDecline;
  final VoidCallback onOpenSetlist;
  final VoidCallback onOpenEvent;

  const _ChurchTodoCard({
    required this.todo,
    required this.isBusy,
    required this.onConfirm,
    required this.onDecline,
    required this.onOpenSetlist,
    required this.onOpenEvent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final isConfirmTask = todo.type == ChurchTodoType.confirmAvailability;
    final event = todo.scheduledEvent.event;
    final dateStr = DateFormat('EEE, MMM d').format(event.dateTime);
    final roleNames =
        todo.scheduledEvent.myRoles.map((r) => r.displayName).join(', ');
    final badgeColor = isConfirmTask
        ? AppTheme.warningColor(context)
        : AppTheme.accentColor(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(
        context,
        borderRadius: 16,
        borderOverride: badgeColor.withValues(alpha: isDark ? 0.35 : 0.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isConfirmTask ? 'CONFIRM AVAILABILITY' : 'SETLIST NEEDED',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: badgeColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                dateStr,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: onOpenEvent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isConfirmTask
                      ? 'Assigned as $roleNames • Please reply to confirm'
                      : 'You are Song Leader and no setlist is attached yet',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.secondaryTextColor(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (isConfirmTask)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isBusy ? null : onConfirm,
                    icon: isBusy
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Confirm'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onDecline,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Unavailable'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.dangerColor(context),
                      side: BorderSide(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onOpenSetlist,
                icon: const Icon(Icons.playlist_add_rounded, size: 18),
                label: const Text('Build Setlist'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ServiceCountdownReminderCard extends StatelessWidget {
  final MyScheduledEvent scheduled;
  final VoidCallback onTap;

  const _ServiceCountdownReminderCard({
    required this.scheduled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final days = scheduled.daysUntil;
    final countdownLabel = days == 0
        ? 'TODAY'
        : (days == 1 ? 'TOMORROW' : 'IN $days DAYS');
    final highlightColor = days <= 1
        ? AppTheme.warningColor(context)
        : (isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED));

    return Material(
      color: AppTheme.surfaceColor(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.borderColor(context)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: highlightColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.alarm_rounded,
                  size: 20,
                  color: highlightColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scheduled.event.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryTextColor(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${DateFormat('EEE, MMM d').format(scheduled.event.dateTime)} at ${scheduled.event.startTime}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: highlightColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  countdownLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: highlightColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationReminderCard extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback onTap;

  const _NotificationReminderCard({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accentColor(context);

    return Material(
      color: AppTheme.surfaceColor(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: notification.isRead
              ? AppTheme.borderColor(context)
              : accent.withValues(alpha: 0.45),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  notification.type == NotificationType.setlistReminder
                      ? Icons.queue_music_rounded
                      : Icons.notifications_active_outlined,
                  size: 18,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryTextColor(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6),
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.message,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.secondaryTextColor(context),
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
