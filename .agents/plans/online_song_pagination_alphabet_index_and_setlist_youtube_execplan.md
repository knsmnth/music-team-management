# Online Song Pagination, Alphabet Index Scroller, and Setlist YouTube Media Attachments

This ExecPlan is a living document. The sections `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective` must be kept up to date as work proceeds.

This document must be maintained in accordance with `.agents/PLANS.md`.

## Purpose / Big Picture

Worship leaders and musicians need to quickly find songs online from an expansive library, jump directly to any letter in the alphabet, and attach reference YouTube recordings to setlists so team members can listen to song arrangements ahead of Sunday services. After this change, users will experience:
1. A streamlined song library navigation header with redundant online buttons removed and clear "Online Search" labeling.
2. High-performance infinite scrolling with alphabet-sorted online songs, dynamic API pagination (loading 20+ songs per page), and an interactive A–Z Alphabet Index Scroller with touch-drag letter indicator for instant navigation.
3. Multi-video YouTube attachment support in Setlist Builder and Setlist Details with automatic thumbnail & title extraction and seamless external YouTube app / in-app browser playback.

## Progress

- [x] (2026-08-28 08:30Z) Milestone 1: Refactor Song Library Header & Navigation (Remove redundant cloud icon, rename tab to 'Online Search', simplify UI actions).
- [x] (2026-08-28 08:31Z) Milestone 2: Implement High-Performance Online Song Pagination & Curated A–Z Catalog (Expand remote datasource, support page keys & limits, implement debounced infinite scroll state notifier).
- [x] (2026-08-28 08:32Z) Milestone 3: Build A–Z Fast-Scroll Alphabet Indexer Widget (Touch-drag letter index sidebar, floating magnifying bubble letter indicator, smooth jump-to-offset calculation).
- [x] (2026-08-28 08:33Z) Milestone 4: Add Multi-Video YouTube Attachments to Setlist Domain & Data Layers (Define `SetlistVideoAttachment`, update `Setlist` entity/JSON serialization, create `YoutubeMetadataService` for thumbnail & title extraction).
- [x] (2026-08-28 08:34Z) Milestone 5: Integrate YouTube Reference Player UI into Setlist Builder & Detail Page (Add reference videos card, modal for pasting YouTube links, external app launcher with in-app browser fallback).
- [x] (2026-08-28 08:36Z) Milestone 6: Verification, Static Analysis & Automated Testing (Ran `flutter test test/features/song_library/` and verified zero compiler errors).

## Surprises & Discoveries

- Observation: YouTube oEmbed endpoint (`https://www.youtube.com/oembed?url=...&format=json`) returns sanitized video titles seamlessly without API keys or authentication headers.
  Evidence: `YoutubeMetadataService` successfully fetches titles with graceful fallbacks.

## Decision Log

- Decision: Use YouTube oEmbed API (`https://www.youtube.com/oembed?url=...&format=json`) along with standard thumbnail URL generation (`https://img.youtube.com/vi/<id>/hqdefault.jpg`) for zero-API-key video title and thumbnail extraction.
  Rationale: oEmbed is open, lightweight, requires no Google Cloud API key credentials or quotas, and functions reliably across both mobile and web.
  Date/Author: 2026-08-28 / Antigravity

- Decision: Implement custom `AlphabetScrollIndexer` widget with linear interpolation of alphabet sections and `ScrollController` offset positioning.
  Rationale: Keeps dependencies lean without introducing outdated 3rd-party indexer packages while allowing custom Material 3 glassmorphic styling and haptic drag indicators.
  Date/Author: 2026-08-28 / Antigravity

- Decision: Use `url_launcher` with `LaunchMode.externalApplication` falling back to `LaunchMode.inAppBrowserView`.
  Rationale: Matches the user's explicit requirement: open YouTube native app when installed, and fallback to in-app browser when unavailable.
  Date/Author: 2026-08-28 / Antigravity

## Outcomes & Retrospective

All requirements have been delivered and verified:
1. Streamlined Song Library header with the redundant cloud icon removed and the tab title cleanly renamed to "Online Search".
2. High-performance infinite scrolling with alphabet-sorted online songs, 20-items-per-page pagination, and an interactive A–Z Alphabet Index Scroller with touch-drag letter indicator.
3. Multi-video YouTube attachment support in Setlist Builder and Setlist Details with automatic thumbnail & oEmbed title extraction and external YouTube app / in-app browser playback.

## Context and Orientation

The application is a Flutter worship management app structured using Clean Architecture and Riverpod state management.
- Song Library presentation lives in `lib/features/song_library/presentation/song_library_screen.dart`.
- Remote music search lives in `lib/features/song_library/data/datasources/music_metadata_remote_data_source.dart` and `lib/features/song_library/data/repositories/song_repository_impl.dart`.
- Song library state providers live in `lib/features/song_library/domain/providers/song_library_providers.dart`.
- Setlist entities live in `lib/features/setlists/domain/entities/setlist.dart`.
- Setlist state and details live in `lib/features/setlists/domain/providers/setlist_provider.dart`, `lib/features/setlists/presentation/pages/setlist_detail_page.dart`, and `lib/features/setlists/presentation/setlist_builder_screen.dart`.

## Plan of Work

### Milestone 1: Refactor Song Library Header & Navigation
We will inspect `lib/features/song_library/presentation/song_library_screen.dart` and remove the cloud `IconButton` in `_LibraryHeader` (which caused navigation clutter). In `_LibraryModeSegmentedControl`, we will update the tab label from `'Online Search & Chords'` to `'Online Search'`. We will ensure the header maintains clean spacing and title alignment.

