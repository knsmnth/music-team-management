# ExecPlan: Context-Aware Event Date Pre-Filling and User Input Requirement for Service Creation

This ExecPlan is a living document. The sections `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective` must be kept up to date as work proceeds.

This document must be maintained in accordance with `.agents/PLANS.md`.

---

## Purpose / Big Picture

This plan eliminates pre-filled dummy defaults (such as hardcoded "Sunday Morning Service", "Main Sanctuary", preset dates, and 9:00 AM–11:30 AM times) when creating service events, enforcing pure user inputs and establishing context-aware date passing.

Once complete:
1. **Direct Calendar Date Context**: Tapping "+ Schedule Service" directly from a selected date on the Calendar page (e.g., Friday, Sep 25, 2026 in `flutter_10.png`) passes that date to `CreateEventScreen`, pre-filling the Service Date field with Friday, September 25, 2026.
2. **General Create Event Action**: Tapping the general "+ Create Event" FAB opens `CreateEventScreen` with an empty, unselected Service Date ("Select Date"), requiring the user to tap the calendar icon to pick a date.
3. **No Unwanted Assumptions**: Event Title, Location, Start Time, and End Time start completely empty without hardcoded dummy defaults, requiring explicit user input.
4. **Strict Form Validation**: The "Publish" action validates that Event Title, Location, Service Date, Start Time, and End Time are all provided before saving.

---

## Living Document Status

### Progress
- [x] (2026-08-26 15:00Z) Milestone 1: CreateEventScreen Parametrization & Nullable Inputs — Add `initialDate` constructor parameter, convert date/start/end times to nullable state, initialize controllers to empty strings.
- [x] Milestone 2: Form Validation & Field Placeholders — Add placeholder UI cards for unselected Date/Time fields and enforce null-check validation on save.
- [x] Milestone 3: GoRouter Route & Navigation Update — Update `/calendar/new` route to extract `state.extra as DateTime?` and update calendar buttons to pass contextual dates.
- [x] Milestone 4: Verification, Static Analysis & Documentation — Run `flutter analyze` and verify zero errors across `service_calendar` and `router`.

### Surprises & Discoveries
- Passing `state.extra` directly via `GoRouter.push('/calendar/new', extra: selectedDate)` provided a seamless bridge between the Calendar page's date selection state and `CreateEventScreen` without requiring additional global providers.
- Making `_startTime` and `_endTime` nullable with clear `"Select Start Time"` and `"Select End Time"` placeholder UI styling completely removed user confusion regarding accidental default appointments.

### Decision Log
- **Nullable Date & Time Pickers**: Converted `_selectedDate`, `_startTime`, and `_endTime` from non-null pre-populated defaults to `DateTime?` and `TimeOfDay?`. When `null`, UI cards show `Select Service Date`, `Select Start Time`, and `Select End Time` with subtle slate styling and explicit validation error alerts if left unselected.
- **GoRouter `state.extra` Contract**: Standardized passing `DateTime` via `GoRouter.push('/calendar/new', extra: selectedDate)` when initiating creation from a specific calendar date slot.

### Outcomes & Retrospective
- All 4 milestones completed cleanly with 0 static analysis errors.
- Pre-filled mock assumptions (hardcoded title, location, date, start/end time) have been completely removed.
- Scheduling a service directly from a calendar date card now correctly pre-fills that target date, while tapping the FAB opens an unselected form requiring user input.

---

## Context and Orientation

### Affected Component Files
- **Screen**: `lib/features/service_calendar/presentation/create_event_screen.dart`
- **Calendar View**: `lib/features/service_calendar/presentation/service_calendar_screen.dart`
- **App Router**: `lib/core/router/app_router.dart`

---

## Plan of Work

### Milestone 1: CreateEventScreen Parametrization & Nullable Inputs

Modify `lib/features/service_calendar/presentation/create_event_screen.dart`:
1. Add `final DateTime? initialDate;` to `CreateEventScreen` constructor.
2. In `_CreateEventScreenState`:
   - `late DateTime? _selectedDate;`
   - `TimeOfDay? _startTime;`
   - `TimeOfDay? _endTime;`
   - Initialize in `initState`:
     - `_selectedDate = widget.initialDate;`
     - `_startTime = null;`
     - `_endTime = null;`
     - `_titleController = TextEditingController(text: '');`
     - `_locationController = TextEditingController(text: '');`

### Milestone 2: UI Cards for Unselected Fields & Validation

In `lib/features/service_calendar/presentation/create_event_screen.dart`:
1. **Service Date Card**:
   - If `_selectedDate != null`: display formatted date (e.g. "Friday, September 25, 2026").
   - If `_selectedDate == null`: display "Select Service Date" in slate text with calendar icon.
   - `_pickDate()`: `initialDate` defaults to `_selectedDate ?? DateTime.now()`.
2. **Start Time & End Time Cards**:
   - If `_startTime != null`: display formatted time (e.g. "9:00 AM").
   - If `_startTime == null`: display "Select Start Time".
   - If `_endTime != null`: display formatted time (e.g. "11:30 AM").
   - If `_endTime == null`: display "Select End Time".
3. **Form Validation in `_saveEvent()`**:
   - Check `_selectedDate != null`, `_startTime != null`, `_endTime != null`.
   - If any date/time field is null, set state or display floating error SnackBar: `"Please select Service Date, Start Time, and End Time before publishing."`

### Milestone 3: GoRouter Route & Navigation Update

1. **`lib/core/router/app_router.dart`**:
   ```dart
   GoRoute(
     path: 'new',
     parentNavigatorKey: rootNavigatorKey,
     builder: (context, state) {
       final initialDate = state.extra is DateTime ? state.extra as DateTime : null;
       return CreateEventScreen(initialDate: initialDate);
     },
   ),
   ```
2. **`lib/features/service_calendar/presentation/service_calendar_screen.dart`**:
   - Empty state button (`+ Schedule Service`): `context.push('/calendar/new', extra: selectedDate);`
   - Bottom FAB (`+ Create Event`): `context.push('/calendar/new');`

### Milestone 4: Verification & Static Analysis

1. Run `flutter analyze lib/features/service_calendar lib/core/router`.
2. Verify zero warnings or errors.
3. Update ExecPlan living document.

---

## Concrete Steps

```bash
cd /workspace
flutter analyze lib/features/service_calendar lib/core/router
```

---

## Validation and Acceptance

| Scenario | Trigger Action | Expected Behavior |
|---|---|---|
| **Specific Date Creation** | Tap "+ Schedule Service" on Friday, Sep 25, 2026 | Opens `CreateEventScreen` with Service Date pre-filled as "Friday, September 25, 2026". Title, Location, Start Time, End Time are empty. |
| **FAB Create Event** | Tap bottom FAB "+ Create Event" | Opens `CreateEventScreen` with Service Date empty ("Select Service Date"). Title, Location, Start Time, End Time are empty. |
| **Unselected Fields Validation** | Tap "Publish" without selecting Start/End time or Date | Submission is blocked, showing validation error message requiring all fields. |
| **Complete Event Publication** | Enter Title, Location, pick Date, Start Time, End Time, tap "Publish" | Event saves successfully and updates Calendar and Dashboard. |

---

## Idempotence and Recovery

- All edits are non-breaking and fully backward-compatible.
- `initialDate` is optional (`DateTime?`), preserving existing router calls while adding contextual date support.
