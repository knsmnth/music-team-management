import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/service_calendar/domain/providers/calendar_state_provider.dart';

void main() {
  group('Calendar Month Scoping & Date Selection Tests', () {
    test('selectedDateEventsProvider returns empty when selectedDate is null', () {
      final container = ProviderContainer(
        overrides: [
          selectedCalendarMonthProvider.overrideWith((ref) => DateTime(2026, 7, 1)),
          selectedCalendarDateProvider.overrideWith((ref) => null),
        ],
      );

      final events = container.read(selectedDateEventsProvider);
      expect(events, isEmpty);
    });

    test('selectedDateEventsProvider does not leak events from another month', () {
      final container = ProviderContainer(
        overrides: [
          // Currently viewing July 2026
          selectedCalendarMonthProvider.overrideWith((ref) => DateTime(2026, 7, 1)),
          // But selectedDate was previously August 2, 2026
          selectedCalendarDateProvider.overrideWith((ref) => DateTime(2026, 8, 2)),
          // Monthly events map has August 2 event
          monthlyEventsMapProvider.overrideWithValue({
            DateTime(2026, 8, 2): [
              Event(
                id: 'event_aug_2',
                title: 'Sunday Worship Service',
                dateTime: DateTime(2026, 8, 2, 9, 0),
                location: 'Main Sanctuary',
                assignedMembers: const {},
              ),
            ],
          }),
        ],
      );

      final events = container.read(selectedDateEventsProvider);
      // Must be empty because August 2 is NOT in July 2026
      expect(events, isEmpty);
    });

    test('selectedDateEventsProvider returns events when selectedDate matches active month', () {
      final july15Event = Event(
        id: 'event_july_15',
        title: 'Midweek Worship & Prayer',
        dateTime: DateTime(2026, 7, 15, 19, 0),
        location: 'Fellowship Hall',
        assignedMembers: const {},
      );

      final container = ProviderContainer(
        overrides: [
          selectedCalendarMonthProvider.overrideWith((ref) => DateTime(2026, 7, 1)),
          selectedCalendarDateProvider.overrideWith((ref) => DateTime(2026, 7, 15)),
          monthlyEventsMapProvider.overrideWithValue({
            DateTime(2026, 7, 15): [july15Event],
          }),
        ],
      );

      final events = container.read(selectedDateEventsProvider);
      expect(events.length, equals(1));
      expect(events.first.title, equals('Midweek Worship & Prayer'));
    });
  });
}
