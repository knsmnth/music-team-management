---
name: execplan-generator
description: Generates comprehensive, self-contained, novice-guiding Execution Plans (ExecPlans) following the repository's PLANS.md format, Clean Architecture patterns, Riverpod state management, and Flutter best practices.
argument-hint: "[feature-description or task-name]"
metadata:
  author: antigravity
  version: "1.0.0"
---

# ExecPlan Generator

Generates high-precision, self-contained Execution Plans (ExecPlans) for features, architectural refactors, database migrations, and UI workflows in this repository based on `.agents/PLANS.md`.

## When to Use

Activate this skill when:
- Creating an execution plan for a new feature or capability.
- Planning a complex refactor or architectural change across layers (`domain`, `data`, `presentation`, `core`).
- Designing database migrations with `isar` or new API integrations with `dio`.
- Creating a step-by-step implementation guide that a stateless coding agent or human novice can execute autonomously.
- Reviewing or updating an existing ExecPlan living document (`Progress`, `Surprises & Discoveries`, `Decision Log`, `Outcomes & Retrospective`).

## Core Principles (from `.agents/PLANS.md`)

Every ExecPlan must satisfy five non-negotiable criteria:
1. **Self-Contained**: Contains all knowledge, file paths, types, commands, and logic required. No pointing to external links or assuming prior memory.
2. **Living Document**: Must include and actively maintain four living sections: `Progress`, `Surprises & Discoveries`, `Decision Log`, and `Outcomes & Retrospective`.
3. **Novice-Guiding**: Written so that a beginner with zero repository knowledge can follow each step confidently.
4. **Observable Outcomes**: Every step and milestone must result in demonstrable, verifiable behaviors (UI changes, test results, CLI outputs).
5. **Prose-First Narrative**: Plain prose explanations over bare checklists or isolated bullet points (checklists are restricted to `Progress`).

## Step-by-Step Generation Workflow

```
1. Scope & Objective Analysis
   └── Identify user goal, observable behavior, and affected features

2. Codebase Discovery & Architectural Mapping
   ├── lib/features/<feature>/domain/  (Entities, Repositories, Providers)
   ├── lib/features/<feature>/data/    (Isar Collections, DataSources, Repo Impls)
   ├── lib/features/<feature>/presentation/ (Widgets, Pages, AppTheme)
   └── lib/core/                       (Router, Database, Network, Themes)

3. Draft ExecPlan using the Standard Skeleton
   ├── Enforce living document headers
   ├── Map out narrative milestones
   ├── Provide exact full paths & concrete shell commands
   └── Define prescriptive interface contracts & provider signatures

4. Audit Against Quality Checklist
   └── Verify self-containment, code generation reminders, test acceptance
```

### Phase 1: Clarification & Scope Analysis
- Understand the user's objective and define the **Purpose / Big Picture** in 2–4 sentences describing what a user can do after the change.
- Identify whether the task requires domain changes, local Isar schema updates, remote Dio APIs, Riverpod state updates, or GoRouter navigation changes.

### Phase 2: Codebase Discovery
- Map out the exact files to create or modify using repository-relative paths:
  - Entities: `lib/features/<feature>/domain/entities/<entity>.dart`
  - Repository interfaces: `lib/features/<feature>/domain/repositories/<name>_repository.dart`
  - Providers: `lib/features/<feature>/domain/providers/<name>_providers.dart`
  - Isar Models: `lib/features/<feature>/data/models/<name>_collection.dart`
  - Data Sources: `lib/features/<feature>/data/datasources/`
  - Repository Impl: `lib/features/<feature>/data/repositories/<name>_repository_impl.dart`
  - UI Pages/Widgets: `lib/features/<feature>/presentation/`
  - Router: `lib/core/router/app_router.dart`

### Phase 3: ExecPlan Drafting
Draft the ExecPlan matching the standard skeleton in `templates/execplan-template.md`. Ensure that:
- Every term of art is clearly defined.
- Code generation commands (`flutter pub run build_runner build --delete-conflicting-outputs`) are explicitly noted whenever Isar collections or JSON serializable classes are touched.
- Exact commands and working directories (`cd /workspace`) are given.
- Concrete expected output transcripts are provided.

### Phase 4: Quality Review
Validate the generated ExecPlan against `references/execplan-checklist.md`.

---

## Codebase Architecture Cheat Sheet

| Layer | Location | Key Patterns & Technologies |
|---|---|---|
| **Domain** | `lib/features/<feature>/domain/` | `@immutable` Entities with `copyWith` and `==`/`hashCode`, pure repository interfaces, Riverpod providers |
| **Data** | `lib/features/<feature>/data/` | `@collection` Isar models with `toDomain()` / `fromDomain()`, Dio datasources, Repository implementations |
| **Presentation** | `lib/features/<feature>/presentation/` | `ConsumerWidget`, `ConsumerStatefulWidget`, `AppTheme` styling, `ref.watch` in build, `ref.read` in callbacks |
| **Core & Router** | `lib/core/` | `GoRouter` with `StatefulShellRoute.indexedStack`, `rootNavigatorKey` for full-screen modals, `IsarService.init()`, `DioClient` |
| **Tooling** | Root / VS Code Tasks | `build_runner` for `.g.dart` generation, `flutter test`, `flutter analyze` |

For detailed architectural breakdown, see `references/codebase-architecture.md`.

---

## Subcommands & Routing

| Subcommand | Description | Reference |
|---|---|---|
| `template` | Display the standard ExecPlan Markdown template | `templates/execplan-template.md` |
| `architecture` | View repository design patterns, layers, and conventions | `references/codebase-architecture.md` |
| `checklist` | View quality checklist for validating ExecPlans | `references/execplan-checklist.md` |

---

## Templates & References

- ExecPlan Template: `templates/execplan-template.md`
- Architecture Reference: `references/codebase-architecture.md`
- Quality & Self-Containment Checklist: `references/execplan-checklist.md`
- Authoring Standard: `.agents/PLANS.md`
