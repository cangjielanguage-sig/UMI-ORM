# Research: UMI-ORM Database Schema Tools in Cangjie

## Research Summary

This research document covers the key technical decisions needed to implement the UMI-ORM database schema tools (pull and push commands) using the Cangjie programming language, with no dependencies on other programming languages.

## Decision 1: Cangjie ORM Framework Selection
- **Decision**: Use Cangjie ORM library for schema operations
- **Rationale**: The user specified using Cangjie programming language exclusively and leveraging existing Cangjie ecosystem libraries. This aligns with the constraint of no dependencies on other programming languages.
- **Alternatives considered**: 
  - Implementing database connections directly using Cangjie database drivers
  - Using a polyglot approach with FFI calls to existing ORM libraries
  - Creating a new ORM from scratch in Cangjie
  
## Decision 2: Database Driver Support
- **Decision**: Validate availability of Cangjie database drivers for PostgreSQL, MySQL, SQLite, SQL Server, and Oracle
- **Rationale**: The feature specification requires support for common database types. We need to ensure these databases have Cangjie-compatible drivers available in the Cangjie ecosystem.
- **Alternatives considered**:
  - Limiting to a subset of databases if full support isn't available in Cangjie
  - Using Cangjie's foreign function interface to leverage existing database drivers from other ecosystems (violates constraint of no other programming languages)

## Decision 3: Command-Line Interface Framework
- **Decision**: Use Cangjie's CLI framework or implement a custom CLI solution in Cangjie
- **Rationale**: The feature requires CLI tools for both pull and push operations. This must be implemented in Cangjie to comply with the exclusive use constraint.
- **Alternatives considered**:
  - Leveraging existing CLI frameworks from other languages (violates constraint)
  - Building a minimal CLI using Cangjie's standard library

## Decision 4: Schema Definition Format
- **Decision**: Define the schema definition format compatible with UMI-ORM but implemented in Cangjie
- **Rationale**: The pull command needs to generate schema definition files, and the push command needs to consume them. This format needs to be properly defined for the Cangjie implementation.
- **Alternatives considered**:
  - Using Prisma's schema format as a reference
  - Creating a new schema definition format specific to UMI-ORM

## Decision 5: Cross-Platform Compatibility
- **Decision**: Ensure the Cangjie implementation works across Windows, macOS, and Linux platforms
- **Rationale**: CLI tools need to be cross-platform to serve the broadest user base
- **Alternatives considered**:
  - Targeting a single platform initially
  - Using platform-specific implementations (would increase complexity)

## Decision 6: Cangjie Ecosystem Libraries Assessment
- **Decision**: Evaluate available libraries from https://gitcode.com/org/Cangjie-TPC/repos to determine which can be leveraged
- **Rationale**: To efficiently implement the solution while following the constraint to use existing Cangjie ecosystem libraries
- **Alternatives considered**:
  - Developing all components from scratch
  - Requesting new libraries to be developed in the Cangjie ecosystem

## Key Findings
1. Cangjie is a relatively new programming language developed by Huawei, with growing ecosystem support
2. Database connectivity in Cangjie likely requires specific database drivers that may have varying maturity levels
3. CLI framework capabilities in Cangjie need to be assessed for command parsing and argument handling
4. The performance goals (30-60 seconds) may require optimizing database connection and schema parsing operations in Cangjie

## Next Steps
1. Identify the specific Cangjie libraries needed for database connectivity
2. Verify the existence of required database drivers in the Cangjie ecosystem
3. Prototype basic database connection and schema extraction in Cangjie
4. Define the schema definition format for UMI-ORM
5. Implement a minimal proof-of-concept for the pull command