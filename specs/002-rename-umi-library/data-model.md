# Data Model: Rename Umi-ORM Library to Umi

## Entities

### UMI Library
- **Description**: The ORM library that will be renamed from "umi-orm" to "umi", containing all ORM functionality
- **Fields/Attributes**: 
  - Library name: string (from "umi-orm" to "umi")
  - Functionality: all existing ORM capabilities remain unchanged
- **Relationships**: Core component that everything else depends on

### Command Line Interface
- **Description**: The tooling that users interact with, which will change from "umi-orm" commands to "umi" commands
- **Fields/Attributes**:
  - Command prefix: string (from "umi-orm" to "umi")
  - Functionality: all existing CLI features remain unchanged
- **Relationships**: Interfaces with the core UMI Library

### Documentation
- **Description**: All instructional materials, examples, and guides that reference the library name
- **Fields/Attributes**:
  - Content: text that references the library
  - Format: various formats (Markdown, tutorials, examples)
- **Relationships**: References the UMI Library

### Database Connections
- **Description**: Standard database connections (PostgreSQL, MySQL, SQLite, etc.) with appropriate error handling for connection failures
- **Fields/Attributes**:
  - Connection types: PostgreSQL, MySQL, SQLite, SQL Server, Oracle
  - Error handling: appropriate handling for connection failures
- **Relationships**: Used by the UMI Library for ORM functionality

## Validation Rules

1. All import statements must change from `umi.orm` to `umi.`
2. All command-line tool names must change from `umi-orm` to `umi`
3. All references to `umi.orm`, `umi-orm`, and `umi_orm` (in any case) must be replaced with `umi`
4. All functionality must remain operational after the rename