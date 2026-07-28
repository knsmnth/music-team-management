import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/dummy_calendar_data.dart';

/// StateProvider holding currently selected date in Calendar view
final selectedDateProvider = StateProvider<DateTime>(
  (ref) => DateTime(2026, 8, 2),
);

/// Provider exposing all days in current calendar view
final calendarDaysProvider = Provider<List<DateTime>>(
  (ref) => DummyCalendarData.calendarDays,
);

/// Provider exposing team assignments reactively based on selected date
final eventsForDateProvider = Provider<List<DummyCalendarAssignment>>((ref) {
  final selectedDate = ref.watch(selectedDateProvider);

  // Return dynamic/modified dummy assignments depending on chosen day
  if (selectedDate.day % 2 == 0) {
    return DummyCalendarData.teamAssignments;
  } else {
    return [
      const DummyCalendarAssignment(
        role: 'Song Leader',
        name: 'Jessica Taylor',
        status: 'Confirmed',
      ),
      const DummyCalendarAssignment(
        role: 'Backup Singers',
        name: 'Alex Morgan & David Chen',
        status: 'Confirmed',
      ),
      const DummyCalendarAssignment(
        role: 'Keyboardist',
        name: 'Unassigned',
        status: 'Unassigned',
        isUnassigned: true,
      ),
      const DummyCalendarAssignment(
        role: 'Acoustic Guitar',
        name: 'Michael Brown',
        status: 'Pending',
      ),
      const DummyCalendarAssignment(
        role: 'Electric Guitar',
        name: 'Unassigned',
        status: 'Unassigned',
        isUnassigned: true,
      ),
      const DummyCalendarAssignment(
        role: 'Bassist',
        name: 'Sarah Jenkins',
        status: 'Confirmed',
      ),
      const DummyCalendarAssignment(
        role: 'Drummer',
        name: 'Ryan Smith',
        status: 'Confirmed',
      ),
    ];
  }
});
