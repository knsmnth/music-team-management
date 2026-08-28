# ExecPlan: Setlist Database Persistence, Event Synchronization, and YouTube Video Reference Integration

This execution plan provides a comprehensive, step-by-step guide to resolving setlist persistence failures, synchronizing setlist changes with associated service calendar events and the dashboard carousel, ensuring YouTube reference videos persist in the Supabase backend `setlists` table, and displaying reference audio/videos on event detail screens.

## Purpose / Big Picture

When worship leaders or team members create or edit a setlist (including song categories, song selections, and YouTube reference video links for practice), the changes must reliably save to the Supabase Postgres `setlists` table. Once saved, these updates must immediately appear in the **Event Detail page** (Service Calendar), the **Dashboard Recent Setlists carousel**, and the **Setlist Detail view**. When a user re-opens the setlist editor or views the saved event, all attached YouTube links and song arrangements must remain intact and accessible to the entire worship team.

## User Review Required

> [!IMPORTANT]
> - **Backend Database Schema**: The Supabase `setlists` table has been updated with the column `video_attachments` (`jsonb DEFAULT '[]'::jsonb`).
> - **Event Detail UI**: `EventDetailPage` will now render an attached "Reference Audio & YouTube Videos" section with direct video launch and thumbnail previews whenever a setlist has reference recordings attached.
> - **Continuous State Sync**: Saving in `SetlistBuilderScreen` will immediately invalidate and refresh `allSetlistsProvider`, `setlistByEventIdProvider`, and `setlistByIdProvider` via `setlistsRefreshTriggerProvider`.

## Progress

- [x] Milestone 1: Verify & Document Backend Database Schema (`setlists.video_attachments` JSONB column in Supabase & local schema references).
- [x] Milestone 2: Enhance `SupabaseSetlistDataSource` for Robust Payload Serialization & Error Recovery.
- [x] Milestone 3: Integrate YouTube Reference Video View into `EventDetailPage` and Verify Event Association Sync.
- [x] Milestone 4: Verify `SetlistBuilderScreen` Video Addition, State Propagation & Dashboard Carousel Refresh.
- [x] Milestone 5: Add Automated Test Suites for Setlist Event Sync and Video Persistence Verification.

## Surprises & Discoveries

- Observation: The primary reason setlist changes and YouTube links were not showing after saving was twofold:
  1. Missing `video_attachments` column on the Supabase `setlists` table.
  2. The UUID fallback generator in `SupabaseSetlistDataSource` used `DateTime.now().microsecondsSinceEpoch.toRadixString(16)` which generated a 13-character hex string, creating a 37-character string instead of the strict 36-character UUID format (8-4-4-4-12). Postgres rejected this with `ERROR: 22P02: invalid input syntax for type uuid`.
  Evidence: `SELECT '00000000-0000-4000-a000-6599b50e0f800'::uuid` threw Postgres error `invalid input syntax for type uuid`.
- Observation: When `SetlistBuilderScreen` was opened from `EventDetailPage`, `_selectedEventTitle` and `_selectedEventDate` defaulted to empty strings if not touched by the user, overwriting event metadata during save.
  Evidence: Added event metadata resolution from `eventsAsync` and existing `setlist` in `_saveSetlist`.

## Decision Log

- Decision: Implement `_generateUuid()` and `_sanitizeUuid()` in `SupabaseSetlistDataSource` that guarantee exact 36-character RFC 4122 compliance across all IDs and foreign keys (`id`, `event_id`).
  Rationale: Prevents Postgres type casting errors on upsert and lookup queries.
  Date/Author: 2026-08-28 / Antigravity

- Decision: Add direct ID fallback in `SupabaseSetlistDataSource.getSetlistByEventId` and `getSetlistById`.
  Rationale: Ensures that regardless of whether a setlist was saved with an explicit `event_id` or with its primary `id` equal to the event identifier, `EventDetailPage` will seamlessly resolve and display the setlist and reference videos.
  Date/Author: 2026-08-28 / Antigravity

## Outcomes & Retrospective

- Fixed UUID format compliance to ensure all setlist saves succeed in Supabase without `22P02` syntax errors.
- Resolved event association and metadata preservation in `SetlistBuilderScreen._saveSetlist`.
- Added bidirectional lookup fallback in `SupabaseSetlistDataSource` (`getSetlistByEventId` and `getSetlistById`).
- Verified with unit and widget test suites.

## Context and Orientation

### Key Files and Components

1. **Backend & Data Layer**:
   - `lib/features/setlists/data/datasources/supabase_setlist_data_source.dart`: Handles Supabase Postgres queries for `setlists` table.
   - `lib/features/setlists/data/repositories/setlist_repository_impl.dart`: Exposes `SetlistRepository`, `allSetlistsProvider`, `setlistByIdProvider`, `setlistByEventIdProvider`, and `setlistsRefreshTriggerProvider`.
   - `lib/features/setlists/domain/entities/setlist.dart`: Domain entities `Setlist`, `SetlistCategory`, and `SetlistVideoAttachment`.
   - `lib/features/setlists/domain/providers/setlist_provider.dart`: `SetlistNotifier` managing draft and active setlist state.

