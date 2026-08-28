# ExecPlan: Complete Setlist Builder, Event Creation, Dashboard Integration, and Database Sync

A comprehensive, novice-guiding execution plan to implement the full-stack Setlist Builder with dynamic categories, Recent Song Lists horizontal scroll & vertical gallery, Music Director Event Creation page, and multi-role permission guards backed by real Supabase PostgreSQL & Isar local storage.

---

## Living Document Status

### Progress
- [x] **Milestone 1: Database Schema & Backend Migration** — Create `events` and `setlists` tables in Supabase with RLS policies, indexes, and full CRUD permissions.
- [x] **Milestone 2: Domain Entities & Multi-Role Architecture** — Update `TeamRole` (Pastor, Electric Guitarist, etc.), `UserProfile` multi-role permissions, `Event`, and dynamic-category `Setlist` entities.
- [x] **Milestone 3: Local Isar Collections & Data Repositories** — Implement Isar collections, Supabase remote datasources, and repositories for Events and Setlists.
- [x] **Milestone 4: Calendar Event Creation (Music Director Only)** — Build the `CreateEventScreen` with date, time, location, team role assignments, and save to Supabase & Isar.
- [x] **Milestone 5: Setlist Builder with Dynamic Categories** — Build `SetlistBuilderScreen` with event selector, Fast/Slow songs, "+ Add Category" modal/form, drag-and-drop reordering, and song library search.
- [x] **Milestone 6: Linkable Setlist Detail Page & Event Detail Integration** — Build `SetlistViewPage` (`/setlists/:setlistId`) and embed the live setlist directly into `EventDetailPage`.
- [x] **Milestone 7: Dashboard Enhancements** — Connect "Browse Library" shortcut, role-guarded "Create Setlist", real-time "Recent Song Lists" horizontal carousel + "View All" vertical gallery modal/page, and live "Upcoming Services".
- [x] **Milestone 8: Routing, Verification & Full-Stack Testing** — Register all GoRouter routes, run `build_runner`, execute `flutter analyze`, and verify zero mock data across the entire flow.

### Surprises & Discoveries
- Supabase PostgreSQL primary key `gen_random_uuid()` requires omitting non-UUID client strings (`custom_*`, `setlist_*`) during inserts. Handled cleanly with UUID regex validation.
- `intl` package added for clean service date and time formatting across setlists and service cards.

### Decision Log
- **Dynamic Categories Structure**: Stored as a JSONB array of objects `[{"name": "Fast Songs", "icon": "⚡", "songs": [...]}, ...]` in Supabase and serialized as embedded Isar objects/JSON strings to support arbitrary custom categories (e.g. Opening Hymn, Praise, Worship, Offering Song, Closing).
- **Multi-Role Permissioning**: `UserProfile.roles` holds a `Set<TeamRole>`. "Create Setlist" is permitted if the user has any of `musicDirector`, `worshipLeader`, or `singer`. "Create Event" is strictly reserved for `musicDirector`.

### Outcomes & Retrospective
- All 8 milestones completed with 0 errors and zero mock data. Real-time PostgreSQL Supabase integration with Isar caching powers the entire end-to-end user journey.

---

## 1. Purpose / Big Picture

After this implementation, worship team members will have a fully functional, production-ready platform with zero mock data:
1. **Music Directors** can create scheduled church services, set dates/times/locations, assign team members to specific roles (Pastor, Singer, Drummer, Guitarists, Bassist, Keyboardist), and persist them to Supabase & Isar.
2. **Worship Leaders & Singers** can build dynamic setlists for any upcoming service, categorizing praise and worship into Fast songs, Slow songs, and custom user-defined categories (e.g. Offering, Communion, Closing Hymn).
3. **All Team Members** can view recently created setlists directly on the Dashboard via a horizontal scrolling carousel, open a full vertical gallery of all setlists, inspect detailed song sheets with live chords and YouTube links, and tap upcoming services to jump straight into event details and scheduled assignments.

---

## 2. Technical Architecture & Component Mapping

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           PRESENTATION LAYER                            │
├───────────────────┬─────────────────────────┬───────────────────────────┤
│ Dashboard Screen  │ Calendar & Event Flow   │ Setlist Builder & View    │
│ - Browse Library  │ - Month & Day Selector  │ - Select Upcoming Event   │
│ - Create Setlist  │ - Event Card & Roles    │ - Fast / Slow Categories  │
│ - Recent Carousel │ - Create Event Screen   │ - + Add Custom Category   │
│ - View All Modal  │ - Event Detail + Setlist│ - Linkable Setlist Detail │
└─────────┬─────────┴────────────┬────────────┴─────────────┬─────────────┘
          │                      │                          │
┌─────────▼──────────────────────▼──────────────────────────▼─────────────┐
│                              DOMAIN LAYER                               │
├─────────────────────────────────────────────────────────────────────────┤
│ Entities: UserProfile (Multi-role), Event, Setlist, SetlistCategory     │
│ Providers: eventListProvider, setlistListProvider, activeSetlistProvider│
└────────────────────────────────┬────────────────────────────────────────┘
                                 │
