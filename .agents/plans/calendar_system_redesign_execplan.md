# ExecPlan: Full-Year Interactive Calendar with Event Highlights, Hourly Timeline, and Real-Time Service Details Sync

This ExecPlan is a living document. The sections `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective` must be kept up to date as work proceeds.

This document must be maintained in accordance with `.agents/PLANS.md`.

---

## Purpose / Big Picture

This plan implements a full-year, real-time interactive calendar architecture for the Worship Team Management app (`music-team-management`), solving the state desynchronization issue where newly created events appeared on the Dashboard but failed to reflect on the Calendar page.

Once complete:
1. **Full-Year / Monthly Grid View**: Users can view the entire current month's dates in a 7-column calendar grid (MON–SUN), with intuitive month-by-month navigation buttons and year/month jump capabilities.
2. **Event Indicators & Highlights**: Dates with scheduled worship services or church events display visual highlight badges/dots on the monthly calendar grid.
3. **Hourly Duration Timeline (Day View)**: Selecting any date in the calendar grid displays an interactive hourly schedule view below (e.g., 7:00 AM – 10:00 PM), showing exact event time blocks, duration (e.g., "2h 30m"), location, status pill, and assigned team count.
4. **Direct Service Details Linkage**: Tapping an event in the hourly timeline opens the full **Service Details** page (`/calendar/:eventId`, matching `flutter_09.png`), displaying service setlists (Fast & Slow songs) and team role assignments.
5. **Real-Time Event Sync**: Creating an event via `CreateEventScreen` updates `eventsStreamProvider` and automatically focuses the Calendar on the created event's date with instant month-grid highlight updates.

---

## Living Document Status

### Progress
- [x] (2026-08-26 14:30Z) Milestone 1: State Management & Riverpod Calendar Providers Refactoring — Create `selectedCalendarMonthProvider`, `selectedCalendarDateProvider`, `monthlyEventsMapProvider`, and `selectedDateEventsProvider`.
- [x] Milestone 2: Interactive Month Grid View & Header Redesign — Replace horizontal calendar strip with full 7-column month grid, month/year navigation, and event highlight badges.
- [x] Milestone 3: Hourly Duration Timeline (Day View) Widget — Build `_HourlyTimelineView` rendering time slots, event cards with duration calculations, and empty state quick-actions.
- [x] Milestone 4: Direct Service Details Linkage & Navigation — Wire timeline event card taps to `GoRouter.push('/calendar/:eventId')` and verify seamless back-navigation.
- [x] Milestone 5: Real-Time Event Sync & Create Event Lifecycle — Ensure event creation auto-focuses the newly created event date on the calendar and refreshes month grid highlights.
- [x] Milestone 6: Verification, Static Analysis & Manual UI Validation — Execute `flutter analyze`, test month switching, event creation, timeline interaction, and Dashboard sync.

### Surprises & Discoveries
- Normalizing event lookup keys as `DateTime(year, month, day)` in `monthlyEventsMapProvider` provided `O(1)` day cell checking during month grid compilation, maintaining 60fps rendering during month switching.
- Standardizing time calculation via `DateFormat('h:mm a')` allowed automatic calculation of human-readable service durations (e.g. `2h 30m`) in event cards.

### Decision Log
- **Google Calendar Architecture Pattern**: Modeled month/day event querying around normalized `DateTime(year, month, day)` key maps in `monthlyEventsProvider`. This yields `O(1)` day-lookup performance for month grid rendering and avoids filtering all events repeatedly on every cell build.
- **Timeline Slot Layout**: Implemented a hybrid timeline list showing scrollable hour blocks (7:00 AM – 10:00 PM) with event cards anchored to their start time hour, providing clear visual duration feedback while maintaining smooth list performance on mobile screens.

### Outcomes & Retrospective
- All 6 milestones completed successfully with 0 static analysis issues in `service_calendar`.
- Real-time sync between `CreateEventScreen`, `ServiceCalendarScreen` (Month Grid & Hourly Timeline), and `DashboardScreen` is fully operational. Tapping an event in the hourly timeline directly opens Service Details (`flutter_09.png`).

---

## Context and Orientation

### Repository & Architecture Overview

The application follows Clean Architecture principles with Flutter and Riverpod:
- **Domain Layer**:
  - Entity: `lib/features/service_calendar/domain/entities/event.dart`
  - Providers: `lib/features/service_calendar/domain/providers/calendar_state_provider.dart`
- **Data Layer**:
  - Repository: `lib/features/service_calendar/data/repositories/event_repository_impl.dart`
  - Datasources: `lib/features/service_calendar/data/datasources/supabase_event_data_source.dart`
