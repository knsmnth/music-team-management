# Codex Execution Plans (ExecPlans):

This document describes the requirements for an execution plan ("ExecPlan"), a design document that a coding agent can follow to deliver a working feature or system change. Treat the reader as a complete beginner to this repository: they have only the current working tree and the single ExecPlan file you provide. There is no memory of prior plans and no external context.

---

## 1. How to use ExecPlans and PLANS.md

When authoring an executable specification (ExecPlan), follow `PLANS.md` _to the letter_. If it is not in your context, refresh your memory by reading the entire `PLANS.md` file. Be thorough in reading (and re-reading) source material to produce an accurate specification. When creating a spec, start from the skeleton and flesh it out as you do your research.

When implementing an executable specification (ExecPlan), do not prompt the user for "next steps"; simply proceed to the next milestone. Keep all sections up to date, add or split entries in the list at every stopping point to affirmatively state the progress made and next steps. Resolve ambiguities autonomously, and commit frequently.

When discussing an executable specification (ExecPlan), record decisions in a log in the spec for posterity; it should be unambiguously clear why any change to the specification was made. ExecPlans are living documents, and it should always be possible to restart from _only_ the ExecPlan and no other work.

When researching a design with challenging requirements or significant unknowns, use milestones to implement proof of concepts, "toy implementations", etc., that allow validating whether the user's proposal is feasible. Read the source code of libraries by finding or acquiring them, research deeply, and include prototypes to guide a fuller implementation.

---

## 2. Non-Negotiable Requirements

* **Fully self-contained**: Every ExecPlan must contain all knowledge and instructions needed for a novice to succeed without looking at external websites or prior plans.
* **Living document**: Contributors are required to revise the ExecPlan as progress is made, as discoveries occur, and as design decisions are finalized. Each revision must remain fully self-contained.
* **Novice-guiding**: Every ExecPlan must enable a complete novice to implement the feature end-to-end without prior knowledge of this repo.
* **Observable outcomes**: Every ExecPlan must produce a demonstrably working behavior, not merely code changes to "meet a definition". Acceptance must be verified through commands, tests, and human-visible application behaviors.
* **Plain language & Term definitions**: Define every term of art in plain language upon first use or do not use it.

Purpose and intent come first. Begin by explaining, in a few sentences, why the work matters from a user's perspective: what someone can do after this change that they could not do before, and how to see it working. Then guide the reader through the exact steps to achieve that outcome, including what to edit, what to run, and what they should observe.

The agent executing your plan can list files, read files, search, run the project, and run tests. It does not know any prior context and cannot infer what you meant from earlier milestones. Repeat any assumption you rely on. Do not point to external blogs or docs; if knowledge is required, embed it in the plan itself in your own words. If an ExecPlan builds upon a prior ExecPlan and that file is checked in, incorporate it by reference. If it is not, you must include all relevant context from that plan.

---

## 3. Formatting & Envelope

Format and envelope are simple and strict:
* **Single fenced block**: When outputting in chat/conversation, each ExecPlan must be one single fenced code block labeled as `md` that begins and ends with triple backticks. Do not nest additional triple-backtick code fences inside; when showing commands, transcripts, diffs, or code, present them as indented blocks within that single fence.
* **Standalone Markdown files**: When writing an ExecPlan directly to a dedicated Markdown (`.md`) file where the file content *is only* the ExecPlan, omit the outer enclosing triple backticks.
* **Prose first**: Write in plain prose. Prefer sentences over lists. Avoid checklists, tables, and long enumerations unless brevity would obscure meaning. Checklists are permitted only in the `Progress` section, where they are mandatory. Narrative sections must remain prose-first.
* **Spacing**: Use two newlines after every heading (`#`, `##`, `###`), and standard Markdown list syntax.

---

## 4. Repository & Codebase Context (Worship Management App)

Every ExecPlan written for this repository must align with the existing architectural conventions, technology stack, and toolchain detailed below.

### 4.1 Project Profile & Environment
* **Platform**: Flutter Application (Mobile: Android/iOS, Web: Chrome/Server).
* **SDK & Language**: Flutter 3.27.x, Dart `>=3.0.0 <4.0.0` with Material 3 design enabled.
* **Dev Environment**: Containerized development via VS Code Dev Containers (Debian Bookworm + Java 17 + Android CLI Tools + Flutter SDK).
* **Toolchain & Tasks**:
  - `flutter pub get`: Fetch dependencies.
  - `flutter pub run build_runner build --delete-conflicting-outputs`: Generates Isar database schemas (`*.g.dart`) and JSON serialization models.
  - `flutter analyze`: Static analysis adhering to `analysis_options.yaml` (`package:flutter_lints/flutter.yaml`).
  - `flutter test`: Executes automated widget and unit tests.
  - `./scripts/adb_wifi_connect.sh` / `adb_wifi_connect.ps1`: Wireless debugging on physical Android devices.

