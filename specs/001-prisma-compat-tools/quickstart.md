# Quickstart Guide: UMI-ORM Prisma-Compatible Schema Tools

## Overview
This guide provides instructions for setting up and implementing the UMI-ORM Prisma-compatible schema tools using the Cangjie programming language. The feature includes Prisma-compatible schema definition format, pull and push commands with Prisma-compatible parameters.

## Prerequisites
- Cangjie programming language (latest stable version)
- Access to Cangjie ecosystem libraries from https://gitcode.com/org/Cangjie-TPC/repos
- Database connectivity requirements for PostgreSQL, MySQL, SQLite, SQL Server, Oracle
- Understanding of Prisma schema format and command-line interface

## Setup Instructions

### 1. Environment Setup
1. Install the latest version of Cangjie programming language
2. Set up your Cangjie development environment
3. Configure access to Cangjie ecosystem libraries

### 2. Project Structure
The project follows a Cangjie CLI application structure with Prisma compatibility:
```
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

### 3. Implement Core Components

#### Prisma Schema Parser
- Implement schema parsing logic that follows Prisma format specification
- Handle Prisma-specific annotations and relationships
- Validate schema format against Prisma standards
- Support for datasource and generator blocks

#### Database Connection Handler
- Implement database connection logic supporting PostgreSQL, MySQL, SQLite, SQL Server, Oracle
- Create connection pooling and management utilities
- Handle connection parameters parsing from command line or schema file
- Ensure compatibility with Prisma's connection handling

#### Pull Command Implementation
1. Parse command line arguments (matching Prisma's db pull parameters)
2. Establish database connection
3. Extract database schema information
4. Generate Prisma-compatible schema definition file
5. Handle errors and provide appropriate feedback
6. Ensure generated schema matches Prisma format specification

#### Push Command Implementation
1. Parse command line arguments (matching Prisma's db push parameters)
2. Validate Prisma-compatible schema definition file
3. Establish database connection
4. Apply schema changes to database
5. Implement dry-run functionality
6. Handle errors and provide appropriate feedback
7. Ensure parameter compatibility with Prisma's push command

### 4. Testing Strategy
- Write unit tests for all components using Cangjie testing framework
- Implement contract tests for Prisma compatibility
- Create integration tests with actual database instances
- Test all supported database types against Prisma schema format
- Validate both pull and push operations thoroughly with Prisma-compatible parameters
- Verify command-line argument compatibility

### 5. API Contracts
- Define CLI command interfaces compatible with Prisma's db pull/push
- Specify command-line argument formats matching Prisma standards
- Document expected input/output formats
- Define error handling and reporting mechanisms

## Example Code Structure

### Basic Prisma Schema Model in Cangjie
```cangjie
// Example Prisma-compatible schema model
class PrismaModelDefinition {
    var name: String
    var fields: Array<PrismaFieldDefinition>
    var annotations: Array<PrismaAnnotation>
    
    func validate() -> Boolean {
        // Implement Prisma schema validation logic
    }
}
```

### Basic CLI Command Structure
```cangjie
// Example command structure in Cangjie with Prisma compatibility
class PullCommand {
    func execute(args: Array<String>) -> CommandResult {
        // Parse Prisma-compatible arguments
        // Validate inputs
        // Execute pull operation
        // Return appropriate result
    }
}
```

### Database Schema Extraction
```cangjie
// Example schema extraction logic
class DatabaseSchemaReader {
    func readSchema(connection: DatabaseConnection) -> PrismaCompatibleSchemaDefinition {
        // Connect to database
        // Query system tables for schema information
        // Map to Prisma-compatible SchemaDefinition format
        // Return result
    }
}
```

## Running Tests
Execute the full test suite using the Cangjie testing framework:
```bash
# Run all tests
cjtest --all

# Run specific test suites
cjtest --unit
cjtest --integration
cjtest --contract
```

## Prisma Compatibility Verification
1. Test schema generation against known Prisma schemas
2. Verify command-line parameter compatibility with Prisma's db pull/push
3. Validate error messages match Prisma's format and content
4. Confirm that generated schemas work with Prisma tools when applicable

## Deployment
1. Build the CLI application as a standalone executable
2. Package with all necessary dependencies
3. Verify cross-platform compatibility
4. Distribute through appropriate channels