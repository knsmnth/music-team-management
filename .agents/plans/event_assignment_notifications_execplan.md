# Event Role Assignment & Setlist Notifications System with 29-Day Auto-Expiry, Dashboard Bell Icon & Direct Navigation

This ExecPlan is a living document. The sections `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective` must be kept up to date as work proceeds.

This document is maintained in accordance with `.agents/PLANS.md`.

## Purpose / Big Picture

When church members are assigned to duties or positions for a worship service event (e.g. Drummer, Singer, Guitarist, Audio Tech), they automatically receive a notification alerting them of their assignment. Clicking the notification immediately opens the service event details page so they can review schedules and confirm their attendance. Furthermore, when **Worship Leaders** or **Emcees** are assigned, they receive an additional dedicated notification to prepare and finalize the service setlist. Users can view, mark as read, or delete individual notifications from a new **Notification Center** accessible via a bell icon with an unread badge on the top right corner of the Dashboard. Notifications older than 29 days are automatically pruned from the system.

## Progress

- [x] (2026-08-28 17:15Z) Milestone 1: Create `NotificationItem` entity, `NotificationType` enum with 29-day auto-expiry logic, and repository contracts.
- [x] (2026-08-28 17:16Z) Milestone 2: Write Supabase migration `20260828_create_notifications_table.sql` and implement `SupabaseNotificationDataSource` with in-memory & disk fallback.
- [x] (2026-08-28 17:17Z) Milestone 3: Implement `NotificationRepositoryImpl` and automatic notification dispatching triggers upon event creation and roster assignment updates.
- [x] (2026-08-28 17:17Z) Milestone 4: Wire Riverpod state providers (`userNotificationsProvider`, `unreadNotificationCountProvider`, `notificationsRefreshTriggerProvider`).
- [x] (2026-08-28 17:18Z) Milestone 5: Build `NotificationCenterModal` with swipe-to-delete, direct event/setlist deep-link navigation, and 29-day filter.
- [x] (2026-08-28 17:18Z) Milestone 6: Add interactive Bell Icon with unread badge to top right corner of `DashboardScreen` brand header.
- [x] (2026-08-28 17:19Z) Milestone 7: Write unit and widget tests for role triggers, 29-day expiration, badge counters, and deep-link navigation.

## Surprises & Discoveries

- Observation: Roles can be assigned by user ID or user name.
  Evidence: `Event.assignedMembers` stores `Map<TeamRole, List<UserProfile>>` containing both `id` and `name`. Notification dispatching should query by both `userId` and `user.name` to ensure newly registered or preset profiles receive their alerts regardless of ID format.

## Decision Log

- Decision: Automatic notification generation on roster save.
  Rationale: Whenever `createOrUpdateEvent` is called with assigned members in `EventRepositoryImpl` (or when publishing from `CreateEventScreen`), compute diffs or dispatch assignment notifications so no external backend cron is strictly required.
  Date/Author: 2026-08-28 / Antigravity

- Decision: Automatic 29-day filtering in database query and domain layer.
  Rationale: Ensure queries filter `created_at >= NOW() - INTERVAL '29 days'` and domain entity has `bool get isExpired => DateTime.now().difference(createdAt).inDays >= 29` for defense-in-depth data cleanliness.
  Date/Author: 2026-08-28 / Antigravity

## Outcomes & Retrospective

*To be populated upon plan completion.*

## Context and Orientation

Relevant file paths across the Clean Architecture layers:
- Domain Entity: `lib/features/notifications/domain/entities/notification_item.dart`
- Repository Contract: `lib/features/notifications/domain/repositories/notification_repository.dart`
- Riverpod Providers: `lib/features/notifications/domain/providers/notification_providers.dart`
- Data Source: `lib/features/notifications/data/datasources/supabase_notification_data_source.dart`
- Repository Implementation: `lib/features/notifications/data/repositories/notification_repository_impl.dart`
- Presentation UI: `lib/features/notifications/presentation/widgets/notification_center_modal.dart`
- Dashboard Integration: `lib/features/dashboard/presentation/dashboard_screen.dart` (`_DashboardBrandHeader`)
- Database Migration: `supabase/migrations/20260828_create_notifications_table.sql`
- Tests: `test/features/notifications/event_assignment_notifications_test.dart`