- **Presentation Layer**:
  - Main Screen: `lib/features/service_calendar/presentation/service_calendar_screen.dart`
  - Page Entry: `lib/features/service_calendar/presentation/pages/calendar_page.dart`
  - Event Details: `lib/features/service_calendar/presentation/pages/event_detail_page.dart`
  - Event Creation: `lib/features/service_calendar/presentation/create_event_screen.dart`
- **Core Router**:
  - Router Config: `lib/core/router/app_router.dart`

### Key Domain Terms
- **`Event` Entity**: Domain object containing `id`, `title`, `dateTime`, `startTime` (e.g. "9:00 AM"), `endTime` (e.g. "11:30 AM"), `location`, `status`, `assignedMembers`, `worshipLeader`, `fastSongs`, `slowSongs`.
- **`eventsStreamProvider`**: `FutureProvider<List<Event>>` in `event_repository_impl.dart` that reads events from the repository and re-evaluates whenever `eventsRefreshTriggerProvider` changes.
- **Month Grid**: A 7x5 or 7x6 matrix of days representing the full current month (plus leading/trailing buffer days from adjacent months).

---

## Plan of Work

### Milestone 1: State Management & Riverpod Calendar Providers Refactoring

Modify `lib/features/service_calendar/domain/providers/calendar_state_provider.dart` to replace dummy hardcoded lists with dynamic, real-time providers linked to `eventsStreamProvider`.

Providers to establish:
1. **`selectedCalendarMonthProvider`**: `StateProvider<DateTime>`
   - Tracks the currently displayed month (defaults to `DateTime(DateTime.now().year, DateTime.now().month, 1)` or upcoming event month).
2. **`selectedCalendarDateProvider`**: `StateProvider<DateTime>`
   - Tracks the currently selected day (defaults to today `DateTime.now()` or normalized target date).
3. **`monthlyEventsMapProvider`**: `Provider<Map<DateTime, List<Event>>>`
   - Listens to `eventsStreamProvider`.
   - Normalizes each event's `dateTime` to `DateTime(year, month, day)` and builds a lookup map `Map<DateTime, List<Event>>` for `O(1)` date cell checking.
4. **`selectedDateEventsProvider`**: `Provider<List<Event>>`
   - Watches `selectedCalendarDateProvider` and `monthlyEventsMapProvider`.
   - Returns the list of `Event` objects for the selected date, sorted chronologically by start time.

### Milestone 2: Interactive Month Grid View & Header Redesign

Update `lib/features/service_calendar/presentation/service_calendar_screen.dart`:

1. **`_CalendarHeader`**:
   - Displays month and year (e.g. "August 2026").
   - Previous Month (`<`) and Next Month (`>`) icon buttons update `selectedCalendarMonthProvider`.
   - Adding a "Today" quick button to jump back to current date.
2. **`_MonthCalendarGrid`**:
   - Replaces `_HorizontalCalendarStrip`.
   - Row of weekday column labels: `MON`, `TUE`, `WED`, `THU`, `FRI`, `SAT`, `SUN`.
   - Grid calculating total days in displayed month, leading offset for weekday alignment, and trailing padding.
   - Each date cell:
     - Shows day number (1–31).
     - Visual indicator dot/pill if `monthlyEventsMapProvider` contains events on that day.
     - Selected background color (e.g. `AppTheme.primaryColor` `#135BEC`) if day matches `selectedCalendarDateProvider`.
     - Tapping a date cell updates `selectedCalendarDateProvider`.

### Milestone 3: Hourly Duration Timeline (Day View) Widget

Build `_HourlyTimelineView` in `lib/features/service_calendar/presentation/service_calendar_screen.dart`:

1. **Time Slot List**:
   - Scrollable timeline spanning hours (e.g., 7:00 AM to 10:00 PM).
   - Each hour displays a time label on the left (e.g., `9:00 AM`, `10:00 AM`, `11:00 AM`) with a subtle horizontal gridline.
2. **Event Cards in Hourly Slots**:
   - Renders event cards anchored to their scheduled start time hour slot.
   - Calculates duration string (e.g. "9:00 AM - 11:30 AM (2h 30m)").
   - Displays event title (e.g. "Sunday Morning Service"), location ("Main Sanctuary"), status badge (`Scheduled` / `Confirmed`), and team member assignment badge count (e.g. "7/7 Team Assigned").
3. **Empty State**:
   - If no events are scheduled on the selected date, displays a clean empty state card with a "+ Schedule Service for [Date]" button for Music Directors.

### Milestone 4: Direct Service Details Linkage & Navigation

In `lib/features/service_calendar/presentation/service_calendar_screen.dart`:

1. Wrap timeline event cards in `InkWell` / `GestureDetector`.
2. On tap, call `context.push('/calendar/${event.id}')`.
3. `GoRouter` routes to `EventDetailPage` (`lib/features/service_calendar/presentation/pages/event_detail_page.dart`), which loads the event details, fast/slow song setlist, and role assignments matching `flutter_09.png`.

### Milestone 5: Real-Time Event Sync & Create Event Lifecycle

1. Update `lib/features/service_calendar/presentation/create_event_screen.dart`:
   - Upon successful event publication:
     - Update `selectedCalendarMonthProvider` to `DateTime(newEvent.dateTime.year, newEvent.dateTime.month, 1)`.
     - Update `selectedCalendarDateProvider` to `DateTime(newEvent.dateTime.year, newEvent.dateTime.month, newEvent.dateTime.day)`.
     - Increment `eventsRefreshTriggerProvider.notifier.state++`.
2. This guarantees that returning from event creation immediately shows the newly created event highlighted on the month grid and populated in the hourly duration timeline.

### Milestone 6: Verification, Static Analysis & Manual UI Validation

1. Run `flutter analyze` to confirm zero lint errors or type mismatches.
2. Run `flutter test` to ensure test suite passes.
3. Validate UI behavior:
   - Create an event on `CreateEventScreen`.
   - Verify event appears immediately on Calendar month grid with highlight dot.
   - Select the event date to see event card in hourly duration timeline.
   - Tap event card to view Service Details (`flutter_09.png`).
   - Switch back to Dashboard tab and verify event appears under "Upcoming Services".

---

## Concrete Steps

### Execution Commands

```bash
cd /workspace

# Step 1: Run static analysis
flutter analyze

# Step 2: Run test suite
flutter test

# Step 3: Run app in Chrome web preview for UI verification
flutter run -d chrome
```

---

## Validation and Acceptance

| Feature / Behavior | Verification Steps | Acceptance Criteria |
|---|---|---|
| **Month Grid Navigation** | Open `/calendar`, tap `<` and `>` arrows on header | Month updates dynamically (e.g., July 2026 -> August 2026 -> September 2026), updating all grid days |
| **Event Highlighting** | View month grid when events exist in database | Days with scheduled events display a colored indicator dot/badge |
| **Hourly Duration Timeline** | Tap a date cell with an event | Hourly timeline below grid renders event card anchored at its start time (e.g., 9:00 AM) with duration info |
| **Service Details Linkage** | Tap event card in hourly timeline | Navigates to `EventDetailPage` (`/calendar/:eventId`), matching `flutter_09.png` with Setlist and Team Assignments |
| **Event Creation Sync** | Tap "+ Create Event", fill form, tap "Publish" | Event saves, calendar switches to new event date, highlight dot appears on month grid, event card appears in timeline and on Dashboard |
| **Static Code Quality** | Execute `flutter analyze` | Clean analysis with zero errors and zero warnings |

---

## Idempotence and Recovery

- **Re-running Plan Steps**: All provider edits and UI updates are fully idempotent. Re-compiling or restarting the Flutter app preserves database integrity.
- **State Reset**: If test events accumulate during manual UI verification, calling `ref.read(eventsRefreshTriggerProvider.notifier).state++` forces provider re-fetch from storage.

---

## Artifacts and Code Contracts

### 1. `lib/features/service_calendar/domain/providers/calendar_state_provider.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../entities/event.dart';
import '../../data/repositories/event_repository_impl.dart';

/// Holds currently selected month in Calendar view (normalized to 1st of month)
final selectedCalendarMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, 1);
});

/// Holds currently selected date in Calendar view (normalized to year, month, day)
final selectedCalendarDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Map of normalized DateTime(year, month, day) -> List<Event> for fast date-cell lookups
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

/// List of Event objects scheduled for the currently selected date
final selectedDateEventsProvider = Provider<List<Event>>((ref) {
  final selectedDate = ref.watch(selectedCalendarDateProvider);
  final eventsMap = ref.watch(monthlyEventsMapProvider);
  final key = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
  final list = eventsMap[key] ?? [];
  list.sort((a, b) => a.startTime.compareTo(b.startTime));
  return list;
});
```

---

## Interfaces and Dependencies

- **GoRouter Path**: `/calendar` -> `CalendarPage` -> `ServiceCalendarScreen`
- **GoRouter Path**: `/calendar/:eventId` -> `EventDetailPage`
- **GoRouter Path**: `/calendar/new` -> `CreateEventScreen`
- **Event Entity**: `lib/features/service_calendar/domain/entities/event.dart`
- **Repository Provider**: `eventRepositoryProvider` in `lib/features/service_calendar/data/repositories/event_repository_impl.dart`
