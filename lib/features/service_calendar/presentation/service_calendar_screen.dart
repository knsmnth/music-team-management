import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../data/dummy_calendar_data.dart';
import '../domain/providers/calendar_state_provider.dart';

class ServiceCalendarScreen extends ConsumerWidget {
  const ServiceCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(eventsForDateProvider);
    final filledCount = assignments.where((a) => !a.isUnassigned).length;

    return Scaffold(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: onPreviousMonth,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                  size: 28,
                ),
              ),
              Text(
                monthYearLabel,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                ),
              ),
              IconButton(
                onPressed: onNextMonth,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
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

/// 2. Horizontal Calendar Strip Widget (Consumes selectedDateProvider & calendarDaysProvider)
class _HorizontalCalendarStrip extends ConsumerWidget {
  const _HorizontalCalendarStrip();

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(calendarDaysProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 80,
      color: isDark ? const Color(0xFF0F172A) : Colors.white,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: days.length,
        itemBuilder: (context, index) {
          final date = days[index];
          final isSelected = date.year == selectedDate.year &&
              date.month == selectedDate.month &&
              date.day == selectedDate.day;
          final dayName = _dayNames[date.weekday - 1];

          return GestureDetector(
            onTap: () {
              ref.read(selectedDateProvider.notifier).state = date;
            },
            child: Container(
              width: 52,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayName,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? AppTheme.primaryColor
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryColor : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${date.day}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? AppTheme.textLight : const Color(0xFF0F172A)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.primaryColor : Colors.transparent,
                      shape: BoxShape.circle,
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

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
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
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      location,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF135BEC).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Event Settings clicked')),
              );
            },
            icon: const Icon(
              Icons.tune_rounded,
              color: AppTheme.primaryColor,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

/// 4. Team Assignments List Widget
class _TeamAssignmentsList extends StatelessWidget {
  final List<DummyCalendarAssignment> assignments;

  const _TeamAssignmentsList({required this.assignments});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: assignments.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _TeamAssignmentCard(assignment: assignments[index]);
      },
    );
  }
}

class _TeamAssignmentCard extends StatelessWidget {
  final DummyCalendarAssignment assignment;

  const _TeamAssignmentCard({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color statusColor = assignment.status.toLowerCase() == 'confirmed'
        ? const Color(0xFF22C55E)
        : assignment.status.toLowerCase() == 'pending'
            ? const Color(0xFF135BEC)
            : const Color(0xFFCBD5E1);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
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
                    ? Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF135BEC).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: InkWell(
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Assign ${assignment.role} clicked'),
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
                          color: assignment.status.toLowerCase() == 'confirmed'
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          assignment.status,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: assignment.status.toLowerCase() == 'confirmed'
                                ? const Color(0xFF15803D)
                                : const Color(0xFF1D4ED8),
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
