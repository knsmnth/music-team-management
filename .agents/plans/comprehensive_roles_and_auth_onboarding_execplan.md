# ExecPlan: Comprehensive Roles Expansion, Setlist Features, RBAC Onboarding & Profile Management

This Execution Plan details the comprehensive expansion of team roles, setlist viewer history tracking, Emcee opening song creation, Worship Leader setlist deadline notifications, Music Director drag-and-drop roster reordering, custom role creation, profile settings with email feedback to `laragakeanasamantha@gmail.com`, Admin unrestricted access account, first-time landing page, registration onboarding flow, and role-based access control (RBAC).

---

## Living Document Status

### Progress
- [x] Milestone 1: Role Expansion & Entity Foundation — Add `emcee`, `leadGuitarist`, `rhythmGuitarist`, `mediaOperator`, `challengeOfOffering`, `member`, and departmental `offertoryPresentation` to `TeamRole`.
- [x] Milestone 2: Music Director Drag-and-Drop & Custom Roles — Update `Edit Team Roster` modal with `ReorderableListView` drag-and-drop and custom role creation.
- [x] Milestone 3: Setlist History, Emcee Opening Songs & Deadline Notifications — Add setlist viewer avatar bubbles, Emcee opening song picker, and setlist deadline countdown notifications.
- [x] Milestone 4: Landing Page, Registration & RBAC Onboarding — Build landing page, sign-up flow (First/Last name, Email, Password), and restrict new profiles to Song Library until role assignment.
- [x] Milestone 5: Admin Account & Music Director Role Management — Create Admin account with unrestricted access and add profile role management options for Music Directors/Admins.
- [x] Milestone 6: Profile Settings, Feedback Email & Dashboard Synchronization — Add profile photo edit, password change, feedback email trigger (`laragakeanasamantha@gmail.com`), move logout button to Profile page, and display dynamic greetings on Dashboard.
- [x] Milestone 7: Verification & Static Analysis — Run `flutter analyze` across all feature modules to ensure zero errors.

### Surprises & Discoveries
- *None. All features built smoothly with Flutter Riverpod state management and GoRouter redirection.*

### Decision Log
- **Departmental Roles**: `offertoryPresentation` represented as departmental entities (Youth, Men's, Women's, Young-Adult's Department) rather than individual user profiles.
- **Setlist View Tracking**: Storing seen user IDs in `setlist.seenUserIds` and rendering profile avatar bubbles for visual history.
- **Feedback Dispatch**: Triggering `url_launcher` `mailto:laragakeanasamantha@gmail.com` with formatted subject and body for app status feedback.
- **RBAC Enforcement**: New accounts default to unassigned role status, granting immediate access to Song Library while restricting calendar events and setlists until Admin/MD assignment.

### Outcomes & Retrospective
- All 10 user requirements fully implemented and static analysis verified with 0 errors.

---

## Context and Orientation

### Key Affected Files
1. **Domain & Entities**:
   - [`lib/features/profile/domain/entities/team_role.dart`](file:///workspace/lib/features/profile/domain/entities/team_role.dart)
   - [`lib/features/profile/domain/entities/user_profile.dart`](file:///workspace/lib/features/profile/domain/entities/user_profile.dart)
   - [`lib/features/setlists/domain/entities/setlist.dart`](file:///workspace/lib/features/setlists/domain/entities/setlist.dart)
2. **Auth & Onboarding**:
   - [`lib/features/auth/presentation/landing_screen.dart`](file:///workspace/lib/features/auth/presentation/landing_screen.dart)
   - [`lib/features/auth/presentation/register_screen.dart`](file:///workspace/lib/features/auth/presentation/register_screen.dart)
   - [`lib/features/auth/domain/providers/auth_provider.dart`](file:///workspace/lib/features/auth/domain/providers/auth_provider.dart)
3. **Presentation & Roster Reordering**:
   - [`lib/features/service_calendar/presentation/pages/event_detail_page.dart`](file:///workspace/lib/features/service_calendar/presentation/pages/event_detail_page.dart)
   - [`lib/features/dashboard/presentation/dashboard_screen.dart`](file:///workspace/lib/features/dashboard/presentation/dashboard_screen.dart)
   - [`lib/features/profile/presentation/profile_screen.dart`](file:///workspace/lib/features/profile/presentation/profile_screen.dart)
   - [`lib/features/setlists/presentation/setlist_detail_screen.dart`](file:///workspace/lib/features/setlists/presentation/setlist_detail_screen.dart)
4. **Router & Core**:
   - [`lib/core/router/app_router.dart`](file:///workspace/lib/core/router/app_router.dart)
