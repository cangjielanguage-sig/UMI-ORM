# Implementation Tasks: Rename Umi-ORM Library to Umi

**Feature**: Rename Umi-ORM Library to Umi  
**Branch**: `002-rename-umi-library`  
**Task Generator**: `/speckit.tasks` command  
**Based on**: `plan.md`, `spec.md`, `data-model.md`, `research.md`, `contracts/`, `quickstart.md`

## Implementation Strategy

**MVP Scope**: Complete User Story 1 (Library Import Simplification) to enable basic functionality with new naming

**Delivery Approach**: Incremental delivery by user story priority (P1, P2, P3...), with each story providing independently testable functionality

## Dependencies

**User Story Completion Order**: 
1. US1 (Library Import Simplification) - Foundation for all other stories
2. US2 (Command Line Tool Renaming) - Can proceed in parallel with US3 after US1
3. US3 (Documentation Updates) - Can proceed in parallel with US2 after US1
4. US4 (Repository and Package Name Consistency) - Final consistency story

**Blocking Prerequisites**: 
- T002 (Update main package configuration) must complete before other tasks
- All US1 tasks must complete before US2/US3/US4 can begin testing

## Parallel Execution Examples

**Per-User Story Parallelism**:
- US1: T003-T010 (Cangjie source files) can execute in parallel
- US2: T011-T015 (CLI-related files) can execute in parallel
- US3: T016-T020 (Documentation files) can execute in parallel

---

## Phase 1: Setup Tasks

- [x] T001 Create backup of current codebase before making changes

## Phase 2: Foundational Tasks

- [x] T002 Update main package configuration (cjpm.toml) to reflect new naming from "umi-orm" to "umi"

## Phase 3: User Story 1 - Library Import Simplification (Priority: P1)

**Goal**: Enable developers to import the library with the simplified name "umi" instead of "umi.orm", keeping all functionality intact

**Independent Test Criteria**:
1. Can import the library using "import umi from 'umi'" syntax
2. All ORM functionality remains accessible after import
3. All existing functionality works as before the rename

**Tasks**:

- [x] T003 [P] [US1] Update src/client/orm_client.cj to use new import naming "umi" instead of "umi.orm"
- [x] T004 [P] [US1] Update src/core/codegen/code_generation_engine.cj to use new import naming "umi" instead of "umi.orm"
- [x] T005 [P] [US1] Update src/core/codegen/generators/CangjieCodeGenerator.cj to use new import naming "umi" instead of "umi.orm"
- [x] T006 [P] [US1] Update src/core/codegen/generators/TypeScriptCodeGenerator.cj to use new import naming "umi" instead of "umi.orm"
- [x] T007 [P] [US1] Update src/core/schema/schema_parser.cj to use new import naming "umi" instead of "umi.orm"
- [x] T008 [P] [US1] Update src/core/schema/schema_validator.cj to use new import naming "umi" instead of "umi.orm"
- [x] T009 [P] [US1] Update src/core/types.cj to use new import naming "umi" instead of "umi.orm"
- [x] T010 [P] [US1] Update all files in src/lib/ directory to use new import naming "umi" instead of "umi.orm"
- [x] T011 [P] [US1] Update all files in src/services/ directory to use new import naming "umi" instead of "umi.orm"
- [x] T012 [P] [US1] Update all files in src/monitoring/ directory to use new import naming "umi" instead of "umi.orm"

## Phase 4: User Story 2 - Command Line Tool Renaming (Priority: P1)

**Goal**: Enable developers to use the simplified "umi" command instead of "umi-orm" for command-line tools

**Independent Test Criteria**:
1. Can run "umi [command]" and have the appropriate functionality execute as before
2. All existing CLI functionality remains accessible
3. Existing scripts can be updated to work with "umi" commands

**Tasks**:

- [x] T013 [P] [US2] Update CLI entry point to use "umi" command instead of "umi-orm"
- [x] T014 [P] [US2] Update CLI command configurations to use "umi" prefix
- [x] T015 [P] [US2] Test that all CLI commands work with the new "umi" naming

## Phase 5: User Story 3 - Documentation Updates (Priority: P2)

**Goal**: Ensure consistent naming in all documentation so developers can follow examples without confusion

**Independent Test Criteria**:
1. All documentation references use the simplified "umi" naming
2. Example code in documentation uses the correct imports and commands
3. No old "umi-orm" references remain in documentation

**Tasks**:

- [x] T016 [P] [US3] Update README.md to use "umi" naming instead of "umi-orm"
- [x] T017 [P] [US3] Update all documentation files in docs/ to use "umi" naming
- [x] T018 [P] [US3] Update all example code in docs/examples/ to use "umi" imports
- [x] T019 [P] [US3] Update all tutorial content in docs/tutorials/ to use "umi" naming
- [x] T020 [P] [US3] Verify all documentation references the new "umi" naming consistently

## Phase 6: User Story 4 - Repository and Package Name Consistency (Priority: P3)

**Goal**: Ensure package name and repository references reflect the simplified naming for consistency across all touchpoints

**Independent Test Criteria**:
1. Package management systems recognize the new "umi" package name
2. Repository appears under the new name when searched
3. All internal references to the package name use "umi"

**Tasks**:

- [x] T021 [US4] Update package metadata to use "umi" naming consistently
- [x] T022 [US4] Update repository configuration files to reflect "umi" naming
- [x] T023 [US4] Ensure build and deployment processes work with new naming structure

## Phase 7: Polish & Cross-Cutting Concerns

**Goal**: Complete final validation and cleanup to ensure all references have been properly renamed

**Tasks**:

- [x] T024 Perform global search to verify all "umi.orm", "umi-orm", and "umi_orm" references have been replaced with "umi" (case-insensitive)
- [x] T025 Test complete workflow: installation, import, usage, and CLI commands
- [x] T026 Update any remaining configuration or build files that reference old naming
- [x] T027 Run full test suite to ensure no functionality was broken during renaming
- [x] T028 Update version number if required for the renaming release
- [x] T029 Document the migration process for existing users
- [x] T030 Update all example code files in examples/ directory to use "umi" naming instead of "umi.orm"
- [x] T031 Update all test files in tests/ directory to use "umi" naming instead of "umi.orm"
- [x] T032 Update documentation files in examples/ directory to reflect "umi" command usage