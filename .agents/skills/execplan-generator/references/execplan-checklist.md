# ExecPlan Quality & Self-Containment Checklist

Before finalizing or executing an ExecPlan, evaluate it against this checklist to ensure compliance with `.agents/PLANS.md`.

---

## 1. Core Principles Checklist

- [ ] **Self-Contained**: Can a stateless agent or complete novice implement the plan using *only* this document and the repository files?
- [ ] **No External Assumptions**: Are all external concepts, dependencies, or jargon defined in plain language within the document?
- [ ] **Living Document Header**: Does the plan state that it is a living document and reference `.agents/PLANS.md`?
- [ ] **Living Sections Included**: Are all four required living sections present?
  - `Progress` (with checkbox syntax `- [ ]` and timestamps)
  - `Surprises & Discoveries`
  - `Decision Log`
  - `Outcomes & Retrospective`
- [ ] **Prose-First Narrative**: Are narrative sections written in clear, coherent paragraphs rather than raw bullet lists?

---

## 2. Technical & Architecture Checklist

- [ ] **Full Repository-Relative Paths**: Are all files specified with full paths (e.g. `lib/features/setlists/domain/entities/setlist.dart`)?
- [ ] **Feature-First Clean Architecture Alignment**:
  - Domain models in `lib/features/<feature>/domain/entities/`
  - Repository interfaces in `lib/features/<feature>/domain/repositories/`
  - Riverpod providers in `lib/features/<feature>/domain/providers/`
  - Isar models in `lib/features/<feature>/data/models/`
  - UI screens & widgets in `lib/features/<feature>/presentation/`
- [ ] **Code Generation Reminders**: Does the plan include `flutter pub run build_runner build --delete-conflicting-outputs` whenever `@collection` or `@JsonSerializable()` classes are created or modified?
- [ ] **Prescriptive Type Signatures**: Are all key class definitions, methods, and provider signatures written out in `Interfaces and Dependencies`?
- [ ] **State Management**: Are Riverpod usage rules respected (`ref.watch` in `build`, `ref.read` in callbacks)?
- [ ] **Theme Adherence**: Are `AppTheme` tokens and Google Fonts referenced instead of hardcoded ad-hoc styles?

---

## 3. Execution & Verification Checklist

- [ ] **Exact Shell Commands**: Are commands specified with working directories (e.g. `cd /workspace`)?
- [ ] **Observable Acceptance Criteria**: Is success defined in terms of human-verifiable behavior (e.g., "Navigating to `/songs/123` displays song title in headlineSmall, chords above lyrics, and tapping transpose +1 changes key")?
- [ ] **Automated Tests Included**: Are unit/widget test commands specified (`flutter test test/...`) with expected outputs?
- [ ] **Idempotence & Rollback**: Are instructions provided on how to re-run steps safely or recover from failed database migrations?