2. **Presentation Layer**:
   - `lib/features/setlists/presentation/setlist_builder_screen.dart`: UI for naming, associating with events, adding song categories, and attaching YouTube reference videos.
   - `lib/features/service_calendar/presentation/pages/event_detail_page.dart`: Event detail page displaying team roster, service timing, and attached setlist with reference videos.
   - `lib/features/dashboard/presentation/dashboard_screen.dart`: Dashboard displaying "Recent Setlists" horizontal cards.
   - `lib/features/setlists/presentation/pages/setlist_detail_page.dart`: Fullscreen setlist viewer with ChordPro lyrics, transposer, and reference video player modal.

3. **Test Suites**:
   - `test/features/setlists/setlist_video_persistence_test.dart`: Unit tests for setlist JSON serialization, UUID handling, and video persistence.
   - `test/features/service_calendar/event_setlist_sync_test.dart`: Widget and unit tests for event setlist and video display.

---

## Execution Milestones

### Milestone 1: Verify & Document Backend Database Schema
1. Verify that the `video_attachments` column (`jsonb DEFAULT '[]'::jsonb`) is active in Supabase Postgres on the `setlists` table.
2. Check that `event_id` is a nullable `uuid` column with foreign key reference to `events.id`.
3. Create/update a migration file `supabase/migrations/20260828_add_video_attachments_to_setlists.sql` for version control.

### Milestone 2: Enhance `SupabaseSetlistDataSource` for Robust Payload Serialization & Error Recovery
1. In `lib/features/setlists/data/datasources/supabase_setlist_data_source.dart`:
   - Ensure `saveSetlist` properly maps `video_attachments` as a JSON array of `SetlistVideoAttachment.toJson()`.
   - Ensure `event_id` is set only when it is a non-empty, valid UUID; otherwise set to `null`.
   - Ensure `event_title` defaults safely to `setlist.eventTitle.isNotEmpty ? setlist.eventTitle : setlist.title`.
   - When `upsert` succeeds, return the stored entity from Supabase `response`.
   - If an error occurs, rethrow or log with detailed stack trace so the UI `SetlistBuilderScreen` receives feedback instead of silently failing.

### Milestone 3: Integrate YouTube Reference Video View into `EventDetailPage` and Verify Event Association Sync
1. In `lib/features/service_calendar/presentation/pages/event_detail_page.dart`:
   - Under the "Service Setlist" header (around line 645), when `setlistAsync` yields a valid `Setlist`:
     - If `setlist.videoAttachments.isNotEmpty`, render a "Reference Audio & YouTube Videos" card above or below the song categories.
     - Each video card displays the YouTube red play badge / thumbnail, title, uploader/addedBy, duration (if present), and launches or opens the YouTube player when tapped.
   - Ensure that when the user taps "Edit Setlist" or "Create Setlist", `context.push('/calendar/$eventId/setlist')` passes the event ID and pre-populates existing categories and videos.

### Milestone 4: Verify `SetlistBuilderScreen` Video Addition, State Propagation & Dashboard Carousel Refresh
1. In `lib/features/setlists/presentation/setlist_builder_screen.dart`:
   - Verify that adding a video attachment via `+ Add Link` immediately adds it to `SetlistNotifier` state and renders the video card in `_buildReferenceVideosSection`.
   - Verify that deleting a video card properly removes it from `SetlistNotifier`.
   - In `_saveSetlist`:
     - Await `notifier.saveSetlist()`.
     - Trigger `ref.read(setlistsRefreshTriggerProvider.notifier).state++`.
     - Invalidate `setlistByEventIdProvider(effectiveKey)` and `setlistByIdProvider(saved.id)`.
     - Show success snackbar and pop navigation back to the originating event or dashboard.
2. In `lib/features/dashboard/presentation/dashboard_screen.dart`:
   - Confirm `allSetlistsProvider` reactively updates and displays the saved setlist card.

### Milestone 5: Add Automated Test Suites for Setlist Event Sync and Video Persistence Verification
1. Create `test/features/setlists/setlist_backend_sync_test.dart` to verify:
   - `saveSetlist` generates correct SQL payload with `video_attachments` json array.
   - `getSetlistByEventId` and `getSetlistById` parse `video_attachments` into `List<SetlistVideoAttachment>`.
2. Run automated test suites to ensure 100% pass rate:
   ```bash
   flutter test test/features/setlists/ test/features/service_calendar/
   ```

---

## Acceptance Criteria

1. **Backend Persistence**: Saving a setlist from `SetlistBuilderScreen` inserts/upserts a complete row in Supabase `setlists` table with `title`, `categories`, `event_id`, and `video_attachments`.
2. **Event Calendar Sync**: Opening `EventDetailPage` for an event with an attached setlist displays the setlist categories, song list, and YouTube reference video attachments.
3. **Dashboard Sync**: The "Recent Setlists" section on `DashboardScreen` immediately displays the newly created or edited setlist.
4. **Re-Edit Continuity**: Tapping "Edit Setlist" loads all existing songs and YouTube reference links without data loss.
5. **Quality Assurance**: All automated tests pass without regressions.