### 4.2 Architectural Pattern: Feature-First Clean Architecture
The codebase is structured under `lib/` using a modular Feature-First approach combined with Clean Architecture layer separation:

```
lib/
├── main.dart                          # App entrypoint, Isar initialization, ProviderScope setup
├── core/                              # Shared cross-feature infrastructure
│   ├── database/                      # Isar DB service & isarProvider
│   ├── errors/                        # Failures, Exceptions, and error mappings
│   ├── network/                       # Dio HTTP client, interceptors, auth headers
│   ├── notifications/                 # In-app notification services & toast helpers
│   ├── router/                        # GoRouter configuration & route guards
│   ├── theme/                         # AppTheme, Google Fonts, Light/Dark styling
│   └── widgets/                       # Shared UI components (Navbar, Shimmer, Dialogs)
└── features/                          # Feature modules
    ├── auth/                          # Authentication, login screen, auth providers
    ├── dashboard/                     # Metrics, quick actions, schedule overview
    ├── profile/                       # User profile, theme settings, account details
    ├── service_calendar/              # Service events, dates, setlist attachments
    ├── setlists/                      # Setlist builder, song ordering, arrangement
    └── song_library/                  # Song catalog, chord viewer, transposer, Isar cache
        ├── data/                      # Data models, Isar collections, datasources, repo impls
        ├── domain/                    # Entities (immutable), repository interfaces, providers
        └── presentation/              # Pages, screens, widgets, controllers
```

### 4.3 Layer Responsibilities & Design Patterns

1. **Domain Layer (`lib/features/<feature>/domain/`)**:
   - **Entities**: Immutable Dart classes annotated with `@immutable`. Must implement `copyWith`, value equality (`operator ==`, `hashCode`), and `toString()`. Contain zero framework dependencies beyond Flutter foundation.
   - **Repository Interfaces**: Abstract classes defining pure contracts (e.g., `abstract class SongRepository { ... }`).
   - **Providers & Use Cases**: Riverpod providers that expose business operations, search state, filters, and transpositions.

2. **Data Layer (`lib/features/<feature>/data/`)**:
   - **Isar Database Collections**: Local database schemas annotated with `@collection`. Use `Id id = Isar.autoIncrement;` and `@Index()` annotations. Must provide `toDomain()` and `static fromDomain()` mappers to isolate database representations from business entities.
   - **Data Sources**:
     - *Local*: `Local<Feature>DataSource` querying `Isar` collections directly.
     - *Remote*: `Remote<Feature>DataSource` using the configured `DioClient` for REST API endpoints.
   - **Repository Implementations**: Implement domain contracts (e.g., `SongRepositoryImpl`), coordinating cache-first or network-first data retrieval and mapping DTOs to Domain Entities.

3. **Presentation Layer (`lib/features/<feature>/presentation/`)**:
   - **Widgets**: Use `ConsumerWidget` or `ConsumerStatefulWidget` for Riverpod integration.
   - **State Access**: Use `ref.watch(provider)` inside `build()` for reactive UI rebuilds; use `ref.read(provider.notifier)` inside event callbacks (e.g., `onPressed`).
   - **Theme Integration**: Consume `AppTheme` tokens, `Theme.of(context)`, and Google Fonts (`Plus Jakarta Sans`). Support both Light (`AppTheme.lightTheme`) and Dark (`AppTheme.darkTheme`) modes.

4. **Routing & Navigation (`lib/core/router/app_router.dart`)**:
   - Uses `go_router` with `StatefulShellRoute.indexedStack` for bottom navigation tabs.
   - Global overlay / modal pages (like song details, full-screen builders) must specify `parentNavigatorKey: rootNavigatorKey`.
   - Authentication redirects and protected routes are governed by `RouterNotifier` listening to `authProvider`.

5. **Code Generation (`build_runner`)**:
   - Whenever modifying `@collection` (Isar schemas) or `@JsonSerializable()` classes, the plan must explicitly include running `flutter pub run build_runner build --delete-conflicting-outputs`.

---

## 5. Guidelines for Authoring ExecPlans

1. **Self-containment & Plain Language**:
   - If you introduce domain terms ("transposition", "setlist item", "capo offset", "Isar index"), define them immediately in plain language.
   - Specify exact full paths from repository root (`lib/features/setlists/domain/entities/setlist.dart`).
   - Remind the reader where functions or classes live and how they fit into the feature-first Clean Architecture.

2. **Observable Outcomes**:
   - Phrase success criteria as human-observable actions: e.g., "Navigating to `/songs`, typing 'Amazing Grace' into the search field filters the list to 1 item within 200ms; clicking the transpose '+1' button changes chords from G to G#."
   - Explain how tests prove behavior before and after changes.

