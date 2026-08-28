import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../data/repositories/event_repository_impl.dart';
import '../domain/entities/event.dart';
import '../domain/providers/calendar_state_provider.dart';

class ServiceCalendarScreen extends ConsumerWidget {
  const ServiceCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authProvider);

    final hasRole = currentUser?.hasAssignedRole ?? false;

    return Scaffold(
      floatingActionButton: currentUser?.canCreateEvents == true
          ? FloatingActionButton.extended(
              onPressed: () {
                context.push('/calendar/new');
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
            if (!hasRole)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: const Color(0xFFFEF3C7),
                child: Row(
                  children: [
                    const Icon(Icons.lock_clock_rounded, color: Color(0xFFD97706), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Role Assignment Pending: Your Admin or Music Director will assign your role soon!',
                        style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFB45309)),
                      ),
                    ),
                  ],
                ),
              ),
            // 1. Header & Month Selector (Glassmorphic)
            const _CalendarHeader(),
            // 2. Full Interactive Month Calendar Grid
            const _MonthCalendarGrid(),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            // 3. Hourly Duration Timeline (Day View)
            const Expanded(
              child: _HourlyTimelineView(),
            ),
          ],
        ),
      ),
    );
  }
}

/// 1. Header & Month Selector Widget
class _CalendarHeader extends ConsumerWidget {
  const _CalendarHeader();

