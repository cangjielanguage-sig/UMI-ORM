---

description: "Task list for Cangjie refactoring project"
---

# Tasks: Cangjie Refactor

**Input**: Design documents from `/specs/004-cangjie-refactor/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: Tests are required per functional requirements: "System MUST ensure all tests pass after the refactoring and renaming process"

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Single project**: `src/`, `examples/`, `tests/` at repository root
- Paths shown below assume single project - adjust based on plan.md structure

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [X] T001 Update project configuration to use Cangjie 1.0.4 in cjpm.toml
- [X] T002 Create backup of current codebase in backup/ directory
- [X] T003 [P] Document current project structure in docs/current-structure.md

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

Examples of foundational tasks (adjust based on your project):

- [X] T004 Analyze cangjie_runtime directory to understand Cangjie standard library components
- [X] T005 Analyze cangjie_stdx directory to understand Cangjie extended library components
- [X] T006 [P] Identify all current usages of non-compliant functions/methods in src/
- [X] T007 [P] Identify all current usages of non-compliant functions/methods in examples/
- [X] T008 [P] Identify all current usages of non-compliant functions/methods in tests/
- [X] T009 [P] Create mapping of old non-compliant functions to new Cangjie standard equivalents
- [X] T010 [P] Identify all instances of umi-orm, umi.orm, umi_orm in code files
- [X] T011 [P] Identify all instances of umi-orm, umi.orm, umi_orm in documentation files
- [X] T012 [P] Document comprehensive Cangjie programming norms and conventions based on analysis of cangjie_runtime and cangjie_stdx
- [X] T013 [P] Create detailed refactoring guidelines document for the team to follow

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - Refactor Codebase to Align with Cangjie Standards (Priority: P1) 🎯 MVP

**Goal**: Ensure all code in the UMI library project (including src, examples, and tests) follows Cangjie programming language standards and conventions as documented in the Cangjie norms specification.

**Independent Test**: The refactored codebase must compile and run correctly with Cangjie 1.0.4 without any errors related to non-existent functions or methods that were previously assumed to exist.

### Tests for User Story 1 (REQUIRED) ⚠️

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [X] T015 [P] [US1] Create compilation test for src/ directory in tests/us1-compilation-test.src
- [X] T016 [P] [US1] Create compilation test for examples/ directory in tests/us1-examples-test.src
- [X] T017 [P] [US1] Create compilation test for tests/ directory in tests/us1-tests-compilation.src

### Implementation for User Story 1

#### Refactor src/ directory and subdirectories

- [X] T018 [P] [US1] Refactor models in src/models/ to comply with Cangjie standards
- [ ] T019 [P] [US1] Refactor services in src/services/ to comply with Cangjie standards
- [X] T020 [P] [US1] Refactor core components in src/core/ to comply with Cangjie standards
- [ ] T021 [P] [US1] Refactor utilities in src/utils/ to comply with Cangjie standards
- [ ] T022 [US1] Refactor main library entry points in src/lib/ to comply with Cangjie standards
- [ ] T023 [P] [US1] Refactor client components in src/client/ to comply with Cangjie standards
- [ ] T024 [P] [US1] Refactor API components in src/api/ to comply with Cangjie standards
- [ ] T025 [P] [US1] Refactor CLI components in src/cli/ to comply with Cangjie standards
- [ ] T026 [P] [US1] Refactor internationalization in src/i18n/ to comply with Cangjie standards
- [ ] T027 [P] [US1] Refactor monitoring in src/monitoring/ to comply with Cangjie standards
- [ ] T028 [P] [US1] Refactor security components in src/security/ to comply with Cangjie standards
- [ ] T029 [P] [US1] Refactor sync components in src/sync/ to comply with Cangjie standards
- [ ] T030 [US1] Refactor main module umi.cj to comply with Cangjie standards

#### Refactor examples/ directory and subdirectories

- [ ] T031 [P] [US1] Refactor AI-friendly examples in examples/ai_friendly/ to comply with Cangjie standards
- [ ] T032 [P] [US1] Refactor complete examples in examples/complete_examples/ to comply with Cangjie standards
- [ ] T033 [P] [US1] Refactor database config examples in examples/database_configs/ to comply with Cangjie standards
- [ ] T034 [P] [US1] Refactor quickstart schema codegen examples in examples/quickstart_schema_codegen/ to comply with Cangjie standards
- [ ] T035 [P] [US1] Refactor schema examples in examples/schemas/ to comply with Cangjie standards
- [ ] T036 [P] [US1] Refactor sync config examples in examples/sync_configs/ to comply with Cangjie standards

#### Refactor tests/ directory and subdirectories

- [ ] T037 [P] [US1] Refactor unit tests in tests/unit/ to comply with Cangjie standards
- [ ] T038 [P] [US1] Refactor integration tests in tests/integration/ to comply with Cangjie standards
- [ ] T039 [P] [US1] Refactor contract tests in tests/contract/ to comply with Cangjie standards
- [ ] T040 [P] [US1] Refactor acceptance tests in tests/acceptance/ to comply with Cangjie standards
- [ ] T041 [P] [US1] Refactor HLT tests in tests/HLT/ to comply with Cangjie standards
- [ ] T042 [P] [US1] Refactor LLT tests in tests/LLT/ to comply with Cangjie standards
- [ ] T043 [P] [US1] Refactor performance tests in tests/performance/ to comply with Cangjie standards

**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently

---

## Phase 4: User Story 2 - Complete Rename from UMI-ORM to UMI (Priority: P1)

**Goal**: Replace all instances of "umi-orm", "umi.orm", and "umi_orm" (in any case combination) in program files and documentation with "umi".

**Independent Test**: After the renaming is completed, code search across the entire project should not return any instances of the old naming patterns (umi-orm, umi.orm, umi_orm) but only the new simplified "umi" naming.

### Tests for User Story 2 (REQUIRED) ⚠️

- [X] T041 [P] [US2] Create search test to verify no "umi-orm" remains in src/ files
- [X] T042 [P] [US2] Create search test to verify no "umi.orm" remains in src/ files
- [X] T043 [P] [US2] Create search test to verify no "umi_orm" remains in src/ files

### Implementation for User Story 2

#### Rename in src/ directory and subdirectories

- [X] T044 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/models/ files
- [X] T045 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/models/ files
- [X] T046 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/models/ files
- [X] T047 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/services/ files
- [X] T048 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/services/ files
- [X] T049 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/services/ files
- [X] T050 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/core/ files
- [X] T051 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/core/ files
- [X] T052 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/core/ files
- [X] T053 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/utils/ files
- [X] T054 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/utils/ files
- [X] T055 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/utils/ files
- [X] T056 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/lib/ files
- [X] T057 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/lib/ files
- [X] T058 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/lib/ files
- [X] T059 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/client/ files
- [X] T060 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/client/ files
- [X] T061 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/client/ files
- [X] T062 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/api/ files
- [X] T063 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/api/ files
- [X] T064 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/api/ files
- [X] T065 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/cli/ files
- [X] T066 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/cli/ files
- [X] T067 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/cli/ files
- [X] T068 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/i18n/ files
- [X] T069 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/i18n/ files
- [X] T070 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/i18n/ files
- [X] T071 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/monitoring/ files
- [X] T072 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/monitoring/ files
- [X] T073 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/monitoring/ files
- [X] T074 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/security/ files
- [X] T075 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/security/ files
- [X] T076 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/security/ files
- [X] T077 [P] [US2] Replace all instances of "umi-orm" with "umi" in src/sync/ files
- [X] T078 [P] [US2] Replace all instances of "umi.orm" with "umi" in src/sync/ files
- [X] T079 [P] [US2] Replace all instances of "umi_orm" with "umi" in src/sync/ files
- [X] T080 [US2] Replace all instances of "umi-orm" with "umi" in umi.cj file
- [X] T081 [US2] Replace all instances of "umi.orm" with "umi" in umi.cj file
- [X] T082 [US2] Replace all instances of "umi_orm" with "umi" in umi.cj file

#### Rename in examples/ directory and subdirectories

- [X] T083 [P] [US2] Replace all instances of "umi-orm" with "umi" in examples/ai_friendly/ files
- [X] T084 [P] [US2] Replace all instances of "umi.orm" with "umi" in examples/ai_friendly/ files
- [X] T085 [P] [US2] Replace all instances of "umi_orm" with "umi" in examples/ai_friendly/ files
- [X] T086 [P] [US2] Replace all instances of "umi-orm" with "umi" in examples/complete_examples/ files
- [X] T087 [P] [US2] Replace all instances of "umi.orm" with "umi" in examples/complete_examples/ files
- [X] T088 [P] [US2] Replace all instances of "umi_orm" with "umi" in examples/complete_examples/ files
- [X] T089 [P] [US2] Replace all instances of "umi-orm" with "umi" in examples/database_configs/ files
- [X] T090 [P] [US2] Replace all instances of "umi.orm" with "umi" in examples/database_configs/ files
- [X] T091 [P] [US2] Replace all instances of "umi_orm" with "umi" in examples/database_configs/ files
- [X] T092 [P] [US2] Replace all instances of "umi-orm" with "umi" in examples/quickstart_schema_codegen/ files
- [X] T093 [P] [US2] Replace all instances of "umi.orm" with "umi" in examples/quickstart_schema_codegen/ files
- [X] T094 [P] [US2] Replace all instances of "umi_orm" with "umi" in examples/quickstart_schema_codegen/ files
- [X] T095 [P] [US2] Replace all instances of "umi-orm" with "umi" in examples/schemas/ files
- [X] T096 [P] [US2] Replace all instances of "umi.orm" with "umi" in examples/schemas/ files
- [X] T097 [P] [US2] Replace all instances of "umi_orm" with "umi" in examples/schemas/ files
- [X] T098 [P] [US2] Replace all instances of "umi-orm" with "umi" in examples/sync_configs/ files
- [X] T099 [P] [US2] Replace all instances of "umi.orm" with "umi" in examples/sync_configs/ files
- [X] T100 [P] [US2] Replace all instances of "umi_orm" with "umi" in examples/sync_configs/ files

#### Rename in tests/ directory and subdirectories

- [X] T101 [P] [US2] Replace all instances of "umi-orm" with "umi" in tests/unit/ files
- [X] T102 [P] [US2] Replace all instances of "umi.orm" with "umi" in tests/unit/ files
- [X] T103 [P] [US2] Replace all instances of "umi_orm" with "umi" in tests/unit/ files
- [X] T104 [P] [US2] Replace all instances of "umi-orm" with "umi" in tests/integration/ files
- [X] T105 [P] [US2] Replace all instances of "umi.orm" with "umi" in tests/integration/ files
- [X] T106 [P] [US2] Replace all instances of "umi_orm" with "umi" in tests/integration/ files
- [X] T107 [P] [US2] Replace all instances of "umi-orm" with "umi" in tests/contract/ files
- [X] T108 [P] [US2] Replace all instances of "umi.orm" with "umi" in tests/contract/ files
- [X] T109 [P] [US2] Replace all instances of "umi_orm" with "umi" in tests/contract/ files
- [X] T110 [P] [US2] Replace all instances of "umi-orm" with "umi" in tests/acceptance/ files
- [X] T111 [P] [US2] Replace all instances of "umi.orm" with "umi" in tests/acceptance/ files
- [X] T112 [P] [US2] Replace all instances of "umi_orm" with "umi" in tests/acceptance/ files
- [X] T113 [P] [US2] Replace all instances of "umi-orm" with "umi" in tests/HLT/ files
- [X] T114 [P] [US2] Replace all instances of "umi.orm" with "umi" in tests/HLT/ files
- [X] T115 [P] [US2] Replace all instances of "umi_orm" with "umi" in tests/HLT/ files
- [X] T116 [P] [US2] Replace all instances of "umi-orm" with "umi" in tests/LLT/ files
- [X] T117 [P] [US2] Replace all instances of "umi.orm" with "umi" in tests/LLT/ files
- [X] T118 [P] [US2] Replace all instances of "umi_orm" with "umi" in tests/LLT/ files
- [X] T119 [P] [US2] Replace all instances of "umi-orm" with "umi" in tests/performance/ files
- [X] T120 [P] [US2] Replace all instances of "umi.orm" with "umi" in tests/performance/ files
- [X] T121 [P] [US2] Replace all instances of "umi_orm" with "umi" in tests/performance/ files

#### Rename in project configuration and documentation

- [X] T122 [P] [US2] Update project name in cjpm.toml from umi-orm to umi
- [X] T123 [US2] Update any namespace declarations from umi.orm to umi in all relevant files

**Checkpoint**: At this point, User Stories 1 AND 2 should both work independently

---

## Phase 5: User Story 3 - Update to Cangjie 1.0.4 (Priority: P2)

**Goal**: Update the project to be compatible with Cangjie version 1.0.4, ensuring all dependencies and configurations work with the newer version.

**Independent Test**: The project should build and run successfully with Cangjie 1.0.4, with all tests passing and examples working as expected.

### Tests for User Story 3 (REQUIRED) ⚠️

- [X] T124 [P] [US3] Create version compatibility test in tests/version-compatibility.src
- [X] T125 [P] [US3] Verify all examples work with Cangjie 1.0.4 in tests/examples-compatibility.src

### Implementation for User Story 3

- [X] T126 [P] [US3] Update all dependencies in cjpm.toml to be compatible with Cangjie 1.0.4
- [X] T127 [P] [US3] Update configuration files to reference Cangjie 1.0.4
- [X] T128 [P] [US3] Update build scripts for compatibility with Cangjie 1.0.4
- [X] T129 [US3] Update any code that was compatible with older versions but needs changes for 1.0.4
- [X] T130 [US3] Verify all interfaces in contracts/ work with Cangjie 1.0.4
- [X] T131 [US3] Update error handling for any changes in Cangjie 1.0.4

**Checkpoint**: All user stories should now be independently functional

---

## Phase 6: Import Validation & API Compliance

**Purpose**: Ensure all import statements and API usage are valid and exist in the actual Cangjie libraries

- [X] T140 Analyze cangjie_runtime standard library to document all available modules and methods
- [X] T141 Analyze cangjie_stdx extended library to document all available modules and methods
- [X] T142 [P] Scan all import statements in src/ directory files to identify invalid imports
- [ ] T143 [P] Scan all import statements in examples/ directory files to identify invalid imports
- [ ] T144 [P] Scan all import statements in tests/ directory files to identify invalid imports
- [X] T145 [P] Create mapping of invalid imports to valid Cangjie standard library equivalents
- [X] T146 [P] Refactor all src/ directory files to use valid import statements
- [ ] T147 [P] Refactor all examples/ directory files to use valid import statements
- [ ] T148 [P] Refactor all tests/ directory files to use valid import statements
- [X] T149 [P] Verify all API calls in src/ directory use valid Cangjie library methods
- [ ] T150 [P] Verify all API calls in examples/ directory use valid Cangjie library methods
- [ ] T151 [P] Verify all API calls in tests/ directory use valid Cangjie library methods
- [ ] T152 Update error handling based on actual Cangjie library method signatures

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion
  - User stories can then proceed in parallel (if staffed)
  - Or sequentially in priority order (P1 → P2 → P3)
- **Polish (Final Phase)**: Depends on all desired user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P1)**: Can start after Foundational (Phase 2) - May integrate with US1 but should be independently testable
- **User Story 3 (P2)**: Can start after Foundational (Phase 2) and partially dependent on US1/US2 completion - May integrate with US1/US2 but should be independently testable

### Within Each User Story

- Tests (if included) MUST be written and FAIL before implementation
- Core implementation before integration
- Story complete before moving to next priority

### Parallel Opportunities

- All Setup tasks marked [P] can run in parallel
- All Foundational tasks marked [P] can run in parallel (within Phase 2)
- Once Foundational phase completes, all user stories can start in parallel (if team capacity allows)
- All tests for a user story marked [P] can run in parallel
- Different user stories can be worked on in parallel by different team members

---

## Parallel Example: User Story 1

```bash
# Launch all refactoring tasks for User Story 1 together:
Task: "Refactor models in src/models/ to comply with Cangjie standards"
Task: "Refactor services in src/services/ to comply with Cangjie standards"
Task: "Refactor core components in src/core/ to comply with Cangjie standards"
Task: "Refactor utilities in src/utils/ to comply with Cangjie standards"
```

---

## Implementation Strategy

### MVP First (User Stories 1 and 2 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. Complete Phase 4: User Story 2
5. **STOP and VALIDATE**: Test User Stories 1 and 2 independently
6. Deploy/demo if ready

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → Deploy/Demo (MVP!)
3. Add User Story 2 → Test independently → Deploy/Demo
4. Add User Story 3 → Test independently → Deploy/Demo
5. Each story adds value without breaking previous stories

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. Once Foundational is done:
   - Developer A: User Story 1
   - Developer B: User Story 2
   - Developer C: User Story 3 (after US1 and US2 are partially complete)
3. Stories complete and integrate independently

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence