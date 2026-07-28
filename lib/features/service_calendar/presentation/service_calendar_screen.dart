import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../data/dummy_calendar_data.dart';
import '../domain/providers/assignment_state_provider.dart';

class ServiceCalendarScreen extends ConsumerWidget {
  const ServiceCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authProvider);
    final assignments = ref.watch(calendarAssignmentsProvider);
    final filledCount = assignments.where((a) => !a.isUnassigned).length;

    return Scaffold(
      floatingActionButton: currentUser?.canCreateEvents == true
          ? FloatingActionButton.extended(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Create Event clicked (Music Director Only)')),
                );
              },
              backgroundColor: AppTheme.primaryColor,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text(
                'Create Event',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Header & Month Selector (Glassmorphic)
            _CalendarHeader(
              monthYearLabel: DummyCalendarData.monthYearLabel,
              onPreviousMonth: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Previous Month clicked')),
                );
              },
              onNextMonth: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Next Month clicked')),
                );
              },
            ),
            // 2. Horizontal Calendar Strip (Riverpod Reactive)
            const _HorizontalCalendarStrip(),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            // Event details and assignment list scrollable body
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 3. Event Details Header
                    const _EventDetailsHeader(
                      title: DummyCalendarData.selectedEventTitle,
                      time: DummyCalendarData.selectedEventTime,
                      location: DummyCalendarData.selectedEventLocation,
                    ),
                    const SizedBox(height: 24),
                    // 4. Team Assignments List Header & Cards
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Team Assignments',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.textLight
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          '$filledCount/${assignments.length} Filled',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSlate,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _TeamAssignmentsList(assignments: assignments),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 1. Header & Month Selector Widget
class _CalendarHeader extends StatelessWidget {
  final String monthYearLabel;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  const _CalendarHeader({
    required this.monthYearLabel,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.9),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFF1F5F9),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onPreviousMonth,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  size: 28,
                ),
              ),
              Expanded(
                child: Text(
                  monthYearLabel,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                ),
              ),
              IconButton(
                onPressed: onNextMonth,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  size: 28,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2. Horizontal Calendar Strip Widget
class _HorizontalCalendarStrip extends ConsumerWidget {
  const _HorizontalCalendarStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final calendarDays = DummyCalendarData.calendarDays;
    final selectedDate = DateTime(2026, 8, 2);

    return Container(
      height: 84,
      color: isDark ? AppTheme.backgroundColorDark : const Color(0xFFF8FAFC),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: calendarDays.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = calendarDays[index];
          final isSelected = date.day == selectedDate.day &&
              date.month == selectedDate.month &&
              date.year == selectedDate.year;

          final dayName = _getDayName(date.weekday);
          final dayNum = date.day.toString();

          return InkWell(
            onTap: () {},
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 54,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryColor
                    : (isDark ? const Color(0xFF1E293B) : Colors.white),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primaryColor
                      : (isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0)),
                  width: 1,
                ),
                boxShadow: isSelected
                    ? [
                        const BoxShadow(
                          color: Color.fromRGBO(19, 91, 236, 0.3),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        )
                      ]
                    : AppTheme.cardShadow,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayName,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.8)
                          : AppTheme.textSlate,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dayNum,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? AppTheme.textLight : AppTheme.textDark),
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

  String _getDayName(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'MON';
      case DateTime.tuesday:
        return 'TUE';
      case DateTime.wednesday:
        return 'WED';
      case DateTime.thursday:
        return 'THU';
      case DateTime.friday:
        return 'FRI';
      case DateTime.saturday:
        return 'SAT';
      case DateTime.sunday:
        return 'SUN';
      default:
        return '';
    }
  }
}

/// 3. Event Details Header Widget
class _EventDetailsHeader extends StatelessWidget {
  final String title;
  final String time;
  final String location;

  const _EventDetailsHeader({
    required this.title,
    required this.time,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'UPCOMING SERVICE',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.more_horiz_rounded,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? AppTheme.textLight : AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 16,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 6),
              Text(
                time,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textSlate,
                ),
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 6),
              Text(
                location,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textSlate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 4. Team Assignments List Widget
class _TeamAssignmentsList extends StatelessWidget {
  final List<RoleAssignment> assignments;

  const _TeamAssignmentsList({required this.assignments});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: assignments.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return _TeamAssignmentCard(assignment: assignments[index]);
      },
    );
  }
}

class _TeamAssignmentCard extends ConsumerWidget {
  final RoleAssignment assignment;

  const _TeamAssignmentCard({required this.assignment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(authProvider);

    // Dynamic colors: Green #22C55E for Confirmed, Blue #135BEC for Pending, Slate for Unassigned
    final Color statusColor = assignment.isConfirmed
        ? const Color(0xFF22C55E)
        : assignment.isUnassigned
            ? const Color(0xFFCBD5E1)
            : const Color(0xFF135BEC); // Blue Pending

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: assignment.isConfirmed
              ? const Color(0xFF22C55E).withValues(alpha: 0.4)
              : assignment.isUnassigned
                  ? (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9))
                  : const Color(0xFF135BEC).withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 4,
                color: statusColor,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assignment.role,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        assignment.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: assignment.isUnassigned
                              ? FontWeight.normal
                              : FontWeight.bold,
                          fontStyle: assignment.isUnassigned
                              ? FontStyle.italic
                              : FontStyle.normal,
                          color: assignment.isUnassigned
                              ? const Color(0xFF94A3B8)
                              : (isDark ? AppTheme.textLight : const Color(0xFF0F172A)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: assignment.isUnassigned
                    ? (currentUser?.isMusicDirector == true
                        ? Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF135BEC).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: InkWell(
                              onTap: () {
                                // Assign David Lee (Drummer) and trigger push notification simulation
                                ref
                                    .read(calendarAssignmentsProvider.notifier)
                                    .assignUserToRole(
                                      assignment.id,
                                      'David Lee',
                                      'user_std_03',
                                    );
                                ref
                                    .read(notificationServiceProvider)
                                    .simulateAssignmentNotification(
                                      eventId: 'event_001',
                                      eventTitle: 'Sunday Morning Service',
                                      roleName: assignment.role,
                                      userName: 'David Lee',
                                    );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Assigned David Lee as ${assignment.role}! Simulated notification sent 🔔'),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                child: Text(
                                  'Assign',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Unassigned',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ))
                    : InkWell(
                        onTap: assignment.isConfirmed
                            ? null
                            : () {
                                // Transition from Blue Pending to Green Confirmed
                                ref
                                    .read(calendarAssignmentsProvider.notifier)
                                    .confirmAssignment(assignment.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Confirmed assignment for ${assignment.role}!'),
                                  ),
                                );
                              },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: assignment.isConfirmed
                                ? const Color(0xFFDCFCE7) // Green background
                                : const Color(0xFFEFF6FF), // Blue background
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (assignment.isConfirmed) ...[
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: Color(0xFF15803D),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                assignment.isConfirmed ? 'Confirmed' : 'Confirm?',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: assignment.isConfirmed
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFF1D4ED8),
                                ),
                              ),
                            ],
                          ),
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
