# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]
**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.specify/templates/commands/plan.md` for the execution workflow.

## Summary

Implementation of UMI-ORM Prisma-compatible schema tools using Cangjie programming language. The feature includes Prisma-compatible schema definition format, a `umi-orm pull` command with Prisma-compatible parameters to generate schema files from databases, and a `umi-orm push` command with Prisma-compatible parameters to apply schema changes to databases. The solution will be built as a cross-platform CLI tool using Cangjie, with support for common database types (PostgreSQL, MySQL, SQLite, SQL Server, Oracle) and full compatibility with Prisma's schema format and command-line interface. The implementation follows a library-first approach with comprehensive testing and CLI interface as specified in the constitution.

## Technical Context

<!--
  ACTION REQUIRED: Replace the content in this section with the technical details
  for the project. The structure here is presented in advisory capacity to guide
  the iteration process.
-->

**Language/Version**: Cangjie (latest stable version)
**Primary Dependencies**: Cangjie ORM library, database drivers for PostgreSQL, MySQL, SQLite, SQL Server, Oracle; Cangjie ecosystem libraries from https://gitcode.com/org/Cangjie-TPC/repos
**Storage**: File-based Prisma-compatible schema definitions, database connections for pull/push operations
**Testing**: Cangjie testing framework (cjtest)
**Target Platform**: Cross-platform CLI tool (Windows, macOS, Linux)
**Project Type**: Single CLI application project
**Performance Goals**: Pull command should complete within 30 seconds for databases with up to 100 tables; Push command should apply schema changes within 60 seconds for typical modifications
**Constraints**: Must be implemented entirely in Cangjie with no dependencies on other programming languages; Must maintain Prisma-compatible schema format; Commands must have Prisma-compatible parameters
**Scale/Scope**: Support for common database types (PostgreSQL, MySQL, SQLite, SQL Server, Oracle) for both pull and push operations with Prisma-compatible schema format

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Gate 1: Library-First Approach
✅ PASS - The CLI tools will be built as a library with a command-line interface on top, allowing for potential reuse in other applications.

### Gate 2: CLI Interface
✅ PASS - The feature requires command-line interface for both pull and push operations as specified, with Prisma-compatible parameters.

### Gate 3: Test-First (NON-NEGOTIABLE)
✅ PASS - All functionality will be developed with TDD approach, with tests written before implementation.

### Gate 4: Integration Testing
✅ PASS - Pull and push operations require integration testing with actual databases to ensure correctness and Prisma compatibility.

### Gate 5: Observability
✅ PASS - The tools will provide clear text output to stdout/stderr as required by the CLI interface principle.

### Gate 6: Prisma Compatibility
✅ PASS - The implementation will maintain compatibility with Prisma schema format and command-line parameters as required.

## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output (/speckit.plan command)
├── data-model.md        # Phase 1 output (/speckit.plan command)
├── quickstart.md        # Phase 1 output (/speckit.plan command)
├── contracts/           # Phase 1 output (/speckit.plan command)
└── tasks.md             # Phase 2 output (/speckit.tasks command - NOT created by /speckit.plan)
```

### Source Code (repository root)
<!--
  ACTION REQUIRED: Replace the placeholder tree below with the concrete layout
  for this feature. Delete unused options and expand the chosen structure with
  real paths (e.g., apps/admin, packages/something). The delivered plan must
  not include Option labels.
-->

```text
src/
├── models/                 # Prisma-compatible schema models
├── services/               # Pull and push operation services
├── cli/                    # Command-line interface implementation
│   ├── pull-command.cj     # Pull command implementation
│   ├── push-command.cj     # Push command implementation
│   └── schema-parser.cj    # Schema parsing functionality
└── lib/                    # Core library components
    ├── schema-validator.cj # Schema validation logic
    ├── database-adapter.cj # Database abstraction layer
    └── prisma-compat.cj    # Prisma compatibility utilities

tests/
├── contract/               # Contract tests for Prisma compatibility
├── integration/            # Integration tests with real databases
└── unit/                   # Unit tests for individual components
```

**Structure Decision**: Single Cangjie project structure selected for the CLI tool implementation. The structure includes source code in src/ directory with logical separation of concerns (Prisma-compatible schema models, services for pull/push operations, CLI components, and core library functionality), with comprehensive test coverage in the tests/ directory. This structure supports the Prisma compatibility requirement while maintaining clean architecture.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |
