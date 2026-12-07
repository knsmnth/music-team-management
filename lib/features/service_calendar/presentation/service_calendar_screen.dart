import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/responsive/adaptive_modal.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pending_role_access_gate.dart';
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
        child: (currentUser != null && !hasRole)
            ? const PendingRoleAccessGate(
                featureTitle: 'Service Calendar',
              )
            : LayoutBuilder(
          builder: (context, constraints) {
            final isSplitCalendar =
                constraints.maxWidth >= ResponsiveBreakpoints.splitMedium;
            final isShortStacked = !isSplitCalendar &&
                constraints.maxHeight < ResponsiveBreakpoints.shortHeightMax;

            final rolePendingBanner = !hasRole
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    color: AppTheme.isDarkMode(context)
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                        : const Color(0xFFFEF3C7),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_clock_rounded,
                          color: AppTheme.warningColor(context),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Role Assignment Pending: Your Admin or Music Director will assign your role soon!',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.warningColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink();

            if (isSplitCalendar) {
              final leftPaneWidth =
                  (constraints.maxWidth * 0.44).clamp(380.0, 470.0);
              return Column(
                children: [
                  rolePendingBanner,
                  const _CalendarHeader(),
                  Expanded(
                    child: ResponsiveCenter(
                      maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: leftPaneWidth,
                            child: const SingleChildScrollView(
                              physics: BouncingScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(20, 16, 16, 24),
                              child: _MonthCalendarGrid(isExpandedPane: true),
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            color: AppTheme.dividerColor(context),
                          ),
                          const Expanded(
                            child: _HourlyTimelineView(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }

            if (isShortStacked) {
              // Short-height phone landscape: keep calendar & timeline scrollable together
              return Column(
                children: [
                  rolePendingBanner,
                  const _CalendarHeader(),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          const _MonthCalendarGrid(),
                          Divider(
                            height: 1,
                            color: AppTheme.dividerColor(context),
                          ),
                          const _HourlyTimelineView(shrinkWrapScroll: true),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }

            return Column(
              children: [
                rolePendingBanner,
                // 1. Header & Month Selector (Glassmorphic)
                const _CalendarHeader(),
                // 2. Full Interactive Month Calendar Grid
                const ResponsiveCenter(
                  maxWidth: 740,
                  child: _MonthCalendarGrid(),
                ),
                Divider(height: 1, color: AppTheme.dividerColor(context)),
                // 3. Hourly Duration Timeline (Day View)
                const Expanded(
                  child: ResponsiveCenter(
                    maxWidth: 740,
                    child: _HourlyTimelineView(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 1. Header & Month Selector Widget
class _CalendarHeader extends ConsumerWidget {
  const _CalendarHeader();

  void _openMonthYearPicker(BuildContext context, WidgetRef ref, DateTime currentMonth) {
    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 440,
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
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    final selectedMonth = ref.watch(selectedCalendarMonthProvider);
    final monthYearLabel = DateFormat('MMMM yyyy').format(selectedMonth);

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: isDark
                ? AppTheme.backgroundColorDark.withValues(alpha: 0.92)
                : Colors.white.withValues(alpha: 0.94),
            border: Border(
              bottom: BorderSide(
                color: AppTheme.dividerColor(context),
                width: 1,
              ),
            ),
          ),
          child: ResponsiveCenter(
            maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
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
                    color: AppTheme.primaryTextColor(context),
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
                          Flexible(
                            child: Text(
                              monthYearLabel,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryTextColor(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 24,
                            color: accent,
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
                    color: AppTheme.primaryTextColor(context),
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
                      color: accent.withValues(alpha: isDark ? 0.16 : 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Today',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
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
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: isDark
            ? const Border(top: BorderSide(color: AppTheme.borderDark))
            : null,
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
                  color: AppTheme.primaryTextColor(context),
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
              color: AppTheme.elevatedSurfaceColor(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.borderColor(context),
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
                    color: accent,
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
                        : AppTheme.elevatedSurfaceColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCurrentSelected
                          ? AppTheme.primaryColor
                          : AppTheme.borderColor(context),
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
                            : AppTheme.primaryTextColor(context),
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
  final bool isExpandedPane;

  const _MonthCalendarGrid({this.isExpandedPane = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    final selectedMonth = ref.watch(selectedCalendarMonthProvider);
    final selectedDate = ref.watch(selectedCalendarDateProvider);
    final eventsMap = ref.watch(monthlyEventsMapProvider);

    // Weekday abbreviations (Sunday-first layout)
    const weekdays = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];

    // Calculate grid items for SUN–SAT layout
    final daysInMonth = DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final firstWeekday = DateTime(selectedMonth.year, selectedMonth.month, 1).weekday; // 1 = Mon, 7 = Sun
    final leadingPaddingDays = firstWeekday % 7; // Sun=0, Mon=1, ..., Sat=6
    final usedSlots = leadingPaddingDays + daysInMonth;
    final trailingPaddingDays = (7 - (usedSlots % 7)) % 7;
    final totalCells = usedSlots + trailingPaddingDays;

    // Days from previous month for leading grid slots
    final prevMonthDaysCount = DateTime(selectedMonth.year, selectedMonth.month, 0).day;
    final mutedOtherMonthColor = isDark
        ? AppTheme.textSlateDark.withValues(alpha: 0.32)
        : const Color(0xFFCBD5E1);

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
          decoration: isExpandedPane
              ? AppTheme.cardDecoration(context, borderRadius: 18)
              : BoxDecoration(color: AppTheme.scaffoldColor(context)),
          padding: EdgeInsets.symmetric(
            horizontal: isExpandedPane ? 14 : 12,
            vertical: isExpandedPane ? 14 : 10,
          ),
          child: Column(
            children: [
              // Weekday Labels Row (SUN–SAT with subtle worship-day Sunday accent)
              Row(
                children: weekdays.map((day) {
                  final isSunday = day == 'SUN';
                  return Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: isSunday
                            ? accent
                            : AppTheme.secondaryTextColor(context),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),

              // 7-Column Balanced Days Grid (includes leading prev-month & trailing next-month days)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisExtent: isExpandedPane ? 52 : 44,
                  mainAxisSpacing: isExpandedPane ? 6 : 5,
                  crossAxisSpacing: isExpandedPane ? 6 : 5,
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
                          fontWeight: FontWeight.w500,
                          color: mutedOtherMonthColor,
                        ),
                      ),
                    );
                  }

                  if (index >= usedSlots) {
                    // Trailing days from next month to keep rows visually balanced
                    final nextMonthDay = index - usedSlots + 1;
                    return Center(
                      child: Text(
                        '$nextMonthDay',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: mutedOtherMonthColor,
                        ),
                      ),
                    );
                  }

                  final dayNum = index - leadingPaddingDays + 1;
                  final cellDate = DateTime(selectedMonth.year, selectedMonth.month, dayNum);
                  final isSundayCell = cellDate.weekday == DateTime.sunday;

                  final isSelected = selectedDate != null &&
                      selectedDate.year == cellDate.year &&
                      selectedDate.month == cellDate.month &&
                      selectedDate.day == cellDate.day;

                  final now = DateTime.now();
                  final isToday = now.year == cellDate.year &&
                      now.month == cellDate.month &&
                      now.day == cellDate.day;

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
                                ? accent.withValues(alpha: isDark ? 0.18 : 0.14)
                                : AppTheme.surfaceColor(context)),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : (isToday
                                  ? accent
                                  : AppTheme.borderColor(context)),
                          width: isToday || isSelected ? 1.5 : 1.0,
                        ),
                        boxShadow: isSelected && !isDark
                            ? [
                                const BoxShadow(
                                  color: Color.fromRGBO(19, 91, 236, 0.28),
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
                                      : (isSundayCell && !isToday
                                          ? accent
                                          : AppTheme.primaryTextColor(context)),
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
                                                ? AppTheme.successColor(context)
                                                : AppTheme.warningColor(context)),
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
  final bool shrinkWrapScroll;

  const _HourlyTimelineView({this.shrinkWrapScroll = false});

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

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date Banner Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Schedule for Date',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dateFormatted,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryTextColor(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accentColor(context).withValues(alpha: isDark ? 0.16 : 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${events.length} ${events.length == 1 ? 'Service' : 'Services'}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.accentColor(context),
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
    );

    if (shrinkWrapScroll) {
      return Padding(padding: const EdgeInsets.all(16), child: content);
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: content,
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

    final overviewContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Schedule Overview',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    monthLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryTextColor(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accentColor(context).withValues(alpha: isDark ? 0.16 : 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$monthEventsCount ${monthEventsCount == 1 ? 'Service' : 'Services'}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.accentColor(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: AppTheme.cardDecoration(context, borderRadius: 16),
          child: Center(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor(context).withValues(alpha: isDark ? 0.16 : 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.touch_app_rounded,
                    size: 32,
                    color: AppTheme.accentColor(context),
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
                      color: AppTheme.primaryTextColor(context),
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
                      color: AppTheme.secondaryTextColor(context),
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
      );

    if (shrinkWrapScroll) {
      return Padding(padding: const EdgeInsets.all(16), child: overviewContent);
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: overviewContent,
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
      decoration: AppTheme.cardDecoration(context, borderRadius: 16),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.accentColor(context).withValues(alpha: isDark ? 0.16 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_available_rounded,
                size: 32,
                color: AppTheme.accentColor(context),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No services scheduled for $dateStr',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryTextColor(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap "+ Create Event" to publish a new worship service.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppTheme.secondaryTextColor(context),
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
          backgroundColor: AppTheme.surfaceColor(context),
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
    final accent = AppTheme.accentColor(context);
    final durationStr = _calculateDuration(event.startTime, event.endTime);
    final isConfirmed = event.isConfirmed;

    // Calculate filled team roles
    final totalRoles = event.assignedMembers.length;
    final filledRoles = event.assignedMembers.values.where((m) => m.isNotEmpty).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: AppTheme.cardDecoration(context, borderRadius: 16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // Direct Linkage to Service Details Screen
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
                            ? const Color(0xFF10B981).withValues(alpha: isDark ? 0.18 : 0.14)
                            : accent.withValues(alpha: isDark ? 0.16 : 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isConfirmed ? 'CONFIRMED SERVICE' : 'SCHEDULED SERVICE',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isConfirmed ? AppTheme.successColor(context) : accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${event.startTime} - ${event.endTime}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                    if (durationStr.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.elevatedSurfaceColor(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          durationStr,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.secondaryTextColor(context),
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
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
                const SizedBox(height: 10),

                // Location & Team Count Details
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppTheme.dangerColor(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        event.location,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.groups_rounded,
                          size: 15,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$filledRoles/$totalRoles Roles Filled',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.secondaryTextColor(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: AppTheme.dividerColor(context)),
                const SizedBox(height: 10),

                // Bottom Action Prompt: "View Details" and "Complete Service"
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
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: accent,
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _confirmMarkDone(context, ref, event),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                      label: const Text('Complete Service'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryTextColor(context),
                        side: BorderSide(color: AppTheme.borderColor(context)),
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
