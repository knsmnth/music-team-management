#!/usr/bin/env python3
"""
Documentation Generator for Music Team Management (BANSAY)
Generates:
1. DOCUMENTATION.md (Full Markdown manual adhering to 'Documentation as Context' principles)
2. DOCUMENTATION.doc (Microsoft Word / Google Docs / LibreOffice rich styled format)
3. DOCUMENTATION.docx (Standard OpenXML .docx format)
"""

import os
import sys
import html
import zipfile
import xml.sax.saxutils

def get_markdown_content():
    return """# Music Team Management System (BANSAY)
## Complete Application User Manual, Element Reference & Iconography Catalog

> **Blueprint Standard:** Designed in accordance with the *Documentation as Context* architectural blueprint for human users, church music teams, and AI agents in the agentic era.
> **App Version:** 1.2.0  
> **Target Framework:** Flutter (iOS, Android, Web, Desktop)  
> **Backend & Database:** Supabase PostgreSQL + Realtime Streams  
> **State Management:** Riverpod 2.x  
> **Routing Engine:** GoRouter Declarative Routing  

---

## Table of Contents
- [1.0 System Architecture & Overview](#10-system-architecture--overview)
  - [1.1 Core Mission & Purpose](#11-core-mission--purpose)
  - [1.2 Technology Stack](#12-technology-stack)
  - [1.3 System Data Flow Architecture](#13-system-data-flow-architecture)
  - [1.4 Core Domain Entities](#14-core-domain-entities)
- [2.0 Role-Based Access Control (RBAC) & Permissions](#20-role-based-access-control-rbac--permissions)
  - [2.1 Detailed Role Definitions](#21-detailed-role-definitions)
  - [2.2 Comprehensive Permissions Matrix](#22-comprehensive-permissions-matrix)
  - [2.3 Unassigned Role State & Onboarding](#23-unassigned-role-state--onboarding)
- [3.0 Global Shell & Navigation Framework](#30-global-shell--navigation-framework)
  - [3.1 Persistent Bottom Navigation Bar](#31-persistent-bottom-navigation-bar)
  - [3.2 Tab Switching & Navigation Stack Reset](#32-tab-switching--navigation-stack-reset)
  - [3.3 Global Theme System & Color Palette](#33-global-theme-system--color-palette)
  - [3.4 Notification Center Modal & 29-Day Expiry](#34-notification-center-modal--29-day-expiry)
- [4.0 Authentication & Onboarding Module](#40-authentication--onboarding-module)
  - [4.1 Landing Screen (`/landing`)](#41-landing-screen-landing)
  - [4.2 Sign In Screen (`/login`)](#42-sign-in-screen-login)
  - [4.3 Create Account / Registration Screen (`/register`)](#43-create-account--registration-screen-register)
- [5.0 Dashboard Screen (`/dashboard`)](#50-dashboard-screen-dashboard)
  - [5.1 Brand Header & Live Notification Counter](#51-brand-header--live-notification-counter)
  - [5.2 Dynamic User Greeting Banner](#52-dynamic-user-greeting-banner)
  - [5.3 Unassigned Role Alert Banner](#53-unassigned-role-alert-banner)
  - [5.4 Quick Action Shortcuts](#54-quick-action-shortcuts)
  - [5.5 Recent Song Lists Carousel](#55-recent-song-lists-carousel)
  - [5.6 Upcoming Services List](#56-upcoming-services-list)
- [6.0 Song Library & ChordPro Engine (`/songs`)](#60-song-library--chordpro-engine-songs)
  - [6.1 Song Library Navigation & Header](#61-song-library-navigation--header)
  - [6.2 Live Search Bar & Clear Action](#62-live-search-bar--clear-action)
  - [6.3 Library Mode Switcher (Local vs Online)](#63-library-mode-switcher-local-vs-online)
  - [6.4 Genre & Category Filter Chips](#64-genre--category-filter-chips)
  - [6.5 Interactive A-Z Alphabet Scroll Indexer](#65-interactive-a-z-alphabet-scroll-indexer)
  - [6.6 Song Card Anatomy & Action Buttons](#66-song-card-anatomy--action-buttons)
  - [6.7 Song Details Screen (`/songs/:songId`)](#67-song-details-screen-songssongid)
  - [6.8 Key Transposition Engine](#68-key-transposition-engine)
  - [6.9 ChordPro Syntax & Interactive Viewer](#69-chordpro-syntax--interactive-viewer)
  - [6.10 Add / Edit Song Screen (`/songs/new` & `/songs/:songId/edit`)](#610-add--edit-song-screen-songsnew--songssongidedit)
  - [6.11 Docked Quick Chord Diatonic Toolbar](#611-docked-quick-chord-diatonic-toolbar)
- [7.0 Service Calendar & Scheduling Engine (`/calendar`)](#70-service-calendar--scheduling-engine-calendar)
  - [7.1 Service Calendar Layout & Header](#71-service-calendar-layout--header)
  - [7.2 Month & Year Jump Picker Modal](#72-month--year-jump-picker-modal)
  - [7.3 7-Column Interactive Month Calendar Grid](#73-7-column-interactive-month-calendar-grid)
  - [7.4 Hourly Timeline Day View](#74-hourly-timeline-day-view)
  - [7.5 Create Service Event Screen (`/calendar/new`)](#75-create-service-event-screen-calendarnew)
  - [7.6 Service Details Page (`/calendar/:eventId`)](#76-service-details-page-calendareventid)
  - [7.7 Music Director Roster Editor Modal](#77-music-director-roster-editor-modal)
  - [7.8 Member Availability Confirmation Actions](#78-member-availability-confirmation-actions)
  - [7.9 Complete Service & Schedule Archiving](#79-complete-service--schedule-archiving)
- [8.0 Setlist Management & Worship Leading (`/setlists`)](#80-setlist-management--worship-leading-setlists)
  - [8.1 Setlist Builder Screen (`/calendar/:eventId/setlist` & `/setlists/new`)](#81-setlist-builder-screen-calendareventidsetlist--setlistsnew)
  - [8.2 YouTube Video & Reference Audio Scraper](#82-youtube-video--reference-audio-scraper)
  - [8.3 Dynamic Categorization (Fast, Slow, Offering, Custom)](#83-dynamic-categorization-fast-slow-offering-custom)
  - [8.4 All Setlists Gallery Screen (`/setlists`)](#84-all-setlists-gallery-screen-setlists)
  - [8.5 Setlist Details Page (`/setlists/:setlistId`)](#85-setlist-details-page-setlistssetlistid)
  - [8.6 Team Views History Audit Log](#86-team-views-history-audit-log)
  - [8.7 Emcee Opening Song Selector](#87-emcee-opening-song-selector)
  - [8.8 Worship Leader 48-Hour Deadline Alert](#88-worship-leader-48-hour-deadline-alert)
- [9.0 Profile, Member Management & Settings (`/profile`)](#90-profile-member-management--settings-profile)
  - [9.1 Profile Header & Avatar Editor](#91-profile-header--avatar-editor)
  - [9.2 Interactive Crop & Zoom Avatar Modal](#92-interactive-crop--zoom-avatar-modal)
  - [9.3 Assigned Duty Badges](#93-assigned-duty-badges)
  - [9.4 Music Director Member Duty Assignment Panel](#94-music-director-member-duty-assignment-panel)
  - [9.5 Custom Team Role Creation & Management Panel](#95-custom-team-role-creation--management-panel)
  - [9.6 Account Settings & Password Management](#96-account-settings--password-management)
  - [9.7 App Status & Feedback Email Reporting](#97-app-status--feedback-email-reporting)
  - [9.8 Sign Out Action & Session Termination](#98-sign-out-action--session-termination)
- [10.0 Step-by-Step Practical Tutorials](#100-step-by-step-practical-tutorials)
  - [Tutorial 1: Registering an Account and Setting Up Your Profile](#tutorial-1-registering-an-account-and-setting-up-your-profile)
  - [Tutorial 2: Searching Songs, Transposing Keys, and Saving to Local Library](#tutorial-2-searching-songs-transposing-keys-and-saving-to-local-library)
  - [Tutorial 3: Creating and Formatting a Custom ChordPro Song Sheet](#tutorial-3-creating-and-formatting-a-custom-chordpro-song-sheet)
  - [Tutorial 4: Scheduling a Church Service and Building a Team Roster](#tutorial-4-scheduling-a-church-service-and-building-a-team-roster)
  - [Tutorial 5: Responding to Service Invitations (Available vs Unavailable)](#tutorial-5-responding-to-service-invitations-available-vs-unavailable)
  - [Tutorial 6: Building a Fast/Slow Worship Setlist with YouTube Links](#tutorial-6-building-a-fastslow-worship-setlist-with-youtube-links)
  - [Tutorial 7: Managing Custom Church Duties and Departmental Roles](#tutorial-7-managing-custom-church-duties-and-departmental-roles)
  - [Tutorial 8: Auditing Setlist Views and Reassigning Unavailable Members](#tutorial-8-auditing-setlist-views-and-reassigning-unavailable-members)
- [11.0 Iconography & Interactive UI Component Catalog](#110-iconography--interactive-ui-component-catalog)
- [12.0 Troubleshooting, FAQs & Developer Reference](#120-troubleshooting-faqs--developer-reference)

---

## 1.0 System Architecture & Overview

### 1.1 Core Mission & Purpose
**BANSAY (Music Team Management)** is an enterprise-grade mobile and desktop application specifically engineered for church worship ministries, music directors, worship leaders, band musicians, singers, emcees, and media technicians. 

The system resolves common church operational bottlenecks:
1. **Setlist Deadlines & Song Preparation:** Centralizing chord sheets, dynamic key transpositions, and reference audio/video recordings in one unified workspace.
2. **Roster Scheduling & Member Availability:** Providing a visual calendar where musicians can respond with one tap (`Available` / `Unavailable`), alerting directors if emergency replacements are needed.
3. **Song Library & ChordPro Formatting:** Supporting both local offline-cached song sheets and real-time online catalog searches with pinch-to-zoom lyrics and chord placement.

### 1.2 Technology Stack
| Layer | Technologies Used | Description |
| :--- | :--- | :--- |
| **Frontend Framework** | Flutter 3.x / Dart 3.x | Cross-platform native application for iOS, Android, Web, and Desktop. |
| **State Management** | Flutter Riverpod 2.x | Reactive dependency injection, asynchronous streams, and auto-disposing state providers. |
| **Navigation & Routing** | GoRouter 14.x | Declarative URL-based routing supporting `StatefulShellRoute.indexedStack` for bottom tab persistence. |
| **Backend & Realtime** | Supabase (PostgreSQL 15) | Relational database, user authentication (JWT), storage buckets, and realtime webhooks. |
| **Local Cache** | Isar Database / SharedPreferences | Offline song library caching and fast initial screen rendering. |
| **Design System** | Google Fonts (Plus Jakarta Sans) | Curated dark/light theme tokens, glassmorphism, and accessible color contrast. |

### 1.3 System Data Flow Architecture
```
+-------------------------------------------------------------------------------+
|                             FLUTTER CLIENT UI                                 |
|  [Dashboard]      [Song Library]      [Service Calendar]      [Profile Page]  |
+-------------------------------------------------------------------------------+
                                        |
                                        v
+-------------------------------------------------------------------------------+
|                       RIVERPOD REACTIVE PROVIDER LAYER                        |
|  authProvider   allSongsProvider   eventsStreamProvider   allSetlistsProvider |
+-------------------------------------------------------------------------------+
         |                              |                              |
         v                              v                              v
+------------------+          +-------------------+          +------------------+
| Supabase Auth    |          | Song Repositories |          | Event & Setlists |
| (JWT Sessions)   |          | (Remote + Cache)  |          | (PostgreSQL RLS) |
+------------------+          +-------------------+          +------------------+
                                        |
                                        v
+-------------------------------------------------------------------------------+
|                             SUPABASE BACKEND                                  |
|   `user_profiles`     `songs`     `events`     `setlists`     `notifications` |
+-------------------------------------------------------------------------------+
```

### 1.4 Core Domain Entities
1. **`UserProfile`:** Contains `id`, `name`, `email`, `roles` (`Set<TeamRole>`), `profileImageUrl`, and administrative flags (`isAdmin`, `isMusicDirector`, `isWorshipLeader`, `isEmcee`).
2. **`Song`:** Contains `id`, `title`, `artist`, `originalKey`, `genre`, `bpm`, `timeSignature`, `ccliNumber`, `content` (ChordPro formatted string), `thumbnailUrl`, and `isLocal`.
3. **`Event`:** Contains `id`, `title`, `dateTime`, `startTime`, `endTime`, `location`, `status`, `assignedMembers` (`Map<TeamRole, List<UserProfile>>`), `confirmedUserIds`, `declinedUserIds`, and `seenUserIds`.
4. **`Setlist`:** Contains `id`, `title`, `eventId`, `eventTitle`, `eventDate`, `categories` (`List<SetlistCategory>`), `videoAttachments` (`List<SetlistVideoAttachment>`), `viewers` (`List<SetlistViewer>`), and `status`.
5. **`NotificationItem`:** Contains `id`, `userId`, `title`, `message`, `type` (`eventInvite`, `setlistAction`), `eventId`, `isRead`, and `createdAt`.

---

## 2.0 Role-Based Access Control (RBAC) & Permissions

### 2.1 Detailed Role Definitions
The application uses a hybrid role-permission model where users can have multiple simultaneous duty positions:

- **Music Director (`music_director`):** Overall ministry leader. Has full administrative access to schedule services, create/edit rosters, reassign unavailable members, manage available team roles, and build setlists.
- **System Admin (`isAdmin: true`):** Platform administrator. Can manage system-wide settings, user roles, and database integrity.
- **Worship Leader (`worship_leader`):** Front-line service leader. Responsible for creating and updating service setlists, selecting fast and slow worship songs, and attaching reference YouTube recordings before the 48-hour deadline.
- **Emcee (`emcee`):** Master of Ceremonies / Service Host. Can select and attach an Emcee Opening Song to the setlist and view duty assignments.
- **Vocalists (`singer`, `back_up_singers`):** Lead and harmony singers. Can view setlists, transpose song keys, and mark availability.
- **Musicians & Band (`drummer`, `acoustic_guitarist`, `electric_guitarist`, `lead_guitarist`, `rhythm_guitarist`, `bassist`, `keyboardist`):** Band members who practice with attached chord sheets and YouTube recordings.
- **Tech & Media (`media_operator`):** Slide and projection operators who access song lyrics and service order.
- **Departmental Roles (`challenge_and_offering`, `offertory_presentation`, custom roles):** Special duty positions assigned to ministry groups (Youth, Men's, Women's, Young Adults).
- **General Member (`member`):** New registered users who have not yet been assigned a specific ministry duty.

### 2.2 Comprehensive Permissions Matrix

| Feature / Action | Music Director | System Admin | Worship Leader | Emcee | Band / Vocalist | General Member |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Browse & Search Songs** | Full Access | Full Access | Full Access | Full Access | Full Access | Full Access |
| **Transpose Chords & View ChordPro** | Full Access | Full Access | Full Access | Full Access | Full Access | Full Access |
| **Create Custom Song in Library** | Full Access | Full Access | Full Access | Full Access | Full Access | Full Access |
| **View Service Calendar** | Full Access | Full Access | Full Access | Full Access | Full Access | Full Access |
| **Create Service Event** | Granted | Granted | Restricted | Restricted | Restricted | Restricted |
| **Edit Team Roster & Reassign Roles** | Granted | Granted | Restricted | Restricted | Restricted | Restricted |
| **Mark Personal Availability** | Granted | Granted | Granted | Granted | Granted | N/A |
| **Create / Edit Service Setlists** | Granted | Granted | Granted | Restricted | Restricted | Restricted |
| **Attach Reference YouTube Videos** | Granted | Granted | Granted | Granted | Restricted | Restricted |
| **Pick Emcee Opening Song** | Granted | Granted | Granted | Granted | Restricted | Restricted |
| **Delete Setlist** | Granted | Granted | Creator Only | Restricted | Restricted | Restricted |
| **Assign Member Duties** | Granted | Granted | Restricted | Restricted | Restricted | Restricted |
| **Add / Delete Custom Team Roles** | Granted | Granted | Restricted | Restricted | Restricted | Restricted |
| **Complete & Archive Service** | Granted | Granted | Restricted | Restricted | Restricted | Restricted |

### 2.3 Unassigned Role State & Onboarding
When a new user registers an account, their account enters the **Unassigned Role State**.
1. They immediately have full access to search the **Song Library**, practice chords, and create personal custom songs.
2. A prominent yellow banner appears on the **Dashboard** and **Calendar** informing them:
   > *"Welcome! You have access to the Song Library. An Admin or Music Director will assign your team role soon to unlock calendar & setlists."*
3. Once a Music Director assigns one or more duties in the **Member Duties Panel**, the user's role badges update instantly across all screens.

---

## 3.0 Global Shell & Navigation Framework

### 3.1 Persistent Bottom Navigation Bar
The application utilizes GoRouter's `StatefulShellRoute.indexedStack` wrapped inside `MainScaffoldWithNavBar`. This ensures that scroll positions, search queries, and transpositions are preserved when switching between main tabs.

```
+-----------------------------------------------------------------------------------+
|                                 ACTIVE PAGE VIEW                                  |
|                                                                                   |
+-----------------------------------------------------------------------------------+
|  [ (o) Dashboard ]    [ ( ) Songs ]    [ ( ) Calendar ]    [ ( ) Profile ]        |
+-----------------------------------------------------------------------------------+
```

#### Navigation Destinations:
1. **Dashboard (`/dashboard`):**
   - Inactive Icon: `Icons.dashboard_outlined`
   - Active Icon: `Icons.dashboard` (Tinted with Primary Blue `#135BEC`)
   - Label: `Dashboard`
2. **Songs (`/songs`):**
   - Inactive Icon: `Icons.music_note_outlined`
   - Active Icon: `Icons.music_note` (Tinted with Primary Blue `#135BEC`)
   - Label: `Songs`
3. **Calendar (`/calendar`):**
   - Inactive Icon: `Icons.calendar_today_outlined`
   - Active Icon: `Icons.calendar_today` (Tinted with Primary Blue `#135BEC`)
   - Label: `Calendar`
4. **Profile (`/profile`):**
   - Inactive Icon: `Icons.person_outline`
   - Active Icon: `Icons.person` (Tinted with Primary Blue `#135BEC`)
   - Label: `Profile`

### 3.2 Tab Switching & Navigation Stack Reset
- **Single Tap on Different Tab:** Instantly switches the visible branch while preserving previous state.
- **Double Tap on Active Tab:** Triggers `initialLocation: true` on `goBranch()`, resetting the tab's navigation stack back to its root screen (e.g. popping any open sub-screens).

### 3.3 Global Theme System & Color Palette
The app supports seamless Light and Dark modes:

| Token Name | Light Mode Value | Dark Mode Value | Usage Context |
| :--- | :--- | :--- | :--- |
| **`primaryColor`** | `#135BEC` (Royal Blue) | `#135BEC` (Royal Blue) | Action buttons, active tabs, key badges, chord highlights. |
| **`backgroundColor`** | `#F8FAFC` (Slate 50) | `#0B1326` (Midnight Navy) | Root scaffold background canvas. |
| **`cardColor`** | `#FFFFFF` (Pure White) | `#1E293B` (Slate 800) | Surface cards, dialogs, bottom sheets, form cards. |
| **`textPrimary`** | `#0F172A` (Slate 900) | `#F8FAFC` (Slate 50) | Main headings, song titles, user full names. |
| **`textSecondary`** | `#64748B` (Slate 500) | `#94A3B8` (Slate 400) | Subtitles, artists, timestamps, metadata labels. |
| **`successColor`** | `#10B981` (Emerald) | `#10B981` (Emerald) | Confirmed service pills, available status, save snackbars. |
| **`warningColor`** | `#F59E0B` (Amber) | `#F59E0B` (Amber) | Scheduled service status, pending roles, BPM tags. |
| **`dangerColor`** | `#EF4444` (Rose Red) | `#EF4444` (Rose Red) | Unavailable members, delete actions, deadline warnings. |

### 3.4 Notification Center Modal & 29-Day Expiry
Triggered by tapping the **Notification Bell Icon** in the top brand header.

#### UI Elements & Actions:
- **Unread Counter Badge:** Displays the exact count of unread alerts (or `99+` if greater than 99).
- **Header Title:** `Notifications` with red `$unread new` badge.
- **Mark All as Read Button (`Icons.done_all_rounded`):** Updates all user notifications to `isRead: true`.
- **Clear All Button (`Icons.delete_sweep_outlined`):** Permanently removes all notifications for the active user.
- **Notification Item Card:**
  - *Setlist Alert Icon (`Icons.queue_music_rounded`):* Displayed in emerald green for setlist assignments.
  - *Service Event Icon (`Icons.event_available_rounded`):* Displayed in royal blue for calendar service invites.
  - *Title & Timestamp:* Formatted as `Just now`, `Xm ago`, `Xh ago`, `Yesterday`, or `MMM d`.
  - *Swipe-to-Dismiss:* Swiping right-to-left reveals a red background with `Icons.delete_outline_rounded` to delete.
  - *Tap Action:* Automatically marks notification as read, closes the bottom sheet, and navigates directly to the linked Service Event (`/calendar/:eventId`).
- **29-Day Expiry Footnote:** A bottom note stating: `"Notifications automatically expire after 29 days."`

---

## 4.0 Authentication & Onboarding Module

### 4.1 Landing Screen (`/landing`)
The initial public entry point when the user is unauthenticated.

```
+-------------------------------------------------------------+
|                          [BANSAY LOGO]                      |
|                     Music Team Management                   |
|  Streamlining Church Worship Services, Setlists & Rosters   |
|                                                             |
|  +-------------------------------------------------------+  |
|  | [Song Icon]  Song Library & Lyrics                    |  |
|  | Search chords, YouTube links & transposed song sheets |  |
|  +-------------------------------------------------------+  |
|  | [Cal Icon]   Service Scheduling                       |  |
|  | Track member availability & setlist deadlines         |  |
|  +-------------------------------------------------------+  |
|  | [Group Icon] Role Assignments                         |  |
|  | Assign Emcees, Vocalists, Band & Offertory            |  |
|  +-------------------------------------------------------+  |
|                                                             |
|  [================ Create New Account ================]    |
|  [----------- I already have an account (Sign In) -----]    |
+-------------------------------------------------------------+
```

#### Elements & Interactive Triggers:
1. **Hero App Logo:** Transparent brand logo asset (`AppAssets.logoTextNoBox`).
2. **App Headline & Subtitle:** Typography using `GoogleFonts.plusJakartaSans`.
3. **Feature Highlight Cards:**
   - *Song Library & Lyrics Card:* Blue icon badge (`Icons.my_library_music_rounded`).
   - *Service Scheduling Card:* Emerald green icon badge (`Icons.calendar_month_rounded`).
   - *Role Assignments Card:* Purple icon badge (`Icons.groups_rounded`).
4. **Primary Action Button ("Create New Account"):** Routes to `/register`.
5. **Secondary Action Button ("I already have an account (Sign In)"):** Routes to `/login`.

### 4.2 Sign In Screen (`/login`)
A centered glassmorphic login card with backdrop blur.

#### Elements & Validation Rules:
1. **App Title & Subtitle:** `"Worship Team Portal"` — `"Sign in to manage setlists, songs & schedules"`.
2. **Error Banner:** Appears conditionally when authentication fails with `Icons.error_outline_rounded` and descriptive error text.
3. **Email Address Field:**
   - Prefix Icon: `Icons.mail_outline_rounded`
   - Hint: `e.g. alex@church.org`
   - Validator: Must not be empty, must contain `@` and `.`.
4. **Password Field:**
   - Prefix Icon: `Icons.lock_outline_rounded`
   - Suffix Icon: Visibility toggle (`Icons.visibility_outlined` / `Icons.visibility_off_outlined`)
   - Validator: Must be at least 4 characters.
5. **Forgot Password Link:** Displays a floating SnackBar informing the user: `"Contact your Music Director or Admin to reset your password."`
6. **Sign In Button:** Triggers `ref.read(authProvider.notifier).login()`. Displays a `CircularProgressIndicator` while loading.
7. **Sign Up Redirect Link:** Tapping `"Sign Up"` routes to `/register`.

### 4.3 Create Account / Registration Screen (`/register`)
Screen designed for church members registering their account.

#### Elements & Validation Rules:
1. **Back Button (`Icons.arrow_back_rounded`):** Returns to previous screen.
2. **First Name & Last Name Split Row:**
   - Text capitalization set to `TextCapitalization.words`.
   - Prefix Icon: `Icons.person_outline`.
   - Validator: Required fields.
3. **Email Address Field:** Validated for church email format.
4. **Password & Confirm Password Fields:**
   - Secure text entry with independent visibility toggles.
   - Validator: Minimum 6 characters. Confirm password must strictly match password.
5. **Complete Registration Button:** Registers user in Supabase Auth, initializes profile record in `user_profiles`, and automatically navigates to `/dashboard`.

---

## 5.0 Dashboard Screen (`/dashboard`)
The central command hub of the application.

```
+-------------------------------------------------------------------------------+
| (o) BANSAY                                                      [Bell Badge]  |
| +---------------------------------------------------------------------------+ |
| | [Avatar] Good morning, Alex!                                              | |
| |          Alex Morgan  [ Director ]                                        | |
| +---------------------------------------------------------------------------+ |
| [!] Unassigned Role Notice (Displayed only if no duty assigned)             | |
|                                                                               |
| +-----------------------------+   +-----------------------------+             |
| | [++] Create Setlist         |   | [M] Browse Library          |             |
| |      Build song list        |   |     Explore songs           |             |
| +-----------------------------+   +-----------------------------+             |
|                                                                               |
| Recent Song Lists                                                  [View All] |
| [Card: Sunday Praise (5 Songs)]  [Card: Youth Night (4 Songs)]   --->         |
|                                                                               |
| Upcoming Services                                            [Full Calendar]  |
| [JAN 25]  Sunday Morning Worship • 9:00 AM                     [ Confirmed ]  |
| [FEB 01]  Midweek Prayer & Worship • 7:00 PM                   [ Scheduled ]  |
+-------------------------------------------------------------------------------+
```

### 5.1 Brand Header & Live Notification Counter
- **Brand Identity:** Left-aligned `BANSAY` logo with letter spacing.
- **Notification Bell Icon (`Icons.notifications_active_rounded` / `Icons.notifications_outlined`):** Displays real-time unread counter badge. Tapping opens the `NotificationCenterModal`.

### 5.2 Dynamic User Greeting Banner
- **Time-Aware Greeting:** Computed dynamically:
  - `04:00 - 11:59`: `"Good morning, [First Name]!"`
  - `12:00 - 16:59`: `"Good afternoon, [First Name]!"`
  - `17:00 - 03:59`: `"Good evening, [First Name]!"`
- **Synced User Avatar:** Uses `UserAvatarView` with cached network image fallback to user initials.
- **Role Badge:** Displays highest permission: `Admin` (Purple), `Director` (Blue), `Leader` (Green), or `Member` (Slate).

### 5.3 Unassigned Role Alert Banner
Rendered conditionally if `user.hasAssignedRole == false`. Warns the user that calendar and setlist tools are locked until an Admin assigns their duty.

### 5.4 Quick Action Shortcuts
1. **"Create Setlist":** Icon `Icons.playlist_add_rounded`. Checks permission; routes to `/setlists/new`.
2. **"Browse Library":** Icon `Icons.library_music_rounded`. Switches active bottom navigation tab to `/songs`.

### 5.5 Recent Song Lists Carousel
- **Horizontal Scrolling List:** Displays up to 10 recently updated church setlists.
- **Card Structure:** 16:9 ratio card with cover image overlay, status badge (`Ready` vs `Building`), setlist title, formatted event date, and total song count.
- **"View All" Button:** Routes to the `/setlists` gallery screen.

### 5.6 Upcoming Services List
- **Vertical Feed:** Real-time database stream of upcoming church services.
- **Service Card Anatomy:**
  - *Date Block:* Month abbreviation (`JAN`, `FEB`) stacked above 2-digit day number (`25`).
  - *Service Details:* Event title, Sanctuary/Location, Start Time.
  - *Confirmation Badge:* `Confirmed` (Emerald Green) or `Scheduled` (Amber).
  - *Tap Action:* Routes directly to Service Details (`/calendar/:eventId`).
- **"Full Calendar" Button:** Switches bottom navigation tab to `/calendar`.

---

## 6.0 Song Library & ChordPro Engine (`/songs`)

### 6.1 Song Library Navigation & Header
- **Screen Title:** `Song Library` with icon `Icons.library_music_rounded`.
- **Top Add Song Button (`Icons.add_circle_outline_rounded`):** Directly opens `/songs/new` to create a custom song sheet.

### 6.2 Live Search Bar & Clear Action
- **Interactive Search:** Instant debounced filtering against song title, artist, genre, or lyrics content.
- **Clear Button (`Icons.close_rounded`):** Appears when text is typed; clears query with one tap.

### 6.3 Library Mode Switcher (Local vs Online)
A custom animated segmented toggle control:
1. **"My Song Library" (Bookmark Icon):** Displays songs saved to the local church database and device cache.
2. **"Online Search" (Globe Icon):** Searches the cloud music database and online catalog with infinite scrolling pagination.

### 6.4 Genre & Category Filter Chips
Horizontal scrollable list: `All`, `Worship`, `Praise`, `Grace`, `Acoustic`, `Rock`, `Hymn`, `Gospel`, `Contemporary`.

### 6.5 Interactive A-Z Alphabet Scroll Indexer
Located on the right edge of the screen:
- Displays `A` through `Z` plus `#` for numbers/symbols.
- **Scrubbing / Tapping Action:** Smoothly scrolls the song list directly to songs starting with the selected letter.

### 6.6 Song Card Anatomy & Action Buttons
- **Thumbnail Image:** Cover artwork or music note placeholder.
- **Title & Artist:** Bold title with secondary artist text.
- **Genre & BPM Pills:** Small badges indicating style (e.g. `Worship`, `72 BPM`).
- **Key Badge:** High-contrast pill showing original key (e.g. `KEY: C`).
- **In-Library Indicator (`Icons.check_circle_rounded`):** Confirms song is saved locally. Includes trash icon (`Icons.delete_outline_rounded`) to remove.
- **Add Button (`Icons.add_rounded`):** For online songs; downloads and saves song sheet to church library.

### 6.7 Song Details Screen (`/songs/:songId`)
Fullscreen song sheet reader.

```
+-------------------------------------------------------------+
| [< Back]                     Song Details      [Edit] [Del] |
|                                                             |
| Way Maker                                                   |
| Sinach / Leeland                                            |
| [Key: C]  [Worship]  [68 BPM]  [4/4 Time]  [CCLI #7115744]  |
|                                                             |
| +---------------------------------------------------------+ |
| | Key Transposer                                          | |
| | Original: C | Shift: +2 semitones   [-] [ D ] [+] [Rst] | |
| +---------------------------------------------------------+ |
|                                                             |
| Lyrics & Chords (ChordPro)                  [+2 semitones]  |
| +---------------------------------------------------------+ |
| | [Verse 1]                                               | |
| |      D                     A                            | |
| | You are here, moving in our midst                       | |
| |             Bm                     G                    | |
| | I worship You,        I worship You                     | |
| +---------------------------------------------------------+ |
|                                                             |
| [================== In Your Song Library =================] |
+-------------------------------------------------------------+
```

### 6.8 Key Transposition Engine
The reactive transposition engine uses the mathematical chromatic circle:
`C -> C# -> D -> Eb -> E -> F -> F# -> G -> Ab -> A -> Bb -> B`

- **Minus Button (`Icons.remove_rounded`):** Decrements pitch by 1 semitone (-1).
- **Plus Button (`Icons.add_rounded`):** Increments pitch by 1 semitone (+1).
- **Reset Button (`Icons.refresh_rounded`):** Reverts transposition back to 0 (Original Key).
- **Intelligent Chord Preservation:** Properly transposes slash chords (e.g. `G/B` -> `A/C#`), suspended chords (`Csus4`), minor 7ths (`Am7`), and flat/sharp variations.

### 6.9 ChordPro Syntax & Interactive Viewer
The app renders standard ChordPro notation where bracketed chords `[C]` are placed directly inline with text:
```
[Verse 1]
[C]Your love is amazing, [G]steady and strong
[Am]Holding my life when the [F]journey is long
```
The custom `ChordProView` parser splits lines, renders chord names in bold blue font precisely aligned above the lyric syllables, and highlights section headers `[Verse]`, `[Chorus]`, `[Bridge]`.

### 6.10 Add / Edit Song Screen (`/songs/new` & `/songs/:songId/edit`)
- **Dual Tab Architecture:**
  - *Tab 1 ("Edit ChordPro"):* Form fields for Title, Artist, Key, Genre, BPM, Time Signature, CCLI #, and ChordPro code editor.
  - *Tab 2 ("Live Preview"):* Real-time preview showing how chords and lyrics will render with transposition testing.
- **Font Size Zoom Toolbar (`A-`, `14pt`, `A+`):** Adjusts editor font size from `11pt` to `32pt`.
- **Two-Finger Pinch-to-Zoom Gesture:** Smoothly scales font size using `GestureDetector.onScaleUpdate`.

### 6.11 Docked Quick Chord Diatonic Toolbar
Docked directly above the software keyboard:
- Dynamically computes the **7 diatonic chords** for the selected musical key (e.g. For Key of `G`: `[G]`, `[Am]`, `[Bm]`, `[C]`, `[D]`, `[Em]`, `[F#dim]`).
- Includes quick section tag chips: `[Verse]`, `[Chorus]`, `[Bridge]`, `[Intro]`, `[Outro]`, `[Tag]`.
- Tapping any chip inserts the token at the exact cursor position.

---

## 7.0 Service Calendar & Scheduling Engine (`/calendar`)

### 7.1 Service Calendar Layout & Header
- **Month Selector Bar:** Displays currently selected month and year (e.g. `January 2026`).
- **Left / Right Month Chevrons (`Icons.chevron_left_rounded`, `Icons.chevron_right_rounded`):** Steps backward or forward one month.
- **"Today" Action Button:** Instantly jumps to the current day and month.
- **Month-Year Dropdown Title:** Tapping opens the quick jump modal.

### 7.2 Month & Year Jump Picker Modal
- **Year Stepper:** Chevron buttons to switch year.
- **12-Month Grid (4x3):** Tap any month (`Jan` - `Dec`) to instantly jump the calendar.

### 7.3 7-Column Interactive Month Calendar Grid
- **Weekday Labels:** `MON`, `TUE`, `WED`, `THU`, `FRI`, `SAT`, `SUN`.
- **Cell States:**
  - *Normal Day:* Clean number cell.
  - *Today Cell:* Blue border and subtle background tint.
  - *Selected Cell:* Solid royal blue fill with white text and elevation shadow.
  - *Event Dots:* Emerald green dot for confirmed services; amber dot for scheduled services.
- **Swipe Gestures:** Swiping left advances to the next month; swiping right returns to the previous month.

### 7.4 Hourly Timeline Day View
Displays the schedule for the currently selected date:
- **Date Header Banner:** Formatted date string with total service count badge.
- **Hourly Service Card:**
  - *Status Pill:* `CONFIRMED SERVICE` (Green) or `SCHEDULED SERVICE` (Amber).
  - *Time & Duration Badge:* e.g. `9:00 AM - 11:30 AM` • `2h 30m`.
  - *Event Title & Sanctuary Location.*
  - *Role Fulfillment Counter:* e.g. `6/8 Roles Filled` with group icon.
  - *View Details Arrow Button:* Navigates to `/calendar/:eventId`.
  - *Complete Service Button:* Allows quick service completion.
- **Empty State:** Illustrated prompt with `+ Schedule Service` button.

### 7.5 Create Service Event Screen (`/calendar/new`)
Restricted to **Music Directors** and **Admins**.

#### Form Inputs & Workflow:
1. **Event Title Field:** e.g. `Sunday Morning Worship Service`.
2. **Service Date Card:** Opens interactive DatePicker.
3. **Start Time & End Time Pickers:** Opens native TimePicker dialogs.
4. **Location / Sanctuary Field:** e.g. `Main Sanctuary`, `Chapel B`.
5. **Team Role Assignment Section:**
   - *"+ Add Role" Button:* Opens modal to add any duty position to the roster.
   - *Member Selector Modal:* Shows all church profiles with avatar, assigned roles, and search.
   - *Delete Role Icon (`Icons.remove_circle_outline_rounded`):* Removes position from roster.
6. **Publish Button:** Saves event to Supabase, dispatches realtime notification invites to assigned members, and focuses the calendar on the newly scheduled date.

### 7.6 Service Details Page (`/calendar/:eventId`)
The central coordination page for a scheduled worship service.

```
+-------------------------------------------------------------+
| [< Back]                Service Details      [Complete Svc] |
|                                                             |
| +---------------------------------------------------------+ |
| | [CONFIRMED]                               9:00 AM-11:30 | |
| | Sunday Morning Worship Service                          | |
| | [Cal] Sunday, January 25, 2026                          | |
| | [Pin] Main Sanctuary                                    | |
| +---------------------------------------------------------+ |
|                                                             |
| Service Setlist                                [Edit Svc]   |
| +---------------------------------------------------------+ |
| | [YT] Reference Videos (2 Videos Attached)               | |
| |      • Way Maker - Live Acoustic (Sinach)               | |
| |      • Goodness of God - Bethel Music                   | |
| +---------------------------------------------------------+ |
| | ⚡ Fast Songs (2 Songs)                                  | |
| |    1. This Is Amazing Grace (Key of G)                  | |
| |    2. Alive (Key of E)                                  | |
| | 🕊️ Slow Worship (2 Songs)                               | |
| |    1. Goodness of God (Key of Ab)                       | |
| |    2. Way Maker (Key of C)                              | |
| +---------------------------------------------------------+ |
| [ Open Full Interactive Setlist & Chords ]                  |
|                                                             |
| Team Role Assignments                        [Edit Roster]  |
| +---------------------------------------------------------+ |
| | [Avatar] Worship Leader: Sarah Smith        [Confirmed] | |
| | [Avatar] Drummer: Mark Johnson              [Confirmed] | |
| | [Avatar] Bassist: David Lee               [Unavailable] | |
| |          Your Availability: [Available] [Unavailable]   | |
| +---------------------------------------------------------+ |
+-------------------------------------------------------------+
```

### 7.7 Music Director Roster Editor Modal
Accessible via `"Edit Roster"` on the Service Details screen:
- **Drag-and-Drop Reordering (`Icons.drag_handle_rounded`):** Reorder duties by dragging handles up or down.
- **Unavailable Member Alert:** Highlights roster entries in red/amber if a member marked unavailable, prompting the director to reassign.
- **"+ Add Duty Position to Roster" Button:** Adds unassigned church positions.
- **Reassign Dialog:** Selects replacement team member.
- **"Save Roster Changes" Button:** Commits changes and updates live schedule.

### 7.8 Member Availability Confirmation Actions
Assigned members see interactive response buttons directly on their duty card:
1. **"Available" Button (`Icons.check_circle_rounded`):** Turns solid green. Marks duty as `Confirmed`.
2. **"Unavailable" Button (`Icons.cancel_rounded`):** Turns solid red. Marks duty as `Unavailable` and triggers warning banners for the Music Director.

### 7.9 Complete Service & Schedule Archiving
- **"Complete Service" Button (`Icons.check_circle_outline_rounded`):** Located in the app bar and timeline card.
- **Confirmation Dialog:** Confirms service completion. Removes the event from active schedule and archives the roster.

---

## 8.0 Setlist Management & Worship Leading (`/setlists`)

### 8.1 Setlist Builder Screen (`/calendar/:eventId/setlist` & `/setlists/new`)
A dynamic drag-and-drop setlist creation workspace.

#### Core Features:
1. **Setlist Title Field:** Automatically synchronizes with associated calendar service title (e.g. `Sunday Morning Worship Service Song List`).
2. **Associated Service Dropdown:** Links setlist to scheduled calendar service.
3. **Reference Audio & YouTube Videos Section:**
   - *"+ Add Link" Button:* Opens YouTube metadata scraper.
   - *Video Card:* Displays YouTube thumbnail, title, uploader, and remove button.
4. **Dynamic Song Categories:**
   - *"+ Add Category" Button:* Creates customized service sections (e.g. `Fast Songs`, `Slow Worship`, `Offertory Song`, `Response Hymn`) with custom emoji icons (`⚡`, `🕊️`, `📖`, `✨`, `🎸`, `🎹`, `🥁`, `🙌`, `🎵`).
   - *Reorder Categories:* Drag categories up or down to adjust service liturgy order.
   - *Add Song to Category Button:* Opens library search modal to insert songs.
   - *Reorder Songs:* Drag songs within a category to change song sequence.
   - *Remove Song / Delete Category Buttons.*
5. **Top "Save Setlist" Button:** Persists setlist to Supabase and updates Calendar, Event Details, Dashboard, and Setlist Gallery.

### 8.2 YouTube Video & Reference Audio Scraper
Powered by `YoutubeMetadataService`:
- Automatically parses video IDs from standard URLs (`youtube.com/watch?v=...`) and shortened URLs (`youtu.be/...`).
- Fetches official video title and high-resolution thumbnail preview (`img.youtube.com/vi/<id>/hqdefault.jpg`).
- Clicking any attached video launches native playback in YouTube or the device web browser.

### 8.3 Dynamic Categorization (Fast, Slow, Offering, Custom)
Allows worship leaders to structure services according to church traditions:
- **Fast Praise Songs (`⚡`):** High-tempo opening praise.
- **Slow Worship Songs (`🕊️`):** Intimate prayer and worship songs.
- **Offertory Presentation (`📖`):** Departmental offertory special numbers.
- **Custom Categories:** Opening Hymn, Communion Song, Benediction.

### 8.4 All Setlists Gallery Screen (`/setlists`)
- **Fullscreen Gallery:** List of all current and past church setlists.
- **Rich Cover Cards:** 16:9 ratio cards with background imagery, status pill, song count, category count, and delete button (restricted to creator or Music Director/Admin).

### 8.5 Setlist Details Page (`/setlists/:setlistId`)
Dedicated rehearsal view for band members and singers:
- **Header Banner:** Cover image, title, event date, song count.
- **"Team Views History" Button:** Opens audit sheet showing who opened the setlist.
- **Reference Video List:** Instant YouTube playback links.
- **Categorized Song List:** Numbered songs with key badges; tapping any song opens its full transposed chord sheet.
- **Emcee Opening Song Display:** Dedicated section for the Emcee's opening song.

### 8.6 Team Views History Audit Log
Tracks accountability across the worship ministry:
- Automatically logs user ID, full name, ministry duty, profile avatar, and timestamp when a setlist is opened.
- Worship Leaders and Music Directors can open the **Team Views History Modal** to verify which musicians have reviewed the songs prior to rehearsal.

### 8.7 Emcee Opening Song Selector
Allows Emcees to select a distinct opening song from the library, separate from the main worship setlist.

### 8.8 Worship Leader 48-Hour Deadline Alert
A red warning alert box displayed to Worship Leaders reminding them to finalize all song selections at least 48 hours prior to service time.

---

## 9.0 Profile, Member Management & Settings (`/profile`)

### 9.1 Profile Header & Avatar Editor
- **Large Avatar (`UserAvatarView`):** 104px diameter avatar with fallback initials.
- **Camera Badge Button (`Icons.camera_alt_rounded`):** Opens photo update modal.
- **Full Name & Email Display.**

### 9.2 Interactive Crop & Zoom Avatar Modal
1. **Device Gallery Picker (`ImageSource.gallery`):** Selects photo from device storage.
2. **Crop & Zoom Adjustment Dialog:**
   - Circular preview mask with blue accent border.
   - Two-finger pinch-to-zoom and pan gesture support.
   - Interactive zoom slider (`1.0x` to `3.5x`).
   - Base64 data encoding for instant profile synchronization across all devices.
3. **Preset Church Avatar Selector:** One-tap selection from church avatar presets.

### 9.3 Assigned Duty Badges
Displays high-contrast chips for all assigned ministry duties:
- `System Admin` (Purple)
- `Music Director` (Blue)
- `Worship Leader` (Emerald Green)
- `Singer`, `Drummer`, `Bassist`, `Guitarist`, `Keyboardist`, `Emcee`, `Media Operator` (Primary Blue)
- `Pending Duty Assignment` (Amber warning for new members)

### 9.4 Music Director Member Duty Assignment Panel
Restricted to **Music Directors** and **Admins**:
- **Alphabetical Directory:** Lists all registered church members sorted alphabetically by name.
- **"Edit Duties" Action:** Opens multi-select checkbox list of all available church roles.
- **Departmental Labels:** Displays departmental tags for offertory positions.
- **Instant Synchronization:** Saving immediately updates member permissions and roster eligibility.

### 9.5 Custom Team Role Creation & Management Panel
- **"Manage Available Team Roles" Modal:**
  - Lists all system standard roles and custom roles.
  - *"+ Add New Role to Roster" Button:* Allows creating any custom church duty (e.g. `Violinist`, `Percussionist`, `Sound Engineer`, `Usher`, `Lighting Tech`).
  - *Delete Role Button (`Icons.delete_outline_rounded`):* Removes obsolete roles.
  - *"Restore Default Roles" Button:* Restores factory system roles.

### 9.6 Account Settings & Password Management
- **Account Information Dialog:** Allows users to update their display name and view email.
- **Change Password Dialog:** Validates current password, new password, and confirmation password.

### 9.7 App Status & Feedback Email Reporting
- **Feedback Dialog:** Allows users to select category (`Bug Report`, `Feature Request`, `Setlist Issue`, `General Feedback`), enter comments, and dispatch an email report directly to `laragakeanasamantha@gmail.com` via `url_launcher`.

### 9.8 Sign Out Action & Session Termination
- **Red Outlined Button ("Log Out"):** Icon `Icons.logout_rounded`. Terminates Supabase session, clears cache, and redirects to `/landing`.

---

## 10.0 Step-by-Step Practical Tutorials

### Tutorial 1: Registering an Account and Setting Up Your Profile
1. Open the app and tap **"Create New Account"** on the landing screen.
2. Enter your **First Name**, **Last Name**, **Email Address**, and **Password** (minimum 6 characters).
3. Tap **"Complete Registration"**. You will be automatically redirected to your **Dashboard**.
4. Tap the **Profile** tab on the bottom navigation bar.
5. Tap the **Camera Icon** on your profile picture, select a photo from your gallery, pinch and adjust the zoom slider to center your face in the circle mask, and tap **"Crop & Save Photo"**.
6. Inform your church Music Director to assign your worship duties.

---

### Tutorial 2: Searching Songs, Transposing Keys, and Saving to Local Library
1. Tap the **Songs** tab on the bottom navigation bar.
2. Tap the segmented control toggle to switch from *"My Song Library"* to **"Online Search"**.
3. In the search bar, type the song title (e.g. `Goodness of God`) or artist name.
4. Tap the song card to open the **Song Details** view.
5. In the **Key Transposer** bar, tap `+` or `-` to shift the song to your preferred singing key (e.g. shift from `Key of G` up to `Key of A`). Notice how all chords in the lyrics below shift dynamically!
6. Tap **"Add to Song Library"** at the bottom of the screen. The song and your transposed key preference are now saved to your offline library.

---

### Tutorial 3: Creating and Formatting a Custom ChordPro Song Sheet
1. Navigate to the **Songs** tab and tap the **`+` Floating Action Button** (or the `+` icon in the top header).
2. Enter the **Song Title** (e.g. `Walay Rason`) and **Artist** (e.g. `Victory Band`).
3. Select the **Original Key** (e.g. `C`), **Genre** (e.g. `Praise`), **BPM** (e.g. `128`), and **Time Signature** (e.g. `4/4`).
4. In the **ChordPro Code Editor**, type your lyrics. When you need to insert a chord above a word, tap the diatonic chord chip (e.g. `[C]`, `[G]`, `[Am]`, `[F]`) on the docked toolbar above your keyboard.
5. Use two fingers to pinch and zoom the editor font size to your comfort level.
6. Tap the **"Live Preview"** tab at the top to verify that the chords align properly above the lyrics.
7. Tap **"Save"** in the top right corner.

---

### Tutorial 4: Scheduling a Church Service and Building a Team Roster
*(Music Director & Admin Tutorial)*
1. Tap the **Calendar** tab on the bottom navigation bar.
2. Tap the **`+ Create Event`** button.
3. Enter the **Event Title** (e.g. `Sunday Morning Worship Service`).
4. Tap **Service Date** and pick the upcoming Sunday.
5. Set the **Start Time** (e.g. `9:00 AM`) and **End Time** (e.g. `11:30 AM`).
6. Enter the **Location** (e.g. `Main Sanctuary`).
7. Under *Team Role Assignments*, tap **"+ Add Role"** to add required positions (Worship Leader, Singer, Drummer, Bassist, Keyboardist, Media Operator).
8. Tap each duty to open the member directory and select the assigned team members.
9. Tap **"Publish"** in the top right corner. The service is published to the calendar, and invitation alerts are dispatched to all assigned members.

---

### Tutorial 5: Responding to Service Invitations (Available vs Unavailable)
1. When assigned to a service, open the app and tap the **Notification Bell** or open the **Calendar** tab.
2. Select the service card to open **Service Details**.
3. Under *Team Role Assignments*, locate your name and duty card.
4. If you can serve, tap the green **"Available"** button. Your status turns green as `Confirmed`.
5. If you have a conflict, tap the red **"Unavailable"** button. Your status turns red as `Unavailable`, immediately alerting the Music Director to reassign your position.

---

### Tutorial 6: Building a Fast/Slow Worship Setlist with YouTube Links
*(Worship Leader Tutorial)*
1. Open the scheduled service from the **Dashboard** or **Calendar** and tap **"Create Setlist"** (or open **Quick Actions > Create Setlist**).
2. The setlist title will automatically synchronize with the service name.
3. Under *Reference Audio / YouTube Videos*, tap **"+ Add Link"**, paste a YouTube rehearsal URL, and tap **"Attach Video"**.
4. In the *Song Categories* section, tap **"+ Add Song"** under `⚡ Fast Songs` to search your library and add upbeat opening praise songs.
5. Tap **"+ Add Song"** under `🕊️ Slow Worship` to add prayer and worship songs.
6. If you need an offering category, tap **"+ Add Category"**, type `Offering Song`, pick the `📖` emoji, and add the offertory song.
7. Drag songs up or down to reorder the service sequence.
8. Tap **"Save Setlist"** in the top right corner.

---

### Tutorial 7: Managing Custom Church Duties and Departmental Roles
*(Music Director Tutorial)*
1. Open the **Profile** tab on the bottom navigation bar.
2. Under *Music Director Controls*, tap **"Manage Available Team Roles"**.
3. Tap **"Add New Role to Roster"**, enter the custom position name (e.g. `Acoustic Violinist` or `Youth Choir Director`), and tap **"Add Role"**.
4. To assign members to this new role, return to the profile page and tap **"Assign Team Member Duties"**.
5. Find the member's name in the alphabetical list, tap **"Edit Duties"**, check the new role checkbox, and tap **"Save Duties"**.

---

### Tutorial 8: Auditing Setlist Views and Reassigning Unavailable Members
1. Open any finalized setlist from the **Dashboard** or **Gallery**.
2. Tap the **"Team Views History"** button. Review the list to confirm which musicians and singers have opened and practiced the chord charts.
3. If an assigned musician marked themselves `Unavailable`, open the service in the **Calendar**, tap **"Edit Roster"**, tap **"Reassign Now"** on the highlighted red card, select an available replacement musician, and tap **"Save Roster Changes"**.

---

## 11.0 Iconography & Interactive UI Component Catalog

| Icon Glyph | Material Icon Identifier | Screen / Location | Touch Trigger / Action |
| :---: | :--- | :--- | :--- |
| 🔔 | `Icons.notifications_active_rounded` | Dashboard Brand Header | Opens `NotificationCenterModal` with live badge counter. |
| 📋 | `Icons.playlist_add_rounded` | Dashboard Quick Actions | Navigates to Setlist Builder (`/setlists/new`). |
| 🎵 | `Icons.my_library_music_rounded` | Landing & Navigation Bar | Opens Song Library tab (`/songs`). |
| 📅 | `Icons.calendar_month_rounded` | Calendar Header & Pickers | Opens Date Picker / Month Selector. |
| 👥 | `Icons.groups_rounded` | Service Cards & Roster | Displays assigned team count & role breakdown. |
| 🔍 | `Icons.search_rounded` | Song Library Search Bar | Activates instant song query filtering. |
| ❌ | `Icons.close_rounded` | Search Bars & Modals | Clears text input or dismisses bottom sheet. |
| 🔖 | `Icons.bookmark_rounded` | Library Segmented Switch | Toggles view to Local Saved Songs. |
| 🌐 | `Icons.travel_explore_rounded` | Library Segmented Switch | Toggles view to Online Catalog Search. |
| ➕ | `Icons.add_rounded` | FAB & Header Actions | Creates custom songs, events, categories, or roles. |
| ➖ | `Icons.remove_rounded` | Key Transposer Bar | Shifts song key down by 1 semitone. |
| ➕ | `Icons.add_rounded` | Key Transposer Bar | Shifts song key up by 1 semitone. |
| 🔄 | `Icons.refresh_rounded` | Key Transposer Bar | Resets transposition back to Original Key. |
| ✏️ | `Icons.edit_note_rounded` | Song & Setlist Headers | Opens ChordPro Editor or Setlist Builder. |
| 🗑️ | `Icons.delete_outline_rounded` | Song Cards & Gallery | Prompts confirmation to delete song, setlist, or role. |
| ▶️ | `Icons.smart_display_rounded` | Service & Setlist Details | Opens and plays attached YouTube recording. |
| ☰ | `Icons.drag_handle_rounded` | Roster & Setlist Builder | Drag to reorder categories, songs, or team roles. |
| ✅ | `Icons.check_circle_rounded` | Roster Availability Card | Marks member status as `Available` / `Confirmed`. |
| 🚫 | `Icons.cancel_rounded` | Roster Availability Card | Marks member status as `Unavailable`. |
| 📷 | `Icons.camera_alt_rounded` | Profile Avatar | Opens Avatar Photo Picker and Crop & Zoom modal. |
| 🔒 | `Icons.lock_outline_rounded` | Login & Profile Settings | Opens Password Security & Update dialog. |
| ✉️ | `Icons.bug_report_outlined` | Profile Settings | Opens App Feedback & Email Reporter. |
| 🚪 | `Icons.logout_rounded` | Profile Bottom Button | Logs out active user and clears local session. |

---

## 12.0 Troubleshooting, FAQs & Developer Reference

### 12.1 Frequently Asked Questions
**Q: Why are my chords displaying in the wrong key when I add a song to a setlist?**  
*A:* When saving a song from the Song Detail screen, the system automatically saves the song with your active transposed key offset. To reset it, open the song, tap the **Reset Key (`Icons.refresh_rounded`)** button, and re-save.

**Q: What happens when an assigned member marks themselves `Unavailable`?**  
*A:* The service calendar card instantly highlights with a yellow warning badge, and the Service Details screen displays a red notice: *"X team member(s) marked Unavailable! Tap Edit Roster to reassign."*

**Q: Can non-director members create church calendar events?**  
*A:* No. The `CreateEventScreen` and calendar creation FAB are strictly guarded by `currentUser.canCreateEvents` (Music Directors and Admins only).

### 12.2 Supabase Database Schema Reference
```sql
-- User Profiles Table
CREATE TABLE public.user_profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  roles TEXT[] DEFAULT '{}',
  profile_image_url TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Songs Table
CREATE TABLE public.songs (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  artist TEXT NOT NULL,
  original_key TEXT NOT NULL DEFAULT 'C',
  genre TEXT,
  bpm INTEGER,
  time_signature TEXT DEFAULT '4/4',
  ccli_number TEXT,
  content TEXT NOT NULL,
  thumbnail_url TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Service Events Table
CREATE TABLE public.events (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  date_time TIMESTAMPTZ NOT NULL,
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  location TEXT NOT NULL,
  status TEXT DEFAULT 'Scheduled',
  assigned_members JSONB DEFAULT '{}',
  confirmed_user_ids TEXT[] DEFAULT '{}',
  declined_user_ids TEXT[] DEFAULT '{}',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Setlists Table
CREATE TABLE public.setlists (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  event_id TEXT,
  event_title TEXT,
  event_date TIMESTAMPTZ,
  categories JSONB DEFAULT '[]',
  video_attachments JSONB DEFAULT '[]',
  viewers JSONB DEFAULT '[]',
  status TEXT DEFAULT 'Ready',
  created_by TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
```

---
*Documentation compiled and generated for BANSAY (Music Team Management System).*
"""