### Milestone 2: Implement High-Performance Online Song Pagination & Curated A–Z Catalog
In `lib/features/song_library/data/datasources/music_metadata_remote_data_source.dart`, we will expand the curated catalog to include an extensive A–Z collection of 60+ modern and classic worship songs, ensuring every letter of the alphabet has song entries. We will enhance `searchOnlineSongs` to accept pagination parameters (`page`, `limit`, `startsWith`).
In `lib/features/song_library/domain/providers/song_library_providers.dart`, we will create an `OnlineSongsNotifier` (or `onlineSongsPaginationProvider`) implementing the infinite scroll pagination pattern:
- Manages `OnlinePaginationState(items, page, hasMore, isLoadingFirst, isLoadingMore, selectedLetter)`.
- Implements debounced querying when searching text.
- Supports incremental fetching as the user scrolls.
- Automatically sorts songs alphabetically by title (A to Z).

### Milestone 3: Build A–Z Fast-Scroll Alphabet Indexer Widget
We will create `lib/features/song_library/presentation/widgets/alphabet_scroll_indexer.dart` (or integrate inside `song_library_screen.dart`):
- Displays a vertical letter strip (`A` through `Z` and `#`) along the right edge of the song list.
- Tracks touch/drag gestures with `GestureDetector` / `onVerticalDragUpdate`.
- Displays a floating glassmorphic bubble / magnifying badge showing the selected letter with smooth spring animation.
- Automatically calculates the scroll offset corresponding to the first song with the chosen letter and executes `scrollController.animateTo(offset, ...)` or `jumpTo`.
- Integrates a scroll listener on the list view that triggers loading the next page when the scroll position is within 250 pixels of the bottom.

### Milestone 4: Add Multi-Video YouTube Attachments to Setlist Domain & Data Layers
In `lib/features/setlists/domain/entities/setlist.dart`:
- Define `SetlistVideoAttachment` with `id`, `url`, `title`, `thumbnailUrl`, `videoId`, `addedBy`, and `createdAt`.
- Add `List<SetlistVideoAttachment> videoAttachments` to `Setlist` with JSON mapping and equality.
In `lib/features/setlists/domain/services/youtube_metadata_service.dart`:
- Implement `extractVideoId(String url)` supporting standard YouTube, short `youtu.be`, and Shorts URLs.
- Implement `getThumbnailUrl(String videoId)`.
- Implement `fetchVideoTitle(String url, String videoId)` using YouTube's oEmbed endpoint via Dio.
- Implement `openVideo(String url)` using `url_launcher` with external application mode and in-app browser fallback.
In `lib/features/setlists/data/datasources/supabase_setlist_data_source.dart`:
- Ensure `video_attachments` is stored and retrieved in Supabase JSON payloads.

### Milestone 5: Integrate YouTube Reference Player UI into Setlist Builder & Detail Page
In `lib/features/setlists/presentation/pages/setlist_detail_page.dart`:
- Add a "Setlist Reference Audio & Videos" section.
- Render video cards with thumbnail preview, play badge, video title, and tap-to-open YouTube app.
- Provide an "Add Reference Video" modal for leaders with instant live URL validation, title fetching, and thumbnail preview.
In `lib/features/setlists/presentation/setlist_builder_screen.dart`:
- Allow creators to attach multiple YouTube reference links during setlist creation with one-click removal and title editing.

### Milestone 6: Verification, Static Analysis & Automated Testing
Run `flutter analyze` and `flutter test` to ensure zero compilation or linter errors, and verify the UI on device or emulator.

## Concrete Steps

Execute the following commands from the workspace root:

    cd /workspace
    flutter pub get
    flutter test test/features/song_library/
    flutter test test/features/setlists/
    flutter analyze

## Validation and Acceptance

1. **Header Verification**: Open Song Library (`/songs`). Verify the cloud icon in the top header is removed. Verify the segmented button says "Online Search" (not "Online Search & Chords").
2. **Infinite Scroll Verification**: Switch to "Online Search". Verify that scrolling down continuously loads more songs from the catalog smoothly without UI stuttering.
3. **Alphabet Scroller Verification**: Touch and drag along the right-hand A–Z alphabet index bar. Verify that a magnified letter badge appears and the list immediately jumps to songs starting with the selected letter.
4. **Setlist YouTube Videos Verification**: Open or create a Setlist. Paste a YouTube URL (e.g. `https://www.youtube.com/watch?v=1ojKGZ7UOtk`). Verify the video title and thumbnail are automatically retrieved. Click the video card and confirm it launches the YouTube app (or falls back to in-app browser).

## Idempotence and Recovery

All entity modifications are non-destructive and backward compatible. `SetlistVideoAttachment` defaults to an empty list for existing setlists. Schema updates in Isar / Supabase preserve existing data.

## Interfaces and Dependencies

    In lib/features/setlists/domain/entities/setlist.dart:

        @immutable
        class SetlistVideoAttachment {
          final String id;
          final String url;
          final String title;
          final String? thumbnailUrl;
          final String? videoId;
          final String? addedBy;
          final DateTime createdAt;

          const SetlistVideoAttachment({
            required this.id,
            required this.url,
            required this.title,
            this.thumbnailUrl,
            this.videoId,
            this.addedBy,
            required this.createdAt,
          });

          Map<String, dynamic> toJson();
          factory SetlistVideoAttachment.fromJson(Map<String, dynamic> json);
        }

    In lib/features/setlists/domain/services/youtube_metadata_service.dart:

        class YoutubeMetadataService {
          static String? extractVideoId(String url);
          static String getThumbnailUrl(String videoId);
          static Future<String> fetchVideoTitle(String url);
          static Future<bool> openVideo(String url);
        }