┌────────────────────────────────▼────────────────────────────────────────┐
│                        DATA & PERSISTENCE LAYER                         │
├────────────────────────────────────────┬────────────────────────────────┤
│ Isar Local Cache (Offline First)       │ Supabase Remote (PostgreSQL)   │
│ - EventCollection, SetlistCollection   │ - public.events, public.setlists│
│ - LocalEventDataSource                 │ - SupabaseEventDataSource      │
│ - LocalSetlistDataSource               │ - SupabaseSetlistDataSource    │
└────────────────────────────────────────┴────────────────────────────────┘
```

---

## 3. Step-by-Step Implementation Milestones

### Milestone 1: Supabase Database Migration
1. Execute SQL migration to create `public.events` table:
   ```sql
   CREATE TABLE IF NOT EXISTS public.events (
       id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
       title TEXT NOT NULL,
       event_date TIMESTAMPTZ NOT NULL,
       start_time TEXT NOT NULL,
       end_time TEXT NOT NULL,
       location TEXT NOT NULL,
       status TEXT NOT NULL DEFAULT 'Scheduled',
       assigned_members JSONB NOT NULL DEFAULT '{}'::jsonb,
       worship_leader_id UUID REFERENCES public.profiles(id),
       created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
       updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
   );
   ```
2. Create `public.setlists` table:
   ```sql
   CREATE TABLE IF NOT EXISTS public.setlists (
       id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
       event_id UUID REFERENCES public.events(id) ON DELETE SET NULL,
       event_title TEXT NOT NULL DEFAULT '',
       event_date TIMESTAMPTZ,
       title TEXT NOT NULL,
       status TEXT NOT NULL DEFAULT 'Ready',
       created_by TEXT NOT NULL DEFAULT '',
       cover_image_url TEXT,
       categories JSONB NOT NULL DEFAULT '[]'::jsonb,
       created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
       updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
   );
   ```
3. Enable Row Level Security (RLS) and create public/authenticated policies for `SELECT`, `INSERT`, `UPDATE`, and `DELETE` on both tables.

### Milestone 2: Domain Entities & Permissions
1. **`lib/features/profile/domain/entities/team_role.dart`**:
   - Ensure all 9 required roles exist:
     - `pastor` ('Pastor')
     - `musicDirector` ('Music Director')
     - `worshipLeader` ('Worship Leader')
     - `singer` ('Singer')
     - `drummer` ('Drummer')
     - `acousticGuitarist` ('Acoustic Guitarist')
     - `electricGuitarist` ('Electric Guitarist')
     - `bassist` ('Bassist')
     - `keyboardist` ('Keyboardist')
2. **`lib/features/profile/domain/entities/user_profile.dart`**:
   - Add permission getters:
     - `bool get canCreateEvents => isMusicDirector;`
     - `bool get canCreateSetlist => isMusicDirector || isWorshipLeader || isSinger;`
3. **`lib/features/setlists/domain/entities/setlist.dart`**:
   - Expand `Setlist` to support dynamic categories:
     ```dart
     class SetlistCategory {
       final String id;
       final String name; // e.g. "Fast Songs (Praise)", "Slow Songs (Worship)", "Offering"
       final String icon; // e.g. "⚡", "🕊️", "🎵"
       final List<Song> songs;
       final int? colorHex;
     }
     ```
   - Add fields: `id`, `eventId`, `eventTitle`, `eventDate`, `title`, `status`, `createdBy`, `coverImageUrl`, `categories`, `createdAt`, `updatedAt`.
4. **`lib/features/service_calendar/domain/entities/event.dart`**:
   - Add support for start time, end time, and dynamic team role assignments.

### Milestone 3: Data Layer & Repository Implementation
1. **`lib/features/setlists/data/datasources/supabase_setlist_data_source.dart`**:
   - Full CRUD operations interacting directly with Supabase `setlists` table.
2. **`lib/features/service_calendar/data/datasources/supabase_event_data_source.dart`**:
   - Full CRUD operations interacting directly with Supabase `events` table.
3. **`lib/features/setlists/data/repositories/setlist_repository_impl.dart`**:
   - Repository orchestrating Supabase remote queries and local caching.
4. **`lib/features/service_calendar/data/repositories/event_repository_impl.dart`**:
   - Repository for managing event creation, member assignment, and real-time updates.

### Milestone 4: Event Creation Screen (Music Director Only)
1. **`lib/features/service_calendar/presentation/create_event_screen.dart`**:
   - Beautiful, modern form matching `flutter_08.png`:
     - Event Title text field (e.g. "Sunday Morning Service")
     - Date Picker (with default to upcoming Sunday)
     - Time Pickers (Start Time e.g. "9:00 AM" & End Time e.g. "11:30 AM")
     - Location text field (e.g. "Main Sanctuary", "Chapel Room B")
     - Dynamic Team Assignment Picker: Multi-select profiles for each of the 9 roles.
     - "Save & Publish Event" button saving directly to Supabase & Isar.
2. **`lib/features/service_calendar/presentation/service_calendar_screen.dart`**:
   - Update `FloatingActionButton` to navigate to `/calendar/new` when user `canCreateEvents`.
   - Wire event list and day selector to real database stream.

### Milestone 5: Dynamic Setlist Builder Screen
1. **`lib/features/setlists/presentation/setlist_builder_screen.dart`**:
   - **Event Selector**: Dropdown to select which upcoming service this setlist belongs to.
   - **Default Sections**: Fast Songs (⚡ Praise) and Slow Songs (🕊️ Worship).
   - **"+ Add Custom Category" Button**: Dialog/modal allowing users to add custom categories (e.g., "Opening Hymn", "Offering Song", "Communion Song", "Special Number", "Closing Song") with custom emoji/icons.
   - **Song Picker Modal**: Filter and search songs from the Song Library, add YouTube reference links, and insert directly into the target category.
   - **Reorder & Remove**: Drag-and-drop or reorder chips within and across categories.
   - **Save Setlist**: Persists to Supabase and Isar, automatically attaching to the scheduled event.

### Milestone 6: Setlist Detail Page & Event Detail Integration
1. **`lib/features/setlists/presentation/pages/setlist_detail_page.dart`**:
   - Dedicated linkable page (`/setlists/:setlistId`) displaying:
     - Setlist title, associated event name, date, created by.
     - Section-by-section breakdown of all categories and songs.
     - Song cards with keys, BPM, time signature, quick link to Song Detail / ChordPro view, and YouTube player links.
2. **`lib/features/service_calendar/presentation/pages/event_detail_page.dart`**:
   - Automatically display the attached setlist directly in the Event Details view.
   - Show event title, date, time, location, team role assignments with confirmation badges, and the full interactive setlist.

### Milestone 7: Dashboard Screen Integration
1. **`lib/features/dashboard/presentation/dashboard_screen.dart`**:
   - **Browse Library Button**: `context.go('/songs')`.
   - **Create Setlist Button**:
     - Check `currentUser.canCreateSetlist`.
     - If authorized, navigate to `/setlists/new`.
     - If unauthorized, show friendly explanation snackbar/dialog.
   - **Recent Song Lists Carousel**:
     - Query live `recentSetlistsProvider` from Supabase/Isar.
     - Display horizontal scroll cards matching `flutter_07.png` (cover image, title, date, song count, status badge).
     - Clicking a card navigates to `/setlists/:setlistId`.
   - **"View All" Gallery View**:
     - Tapping "View All" opens a full-screen vertical gallery page (`/setlists`) showing all setlists in a responsive grid/list.
   - **Upcoming Services List**:
     - Query live `upcomingEventsProvider` from database.
     - Display date badge (e.g. `AUG 02`), title, location/time, status badge (`Confirmed`/`Scheduled`).
     - Tapping a service card navigates to `/calendar/:eventId`.

### Milestone 8: GoRouter Registration & Verification
1. **`lib/core/router/app_router.dart`**:
   - Register `/calendar/new` -> `CreateEventScreen` (protected with `isMusicDirector` check).
   - Register `/setlists/new` -> `SetlistBuilderScreen`.
   - Register `/setlists` -> `SetlistsGalleryScreen`.
   - Register `/setlists/:setlistId` -> `SetlistDetailPage`.
   - Register `/calendar/:eventId/setlist` -> `SetlistBuilderScreen`.
2. **Verification**:
   - `flutter analyze`
   - Test Supabase and Isar operations.

---

## 4. Verification & Acceptance Criteria

| Capability | Verification Procedure | Expected Result |
|---|---|---|
| **Browse Library Shortcut** | Tap "Browse Library" on Dashboard | Immediately navigates to `/songs` tab with song library |
| **Create Event (Director)** | Log in as Music Director, tap "+ Create Event" | Opens form, creates event with team roles, saves to Supabase & Isar |
| **Create Event (Non-Director)** | Log in as Singer/Musician | "+ Create Event" FAB is hidden |
| **Create Setlist (Roles)** | Log in as Worship Leader / Singer / Director, tap "Create Setlist" | Opens Setlist Builder with Event selector |
| **Dynamic Categories** | In Setlist Builder, tap "+ Add Category", type "Offering Song", add songs | New category is created, songs are added, and saved to database |
| **Recent Song Lists** | View Dashboard | Displays real setlists from database in horizontal carousel |
| **View All Setlists** | Tap "View All" on Recent Song Lists header | Opens full vertical scrollable gallery of all setlists |
| **Upcoming Services Sync** | Tap an upcoming service on Dashboard | Navigates to `/calendar/:eventId` displaying live event details & attached setlist |
| **No Mock Data** | Inspect network and database calls | 100% real Supabase & Isar queries; no hardcoded dummy lists |
