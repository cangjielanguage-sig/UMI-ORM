# UMI-ORM - Comprehensive Documentation

## Table of Contents
1. [Introduction](#introduction)
2. [Installation](#installation)
3. [Quick Start](#quick-start)
4. [Schema Definition](#schema-definition)
5. [Code Generation](#code-generation)
6. [Multi-Database Access](#multi-database-access)
7. [Data Synchronization](#data-synchronization)
8. [AI-Friendly API Design](#ai-friendly-api-design)
9. [Performance Considerations](#performance-considerations)
10. [Security and Authentication](#security-and-authentication)
11. [Monitoring and Alerts](#monitoring-and-alerts)
12. [CLI Usage](#cli-usage)
13. [Examples](#examples)
14. [API Reference](#api-reference)
15. [Troubleshooting](#troubleshooting)
16. [Contributing](#contributing)

## 1. Introduction

UMI-ORM (Universal Model Interface ORM) is an AI-driven ORM system built for the Cangjie programming language. It provides a unified interface for accessing multiple database types including MySQL, PostgreSQL, SQLite, Oracle, MSSQL, and MongoDB.

Key features:
- **Schema-driven development**: Define your data model once, generate code for multiple languages
- **Multi-database support**: Same business logic works across different database backends
- **Real-time synchronization**: Distributed data synchronization with conflict resolution
- **AI-friendly design**: Consistent, predictable APIs optimized for AI code generation
- **Performance focused**: Optimized for low latency and high throughput
- **Security aware**: Built-in authentication, authorization, and RBAC support

## 2. Installation

### Prerequisites
- Cangjie 0.53.4 or later
- Git for version control

### Installing UMI-ORM

```toml
# In your cjpm.toml
[dependencies]
umi_orm = "^1.0.0"
sql_builder = "^0.53.4"
httpclient4cj = "^0.53.4"
```

Or install via CLI:

```bash
cjpm install umi-orm
```

## 3. Quick Start

### Basic Usage

```cangjie
import umi_orm.core.*
import umi_orm.core.database.*
import umi_orm.core.schema.*

// Define a database configuration
let dbConfig = DatabaseConfig(
    type: .PostgreSQL,
    host: "localhost",
    port: 5432,
    database: "myapp",
    username: "user",
    password: "password",
    poolSize: 10
)

// Create ORM client
let ormClient = ORMClient(config: dbConfig)
try await ormClient.initialize()

// Define a simple schema
let userSchema = Schema(
    name: "UserSchema",
    version: "1.0.0",
    description: "User management schema",
    entities: [
        EntitySchema(
            name: "User",
            description: "User entity",
            fields: [
                FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                FieldSchema(name: "username", type: .String, isRequired: true, isUnique: true, maxLength: 50),
                FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                FieldSchema(name: "isActive", type: .Boolean, isRequired: true, defaultValue: true),
                FieldSchema(name: "createdAt", type: .DateTime, isRequired: true, defaultValue: DateTime.now())
            ],
            primaryKey: ["id"],
            indexes: [
                IndexSchema(name: "idx_user_username", fields: ["username"], isUnique: true),
                IndexSchema(name: "idx_user_email", fields: ["email"], isUnique: true)
            ],
            constraints: [
                ConstraintSchema(
                    name: "chk_email_format",
                    type: .Check,
                    fields: ["email"],
                    expression: "email LIKE '%@%.%'",
                    description: "Email must have valid format"
                )
            ],
            relationships: []
        )
    ],
    enums: [],
    relationships: []
)

// Use the client to perform operations
try await ormClient.create(schema: userSchema)

// Insert a user
let userId = try await ormClient.insert(
    entity: [
        "username": "janedoe",
        "email": "jane@example.com",
        "isActive": true
    ],
    into: "users"
)

// Query users
let result = try await ormClient.findAll(tableName: "users")
print("Found \(result.size) users")

// Update user
try await ormClient.update(
    entity: ["isActive": false],
    in: "users",
    where: "id = ?",
    params: [String(userId)]
)

// Clean up
try await ormClient.close()
```

## 4. Schema Definition

### Schema Structure
A UMI-ORM schema contains:
- **Entities**: Data models with fields
- **Enums**: Enumerated values
- **Relationships**: Relations between entities
- **Constraints**: Validation and business rules

### Field Types
UMI-ORM supports these field types:
- `String`: Text with specified length
- `Integer`: Signed 32-bit integer
- `Long`: Signed 64-bit integer
- `Float`: 32-bit floating point
- `Double`: 64-bit floating point
- `Boolean`: True/false values
- `DateTime`: Combined date and time
- `Date`: Date only
- `Time`: Time only
- `UUID`: Universally unique identifier
- `Binary`: Binary data
- `Json`: JSON structures
- `Array<ElementType>`: Collections of elements
- `Map<KeyType,ValueType>`: Key-value mappings
- `Custom(typeName)`: Custom field types

### Example Schema Definition
```json
{
  "name": "ProductCatalog",
  "version": "1.0.0",
  "description": "Product catalog schema",
  "entities": [
    {
      "name": "Product",
      "description": "Product information",
      "fields": [
        {
          "name": "id",
          "type": "Long",
          "isRequired": true,
          "isPrimaryKey": true,
          "isAutoIncrement": true
        },
        {
          "name": "name",
          "type": "String",
          "maxLength": 200,
          "isRequired": true
        },
        {
          "name": "price",
          "type": "Decimal",
          "precision": 10,
          "scale": 2,
          "isRequired": true,
          "minimum": 0.0
        },
        {
          "name": "createdAt",
          "type": "DateTime",
          "isRequired": true
        }
      ],
      "primaryKey": ["id"],
      "indexes": [
        {
          "name": "idx_product_name",
          "fields": ["name"],
          "isUnique": false
        }
      ],
      "constraints": [
        {
          "name": "chk_product_price_positive",
          "type": "Check",
          "fields": ["price"],
          "expression": "price >= 0",
          "description": "Product price must be non-negative"
        }
      ],
      "relationships": []
    }
  ],
  "enums": [],
  "relationships": []
}
```

## 5. Code Generation

### Auto-generation Process
UMI-ORM can generate type-safe code for:
- Cangjie (primary)
- TypeScript
- JavaScript
- Python
- Java

### Usage
```bash
# Generate code for a schema
umi-orm generate schema --input ./schemas/ProductCatalog.json --output ./generated --lang cangjie

# Generate for multiple languages
umi-orm generate schema --input ./schemas/ProductCatalog.json --output ./generated --lang cangjie,typescript,java
```

### Generated Code Features
- Type-safe model classes
- Validation methods
- Documentation comments
- CRUD operations
- Relationship mappings

## 6. Multi-Database Access

### Supported Database Types
- `MySQL`: MySQL database systems
- `PostgreSQL`: PostgreSQL database systems
- `SQLite`: SQLite file-based database
- `Oracle`: Oracle database
- `MSSQL`: Microsoft SQL Server
- `MongoDB`: MongoDB document database

### Database Configuration
```cangjie
let dbConfig = DatabaseConfig(
    type: .MySQL,
    host: "localhost",
    port: 3306,
    database: "myapp",
    username: "user",
    password: "password",
    options: [
        "charset": "utf8mb4",
        "collation": "utf8mb4_unicode_ci"
    ],
    poolSize: 10
)
```

### Unified API
The same API works across all supported database types:

```cangjie
// Query interface
let users = try await ormClient
    .query("User")  // Unified query interface
    .where("isActive", .Equals, true)
    .orderBy("name", .Ascending)
    .limit(100)
    .findAll()

// Direct operations
let user = try await ormClient.findById(type: User.self, id: 123)
```

## 7. Data Synchronization

### Sync Types
- `FullSync`: Complete data transfer
- `IncrementalSync`: Transfer only changes since last sync
- `RealTimeSync`: Near real-time replication

### Sync Configuration
```cangjie
let syncConfig = SyncConfig(
    batchSize: 1000,
    maxRetries: 3,
    conflictResolution: .LastWriteWins,
    enableChangeDetection: true,
    syncInterval: Duration.minutes(5)
)
```

### Sync Operations
```cangjie
let syncOp = SyncOperation(
    id: "user_sync_001",
    type: .IncrementalSync,
    source: "source_db_config",
    target: "target_db_config",
    status: .Pending
)

let result = try await syncEngine.performSync(operation: syncOp)
```

### Conflict Resolution
UMI-ORM resolves conflicts using:
- `LastWriteWins`: Use most recent timestamp
- `SourceWins`: Always prefer source data
- `TargetWins`: Always prefer target data
- `Manual`: Flag for manual resolution
- `Merge`: Attempt to intelligently merge values

## 8. AI-Friendly API Design

### Consistent Naming Conventions
- `camelCase` for method names
- `PascalCase` for class names
- Predictable method signatures
- Standardized error responses

### Structured Error Responses
```cangjie
public class ErrorResponse {
    public let code: String
    public let message: String
    public let details: HashMap<String, Any>
    public let resolutionHints: Array<String>
    public let documentationLink: String?
    public let timestamp: DateTime
}
```

### Predictable Behavior
- Method chaining support
- Consistent return types
- Standardized operation patterns
- Comprehensive documentation

## 9. Performance Considerations

### Performance Targets
- `<200ms` p95 query latency
- `1000+ concurrent connections`
- `95% of sync operations` complete within 3 seconds
- `<500ms` real-time sync latency target

### Performance Optimization
```cangjie
let config = PerformanceConfig(
    queryCacheEnabled: true,
    queryCacheSize: 1000,
    resultCacheEnabled: true,
    connectionTimeout: Duration.seconds(30),
    commandTimeout: Duration.minutes(1),
    enableProfiling: true,
    slowQueryThreshold: Duration.milliseconds(500),
    maxConcurrentOperations: 10,
    bulkInsertBatchSize: 1000
)
```

### Monitoring Performance
UMI-ORM includes built-in monitoring for tracking performance metrics and identifying bottlenecks.

## 10. Security and Authentication

### Role-Based Access Control (RBAC)
UMI-ORM includes built-in RBAC support:

```cangjie
let authService = AuthService(
    tokenManager: JwtTokenManager(),
    userDao: UserDao(),
    config: AuthConfig()
)

let result = try await authService.authenticate(
    username: "user",
    password: "password"
)

if result.success, let token = result.token {
    // Use token for authenticated requests
    print("Authentication successful")
}
```

### JWT Implementation
UMI-ORM supports JWT-based authentication with configurable algorithms and expiration.

### Permissions
Fine-grained permission system supports complex access control rules.

## 11. Monitoring and Alerts

### Alert System
UMI-ORM includes comprehensive monitoring for:
- Latency exceeding targets
- Sync operation failures
- High error rates
- Low throughput

### Configuration
```cangjie
let alertConfig = AlertConfig(
    latencyThreshold: Duration.milliseconds(500),
    errorRateThreshold: 5.0,  // percent
    throughputThreshold: 1000.0,  // ops/sec
    enableNotifications: true,
    notificationChannels: [.Log, .Email(address: "admin@example.com")],
    alertCooldown: Duration.seconds(30)
)
```

## 12. CLI Usage

UMI-ORM provides a comprehensive CLI for all operations:

```bash
# Schema operations
umi-orm schema init --name myapp --database postgresql
umi-orm schema validate --file ./schemas/myapp.json
umi-orm schema generate --schema ./schemas/myapp.json --lang cangjie

# Query operations
umi-orm query select --table users --where "active = true" --limit 10
umi-orm query insert --table users --data "name=John,email=john@example.com"
umi-orm query update --table users --set "active=false" --where "id = 1"
umi-orm query delete --table users --where "id = 1"

# Sync operations
umi-orm sync start --source mysql://... --target postgresql://... --type incremental
umi-orm sync status --operation sync_op_id
umi-orm sync list --status running

# Admin operations
umi-orm admin config --get database.poolSize
umi-orm admin stats --type sync
umi-orm admin health
```

## 13. Examples

### Complete Example Applications
Located in `examples/complete_examples/`
- Simple CRUD application
- Multi-database synchronization
- Real-time sync implementation
- Performance optimization patterns

### Quickstart Examples
Located in `examples/quickstart/`
- Basic schema definition
- Code generation workflow
- Database operation patterns

### AI Generation Examples
Located in `examples/ai_friendly/`
- Examples optimized for AI code generation
- Predictable patterns and consistent structures

## 14. API Reference

### Core ORM API
- `ORMClient`: Main client interface
- `QueryBuilder`: Fluent query building
- `SyncEngine`: Data synchronization
- `SchemaManager`: Schema management

### Database Adapters
- `MySQLAdapter`: MySQL-specific operations
- `PostgreSQLAdapter`: PostgreSQL-specific operations
- `SQLiteAdapter`: SQLite-specific operations
- `MongoDBAdapter`: MongoDB-specific operations

### Error Handling
- `DatabaseError`: Database-specific errors
- `SyncError`: Synchronization errors
- `SchemaError`: Schema-related errors

### Configuration
- `DatabaseConfig`: Database connection settings
- `SyncConfig`: Synchronization settings
- `PerformanceConfig`: Performance settings
- `AuthConfig`: Authentication settings

## 15. Troubleshooting

### Common Issues
- **Connection refused**: Check DB hostname, port, credentials, and network connectivity
- **Latency issues**: Increase connection pool size, optimize queries, add indexes
- **Sync conflicts**: Implement appropriate conflict resolution strategies
- **Performance degradation**: Review for N+1 queries, inefficient operations

### Debug Information
To get more detailed information for debugging:
1. Enable verbose logging with `--verbose` flag
2. Check application logs in `./logs/`
3. Use the `umi-orm debug` command to gather diagnostics
4. Monitor performance metrics with the analytics API

### Getting Help
- Check the documentation at `docs/`
- Review example implementations in `examples/`
- Submit issues to the UMI-ORM GitHub repository

## 16. Contributing

We welcome contributions to UMI-ORM! Please:
1. Fork the repository
2. Create a feature branch
3. Implement your changes
4. Add/update tests
5. Submit a pull request

For major changes, please open an issue first to discuss what you'd like to change.

## Performance Requirements Summary

- **Schema Generation Time**: < 30 seconds for generation engine, < 5 minutes total (SC-001: 5 min total)
- **AI Code Accuracy**: 40% improvement over baseline (SC-002)
- **Database Performance**: 1000 concurrent connections, p95 < 200ms (SC-003) 
- **Sync Performance**: 95% of syncs complete within 3 seconds (SC-004)
- **Developer Efficiency**: 60% improvement over traditional database operations (SC-005)
- **Database Coverage**: Support for 6+ database types (SC-006)
- **Operation Reliability**: 99.9% success rate with retry mechanisms (SC-007)
- **Documentation Coverage**: 90% of common use examples (SC-008)

## License

Licensed under the MIT License.