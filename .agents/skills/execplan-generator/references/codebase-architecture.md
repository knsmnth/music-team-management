# Codebase Architecture & Design Patterns Reference

This reference document outlines the architecture, layer conventions, state management practices, data persistence, and development workflows for the **Keana Music Team Management (Worship Management App)** repository.

---

## 1. Directory Structure

```
/workspace/
├── .agents/                           # Agent instructions, PLANS.md, skills
│   ├── PLANS.md                       # Codex ExecPlan standard & guidelines
│   └── skills/                        # Project skills (execplan-generator, brand, etc.)
├── .devcontainer/                     # Docker devcontainer definition
├── .vscode/                           # Launch configurations & tasks.json
├── lib/
│   ├── main.dart                      # Root entrypoint, Isar init, ProviderScope setup
│   ├── core/                          # Cross-feature infrastructure
│   │   ├── database/                  # IsarService, isarProvider
│   │   ├── errors/                    # Failure classes, Exceptions
│   │   ├── network/                   # DioClient, interceptors, auth headers
│   │   ├── notifications/             # Local notifications & in-app alerts
│   │   ├── router/                    # GoRouter, RouterNotifier, navigation keys
│   │   ├── theme/                     # AppTheme, lightTheme, darkTheme, GoogleFonts
│   │   └── widgets/                   # MainScaffoldWithNavBar, ShimmerLoading, etc.
│   └── features/                      # Feature modules (Clean Architecture)
│       ├── auth/                      # Authentication & session
│       ├── dashboard/                 # Overview dashboard & quick actions
│       ├── profile/                   # User profile & preferences
│       ├── service_calendar/          # Calendar events & worship services
│       ├── setlists/                  # Setlist builder & song arrangements
│       └── song_library/              # Song catalog, chord viewer, transposer
├── scripts/                           # ADB Wi-Fi connection scripts
├── test/                              # Automated unit & widget tests
├── pubspec.yaml                       # Flutter dependencies & metadata
└── analysis_options.yaml              # Dart analyzer rules (flutter_lints)
```

---

## 2. Layer Responsibilities & Patterns

### 2.1 Domain Layer (`lib/features/<feature>/domain/`)
- **Entities**: Pure Dart objects, annotated with `@immutable`. Must contain:
  - Strongly typed immutable fields (`final`).
  - `copyWith()` method for non-destructive mutations.
  - `operator ==`, `hashCode` overrides (using `setEquals` or `listEquals` where appropriate).
  - `toString()` for debugging and logs.
  - Zero dependencies on UI frameworks or external databases.
- **Repository Contracts**: Abstract interfaces (e.g. `SongRepository`, `SetlistRepository`).
- **Providers**: Exposes domain logic to the presentation layer via Riverpod (`FutureProvider`, `StreamProvider`, `StateProvider`, `NotifierProvider`).

### 2.2 Data Layer (`lib/features/<feature>/data/`)
- **Isar Database Collections (`data/models/`)**:
  - Annotated with `@collection`.
  - Primary key: `Id id = Isar.autoIncrement;`.
  - Indexed fields with `@Index(type: IndexType.value, caseSensitive: false)`.
  - Bidirectional mappers: `<Entity> toDomain()` and `static <Model> fromDomain(<Entity> entity)`.
  - Part file directive: `part '<model_name>.g.dart';`.
- **Data Sources (`data/datasources/`)**:
  - `Local<Feature>DataSource`: Interacts with `Isar` collections directly.
  - `Remote<Feature>DataSource`: Interacts with backend REST APIs via `DioClient`.
- **Repository Implementations (`data/repositories/`)**:
  - Implements the domain repository interface.
  - Handles caching strategy (e.g., offline-first: read Isar first, query remote on demand, cache remote items locally).
  - Exposed via a global `Provider<Repository>` (e.g., `songRepositoryProvider`).

### 2.3 Presentation Layer (`lib/features/<feature>/presentation/`)
- **Widgets**:
  - Extend `ConsumerWidget` for stateless reactive widgets.
  - Extend `ConsumerStatefulWidget` / `ConsumerState` when local UI state (controllers, animations) is required.
- **Riverpod Consumption Rules**:
  - Use `ref.watch(myProvider)` inside `build()` to trigger reactive UI updates.
  - Use `ref.read(myProvider.notifier)` inside event callbacks (`onPressed`, `onChanged`) to dispatch actions.
  - Handle `AsyncValue` using `.when(data: ..., loading: ..., error: ...)`.
- **Theming & Styling**:
  - Import `core/theme/app_theme.dart`.
  - Access colors: `AppTheme.primaryColor`, `AppTheme.textDark`, `AppTheme.cardDecoration(context)`.
  - Google Fonts `Plus Jakarta Sans` typography via `Theme.of(context).textTheme`.
  - Support seamless switching between `lightTheme` and `darkTheme`.

### 2.4 Navigation (`lib/core/router/app_router.dart`)
- `GoRouter` setup with `StatefulShellRoute.indexedStack`.
- Persistent bottom tabs: Dashboard (`/dashboard`), Songs (`/songs`), Calendar (`/calendar`), Profile (`/profile`).
- Full-screen or modal routes specify `parentNavigatorKey: rootNavigatorKey`.
- Route protection and authentication redirection handled by `RouterNotifier` linked to `authProvider`.

---

## 3. Essential Commands & Toolchain

| Task | Command | Purpose |
|---|---|---|
| **Dependencies** | `flutter pub get` | Installs or updates dependencies |
| **Code Generation** | `flutter pub run build_runner build --delete-conflicting-outputs` | Generates Isar database schemas and JSON serializers |
| **Linting** | `flutter analyze` | Runs Dart static analysis |
| **Testing** | `flutter test` | Executes unit and widget tests |
| **Physical Debug** | `./scripts/adb_wifi_connect.sh` | Connects physical Android device over Wi-Fi |

---

## 4. State Management Conventions

```dart
// 1. Simple State Provider
final selectedFilterProvider = StateProvider<String>((ref) => 'All');

// 2. Computed / Async Future Provider
final filteredSongsProvider = FutureProvider<List<Song>>((ref) async {
  final repository = ref.watch(songRepositoryProvider);
  final filter = ref.watch(selectedFilterProvider);
  return repository.getSongsByFilter(filter);
});

// 3. UI Consumer
class SongListView extends ConsumerWidget {
  const SongListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(filteredSongsProvider);
    return songsAsync.when(
      data: (songs) => ListView.builder(
        itemCount: songs.length,
        itemBuilder: (context, index) => SongTile(song: songs[index]),
      ),
      loading: () => const ShimmerLoading(),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }
}
```
