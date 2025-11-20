# Quickstart Guide: UMI-ORM Database Schema Tools

## Overview
This guide provides instructions for setting up and implementing the UMI-ORM database schema tools (pull and push commands) using the Cangjie programming language.

## Prerequisites
- Cangjie programming language (latest stable version)
- Access to Cangjie ecosystem libraries from https://gitcode.com/org/Cangjie-TPC/repos
- Database connectivity requirements for PostgreSQL, MySQL, SQLite, SQL Server, Oracle
- Development environment with appropriate Cangjie tooling

## Setup Instructions

### 1. Environment Setup
1. Install the latest version of Cangjie programming language
2. Set up your Cangjie development environment
3. Configure access to Cangjie ecosystem libraries

### 2. Project Structure
The project follows a standard Cangjie CLI application structure:
```
src/
├── models/          # Data models (DatabaseConnection, SchemaDefinition, etc.)
├── services/        # Business logic (PullService, PushService)
├── cli/             # Command-line interface implementation
└── lib/             # Core library functionality

tests/
├── contract/        # Contract tests
├── integration/     # Integration tests with actual databases
└── unit/            # Unit tests
```

### 3. Implement Core Components

#### Database Connection Handler
- Implement database connection logic supporting PostgreSQL, MySQL, SQLite, SQL Server, Oracle
- Create connection pooling and management utilities
- Handle connection parameters parsing from command line or environment variables

#### Schema Parser/Generator
- Implement schema extraction from database metadata
- Create schema definition file generation logic
- Implement validation for schema definition format

#### Pull Command Implementation
1. Parse command line arguments (database URL, output file, options)
2. Establish database connection
3. Extract database schema information
4. Generate UMI-ORM schema definition file
5. Handle errors and provide appropriate feedback

#### Push Command Implementation
1. Parse command line arguments (database URL, schema file, options)
2. Validate schema definition file
3. Establish database connection
4. Apply schema changes to database
5. Implement dry-run functionality
6. Handle errors and provide appropriate feedback

### 4. Testing Strategy
- Write unit tests for all components using Cangjie testing framework
- Implement contract tests for API boundaries
- Create integration tests with actual database instances
- Test all supported database types
- Validate both pull and push operations thoroughly

### 5. API Contracts
- Define CLI command interfaces
- Specify command-line argument formats
- Document expected input/output formats
- Define error handling and reporting mechanisms

## Example Code Structure

### Basic CLI Command Structure
```cangjie
// Example command structure in Cangjie
class PullCommand {
    func execute(args: Array<String>) -> CommandResult {
        // Parse arguments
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
    func readSchema(connection: DatabaseConnection) -> SchemaDefinition {
        // Connect to database
        // Query system tables for schema information
        // Map to SchemaDefinition format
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

## Deployment
1. Build the CLI application as a standalone executable
2. Package with all necessary dependencies
3. Verify cross-platform compatibility
4. Distribute through appropriate channels