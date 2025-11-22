# Current Project Structure

This document describes the current structure of the UMI ORM project before refactoring.

## Root Directory
- cjpm.toml - Project configuration file
- umi.cj - Main module file
- README.md - Project documentation
- LICENSE - License information
- .gitignore - Git ignore patterns
- .gitattributes - Git attributes configuration
- Other configuration and documentation files

## Source Code Directory (src/)
The main source code is organized into several modules:

### Core Modules
- **api/** - API definitions and related functionality
- **cli/** - Command-line interface components
- **client/** - Client-side code
- **core/** - Core functionality including:
  - **api/** - Core API features
  - **codegen/** - Code generation engine and generators
  - **database/** - Database adapters and connection logic
  - **orm/** - ORM operations and components
  - **query/** - Query building functionality
  - **schema/** - Schema management
  - **sync/** - Synchronization components
- **i18n/** - Internationalization support with language-specific subdirectories
- **lib/** - Library utilities
- **models/** - Data models
- **monitoring/** - Monitoring and metrics
- **security/** - Security-related components
- **services/** - Various service implementations
- **sync/** - Synchronization functionality (additional sync components)
- **utils/** - Utility functions

## Examples Directory (examples/)
- **ai_friendly/** - AI-friendly examples
- **complete_examples/** - Complete example applications
- **database_configs/** - Database configuration examples
- **quickstart_schema_codegen/** - Quickstart schema code generation examples
- **schemas/** - Schema examples
- **sync_configs/** - Synchronization configuration examples

## Tests Directory (tests/)
- **acceptance/** - Acceptance tests
- **contract/** - Contract tests
- **HLT/** - High-level tests
- **integration/** - Integration tests with subdirectories for specific scenarios
- **LLT/** - Low-level tests
- **performance/** - Performance benchmarks
- **unit/** - Unit tests with subdirectories for different modules

## Other Important Directories
- **cangjie_docs/** - Cangjie language documentation
- **cangjie_runtime/** - Cangjie runtime components
- **cangjie_stdx/** - Cangjie standard library extensions
- **docs/** - Project documentation
- **prisma/** - Prisma-related files
- **sql_builder/** - SQL builder components
- **specs/** - Specifications for various features
- **backup/** - Backup of code before refactoring (created for this project)
- **target/** - Build artifacts (typically ignored by git)