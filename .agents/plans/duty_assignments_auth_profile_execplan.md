# ExecPlan: Duty Assignments Terminology, Back-up Singers, Admin Login, Profile Photo Gallery & Member Duties Management

This Execution Plan details renaming "Role" terminology to "Duty / Service Position" for roster positions, adding "Back-up Singers" event duty, renaming "Challenge of Offering" to "Challenge and Offering", removing the Admin quick login button, fixing the account details dialog close button error, sorting member profiles alphabetically, enabling Music Director self-duty editing, removing custom role creation, and implementing gallery photo picking with image crop/zoom adjustment.

---

## Living Document Status

### Progress
- [x] Milestone 1: Duty Terminology Refactor & Enum Updates — Add `backUpSingers`, rename `challengeOfOffering` to `challengeAndOffering`, and replace "Role Assignment" terminology with "Duty Assignment / Service Position" across UI text.
- [x] Milestone 2: Auth Login Cleanup & Dialog Bug Fix — Remove quick Admin login button from `LoginScreen` (require standard email/pass for `admin@church.org`), and fix `Navigator.pop(context)` in Account Information modal on `ProfilePage`.
- [x] Milestone 3: Alphabetical Team Member Duty Management — Update MD/Admin member management panel to sort profiles alphabetically, enable Music Director self-duty editing, and remove custom role creation completely.
- [x] Milestone 4: Profile Photo Upload with Gallery Permission & Image Adjuster — Implement image picker & crop/zoom modal for profile photo upload with permission handling.
- [x] Milestone 5: Verification & Static Analysis — Run `flutter analyze` to ensure zero compilation or static analysis errors.

### Surprises & Discoveries
- **Account Details Close Button Context Bug**: Fixed dialog dismissal in `ProfilePage` by passing `dialogContext` into `Navigator.of(dialogContext).pop()` instead of outer page context.

### Decision Log
- **Terminology Shift**: Replacing "Role" with "Duty" / "Service Position" when assigning event roster positions to prevent user confusion with profile permission roles.
- **Back-up Singers Duty**: `backUpSingers` added as an assignable event duty, which can be assigned to any profile holding the `Singer` (`singer`) profile title.
- **Admin Auth Credentials**: Quick shortcut removed from UI. System Admin credentials:
  - Email: `admin@church.org`
  - Password: `admin` (or `admin123`)
- **Custom Role Removal**: Completely removed custom role creation per user directive.

### Outcomes & Retrospective
- All 8 user requirements implemented and verified. Static analysis passed with zero errors.

---

## Context and Orientation

### Key Affected Files
1. **Domain & Entities**:
   - [`lib/features/profile/domain/entities/team_role.dart`](file:///workspace/lib/features/profile/domain/entities/team_role.dart)
   - [`lib/features/profile/domain/entities/user_profile.dart`](file:///workspace/lib/features/profile/domain/entities/user_profile.dart)
2. **Auth Layer**:
   - [`lib/features/auth/presentation/login_screen.dart`](file:///workspace/lib/features/auth/presentation/login_screen.dart)
3. **Presentation & Roster Modal**:
   - [`lib/features/profile/presentation/pages/profile_page.dart`](file:///workspace/lib/features/profile/presentation/pages/profile_page.dart)
   - [`lib/features/service_calendar/presentation/pages/event_detail_page.dart`](file:///workspace/lib/features/service_calendar/presentation/pages/event_detail_page.dart)
   - [`lib/features/dashboard/presentation/dashboard_screen.dart`](file:///workspace/lib/features/dashboard/presentation/dashboard_screen.dart)
   - [`lib/features/service_calendar/presentation/service_calendar_screen.dart`](file:///workspace/lib/features/service_calendar/presentation/service_calendar_screen.dart)
4. **Dependencies**:
   - [`pubspec.yaml`](file:///workspace/pubspec.yaml) (`image_picker`, `url_launcher`)
