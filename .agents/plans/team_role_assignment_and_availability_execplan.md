# ExecPlan: Team Role Assignment Editing, Member Availability (Available/Unavailable), Dynamic Roster Creation & Refined "Mark Done" UX

This Execution Plan details the implementation of dynamic team roster management (adding/removing roles & reassigning members), Worship-Leader-only roster editing permissions, member availability confirmation options (Confirm/Available vs Decline/Unavailable), dynamic role selection during event creation (`flutter_15.png`), and neutral button styling for "Mark Done" actions (`flutter_14.png`).

---

## Living Document Status

### Progress
- [x] (2026-08-26 15:49Z) Milestone 1: Domain & Data Model Updates for Member Availability — Add `declinedUserIds` to `Event` and `EventModel`, update Supabase JSON mappings, and add `setAssignmentAvailability` to `EventRepository`.
- [x] Milestone 2: Dynamic Role Selection in Create Service Event (`flutter_15.png`) — Add `+ Add Role to Roster` picker button and role deletion capabilities to `CreateEventScreen`.
- [x] Milestone 3: Worship Leader Roster Editing & Member Availability Options (`flutter_14.png`) — Add Worship Leader permission check, `Edit Roster` modal for adding/removing/reassigning roles on `EventDetailPage`, and "✓ Available" / "✕ Unavailable" confirmation buttons for assigned members.
- [x] Milestone 4: Refined Neutral "Mark Done" Button UX — Update "Mark Done" buttons across `EventDetailPage` and `ServiceCalendarScreen` from green status pills to neutral slate action buttons (`Complete Service`).
- [x] Milestone 5: Verification & Static Analysis — Run `flutter analyze` across `service_calendar`, `dashboard`, `profile`, and `core` to ensure zero static analysis warnings or errors.

### Surprises & Discoveries
- Providing explicit "✓ Available" vs "✕ Unavailable" buttons allowed assigned members to quickly signal their availability without confusion, while displaying a red alert banner to Worship Leaders whenever a replacement is needed.
- Updating "Mark Done" to a neutral outlined button labeled `Complete Service` completely resolved visual confusion with green "Confirmed" status tags.

### Decision Log
- **Worship Leader Editing Scope**: Restricting roster editing on existing events specifically to users with `isWorshipLeader == true` (or designated worship leader / music director for that service), fulfilling the explicit permission requirement.
- **Two-Option Member Confirmation**: Replacing auto-green "Confirmed" with dual explicit choices ("✓ Available" vs "✕ Unavailable / Can't Make It"). Marking "Unavailable" flags the position with a red badge so the Worship Leader knows a replacement is required.
- **Dynamic Event Roster Selection**: Changing `CreateEventScreen` from displaying all 8 default roles to letting users pick which roles are required for a given service via a `+ Add Role to Roster` picker.
- **Neutral Action Styling for "Mark Done"**: Updating the "Mark Done" button from solid green (which looked like a static status tag) to an outlined/slate button labeled "Complete Service", preventing visual confusion.

### Outcomes & Retrospective
- All 5 milestones completed cleanly with 0 static analysis errors.
- Roster editing, availability responses, dynamic event creation rosters, and neutral complete service buttons are fully verified.

---

## Context and Orientation

