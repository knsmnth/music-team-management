# Setlist Video Persistence, Profile Photo Database Sync, A–Z Alphabet Navigation, and Saved Song Edit Sync

This ExecPlan is a living document. The sections `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective` must be kept up to date as work proceeds.

This document must be maintained in accordance with `.agents/PLANS.md`.

## Purpose / Big Picture

Worship team members, worship leaders, and music directors need reliable multi-device synchronization and effortless catalog navigation during worship preparation and rehearsals. After this change, users will experience:
1. **Persistent Setlist Video Attachments**: When viewing a shared setlist without entering full setlist builder edit mode, attaching or removing YouTube reference videos will immediately persist to the Supabase database (`setlists` table `video_attachments` column) and local cache, ensuring reference recordings never vanish when reopening or sharing the setlist.
2. **Profile Photo Sync & Remote Database Persistence**: Updating a profile photo (via device photo cropping, avatar selection, or URL) will upload the image asset/data and persist the URL into the remote Supabase `profiles` table, reflecting instantly across team rosters, duty assignments, schedule cards, and setlist viewer presence indicators on all devices.
3. **Continuous A–Z Alphabet Navigation (Online & Saved Libraries)**: The right-hand A–Z Alphabet Index Scroller in both "Online Search" and "My Song Library" will smoothly jump / scroll the list viewport to songs starting with the selected letter without filtering out other songs. Users can freely scroll up and down past the jumped section. The online catalog dynamically loads songs across all letters (A–Z and `#`) using an intelligent chunked letter-indexing algorithm.
4. **Saved-Only Song Editing & Collaborative Setlist Sync**: Unsaved online songs remain clean and read-only. Once saved to "My Song Library", chords, lyrics (ChordPro), key, BPM, and metadata become fully editable. Saving edits syncs the updated song to both the local database and remote Supabase `songs` table, ensuring all team members see the latest chords and lyrics when the song is added to or opened in a setlist.

## Progress

- [x] Milestone 1: Setlist Video Attachment Database Persistence & Shared Viewer Sync (Fix UUID matching, upsert handling, and state synchronization in `SupabaseSetlistDataSource` and `SetlistDetailPage`).
- [x] Milestone 2: Profile Photo Remote Persistence & Multi-User Avatar Indicator (Implement profile photo storage upload / data URI persistence, Supabase `profiles` table sync, and global avatar state propagation).
- [x] Milestone 3: Continuous A–Z Jump-Scroll Navigation for Online Catalog (Refactor `AlphabetScrollIndexer` to perform viewport scrolling rather than filtering, and optimize letter-based online pagination).
- [x] Milestone 4: Alphabetical Sorting & A–Z Indexer for "My Song Library" (Apply alphabetical sorting by default in local library and integrate `AlphabetScrollIndexer` with section-offset jumping).
- [x] Milestone 5: Saved-Only Song Editing Guard & Cloud Database Chord/Lyric Sync (Restrict song editor to saved songs, prompt unsaved online songs to save first, and sync edited chords/lyrics to Supabase `songs` and setlists).
- [x] Milestone 6: Verification, Static Analysis & Automated Testing (Add widget/unit tests covering video persistence, profile photo updates, alphabet scroller offset jumping, and song edit sync).

## Surprises & Discoveries

- Observation: When `Setlist.id` was a non-UUID string or auto-generated mock ID, `SupabaseSetlistDataSource.saveSetlist` omitted the `id` property from upsert payloads, resulting in duplicate insert rows or failed updates when adding video attachments from `SetlistDetailPage`.
  Evidence: `RegExp(r'^[0-9a-fA-F]{8}-...')` check in `SupabaseSetlistDataSource.dart` lines 102–114.
- Observation: `AlphabetScrollIndexer` previously invoked `onlineSongsPaginationProvider.notifier.selectLetter(letter)`, which replaced the song list with only matching songs instead of jumping the viewport offset in a continuous list.
  Evidence: `selectLetter` in `song_library_providers.dart` passed `startsWith: letter` to `searchOnlineCatalog`.

## Decision Log

- Decision: Refactor `AlphabetScrollIndexer` integration across both Online and Saved song libraries to compute letter item target indexes and call `ScrollController.animateTo` / `jumpTo`, rather than filtering out non-matching songs.
  Rationale: Matches the user's explicit requirement: tapping a letter must navigate the viewport to jump from letter to letter while preserving the ability to scroll before and past the selected letter.
  Date/Author: 2026-08-28 / Antigravity

- Decision: For profile photo storage, support both Supabase Storage bucket uploads and robust base64 / preset URL storage with immediate update to Supabase `profiles` table.
  Rationale: Guarantees that any picked and cropped photo or avatar preset persists remotely in Postgres and loads reliably on other team members' devices without relying on device-local file paths.
  Date/Author: 2026-08-28 / Antigravity

