# Feature Specification: UMI-ORM Prisma-Compatible Schema Tools

**Feature Branch**: `001-prisma-compat-tools`
**Created**: 2025年11月19日
**Status**: Draft
**Input**: User description: "完善当前项目umi-orm库的模式定义功能。1.实现兼容prisma orm库的模式定义文件格式，参考docs/uctoo/schema.prisma文件，即可以使用注解方式定义模式文件。每一个模式文件对应一个数据库 2.添加umi-orm pull命令行工具，实现与prisma orm库中npx prisma db pull相同的功能，即读取数据库的结构信息，通过数据库结构信息生成umi-orm的模式定义文件，命令行参数设计与npx prisma db pull参数兼容一致。3.添加umi-orm push命令行工具，实现与prisma orm库中npx prisma db push相同的功能，即从umi-orm的模式定义文件，推送修改数据库结构。命令行参数设计与npx prisma db push参数兼容一致"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Prisma-Compatible Schema Definition (Priority: P1)

As a developer familiar with Prisma ORM, I want to use a Prisma-compatible schema definition format with annotations so I can easily transition from Prisma to UMI-ORM. Each schema file should correspond to a single database and use annotation-based definitions that match the Prisma format.

**Why this priority**: This is foundational functionality that enables Prisma users to adopt UMI-ORM with minimal learning curve and migration effort.

**Independent Test**: This can be tested by creating schema files using the Prisma-compatible format and verifying they are properly parsed and validated by UMI-ORM.

**Acceptance Scenarios**:

1. **Given** a Prisma-compatible schema file in the format similar to docs/uctoo/schema.prisma, **When** I run UMI-ORM schema validation, **Then** the schema should be properly parsed and validated
2. **Given** a schema file with annotations, **When** I define database models using the format, **Then** all model relationships, constraints, and data types should be correctly represented

---

### User Story 2 - Pull Database Schema (Priority: P1)

As a developer, I want to use the `umi-orm pull` command with parameters compatible to `npx prisma db pull` to connect to an existing database and generate a Prisma-compatible schema definition file that matches the current database structure.

**Why this priority**: This allows developers to easily onboard existing databases into UMI-ORM using the familiar Prisma-compatible schema format.

**Independent Test**: This can be tested by connecting to a database with known structure and verifying that the `umi-orm pull` command generates a schema file compatible with Prisma format that accurately represents the database structure.

**Acceptance Scenarios**:

1. **Given** a database with existing tables, **When** I run `umi-orm pull` (matching prisma db pull parameters), as connection-string defined in schema file，some parameters can be default **Then** the command should generate a Prisma-compatible schema definition file that matches the database structure
2. **Given** a schema definition file has been generated, **When** I verify the generated schema, **Then** it should accurately represent all tables, columns, relationships, and constraints from the source database using Prisma-compatible format

---

### User Story 3 - Push Schema Changes (Priority: P1)

As a developer, I want to use the `umi-orm push` command with parameters compatible to `npx prisma db push` to apply changes from my Prisma-compatible schema definition file directly to the database, matching the behavior of Prisma's push command.

**Why this priority**: This provides the complementary capability to the pull feature, allowing developers to modify database schemas using the familiar Prisma format and push changes to the database.

**Independent Test**: This can be tested by modifying a Prisma-compatible schema definition file and using `umi-orm push` to apply the changes to a database, then verifying that the database structure has been updated appropriately.

**Acceptance Scenarios**:

1. **Given** a modified Prisma-compatible schema definition file, **When** I run `umi-orm push` (matching prisma db push parameters), as connection-string defined in schema file，some parameters can be default **Then** the database should be updated to match the schema definition
2. **Given** a database that differs from the schema file, **When** I run the push command with prisma-compatible parameters, **Then** the database should be modified to match the schema without data loss in existing tables

---

### Edge Cases

- What happens when the database connection fails during pull or push operations?
- How does the system handle database authentication issues?
- What occurs when there are permission limitations on the database objects?
- How does the system handle unsupported database types or versions?
- What happens when schema changes would result in data loss?
- How does the system handle conflicts between the current database state and the intended schema?
- What if a schema file uses Prisma-specific features that don't map directly to UMI-ORM capabilities?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST support Prisma-compatible schema definition file format with annotations similar to docs/uctoo/schema.prisma
- **FR-002**: System MUST provide a `umi-orm pull` command with parameters compatible to `npx prisma db pull` that generates Prisma-compatible schema files
- **FR-003**: System MUST provide a `umi-orm push` command with parameters compatible to `npx prisma db push` that applies schema changes from Prisma-compatible files
- **FR-004**: Users MUST be able to specify database connection parameters using the same parameter names and format as Prisma's db pull/push commands
- **FR-005**: System MUST support common database types (PostgreSQL, MySQL, SQLite, SQL Server, Oracle) for both pull and push operations
- **FR-006**: System MUST preserve table relationships, constraints, indexes, and data types in the generated Prisma-compatible schema format
- **FR-007**: System MUST provide clear error messages when pull or push operations fail due to connection issues, permissions, or schema conflicts
- **FR-008**: System MUST validate Prisma-compatible schema definitions before attempting to push changes to the database
- **FR-009**: Each schema file MUST correspond to a single database as specified in the requirements
- **FR-010**: System MUST maintain compatibility with Prisma's command-line argument format for both pull and push operations

### Key Entities

- **Prisma-Compatible Schema Definition**: A structured representation of database objects in Prisma-compatible format with annotations
- **Database Connection**: Represents the connection configuration needed to access a database (URL, credentials, host, port, etc.)
- **Pull Operation**: The process of reading database metadata and generating a Prisma-compatible schema definition file
- **Push Operation**: The process of applying a Prisma-compatible schema definition to modify a database structure
- **Schema Validator**: Component that validates Prisma-compatible schema definitions for correctness and compatibility

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Developers can generate Prisma-compatible schema definition files from existing databases with 95% accuracy for common database structures
- **SC-002**: The pull command with Prisma-compatible parameters should complete within 30 seconds for databases with up to 100 tables
- **SC-003**: The push command with Prisma-compatible parameters should apply schema changes to a database within 60 seconds for typical schema modifications
- **SC-004**: 90% of Prisma users can successfully use the pull command to migrate their existing databases to UMI-ORM without requiring additional configuration
- **SC-005**: The system supports at least 4 major database types (PostgreSQL, MySQL, SQLite, SQL Server) for both pull and push operations with Prisma-compatible schema format
- **SC-006**: The command-line parameters for pull and push operations match 95% of Prisma's parameter names and functionality
- **SC-007**: Generated schema files are 100% compatible with the Prisma schema format as shown in docs/uctoo/schema.prisma