3. **Idempotence & Safety**:
   - Ensure all shell commands, database schema migrations, and code additions can be run repeatedly without corrupting data or breaking `build_runner`.
   - Include rollback steps for destructive operations.

4. **Living Document Maintenance**:
   - Update `Progress` checklist at every pause or milestone completion.
   - Log design pivots in `Decision Log` with rationale and timestamps.
   - Record unexpected findings or library quirks in `Surprises & Discoveries`.
   - Complete `Outcomes & Retrospective` when the task concludes.

---

## 6. Prototyping Milestones and Parallel Implementations

It is acceptable—and often encouraged—to include explicit prototyping milestones when they de-risk a larger change. Examples: validating a new audio player plugin, prototyping a chord transposition parser, or exploring Isar full-text search indexes. Keep prototypes additive and testable. Clearly label the scope as “prototyping”; describe how to run and observe results; and state the criteria for promoting or discarding the prototype.

Prefer additive code changes followed by subtractions that keep tests passing. Parallel implementations (e.g., keeping an adapter alongside an older path during migration) are fine when they reduce risk or enable tests to continue passing during a large migration. Describe how to validate both paths and how to retire one safely with tests.

---

## 7. Skeleton of a Good ExecPlan

```md
# <Short, action-oriented description>

This ExecPlan is a living document. The sections `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective` must be kept up to date as work proceeds.

This document must be maintained in accordance with `.agents/PLANS.md`.

## Purpose / Big Picture

Explain in a few sentences what someone gains after this change and how they can see it working. State the user-visible behavior you will enable.

## Progress

Use a list with checkboxes to summarize granular steps. Every stopping point must be documented here, even if it requires splitting a partially completed task into two (“done” vs. “remaining”). This section must always reflect the actual current state of the work.

- [x] (2026-08-23 13:00Z) Example completed step.
- [ ] Example incomplete step.
- [ ] Example partially completed step (completed: X; remaining: Y).

Use timestamps to measure rates of progress.

## Surprises & Discoveries

Document unexpected behaviors, bugs, optimizations, or insights discovered during implementation. Provide concise evidence.

- Observation: …
  Evidence: …

## Decision Log

Record every decision made while working on the plan in the format:

- Decision: …
  Rationale: …
  Date/Author: …

## Outcomes & Retrospective

Summarize outcomes, gaps, and lessons learned at major milestones or at completion. Compare the result against the original purpose.

## Context and Orientation

Describe the current state relevant to this task as if the reader knows nothing. Name the key files and modules by full repository-relative paths. Define any non-obvious term you will use. Do not refer to prior plans.

## Plan of Work

Describe, in prose, the sequence of edits and additions across architectural layers:
- Domain layer additions (entities, contracts, providers)
- Data layer implementations (Isar collections, datasources, repositories)
- Presentation layer updates (widgets, pages, themes)
- Routing and dependency wiring

## Concrete Steps

State the exact commands to run and where to run them (working directory). When code generation or tests are needed, include exact command lines and expected output transcripts.

    cd /workspace
    flutter pub run build_runner build --delete-conflicting-outputs
    flutter test test/features/song_library/song_repository_test.dart

## Validation and Acceptance

Describe how to start or exercise the system and what to observe. Phrase acceptance as behavior, with specific inputs and outputs. If tests are involved, specify exact test commands and expected passing results.

## Idempotence and Recovery

If steps can be repeated safely, state so. If a step is risky (e.g. database schema changes), provide a safe retry or rollback path. Keep the environment clean after completion.

## Artifacts and Notes

Include the most important transcripts, diffs, or snippets as indented examples. Keep them concise and focused on what proves success.

## Interfaces and Dependencies

Be prescriptive. Name the libraries, modules, and services to use and why. Specify the types, data classes, repository contracts, and Riverpod provider signatures that must exist at the end of the milestone. E.g.:

    In lib/features/song_library/domain/repositories/song_repository.dart:

        abstract class SongRepository {
          Future<List<Song>> getAllSongs();
          Future<Song?> getSongById(String id);
        }

    In lib/features/song_library/domain/providers/song_library_providers.dart:

        final songDetailProvider = FutureProvider.family<Song?, String>((ref, id) async {
          final repo = ref.watch(songRepositoryProvider);
          return repo.getSongById(id);
        });
```

---

## 8. Final Rules

If you follow the guidance above, a single, stateless agent -- or a human novice -- can read your ExecPlan from top to bottom and produce a working, observable result. That is the bar: **SELF-CONTAINED, SELF-SUFFICIENT, NOVICE-GUIDING, OUTCOME-FOCUSED.**

When you revise a plan, you must ensure your changes are comprehensively reflected across all sections, including the living document sections, and you must write a note at the bottom of the plan describing the change and the reason why. ExecPlans must describe not just the what but the why for almost everything.