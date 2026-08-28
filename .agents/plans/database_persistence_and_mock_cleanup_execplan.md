# ExecPlan: Database Persistence Realignment & Hardcoded Mock Data Elimination

This Execution Plan details the removal of hardcoded mock profile lists, fixing event UUID serialization to ensure Supabase upserts overwrite database records properly, ensuring removed roster roles remain permanently deleted across app reloads, and wiring dynamic user profile queries to Supabase.

---

## Living Document Status

### Progress
- [x] (2026-08-26 16:17Z) Milestone 1: Comprehensive Mock Data & Persistence Audit — Audit all mock profile lists, hardcoded arrays, and event ID serialization rules.
- [x] Milestone 2: Real Supabase Profile DataSource & Provider — Implement `profileRepositoryProvider` / `allProfilesStreamProvider` querying Supabase `profiles` table.
- [x] Milestone 3: Dynamic Profile Picker Integration — Replace hardcoded `availableProfiles` arrays in `CreateEventScreen` and `EventDetailPage` with real Supabase profiles provider.
- [x] Milestone 4: Event Roster Persistence & Supabase UUID Alignment — Update `EventModel` JSON serialization so deleted roles stay deleted and Supabase `upsert` reliably updates database records without generating orphan seed records.
- [x] Milestone 5: Verification & Static Analysis — Run `flutter analyze` across all affected packages (`service_calendar`, `profile`, `auth`, `dashboard`) to verify zero static analysis errors.

### Surprises & Discoveries
- Omitting `map['id']` in `toSupabaseJson()` for string-based event IDs caused Supabase to execute an `INSERT` rather than an `UPSERT`, which left old seed rows intact and resurrected unassigned roles on app reload.
- Replacing inline hardcoded profile arrays with `allProfilesProvider` backed by `SupabaseProfileDataSource` allowed profile selection in Create Event and Edit Roster to seamlessly query Supabase `profiles` with offline fallback support.

### Decision Log
- **UUID Primary Key Enforcement**: Updating `EventModel.toSupabaseJson()` so every event uses valid UUIDs for primary key matching during Supabase `upsert`, preventing duplicate seed row creation on reload.
- **Supabase Profiles DataSource**: Replacing inline hardcoded profile lists in `CreateEventScreen` and `EventDetailPage` with live queries from the Supabase `profiles` table.
- **Roster Trimming & JSON Deserialization**: `EventModel.fromJson` will only deserialize roles present in the `assigned_members` JSON map. Deleting a role from the roster in the UI and saving will omit that role key from `assigned_members`, permanently deleting it from the database.

### Outcomes & Retrospective
- All 5 milestones completed cleanly with 0 static analysis errors.
- Unassigned roles no longer resurrect on app reload, and team profile selection is powered by the Supabase database.

---

## Context and Orientation

### Key Affected Files
1. **Supabase Data Sources**:
   - [`lib/features/service_calendar/data/datasources/supabase_event_data_source.dart`](file:///workspace/lib/features/service_calendar/data/datasources/supabase_event_data_source.dart)
   - [`lib/features/profile/data/datasources/supabase_profile_data_source.dart`](file:///workspace/lib/features/profile/data/datasources/supabase_profile_data_source.dart) *(New)*
2. **Data Models**:
   - [`lib/features/service_calendar/data/models/event_model.dart`](file:///workspace/lib/features/service_calendar/data/models/event_model.dart)
3. **Repository & Providers**:
   - [`lib/features/profile/domain/providers/profile_provider.dart`](file:///workspace/lib/features/profile/domain/providers/profile_provider.dart) *(New)*
   - [`lib/features/service_calendar/data/repositories/event_repository_impl.dart`](file:///workspace/lib/features/service_calendar/data/repositories/event_repository_impl.dart)
4. **Presentation Screens**:
   - [`lib/features/service_calendar/presentation/create_event_screen.dart`](file:///workspace/lib/features/service_calendar/presentation/create_event_screen.dart)
   - [`lib/features/service_calendar/presentation/pages/event_detail_page.dart`](file:///workspace/lib/features/service_calendar/presentation/pages/event_detail_page.dart)

---

## Detailed Plan of Work

### Milestone 1: Comprehensive Audit of Mock Data & Database Gaps
1. **Mock Data Identification**:
   - `CreateEventScreen`: `availableProfiles` hardcoded array (lines 191-248).
   - `EventDetailPage`: `availableProfiles` hardcoded array (lines 30-82).
   - `EventModel.toSupabaseJson()`: Omits non-UUID `id` keys, forcing Supabase to generate new UUIDs on insert instead of updating existing records.
2. **Database Gap Analysis**:
   - Need a dedicated `SupabaseProfileDataSource` to query `public.profiles`.
   - `events` table in Supabase requires UUID primary keys and `assigned_members` JSON map without resurrecting deleted keys.

### Milestone 2: Real Supabase Profile DataSource & Provider
1. Create `lib/features/profile/data/datasources/supabase_profile_data_source.dart`:
   - `Future<List<UserProfile>> getAllProfiles()` querying `supabase.from('profiles').select()`.
2. Create `lib/features/profile/domain/providers/profile_provider.dart`:
   - `allProfilesProvider` (FutureProvider/StreamProvider) to expose team profiles to UI components.

### Milestone 3: Dynamic Profile Picker Integration
1. Update `CreateEventScreen` ([`create_event_screen.dart`](file:///workspace/lib/features/service_calendar/presentation/create_event_screen.dart)):
   - Watch `allProfilesProvider` in `_openMemberPicker` instead of using inline hardcoded list.
2. Update `EventDetailPage` ([`event_detail_page.dart`](file:///workspace/lib/features/service_calendar/presentation/pages/event_detail_page.dart)):
   - Watch `allProfilesProvider` in `_openEditRosterModal` instead of using inline hardcoded list.

### Milestone 4: Event Roster Persistence & Supabase UUID Alignment
1. Update `EventModel` ([`event_model.dart`](file:///workspace/lib/features/service_calendar/data/models/event_model.dart)):
   - Always serialize `id` in `toSupabaseJson()`. Generate valid UUID if `id` is non-UUID format.
   - In `toSupabaseJson()`, serialize only explicitly defined role keys in `assignedMembers`.
2. Update `SupabaseEventDataSourceImpl` ([`supabase_event_data_source.dart`](file:///workspace/lib/features/service_calendar/data/datasources/supabase_event_data_source.dart)):
   - Ensure `saveEvent` upserts cleanly to Supabase and updates `_memoryCache`.
   - Ensure `deleteEvent` removes records from Supabase and cache.

### Milestone 5: Verification & Static Analysis
1. Run `flutter analyze lib/features/service_calendar lib/features/profile lib/features/auth lib/features/dashboard lib/core`.
2. Ensure 0 static analysis errors or warnings.
