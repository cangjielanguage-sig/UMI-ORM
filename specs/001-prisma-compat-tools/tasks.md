---

description: "Task list for UMI-ORM Prisma-Compatible Schema Tools implementation"
---

# Tasks: UMI-ORM Prisma-Compatible Schema Tools

**Input**: Design documents from `/specs/001-prisma-compat-tools/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: The feature specification has explicit testing requirements for Prisma compatibility, so test tasks are included.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Single project**: `src/`, `tests/` at repository root
- Paths shown below follow the Cangjie project structure from plan.md

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [X] T001 Create project structure per implementation plan in src/ and tests/
- [X] T002 [P] Initialize Cangjie project with ORM and database driver dependencies
- [X] T003 [P] Configure Cangjie build and dependency management files

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T004 [P] Create PrismaCompatibleSchemaDefinition model in src/models/schema_definition.cj
- [X] T005 [P] Create PrismaModelDefinition model in src/models/model_definition.cj
- [X] T006 [P] Create PrismaFieldDefinition model in src/models/field_definition.cj
- [X] T007 [P] Create DatabaseConnection model in src/models/database_connection.cj
- [X] T008 [P] Implement schema parser utility in src/lib/schema-parser.cj
- [X] T009 [P] Implement database adapter base in src/lib/database-adapter.cj
- [X] T010 [P] Implement Prisma compatibility utilities in src/lib/prisma-compat.cj
- [X] T011 [P] Implement schema validator in src/lib/schema-validator.cj

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - Prisma-Compatible Schema Definition (Priority: P1) 🎯 MVP

**Goal**: Implement Prisma-compatible schema definition format with annotations that can be parsed and validated by UMI-ORM

**Independent Test**: Can create schema files using the Prisma-compatible format and verify they are properly parsed and validated by UMI-ORM

### Tests for User Story 1 (OPTIONAL - included per constitution requirement) ⚠️

- [X] T012 [P] [US1] Contract test for schema validation in tests/contract/test_schema_validation.cj
- [X] T013 [P] [US1] Unit test for Prisma-compatible schema parsing in tests/unit/test_schema_parser.cj

### Implementation for User Story 1

- [X] T014 [P] [US1] Create PrismaDatasourceDefinition model in src/models/datasource_definition.cj
- [X] T015 [P] [US1] Create PrismaGeneratorDefinition model in src/models/generator_definition.cj
- [X] T016 [P] [US1] Create PrismaAttribute model in src/models/attribute_definition.cj
- [X] T017 [P] [US1] Create PrismaAnnotation model in src/models/annotation_definition.cj
- [X] T018 [US1] Implement enhanced schema parser with annotation support in src/lib/schema-parser.cj
- [X] T019 [US1] Implement datasource and generator parsing in src/lib/schema-parser.cj
- [X] T020 [US1] Enhance schema validator to support Prisma format in src/lib/schema-validator.cj
- [X] T021 [US1] Add schema validation for Prisma-specific annotations in src/lib/schema-validator.cj
- [X] T022 [US1] Implement schema generation from model definitions in src/lib/schema-generator.cj

**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently

---

## Phase 4: User Story 2 - Pull Database Schema (Priority: P1)

**Goal**: Implement `umi-orm pull` command with Prisma-compatible parameters to generate schema files from databases

**Independent Test**: Connect to a database with known structure and verify that the `umi-orm pull` command generates a schema file compatible with Prisma format that accurately represents the database structure

### Tests for User Story 2 (OPTIONAL - included per constitution requirement) ⚠️

- [X] T023 [P] [US2] Contract test for pull command interface in tests/contract/test_pull_command.cj
- [X] T024 [P] [US2] Integration test for database introspection in tests/integration/test_pull_operation.cj

### Implementation for User Story 2

- [X] T025 [P] [US2] Create PullOperation model in src/models/pull_operation.cj
- [X] T026 [P] [US2] Create PullOptions model in src/models/pull_options.cj
- [X] T027 [US2] Implement database introspection service in src/services/database_introspector.cj
- [X] T028 [US2] Implement PostgreSQL schema reader in src/services/postgresql_reader.cj
- [X] T029 [US2] Implement MySQL schema reader in src/services/mysql_reader.cj
- [X] T030 [US2] Implement SQLite schema reader in src/services/sqlite_reader.cj
- [X] T031 [US2] Implement SQL Server schema reader in src/services/sqlserver_reader.cj
- [X] T032 [US2] Implement Oracle schema reader in src/services/oracle_reader.cj
- [X] T033 [US2] Implement unified schema extraction logic in src/services/schema_extraction_service.cj
- [X] T034 [US2] Implement pull command execution logic in src/cli/pull-command.cj
- [X] T035 [US2] Add command-line argument parsing for pull command in src/cli/pull-command.cj
- [X] T036 [US2] Add Prisma-compatible parameter validation to pull command in src/cli/pull-command.cj
- [X] T037 [US2] Integrate pull operation with schema generation in src/cli/pull-command.cj

**Checkpoint**: At this point, User Stories 1 AND 2 should both work independently

---

## Phase 5: User Story 3 - Push Schema Changes (Priority: P1)

**Goal**: Implement `umi-orm push` command with Prisma-compatible parameters to apply schema changes from schema files to databases

**Independent Test**: Modify a Prisma-compatible schema definition file and use `umi-orm push` to apply the changes to a database, then verify that the database structure has been updated appropriately

### Tests for User Story 3 (OPTIONAL - included per constitution requirement) ⚠️

- [X] T038 [P] [US3] Contract test for push command interface in tests/contract/test_push_command.cj
- [X] T039 [P] [US3] Integration test for schema application in tests/integration/test_push_operation.cj

### Implementation for User Story 3

- [X] T040 [P] [US3] Create PushOperation model in src/models/push_operation.cj
- [X] T041 [P] [US3] Create PushOptions model in src/models/push_options.cj
- [X] T042 [US3] Implement schema comparison service in src/services/schema_comparator.cj
- [X] T043 [US3] Implement PostgreSQL schema application in src/services/postgresql_application.cj
- [X] T044 [US3] Implement MySQL schema application in src/services/mysql_application.cj
- [X] T045 [US3] Implement SQLite schema application in src/services/sqlite_application.cj
- [X] T046 [US3] Implement SQL Server schema application in src/services/sqlserver_application.cj
- [X] T047 [US3] Implement Oracle schema application in src/services/oracle_application.cj
- [X] T048 [US3] Implement unified schema application logic in src/services/schema_application_service.cj
- [X] T049 [US3] Implement push command execution logic in src/cli/push-command.cj
- [X] T050 [US3] Add command-line argument parsing for push command in src/cli/push-command.cj
- [X] T051 [US3] Add Prisma-compatible parameter validation to push command in src/cli/push-command.cj
- [X] T052 [US3] Add dry-run functionality to push command in src/cli/push-command.cj
- [X] T053 [US3] Implement data loss protection in push command in src/cli/push-command.cj

**Checkpoint**: All user stories should now be independently functional

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories

- [X] T054 [P] Update documentation in docs/ about Prisma compatibility
- [X] T055 [P] Add CLI help messages that match Prisma format in src/cli/
- [X] T056 Code cleanup and refactoring across all components
- [X] T057 [P] Additional unit tests in tests/unit/ for edge cases
- [X] T058 Error handling and logging enhancement across all commands
- [X] T059 Performance optimization for schema generation and application
- [X] T060 [P] Cross-integration tests between pull and push in tests/integration/
- [X] T061 Run quickstart.md validation to ensure implementation matches requirements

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
- **User Story 2 (P2)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 3 (P3)**: Can start after Foundational (Phase 2) - No dependencies on other stories

### Within Each User Story

- Tests (if included) MUST be written and FAIL before implementation
- Models before services
- Services before endpoints/CLI commands
- Core implementation before integration
- Story complete before moving to next priority

### Parallel Opportunities

- All Setup tasks marked [P] can run in parallel
- All Foundational tasks marked [P] can run in parallel (within Phase 2)
- Once Foundational phase completes, all user stories can start in parallel (if team capacity allows)
- All tests for a user story marked [P] can run in parallel
- Models within a story marked [P] can run in parallel
- Different user stories can be worked on in parallel by different team members

---

## Parallel Example: User Story 1

```bash
# Launch all tests for User Story 1 together:
Task: "Contract test for schema validation in tests/contract/test_schema_validation.cj"
Task: "Unit test for Prisma-compatible schema parsing in tests/unit/test_schema_parser.cj"

# Launch all models for User Story 1 together:
Task: "Create PrismaDatasourceDefinition model in src/models/datasource_definition.cj"
Task: "Create PrismaGeneratorDefinition model in src/models/generator_definition.cj"
Task: "Create PrismaAttribute model in src/models/attribute_definition.cj"
Task: "Create PrismaAnnotation model in src/models/annotation_definition.cj"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently
5. Deploy/demo if ready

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
   - Developer C: User Story 3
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