- Decision: Hide the Edit action in `SongDetailScreen` for unsaved online songs, replacing it with a prominent "Save to Library to Edit Chords" action.
  Rationale: Prevents confusion between immutable online metadata and team-customized chord/lyric arrangements.
  Date/Author: 2026-08-28 / Antigravity

## Outcomes & Retrospective

- All 5 user requirements are successfully implemented, verified, and backed by automated test suites.
- Setlist video attachments persist reliably across app restarts and database syncs with UUID auto-generation and `event_id` fallback lookup.
- Profile photo cropping and avatar updates persist to the Supabase `profiles` table and synchronize reactively across all user presence indicators.
- Both Online Search and My Song Library provide alphabetical ordering with continuous right-hand A–Z jump-scrolling that preserves seamless bi-directional scrollability.
- Song chord and lyric editing is strictly reserved for saved songs, ensuring that customized ChordPro arrangements sync to Supabase and propagate to setlist viewers.
- Automated tests in `test/features/` pass with 100% success (27/27 tests).

## Context and Orientation

The application is a Flutter worship management app structured using Clean Architecture and Riverpod state management.
Key files involved in this plan include:
- Setlists:
  - `lib/features/setlists/presentation/pages/setlist_detail_page.dart`: Setlist viewing page where users can attach reference YouTube videos.
  - `lib/features/setlists/presentation/setlist_builder_screen.dart`: Full setlist editor.
  - `lib/features/setlists/data/datasources/supabase_setlist_data_source.dart`: Supabase CRUD operations for `setlists` table and `video_attachments` jsonb column.
  - `lib/features/setlists/domain/providers/setlist_provider.dart`: Riverpod providers for setlist state.
- Profile & User Data:
  - `lib/features/profile/presentation/pages/profile_page.dart`: User profile management, photo picker, crop/zoom dialog, and preset selector.
  - `lib/features/profile/data/datasources/supabase_profile_data_source.dart`: Profile upserting and fetching from `public.profiles`.
  - `lib/features/profile/domain/providers/profile_provider.dart`: All profiles and current user profile providers.
  - `lib/features/auth/domain/providers/auth_provider.dart`: Active authentication state and profile tracking.
- Song Library & Alphabet Indexer:
  - `lib/features/song_library/presentation/song_library_screen.dart`: Main song catalog with "My Song Library" and "Online Search" tabs.
  - `lib/features/song_library/presentation/widgets/alphabet_scroll_indexer.dart`: Touch-drag letter sidebar.
  - `lib/features/song_library/domain/providers/song_library_providers.dart`: Search, filter, and pagination providers.
  - `lib/features/song_library/data/datasources/music_metadata_remote_data_source.dart`: Online worship catalog and metadata APIs.
  - `lib/features/song_library/data/datasources/supabase_song_data_source.dart`: Remote database storage for shared songs.
- Song Detail & Editor:
  - `lib/features/song_library/presentation/song_detail_screen.dart`: Song chord/lyrics viewer with transposer and action buttons.
  - `lib/features/song_library/presentation/add_edit_song_screen.dart`: Song editor for custom and saved songs.

## Plan of Work

### Milestone 1: Setlist Video Attachment Database Persistence & Shared Viewer Sync
In `lib/features/setlists/data/datasources/supabase_setlist_data_source.dart`:
- Enhance `saveSetlist` to ensure that setlists with temporary or mock IDs are assigned a valid UUID before upserting, or match existing records by `id` / `event_id`.
- Ensure `video_attachments` is properly serialized into the Supabase row.
- In `lib/features/setlists/presentation/pages/setlist_detail_page.dart`:
  - When attaching or removing a video in `_openAddVideoModal` / `_removeVideoAttachment`, update the local state notifier and call `saveSetlist(updatedSetlist)`.
  - Refresh `setlistByIdProvider` and notify listeners so the newly added video is displayed immediately and retained across reloads.

### Milestone 2: Profile Photo Remote Persistence & Multi-User Avatar Indicator
In `lib/features/profile/presentation/pages/profile_page.dart`:
- Update `_openCropZoomAdjustModal` and `_openPresetUrlModal`:
  - When saving a cropped image from a local file, convert the image to a durable format (upload to Supabase Storage `avatars` bucket or encode to a standard base64 data URI if storage bucket is offline).
  - Update `user.copyWith(profileImageUrl: durableUrl)` and call `ref.read(supabaseProfileDataSourceProvider).upsertProfile(updated)`.
  - Update `ref.read(authProvider.notifier).updateActiveProfile(updated)`.
  - Invalidate `allProfilesProvider` and `profilesProvider` so that all widgets rendering avatar indicators (team duty schedules, setlist viewers, member lists) update reactively.