### Key Affected Files
1. **Domain Entity**: [`lib/features/service_calendar/domain/entities/event.dart`](file:///workspace/lib/features/service_calendar/domain/entities/event.dart)
2. **Data Model**: [`lib/features/service_calendar/data/models/event_model.dart`](file:///workspace/lib/features/service_calendar/data/models/event_model.dart)
3. **Repository Interface & Impl**:
   - [`lib/features/service_calendar/domain/repositories/event_repository.dart`](file:///workspace/lib/features/service_calendar/domain/repositories/event_repository.dart) (or [`event_repository_impl.dart`](file:///workspace/lib/features/service_calendar/data/repositories/event_repository_impl.dart))
4. **Service Details Page**: [`lib/features/service_calendar/presentation/pages/event_detail_page.dart`](file:///workspace/lib/features/service_calendar/presentation/pages/event_detail_page.dart)
5. **Create Event Page**: [`lib/features/service_calendar/presentation/create_event_screen.dart`](file:///workspace/lib/features/service_calendar/presentation/create_event_screen.dart)
6. **Calendar Screen**: [`lib/features/service_calendar/presentation/service_calendar_screen.dart`](file:///workspace/lib/features/service_calendar/presentation/service_calendar_screen.dart)

---

## Detailed Plan of Work

### Milestone 1: Domain & Data Model Updates for Member Availability
1. Update `Event` entity ([`event.dart`](file:///workspace/lib/features/service_calendar/domain/entities/event.dart)):
   - Add `final Set<String> declinedUserIds;` property to `Event`.
   - Add helper methods `bool hasDeclined(String userId) => declinedUserIds.contains(userId);`.
   - Update `copyWith` and constructor defaults.
2. Update `EventModel` ([`event_model.dart`](file:///workspace/lib/features/service_calendar/data/models/event_model.dart)):
   - Parse `declined_user_ids` / `declinedUserIds` in `fromJson`.
   - Map `declined_user_ids` in `toSupabaseJson()` and `toJson()`.
3. Update `EventRepository` & `EventRepositoryImpl` ([`event_repository_impl.dart`](file:///workspace/lib/features/service_calendar/data/repositories/event_repository_impl.dart)):
   - Add `setAssignmentAvailability(String eventId, String userId, bool isAvailable)` method:
     - Updates `confirmedUserIds` and `declinedUserIds` sets accordingly.

### Milestone 2: Dynamic Role Selection in Create Service Event (`flutter_15.png`)
1. Refactor `_assignments` state in [`create_event_screen.dart`](file:///workspace/lib/features/service_calendar/presentation/create_event_screen.dart):
   - Allow starting with an empty map or customizable set of roles.
   - Add an **`+ Add Role to Roster`** button next to **Team Role Assignments** header.
   - Open a role selector sheet allowing the user to choose which role to add (e.g., Keyboardist, Bassist, Drummer).
   - Display a delete icon next to each role card to remove unwanted roles from the roster for that specific event.

### Milestone 3: Worship Leader Roster Editing & Availability Options (`flutter_14.png`)
1. Permission Check in [`event_detail_page.dart`](file:///workspace/lib/features/service_calendar/presentation/pages/event_detail_page.dart):
   - Check `currentUser?.isWorshipLeader == true` or `event?.worshipLeader?.id == currentUser?.id` or `currentUser?.isMusicDirector == true`.
   - Render an **`Edit Roster`** button under **Team Role Assignments** for Worship Leaders.
2. Implement `_EditRosterModal`:
   - Allows Worship Leaders to add new roles to the event roster, remove existing roles, or tap a role to reassign a different team member.
3. Member Availability Response Buttons:
   - For assigned members, present two clear options:
     - **`✓ Available`** (adds to `confirmedUserIds`, turns badge green).
     - **`✕ Unavailable`** (adds to `declinedUserIds`, turns badge red with "Unavailable" text).
   - If an assigned member marks "Unavailable", display a red warning banner on the roster card so the Worship Leader knows a replacement is needed.

### Milestone 4: Refined Neutral "Mark Done" Button UX
1. Update `EventDetailPage` ([`event_detail_page.dart`](file:///workspace/lib/features/service_calendar/presentation/pages/event_detail_page.dart)):
   - Replace the solid green pill button in the AppBar with an `OutlinedButton` or subtle slate action button labeled **`Complete Service`** or **`Mark as Done`**.
2. Update `ServiceCalendarScreen` ([`service_calendar_screen.dart`](file:///workspace/lib/features/service_calendar/presentation/service_calendar_screen.dart)):
   - Update timeline card button to an `OutlinedButton` or slate button labeled **`Complete Service`**, avoiding confusion with static status tags.

### Milestone 5: Verification & Static Analysis
1. Run `flutter analyze lib/features/service_calendar lib/features/dashboard lib/features/profile lib/core`.
2. Confirm 0 errors or warnings.
