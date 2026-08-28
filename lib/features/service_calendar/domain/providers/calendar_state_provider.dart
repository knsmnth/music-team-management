import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/event_repository_impl.dart';
import '../entities/event.dart';

/// StateProvider holding currently selected month in Calendar view (normalized to 1st of month)
final selectedCalendarMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

/// StateProvider holding currently selected date in Calendar view (normalized to year, month, day)
/// Nullable so navigating between months only shows events when a date in the active month is clicked
final selectedCalendarDateProvider = StateProvider<DateTime?>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Backward compatibility alias for selected date
final selectedDateProvider = selectedCalendarDateProvider;

/// Map of normalized DateTime(year, month, day) -> List<Event> for O(1) date-cell event lookups
final monthlyEventsMapProvider = Provider<Map<DateTime, List<Event>>>((ref) {
  final eventsAsync = ref.watch(eventsStreamProvider);
  return eventsAsync.when(
    data: (events) {
      final map = <DateTime, List<Event>>{};
      for (final event in events) {
        final key = DateTime(event.dateTime.year, event.dateTime.month, event.dateTime.day);
        map.putIfAbsent(key, () => []).add(event);
      }
      return map;
    },
    loading: () => {},
    error: (_, __) => {},
  );
});

/// List of Event objects scheduled for the currently selected date, sorted chronologically
final selectedDateEventsProvider = Provider<List<Event>>((ref) {
  final selectedDate = ref.watch(selectedCalendarDateProvider);
  final selectedMonth = ref.watch(selectedCalendarMonthProvider);

  if (selectedDate == null) return [];
  if (selectedDate.year != selectedMonth.year || selectedDate.month != selectedMonth.month) {
    return [];
  }

  final eventsMap = ref.watch(monthlyEventsMapProvider);
  final key = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
  final list = List<Event>.from(eventsMap[key] ?? []);
  list.sort((a, b) => a.startTime.compareTo(b.startTime));
  return list;
});