  void _openMonthYearPicker(BuildContext context, WidgetRef ref, DateTime currentMonth) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return _MonthYearPickerModal(
          initialMonth: currentMonth,
          onMonthYearSelected: (selectedDate) {
            ref.read(selectedCalendarMonthProvider.notifier).state = DateTime(selectedDate.year, selectedDate.month, 1);
            ref.read(selectedCalendarDateProvider.notifier).state = null;
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedMonth = ref.watch(selectedCalendarMonthProvider);
    final monthYearLabel = DateFormat('MMMM yyyy').format(selectedMonth);

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.9),
            border: Border(
              bottom: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  final prevMonth = DateTime(selectedMonth.year, selectedMonth.month - 1, 1);
                  ref.read(selectedCalendarMonthProvider.notifier).state = prevMonth;
                  ref.read(selectedCalendarDateProvider.notifier).state = null;
                },
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  size: 28,
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => _openMonthYearPicker(context, ref, selectedMonth),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          monthYearLabel,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.textLight : AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 24,
                          color: AppTheme.primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  final nextMonth = DateTime(selectedMonth.year, selectedMonth.month + 1, 1);
                  ref.read(selectedCalendarMonthProvider.notifier).state = nextMonth;
                  ref.read(selectedCalendarDateProvider.notifier).state = null;
                },
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  size: 28,
                ),
              ),
              InkWell(
                onTap: () {
                  final now = DateTime.now();
                  ref.read(selectedCalendarMonthProvider.notifier).state = DateTime(now.year, now.month, 1);
                  ref.read(selectedCalendarDateProvider.notifier).state = DateTime(now.year, now.month, now.day);
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Today',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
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

/// Month and Year Quick Selector Modal
class _MonthYearPickerModal extends StatefulWidget {
  final DateTime initialMonth;
  final ValueChanged<DateTime> onMonthYearSelected;

  const _MonthYearPickerModal({
    required this.initialMonth,
    required this.onMonthYearSelected,
  });

  @override
  State<_MonthYearPickerModal> createState() => _MonthYearPickerModalState();
}

class _MonthYearPickerModalState extends State<_MonthYearPickerModal> {
  late int _pickerYear;

  @override
  void initState() {
    super.initState();
    _pickerYear = widget.initialMonth.year;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Modal Header & Close Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jump to Month & Year',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Year Selector Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () {
                    setState(() => _pickerYear--);
                  },
                  icon: const Icon(Icons.chevron_left_rounded, size: 28),
                ),
                Text(
                  '$_pickerYear',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() => _pickerYear++);
                  },
                  icon: const Icon(Icons.chevron_right_rounded, size: 28),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 12 Months Grid (4 rows x 3 columns)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2.2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemBuilder: (context, index) {
              final monthNum = index + 1;
              final isCurrentSelected = widget.initialMonth.year == _pickerYear &&
                  widget.initialMonth.month == monthNum;

              return InkWell(
                onTap: () {
                  final targetDate = DateTime(_pickerYear, monthNum, 1);
                  widget.onMonthYearSelected(targetDate);
                  Navigator.pop(context);
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: isCurrentSelected
                        ? AppTheme.primaryColor
                        : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCurrentSelected
                          ? AppTheme.primaryColor
                          : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      months[index],
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: isCurrentSelected ? FontWeight.bold : FontWeight.w600,
                        color: isCurrentSelected
                            ? Colors.white
                            : (isDark ? AppTheme.textLight : AppTheme.textDark),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// 2. Full Month Calendar Grid Widget with Event Indicators
class _MonthCalendarGrid extends ConsumerWidget {
  const _MonthCalendarGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedMonth = ref.watch(selectedCalendarMonthProvider);
    final selectedDate = ref.watch(selectedCalendarDateProvider);
    final eventsMap = ref.watch(monthlyEventsMapProvider);

    // Weekday abbreviations
    final weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

    // Calculate grid items
    final daysInMonth = DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final firstWeekday = DateTime(selectedMonth.year, selectedMonth.month, 1).weekday; // 1 = Mon, 7 = Sun
    final leadingPaddingDays = firstWeekday - 1;

    // Days from previous month for leading grid slots
    final prevMonthDaysCount = DateTime(selectedMonth.year, selectedMonth.month, 0).day;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity == null) return;
        if (details.primaryVelocity! < -150) {
          // Swiped Left -> Advance to Next Month
          final nextMonth = DateTime(selectedMonth.year, selectedMonth.month + 1, 1);
          ref.read(selectedCalendarMonthProvider.notifier).state = nextMonth;
          ref.read(selectedCalendarDateProvider.notifier).state = null;
        } else if (details.primaryVelocity! > 150) {
          // Swiped Right -> Go back to Previous Month
          final prevMonth = DateTime(selectedMonth.year, selectedMonth.month - 1, 1);
          ref.read(selectedCalendarMonthProvider.notifier).state = prevMonth;
          ref.read(selectedCalendarDateProvider.notifier).state = null;
        }
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0.0),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        child: Container(
          key: ValueKey(selectedMonth),
          color: isDark ? AppTheme.backgroundColorDark : const Color(0xFFF8FAFC),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
        children: [
          // Weekday Labels Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekdays.map((day) {
              return SizedBox(
                width: 40,
                child: Text(
                  day,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSlate,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),

          // 7-Column Days Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingPaddingDays + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.1,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (context, index) {
              if (index < leadingPaddingDays) {
                // Leading days from previous month
                final dayNum = prevMonthDaysCount - (leadingPaddingDays - 1 - index);
                return Center(
                  child: Text(
                    '$dayNum',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                    ),
                  ),
                );
              }

              final dayNum = index - leadingPaddingDays + 1;
              final cellDate = DateTime(selectedMonth.year, selectedMonth.month, dayNum);

              final isSelected = selectedDate != null &&
                  selectedDate.year == cellDate.year &&
                  selectedDate.month == cellDate.month &&
                  selectedDate.day == cellDate.day;

              final isToday = DateTime.now().year == cellDate.year &&
                  DateTime.now().month == cellDate.month &&
                  DateTime.now().day == cellDate.day;

              final key = DateTime(cellDate.year, cellDate.month, cellDate.day);
              final eventsForCell = eventsMap[key] ?? [];
              final hasEvents = eventsForCell.isNotEmpty;

              return InkWell(
                onTap: () {
                  ref.read(selectedCalendarDateProvider.notifier).state = cellDate;
                },
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primaryColor
                        : (isToday
                            ? AppTheme.primaryColor.withValues(alpha: 0.15)
                            : (isDark ? const Color(0xFF1E293B) : Colors.white)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : (isToday
                              ? AppTheme.primaryColor
                              : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
                      width: isToday || isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? [
                            const BoxShadow(
                              color: Color.fromRGBO(19, 91, 236, 0.3),
                              blurRadius: 6,
                              offset: Offset(0, 3),
                            )
                          ]
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark ? AppTheme.textLight : AppTheme.textDark),
                            ),
                          ),
                          if (hasEvents) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: eventsForCell.take(3).map((e) {
                                return Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 1),
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? Colors.white
                                        : (e.isConfirmed
                                            ? const Color(0xFF10B981)
                                            : const Color(0xFFF59E0B)),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  ),
);
  }
}

/// 3. Hourly Duration Timeline (Day Schedule View)
class _HourlyTimelineView extends ConsumerWidget {
  const _HourlyTimelineView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedMonth = ref.watch(selectedCalendarMonthProvider);
    final selectedDate = ref.watch(selectedCalendarDateProvider);
    final events = ref.watch(selectedDateEventsProvider);
    final currentUser = ref.watch(authProvider);

    // If no date is selected in the currently viewed month, show Month Overview / Prompt
    if (selectedDate == null ||
        selectedDate.year != selectedMonth.year ||
        selectedDate.month != selectedMonth.month) {
      return _buildNoDateSelectedState(
        context,
        ref,
        selectedMonth,
        currentUser?.canCreateEvents == true,
        isDark,
      );
    }

    final dateFormatted = DateFormat('EEEE, MMMM d, yyyy').format(selectedDate);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Banner Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Schedule for Date',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSlate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateFormatted,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${events.length} ${events.length == 1 ? 'Service' : 'Services'}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hourly Timeline List or Empty State
          if (events.isEmpty)
            _buildEmptyState(context, ref, selectedDate, currentUser?.canCreateEvents == true, isDark)
          else
            ...events.map((event) => _buildHourlyEventCard(context, ref, event, isDark)),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildNoDateSelectedState(
    BuildContext context,
    WidgetRef ref,
    DateTime selectedMonth,
    bool canCreate,
    bool isDark,
  ) {
    final monthLabel = DateFormat('MMMM yyyy').format(selectedMonth);
    final eventsMap = ref.watch(monthlyEventsMapProvider);

    // Count total services in this month
    final monthEventsCount = eventsMap.entries.where((entry) {
      return entry.key.year == selectedMonth.year && entry.key.month == selectedMonth.month;
    }).fold<int>(0, (sum, entry) => sum + entry.value.length);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Schedule Overview',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSlate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    monthLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$monthEventsCount ${monthEventsCount == 1 ? 'Service' : 'Services'}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardColorDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.touch_app_rounded,
                      size: 32,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    monthEventsCount > 0
                        ? 'Select a date in $monthLabel'
                        : 'No services scheduled in $monthLabel',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    monthEventsCount > 0
                        ? 'Tap any highlighted date in the calendar above to view service details and team rosters.'
                        : 'Tap any day above to select it, or tap "+ Create Event" to schedule a service.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.textSlate,
                    ),
                  ),
                  if (canCreate) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.push('/calendar/new', extra: selectedMonth);
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        'Create Event in $monthLabel',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    WidgetRef ref,
    DateTime date,
    bool canCreate,
    bool isDark,
  ) {
    final dateStr = DateFormat('MMM d').format(date);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_available_rounded,
                size: 32,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No services scheduled for $dateStr',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.textLight : AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap "+ Create Event" to publish a new worship service.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppTheme.textSlate,
              ),
            ),
            if (canCreate) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  context.push('/calendar/new', extra: date);
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Schedule Service'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmMarkDone(BuildContext context, WidgetRef ref, Event event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 24),
              const SizedBox(width: 8),
              Text(
                'Mark Service as Done?',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure "${event.title}" is completed? It will be marked as done and removed from the active schedule.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: AppTheme.textSlate,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancel',
                style: GoogleFonts.plusJakartaSans(color: AppTheme.textSlate),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(
                'Mark Done & Remove',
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
            content: Row(
              children: [
                const Icon(Icons.task_alt_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Marked "${event.title}" as Done & removed from schedule! 🎉',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildHourlyEventCard(BuildContext context, WidgetRef ref, Event event, bool isDark) {
    final durationStr = _calculateDuration(event.startTime, event.endTime);
    final isConfirmed = event.isConfirmed;

    // Calculate filled team roles
    final totalRoles = event.assignedMembers.length;
    final filledRoles = event.assignedMembers.values.where((m) => m.isNotEmpty).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // Direct Linkage to Service Details Screen (flutter_09.png)
            context.push('/calendar/${event.id}');
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row: Status Pill & Time Range
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isConfirmed
                            ? const Color(0xFF10B981).withValues(alpha: 0.15)
                            : AppTheme.primaryColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isConfirmed ? 'CONFIRMED SERVICE' : 'SCHEDULED SERVICE',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isConfirmed ? const Color(0xFF10B981) : AppTheme.primaryColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${event.startTime} - ${event.endTime}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    if (durationStr.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF64748B).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          durationStr,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSlate,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),

                // Event Title
                Text(
                  event.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 10),

                // Location & Team Count Details
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: Color(0xFFEF4444),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        event.location,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSlate,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.groups_rounded,
                          size: 15,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$filledRoles/$totalRoles Roles Filled',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSlate,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 10),

                // Bottom Action Prompt: "Tap to view Service Details & Setlist ->" and "Mark Done"
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'View Details',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: AppTheme.primaryColor,
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _confirmMarkDone(context, ref, event),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                      label: const Text('Complete Service'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isDark ? AppTheme.textLight : AppTheme.textDark,
                        side: BorderSide(color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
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
  }

  String _calculateDuration(String startTime, String endTime) {
    try {
      final format = DateFormat('h:mm a');
      final start = format.parse(startTime);
      final end = format.parse(endTime);
      final diff = end.difference(start);
      if (diff.inMinutes <= 0) return '';
      final hours = diff.inHours;
      final mins = diff.inMinutes % 60;
      if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
      if (hours > 0) return '${hours}h';
      return '${mins}m';
    } catch (_) {
      return '';
    }
  }
}