def generate_doc_file(md_text, output_doc_path):
    """
    Generates a rich, styled HTML-based Microsoft Word (.doc) document.
    Word, Google Docs, and LibreOffice render this format natively with full fidelity.
    """
    html_body = ""
    lines = md_text.split("\n")
    in_table = False
    table_headers = []
    table_rows = []
    in_code = False
    code_lines = []
    
    for line in lines:
        if line.startswith("```"):
            if in_code:
                in_code = False
                code_content = html.escape("\n".join(code_lines))
                html_body += f'<pre style="background:#0F172A; color:#38BDF8; padding:12pt; border-radius:8px; font-family:Courier New, monospace; font-size:10pt; line-height:1.4;">{code_content}</pre>\n'
                code_lines = []
            else:
                in_code = True
                code_lines = []
            continue
        if in_code:
            code_lines.append(line)
            continue
            
        if line.strip().startswith("|") and line.strip().endswith("|"):
            parts = [p.strip() for p in line.strip().split("|")[1:-1]]
            if all(set(p).issubset({"-", ":", " "}) for p in parts if p):
                continue # Separator line
            if not in_table:
                in_table = True
                table_headers = parts
                table_rows = []
            else:
                table_rows.append(parts)
            continue
        else:
            if in_table:
                in_table = False
                html_body += '<table style="width:100%; border-collapse:collapse; margin:14pt 0; font-size:10pt;">\n'
                html_body += '<thead><tr style="background-color:#135BEC; color:#FFFFFF;">\n'
                for h in table_headers:
                    html_body += f'<th style="border:1px solid #CBD5E1; padding:8pt; text-align:left; font-weight:bold;">{html.escape(h)}</th>\n'
                html_body += '</tr></thead><tbody>\n'
                for r_idx, row in enumerate(table_rows):
                    bg = '#F8FAFC' if r_idx % 2 == 0 else '#FFFFFF'
                    html_body += f'<tr style="background-color:{bg};">\n'
                    for c in row:
                        html_body += f'<td style="border:1px solid #CBD5E1; padding:7pt 8pt; vertical-align:top;">{html.escape(c)}</td>\n'
                    html_body += '</tr>\n'
                html_body += '</tbody></table>\n'
                table_headers = []
                table_rows = []

        if not line.strip():
            continue
            
        if line.startswith("# "):
            html_body += f'<h1 style="color:#135BEC; font-size:24pt; border-bottom:2px solid #135BEC; padding-bottom:6pt; margin-top:24pt; font-family:Arial, sans-serif;">{html.escape(line[2:])}</h1>\n'
        elif line.startswith("## "):
            html_body += f'<h2 style="color:#0F172A; font-size:18pt; border-bottom:1px solid #CBD5E1; padding-bottom:4pt; margin-top:20pt; font-family:Arial, sans-serif;">{html.escape(line[3:])}</h2>\n'
        elif line.startswith("### "):
            html_body += f'<h3 style="color:#1E293B; font-size:14pt; margin-top:14pt; font-family:Arial, sans-serif;">{html.escape(line[4:])}</h3>\n'
        elif line.startswith("#### "):
            html_body += f'<h4 style="color:#334155; font-size:12pt; margin-top:10pt; font-family:Arial, sans-serif;">{html.escape(line[5:])}</h4>\n'
        elif line.startswith("> "):
            html_body += f'<div style="background-color:#EFF6FF; border-left:4px solid #135BEC; padding:8pt 12pt; margin:10pt 0; color:#1E40AF; font-size:10.5pt; font-style:italic;">{html.escape(line[2:])}</div>\n'
        elif line.startswith("- "):
            html_body += f'<li style="margin-left:20pt; margin-bottom:4pt; font-size:10.5pt; line-height:1.5;">{html.escape(line[2:])}</li>\n'
        elif line.strip().startswith("1. ") or line.strip().startswith("2. ") or line.strip().startswith("3. ") or line.strip().startswith("4. ") or line.strip().startswith("5. ") or line.strip().startswith("6. ") or line.strip().startswith("7. ") or line.strip().startswith("8. ") or line.strip().startswith("9. "):
            html_body += f'<li style="margin-left:20pt; margin-bottom:4pt; font-size:10.5pt; line-height:1.5;">{html.escape(line.strip())}</li>\n'
        elif line.startswith("---"):
            html_body += '<hr style="border:0; height:1px; background:#CBD5E1; margin:20pt 0;" />\n'
        else:
            html_body += f'<p style="font-size:10.5pt; line-height:1.5; color:#334155; margin-bottom:8pt;">{html.escape(line)}</p>\n'

    full_html = f"""<html xmlns:o='urn:schemas-microsoft-com:office:office' xmlns:w='urn:schemas-microsoft-com:office:word' xmlns='http://www.w3.org/TR/REC-html40'>
<head>
<meta charset="utf-8">
<title>BANSAY Music Team Management Documentation</title>
<!--[if gte mso 9]>
<xml>
<w:WordDocument>
<w:View>Print</w:View>
<w:Zoom>100</w:Zoom>
<w:DoNotOptimizeForBrowser/>
</w:WordDocument>
</xml>
<![endif]-->
<style>
@page {{
    size: 8.5in 11.0in;
    margin: 1.0in 1.0in 1.0in 1.0in;
}}
body {{
    font-family: 'Segoe UI', Arial, sans-serif;
    color: #1E293B;
    background: #FFFFFF;
}}
</style>
</head>
<body>
{html_body}
</body>
</html>"""

    with open(output_doc_path, "w", encoding="utf-8") as f:
        f.write(full_html)
    print(f"Generated DOC file: {output_doc_path}")