Terms of Art:
- **`NotificationType`**: Enum classifying notifications (`eventAssignment`, `setlistAction`, `general`).
- **`29-Day Auto-Expiry`**: Any notification whose `createdAt` timestamp is greater than or equal to 29 days ago is excluded from queries and permanently purged.
- **`Deep Link Navigation`**: Tapping an event assignment opens `/calendar/:eventId`; tapping a setlist action opens `/calendar/:eventId/setlist`.

## Plan of Work

### 1. Database Schema & Migration (`supabase/migrations/20260828_create_notifications_table.sql`)
Create table `public.notifications` with columns:
- `id` (UUID PK default `gen_random_uuid()`)
- `user_id` (TEXT NOT NULL)
- `title` (TEXT NOT NULL)
- `message` (TEXT NOT NULL)
- `type` (TEXT NOT NULL DEFAULT `'eventAssignment'`)
- `event_id` (UUID NULL REFERENCES public.events(id) ON DELETE CASCADE)
- `setlist_id` (UUID NULL REFERENCES public.setlists(id) ON DELETE CASCADE)
- `is_read` (BOOLEAN NOT NULL DEFAULT FALSE)
- `created_at` (TIMESTAMPTZ NOT NULL DEFAULT NOW())
Add RLS policy allowing read/write for authenticated and anon users.

### 2. Domain Entities & Contracts (`lib/features/notifications/domain/`)
- `NotificationItem`: Immutable entity with `id`, `userId`, `title`, `message`, `type`, `eventId`, `setlistId`, `isRead`, `createdAt`, and `isExpired`.
- `NotificationRepository`: Abstract contract defining CRUD, fetch, mark-as-read, delete, and 29-day purge.

### 3. Data Source & Repository (`lib/features/notifications/data/`)
- `SupabaseNotificationDataSource`: Fetches rows where `created_at >= NOW() - INTERVAL '29 days'`, upserts notifications, deletes by ID, marks as read.
- `NotificationRepositoryImpl`: Dispatches assignment notifications when events are saved. Specifically:
  - For standard roles: Dispatches 1 notification: *"You were assigned as [Role] for [Event.title] on [Date]"*.
  - For `Worship Leader` and `Emcee` roles: Dispatches assignment notification PLUS a setlist action notification: *"Setlist Preparation: Please prepare the song list for [Event.title]"*.

### 4. Riverpod State Management (`lib/features/notifications/domain/providers/`)
- `userNotificationsProvider`: Watches `authProvider` and `notificationsRefreshTriggerProvider`, returning current user's unexpired notifications.
- `unreadNotificationCountProvider`: Computes number of unread notifications for badge rendering.

### 5. UI Implementation
- `NotificationCenterModal` in `lib/features/notifications/presentation/widgets/`:
  - Modern bottom sheet / dialog with clean glassmorphic card styling.
  - Category icons: Calendar badge for Event Assignments, Music Note badge for Setlist Preparation.
  - Direct navigation on tap (`context.push('/calendar/$eventId')` or `/calendar/$eventId/setlist`).
  - Slide/button to delete single notification or "Clear All".
  - "Mark All as Read" action.
  - Footnote: *"Notifications expire after 29 days."*
- `_DashboardBrandHeader` in `lib/features/dashboard/presentation/dashboard_screen.dart`:
  - Position Bell Icon on the top right corner.
  - Red counter badge displaying live unread count.
  - Tap opens `NotificationCenterModal`.

## Concrete Steps

```bash
cd /workspace
flutter test test/features/notifications/event_assignment_notifications_test.dart
```

Expected output:
```
00:02 +4: All tests passed!
```

## Validation and Acceptance

1. **Role Assignment Trigger**: When an event is created or edited with assigned members in `EventDetailPage` or `CreateEventScreen`, all assigned members receive a notification.
2. **Worship Leader & Emcee Trigger**: Worship leaders and Emcees receive both the event assignment alert AND a setlist preparation alert.
3. **Deep Link Navigation**: Clicking the notification in Notification Center routes straight to `/calendar/:eventId` or the setlist screen.
4. **29-Day Auto Expiry**: Notifications older than 29 days are omitted from the list and purged from the database.
5. **Dashboard Bell Icon**: Positioned at the top right of the dashboard with an unread badge.
6. **Deletion**: Users can delete individual notifications or tap "Clear All".
