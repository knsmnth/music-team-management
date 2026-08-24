# <Short, Action-Oriented Feature Title>

This ExecPlan is a living document. The sections `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective` must be kept up to date as work proceeds.

This document must be maintained in accordance with `.agents/PLANS.md`.

## Purpose / Big Picture

Explain in 2–4 sentences why this work matters from a user or team perspective. Describe the observable behavior that will exist once this change is complete (e.g. what a user can see, click, search, or listen to in the Worship Management app that was previously unavailable).

## Progress

Use a markdown list with checkboxes to record granular steps. Every stopping point or pause must be recorded here. Update task descriptions to reflect completed vs. remaining work with timestamps.

- [ ] (2026-08-23 00:00Z) Milestone 1: Domain models and repository contracts created.
- [ ] Milestone 2: Isar schema definitions and build_runner code generation executed.
- [ ] Milestone 3: Repository implementation and Riverpod providers wired.
- [ ] Milestone 4: Presentation screens/widgets built with AppTheme integration.
- [ ] Milestone 5: GoRouter navigation registered and full validation tests passing.

## Surprises & Discoveries

Document unexpected behaviors, package idiosyncrasies, performance findings, or edge-case bugs discovered during implementation. Provide concise evidence.

- Observation: (e.g., Isar query requires an explicit case-insensitive index on title for fast filtering)
  Evidence: (e.g., query execution benchmark or test log snippet)

## Decision Log

Record every significant architectural or design decision made while authoring or executing the plan:

- Decision: (e.g., Used StateNotifierProvider instead of simple StateProvider for multi-field setlist filters)
  Rationale: (e.g., Encapsulates complex filter reset and combination logic in one unit)
  Date/Author: 2026-08-23 / Antigravity

## Outcomes & Retrospective

Summarize the results, any remaining tasks or deferred items, and lessons learned upon milestone or plan completion. Compare the final outcome against the original Purpose.

## Context and Orientation

Describe the repository context relevant to this task for a complete beginner. State exact repository-relative paths:
- Feature domain directory: `lib/features/<feature>/domain/`
- Feature data directory: `lib/features/<feature>/data/`
- Feature UI directory: `lib/features/<feature>/presentation/`
- Core infrastructure: `lib/core/`

Define any domain-specific terms (e.g., *Isar Collection*, *Transposition*, *Setlist Item*, *StatefulShellBranch*).

## Plan of Work

Describe in prose the sequence of edits and additions:

1. **Domain Layer**: Define pure immutable entities in `lib/features/<feature>/domain/entities/` and abstract repository contracts in `lib/features/<feature>/domain/repositories/`.
2. **Data Layer**: Create database models with `@collection` annotations in `lib/features/<feature>/data/models/`. Implement data sources and repository classes in `lib/features/<feature>/data/repositories/`.
3. **Code Generation**: Run `build_runner` to generate `*.g.dart` files.
4. **State Management**: Create Riverpod providers in `lib/features/<feature>/domain/providers/`.
5. **Presentation Layer**: Construct UI screens using `ConsumerWidget`, `AppTheme` styling, and Material 3 components in `lib/features/<feature>/presentation/pages/`.
6. **Navigation**: Register new routes in `lib/core/router/app_router.dart`.

## Concrete Steps

Specify exact commands, working directories, and expected outputs.

    cd /workspace
    flutter pub get
    flutter pub run build_runner build --delete-conflicting-outputs
    flutter test test/features/<feature>/

Expected output:
    [INFO] Generating build script completed...
    [INFO] Succeeded after ... with 2 outputs
    00:02 +1: All tests passed!

## Validation and Acceptance

Describe explicit acceptance criteria with user-observable behaviors and automated tests:
1. **Automated Testing**: Run `flutter test test/features/<feature>/<name>_test.dart` and confirm all tests pass.
2. **Static Analysis**: Run `flutter analyze` and confirm zero errors or lints.
3. **Manual / UI Verification**: Start the app (`flutter run -d chrome` or select Web preview in VS Code). Navigate to the target route, perform the intended user actions, and observe expected UI states in both light and dark themes.

## Idempotence and Recovery

State whether steps can be re-run safely. If modifying database schemas or running migrations, provide exact instructions for cleaning Isar database instances or resetting dummy seed data.

## Artifacts and Notes

Include short snippets, expected data outputs, or test results demonstrating success.

## Interfaces and Dependencies

Specify the concrete interfaces, entity classes, and Riverpod provider signatures:

    In lib/features/<feature>/domain/entities/<entity>.dart:

        @immutable
        class <Entity> {
          final String id;
          final String name;
          const <Entity>({required this.id, required this.name});
          <Entity> copyWith({String? id, String? name});
        }

    In lib/features/<feature>/domain/providers/<feature>_providers.dart:

        final <feature>Provider = FutureProvider<List<<Entity>>>((ref) async {
          final repo = ref.watch(<feature>RepositoryProvider);
          return repo.getItems();
        });