def generate_docx_file(md_text, output_docx_path):
    """
    Generates a valid OpenXML standard (.docx) binary package using pure python standard library zipfile.
    """
    doc_xml_paragraphs = []
    
    # Title Paragraph
    doc_xml_paragraphs.append("""
    <w:p>
      <w:pPr>
        <w:pStyle w:val="Title"/>
        <w:jc w:val="center"/>
      </w:pPr>
      <w:r>
        <w:rPr>
          <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
          <w:b/>
          <w:sz w:val="48"/>
          <w:color w:val="135BEC"/>
        </w:rPr>
        <w:t>Music Team Management System (BANSAY)</w:t>
      </w:r>
    </w:p>
    """)
    
    # Subtitle Paragraph
    doc_xml_paragraphs.append("""
    <w:p>
      <w:pPr>
        <w:pStyle w:val="Subtitle"/>
        <w:jc w:val="center"/>
      </w:pPr>
      <w:r>
        <w:rPr>
          <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
          <w:i/>
          <w:sz w:val="26"/>
          <w:color w:val="64748B"/>
        </w:rPr>
        <w:t>Complete Application User Manual, Element Reference &amp; Iconography Catalog</w:t>
      </w:r>
    </w:p>
    """)

    lines = md_text.split("\n")
    for line in lines:
        clean = line.strip()
        if not clean or clean.startswith("# Music Team Management"):
            continue
            
        safe_text = xml.sax.saxutils.escape(clean)
        
        if clean.startswith("## "):
            heading_text = xml.sax.saxutils.escape(clean[3:])
            doc_xml_paragraphs.append(f"""
            <w:p>
              <w:pPr>
                <w:pStyle w:val="Heading1"/>
                <w:spacing w:before="360" w:after="120"/>
              </w:pPr>
              <w:r>
                <w:rPr>
                  <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
                  <w:b/>
                  <w:sz w:val="32"/>
                  <w:color w:val="135BEC"/>
                </w:rPr>
                <w:t>{heading_text}</w:t>
              </w:r>
            </w:p>
            """)
        elif clean.startswith("### "):
            heading_text = xml.sax.saxutils.escape(clean[4:])
            doc_xml_paragraphs.append(f"""
            <w:p>
              <w:pPr>
                <w:pStyle w:val="Heading2"/>
                <w:spacing w:before="240" w:after="80"/>
              </w:pPr>
              <w:r>
                <w:rPr>
                  <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
                  <w:b/>
                  <w:sz w:val="26"/>
                  <w:color w:val="0F172A"/>
                </w:rPr>
                <w:t>{heading_text}</w:t>
              </w:r>
            </w:p>
            """)
        elif clean.startswith("#### "):
            heading_text = xml.sax.saxutils.escape(clean[5:])
            doc_xml_paragraphs.append(f"""
            <w:p>
              <w:pPr>
                <w:pStyle w:val="Heading3"/>
                <w:spacing w:before="180" w:after="60"/>
              </w:pPr>
              <w:r>
                <w:rPr>
                  <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
                  <w:b/>
                  <w:sz w:val="22"/>
                  <w:color w:val="334155"/>
                </w:rPr>
                <w:t>{heading_text}</w:t>
              </w:r>
            </w:p>
            """)
        elif clean.startswith("> "):
            callout_text = xml.sax.saxutils.escape(clean[2:])
            doc_xml_paragraphs.append(f"""
            <w:p>
              <w:pPr>
                <w:pBdr>
                  <w:left w:val="single" w:sz="24" w:space="12" w:color="135BEC"/>
                </w:pBdr>
                <w:shd w:val="clear" w:color="auto" w:fill="EFF6FF"/>
                <w:spacing w:before="120" w:after="120"/>
                <w:ind w:left="240"/>
              </w:pPr>
              <w:r>
                <w:rPr>
                  <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
                  <w:i/>
                  <w:color w:val="1E40AF"/>
                  <w:sz w:val="20"/>
                </w:rPr>
                <w:t>{callout_text}</w:t>
              </w:r>
            </w:p>
            """)
        elif clean.startswith("- "):
            bullet_text = xml.sax.saxutils.escape(clean[2:])
            doc_xml_paragraphs.append(f"""
            <w:p>
              <w:pPr>
                <w:pStyle w:val="ListParagraph"/>
                <w:ind w:left="480" w:hanging="240"/>
                <w:spacing w:after="60"/>
              </w:pPr>
              <w:r>
                <w:rPr><w:sz w:val="20"/></w:rPr>
                <w:t>• {bullet_text}</w:t>
              </w:r>
            </w:p>
            """)
        elif clean.startswith("1. ") or clean.startswith("2. ") or clean.startswith("3. ") or clean.startswith("4. ") or clean.startswith("5. ") or clean.startswith("6. ") or clean.startswith("7. ") or clean.startswith("8. ") or clean.startswith("9. "):
            doc_xml_paragraphs.append(f"""
            <w:p>
              <w:pPr>
                <w:ind w:left="480" w:hanging="240"/>
                <w:spacing w:after="60"/>
              </w:pPr>
              <w:r>
                <w:rPr><w:sz w:val="20"/></w:rPr>
                <w:t>{safe_text}</w:t>
              </w:r>
            </w:p>
            """)
        else:
            doc_xml_paragraphs.append(f"""
            <w:p>
              <w:pPr>
                <w:spacing w:after="100"/>
              </w:pPr>
              <w:r>
                <w:rPr>
                  <w:rFonts w:ascii="Calibri" w:hAnsi="Calibri"/>
                  <w:sz w:val="22"/>
                  <w:color w:val="1E293B"/>
                </w:rPr>
                <w:t>{safe_text}</w:t>
              </w:r>
            </w:p>
            """)

    document_xml_content = f"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <w:body>
    {"".join(doc_xml_paragraphs)}
    <w:sectPr>
      <w:pgSz w:w="12240" w:h="15840"/>
      <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="720" w:footer="720" w:gutter="0"/>
    </w:sectPr>
  </w:body>