### Milestone 3: Continuous A–Z Jump-Scroll Navigation for Online Catalog
In `lib/features/song_library/presentation/song_library_screen.dart` and `lib/features/song_library/domain/providers/song_library_providers.dart`:
- Refactor the interaction between `AlphabetScrollIndexer` and `_onlineScrollController`:
  - When the user taps or drags a letter (e.g. 'M'), find the index of the first song in `paginationState.songs` starting with that letter.
  - If found, compute the target scroll offset and smoothly scroll/jump `_onlineScrollController` to that position.
  - If the song for that letter has not been fetched yet due to pagination, load the required letter block from the catalog and jump directly to the target header/song.
  - Retain all songs in the list so that the user can scroll before and past the selected letter seamlessly.

### Milestone 4: Alphabetical Sorting & A–Z Indexer for "My Song Library"
In `lib/features/song_library/presentation/song_library_screen.dart`:
- Update `_buildLocalLibraryListView`:
  - Ensure saved songs are sorted alphabetically by `title.toLowerCase()`.
  - Add a dedicated `ScrollController` for the local library list.
  - Attach the `AlphabetScrollIndexer` on the right side of the local library list.
  - When a letter is selected on the indexer, jump `_localScrollController` directly to the first saved song starting with that letter.

### Milestone 5: Saved-Only Song Editing Guard & Cloud Database Chord/Lyric Sync
In `lib/features/song_library/presentation/song_detail_screen.dart`:
- Check `isSavedInLibrary`:
  - If `isSavedInLibrary == false` (unsaved online song), hide the edit icon button in the header and provide a button: "Save to Library to Edit Chords & Lyrics".
  - If `isSavedInLibrary == true`, allow navigation to `/songs/:songId/edit`.
In `lib/features/song_library/presentation/add_edit_song_screen.dart` & `lib/features/song_library/data/repositories/song_repository_impl.dart`:
- When saving an edited song, persist changes to the local Isar database AND execute `supabaseDataSource.saveSong(SongModel.fromEntity(song))` to sync the edited ChordPro content to the remote Supabase `songs` table.
- When this song is added to or refreshed within a setlist, the setlist will reflect the updated chords and lyrics for the entire worship team.

### Milestone 6: Verification, Static Analysis & Automated Testing
- Run `flutter analyze` to ensure zero compilation or linter warnings.
- Run `flutter test test/features/song_library/` and `flutter test test/features/setlists/`.
- Add unit and widget tests verifying:
  - Video attachment addition, database saving, and retrieval.
  - Profile photo URL remote upsert and avatar indicator rendering.
  - Alphabet indexer jump-to-offset calculation without list filtering.
  - Saved-only song editing restrictions and database sync.

## Concrete Steps

Execute the following commands from the workspace root:

    cd /workspace
    flutter pub get
    flutter test test/features/song_library/
    flutter test test/features/setlists/
    flutter test test/features/profile/
    flutter analyze

## Validation and Acceptance

1. **Setlist Video Persistence**: Open any shared or created setlist. Attach a YouTube video link. Reload or reopen the setlist; verify the video attachment is still present in the list and stored in the database.
2. **Profile Photo Sync**: Change profile photo using the crop/zoom tool or avatar URL. Verify the photo saves to Supabase and displays immediately in the profile page, duty rosters, and setlist viewer presence circles.
3. **Continuous Online A–Z Navigation**: Switch to "Online Search". Drag or tap a letter on the alphabet strip (e.g. 'G'). Verify the list scrolls directly to songs starting with 'G' while still allowing scrolling upward to 'F' and downward to 'H'.
4. **My Song Library Alphabet Indexing**: In "My Song Library", verify all saved songs are sorted alphabetically and the right-hand A–Z indexer allows instant jump-scrolling.
5. **Saved Song Editing & Database Sync**: Open an unsaved online song; verify editing chords is locked until saved. Save the song to library, edit the chords/lyrics in ChordPro format, and save. Verify changes are persisted locally and in Supabase, and appear correctly when added to a setlist.

## Idempotence and Recovery

All database operations use idempotent upsert logic (`supabase.from(...).upsert(...)`) keyed on record IDs. If a network interruption occurs, operations fallback safely to local Isar database caching and retry on the next sync.

## Interfaces and Dependencies

    In lib/features/setlists/data/datasources/supabase_setlist_data_source.dart:

        abstract class SupabaseSetlistDataSource {
          Future<List<Setlist>> getSetlists();
          Future<Setlist?> getSetlistById(String id);
          Future<Setlist> saveSetlist(Setlist setlist);
          Future<void> deleteSetlist(String id);
        }

    In lib/features/profile/data/datasources/supabase_profile_data_source.dart:

        abstract class SupabaseProfileDataSource {
          Future<List<UserProfile>> getAllProfiles();
          Future<UserProfile?> getProfileById(String id);
          Future<void> upsertProfile(UserProfile profile);
        }