</w:document>"""

    content_types_xml = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>"""

    rels_xml = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>"""

    doc_rels_xml = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>"""

    styles_xml = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Calibri" w:hAnsi="Calibri"/>
        <w:sz w:val="22"/>
        <w:color w:val="1E293B"/>
      </w:rPr>
    </w:rPrDefault>
  </w:docDefaults>
  <w:style w:type="paragraph" w:styleId="Heading1">
    <w:name w:val="heading 1"/>
    <w:rPr>
      <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
      <w:b/>
      <w:sz w:val="32"/>
      <w:color w:val="135BEC"/>
    </w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading2">
    <w:name w:val="heading 2"/>
    <w:rPr>
      <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
      <w:b/>
      <w:sz w:val="26"/>
      <w:color w:val="0F172A"/>
    </w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading3">
    <w:name w:val="heading 3"/>
    <w:rPr>
      <w:rFonts w:ascii="Arial" w:hAnsi="Arial"/>
      <w:b/>
      <w:sz w:val="22"/>
      <w:color w:val="334155"/>
    </w:rPr>
  </w:style>
</w:styles>"""

    with zipfile.ZipFile(output_docx_path, "w", compression=zipfile.ZIP_DEFLATED) as docx_zip:
        docx_zip.writestr("[Content_Types].xml", content_types_xml)
        docx_zip.writestr("_rels/.rels", rels_xml)
        docx_zip.writestr("word/document.xml", document_xml_content)
        docx_zip.writestr("word/styles.xml", styles_xml)
        docx_zip.writestr("word/_rels/document.xml.rels", doc_rels_xml)
        
    print(f"Generated DOCX file: {output_docx_path}")

def main():
    workspace = "/workspace"
    md_content = get_markdown_content()
    
    # 1. Write Markdown file
    md_path = os.path.join(workspace, "DOCUMENTATION.md")
    with open(md_path, "w", encoding="utf-8") as f:
        f.write(md_content)
    print(f"Generated Markdown file: {md_path}")
    
    # 2. Write Word HTML .doc file
    doc_path = os.path.join(workspace, "DOCUMENTATION.doc")
    generate_doc_file(md_content, doc_path)
    
    # 3. Write Standard OOXML .docx file
    docx_path = os.path.join(workspace, "DOCUMENTATION.docx")
    generate_docx_file(md_content, docx_path)
    
    print("\nDocumentation generation complete!")
    print(f"Files created:\n- {md_path}\n- {doc_path}\n- {docx_path}")

if __name__ == "__main__":
    main()
