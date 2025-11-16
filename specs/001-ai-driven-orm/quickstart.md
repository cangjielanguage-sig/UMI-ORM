# Quickstart Guide: UMI-ORM

**Branch**: `001-ai-driven-orm` | **Date**: 2025-11-16
**Target Audience**: Developers integrating UMI-ORM into Cangjie applications

## Installation

### 1. Add Dependencies to Project

```cangjie
// cjpm.toml
[package]
name = "my-app"
version = "0.1.0"
dependencies = [
    { name = "umi-orm", version = "1.0.0" },
    { name = "sql_builder", version = "0.53.4" },
    { name = "httpclient4cj", version = "0.53.4" }
]
```

### 2. Import UMI-ORM

```cangjie
import umi_orm.*
import umi_orm.query.*
import umi_orm.sync.*
```

## Basic Setup

### 1. Initialize ORM

```cangjie
// Create database configuration
let config = DatabaseConfig(
    type: DatabaseType.PostgreSQL,
    host: "localhost",
    port: 5432,
    database: "myapp",
    username: "user",
    password: "password",
    options: [:],
    poolSize: 10
)

// Initialize ORM instance
let orm = UMIORM(config: config)
try {
    await orm.initialize()
} catch {
    print("Failed to initialize ORM: ${error}")
}
```

### 2. Define Schema

```cangjie
// Create schema definition
let schema = Schema(
    name: "myapp",
    version: "1.0.0",
    tables: [
        Table(
            name: "users",
            fields: [
                Field(name: "id", type: FieldType.Long, nullable: false),
                Field(name: "username", type: FieldType.String(maxLength: 50), nullable: false, unique: true),
                Field(name: "email", type: FieldType.String(maxLength: 255), nullable: false, unique: true),
                Field(name: "created_at", type: FieldType.DateTime, nullable: false),
                Field(name: "updated_at", type: FieldType.DateTime, nullable: false)
            ],
            primaryKey: ["id"],
            indexes: [
                Index(name: "idx_username", fields: ["username"], unique: true)
            ],
            constraints: [
                Constraint(name: "username_length", type: ConstraintType.Check, expression: "LENGTH(username) >= 3")
            ]
        ),
        Table(
            name: "posts",
            fields: [
                Field(name: "id", type: FieldType.Long, nullable: false),
                Field(name: "title", type: FieldType.String(maxLength: 255), nullable: false),
                Field(name: "content", type: FieldType.String, nullable: false),
                Field(name: "author_id", type: FieldType.Long, nullable: false),
                Field(name: "created_at", type: FieldType.DateTime, nullable: false),
                Field(name: "updated_at", type: FieldType.DateTime, nullable: false)
            ],
            primaryKey: ["id"],
            foreignKeys: [
                ForeignKey(
                    name: "fk_posts_author",
                    fields: ["author_id"],
                    referencedTable: "users",
                    referencedFields: ["id"]
                )
            ]
        )
    ],
    relationships: [
        Relationship(
            name: "user_posts",
            type: RelationshipType.OneToMany,
            fromTable: "users",
            fromFields: ["id"],
            toTable: "posts",
            toFields: ["author_id"]
        )
    ]
)
```

## Basic CRUD Operations

### 1. Create (Insert)

```cangjie
// Single insert
let newUser = [
    "username": "john_doe",
    "email": "john@example.com",
    "created_at": DateTime.now(),
    "updated_at": DateTime.now()
]

let userId = try await orm.insert("users", data: newUser)
print("Created user with ID: ${userId}")

// Batch insert
let users = [
    ["username": "alice", "email": "alice@example.com", "created_at": DateTime.now(), "updated_at": DateTime.now()],
    ["username": "bob", "email": "bob@example.com", "created_at": DateTime.now(), "updated_at": DateTime.now()]
]

let userIds = try await orm.insertBatch("users", data: users)
print("Created users with IDs: ${userIds}")
```

### 2. Read (Query)

```cangjie
// Simple query
let users = try await orm.query("users")
    .where("active", .equals, true)
    .orderBy("username", .ascending)
    .limit(10)
    .all()

// Query with joins
let postsWithAuthors = try await orm.query("posts")
    .select("posts.*", "users.username as author_name")
    .join("users", "posts.author_id", "=", "users.id")
    .where("posts.created_at", .greaterThan, DateTime.now().subtract(days: 30))
    .orderBy("posts.created_at", .descending)
    .all()

// Single record
let user = try await orm.query("users")
    .where("id", .equals, userId)
    .first()

// Count records
let userCount = try await orm.query("users")
    .where("active", .equals, true)
    .count()
```

### 3. Update

```cangjie
// Single update
let updatedRows = try await orm.query("users")
    .where("id", .equals, userId)
    .update(["last_login": DateTime.now()])

// Batch update
let updatedCount = try await orm.query("users")
    .where("last_login", .lessThan, DateTime.now().subtract(days: 30))
    .update(["active": false])
```

### 4. Delete

```cangjie
// Single delete
let deletedRows = try await orm.query("users")
    .where("id", .equals, userId)
    .delete()

// Batch delete
let deletedCount = try await orm.query("users")
    .where("active", .equals, false)
    .where("created_at", .lessThan, DateTime.now().subtract(years: 1))
    .delete()
```

## Advanced Features

### 1. Transactions

```cangjie
try await orm.transaction { tx in
    // Create user
    let userId = try await tx.insert("users", data: userData)
    
    // Create post for user
    let postData = [
        "title": "First Post",
        "content": "Hello, World!",
        "author_id": userId,
        "created_at": DateTime.now(),
        "updated_at": DateTime.now()
    ]
    try await tx.insert("posts", data: postData)
    
    // Transaction will be committed automatically
    print("User and post created successfully")
} catch {
    print("Transaction failed: ${error}")
    // Transaction will be rolled back automatically
}
```

### 2. Data Synchronization

```cangjie
// Configure sync between databases
let syncConfig = SyncConfig(
    source: DatabaseConfig(type: .MySQL, host: "source.db", /* ... */),
    target: DatabaseConfig(type: .PostgreSQL, host: "target.db", /* ... */),
    conflictResolution: ConflictResolution.LastWriteWins,
    batchSize: 1000,
    syncInterval: Duration.seconds(30)
)

// Create sync manager
let syncManager = SyncManager(config: syncConfig)

// Start continuous synchronization
try await syncManager.startSync(tables: ["users", "posts"])

// Perform one-time sync
let result = try await syncManager.syncOnce(table: "users")
print("Synced ${result.syncedCount} records, ${result.conflictCount} conflicts")
```

### 3. AI-Friendly Query Building

```cangjie
// Fluent query building (AI-friendly)
let complexQuery = orm.query("posts")
    .select("posts.title", "posts.created_at", "users.username")
    .join("users", "posts.author_id", "=", "users.id")
    .where("posts.created_at", .greaterThan, DateTime.now().subtract(days: 7))
    .where("users.active", .equals, true)
    .groupBy("posts.author_id")
    .having("COUNT(posts.id)", .greaterThan, 5)
    .orderBy("COUNT(posts.id)", .descending)
    .limit(20)

// Query is type-safe and can be easily generated by AI
let results = try await complexQuery.all()
```

## CLI Usage

### 1. Initialize Project

```bash
# Initialize new ORM project
umi init --name myapp --database PostgreSQL

# Generate client code from schema
umi generate --input schema.json --output src/models/

# Run database migrations
umi migrate up

# Create new migration
umi migrate create add_user_table
```

### 2. Data Operations

```bash
# Sync data between databases
umi sync --source mysql://user:pass@source/db --target postgres://user:pass@target/db

# Export data
umi export --table users --format json --output users.json

# Import data
umi import --table users --input users.json --format json

# Validate schema
umi validate --schema schema.json
```

### 3. Testing

```bash
# Run all tests
umi test

# Run specific test suite
umi test --unit
umi test --integration
umi test --performance

# Generate test report
umi test --report junit --output test-results.xml
```

## Error Handling

### 1. Common Error Types

```cangjie
do {
    let result = try await orm.query("users").where("id", .equals, userId).first()
} catch UMIORMError.recordNotFound {
    print("User not found")
} catch UMIORMError.databaseConnection {
    print("Database connection failed")
} catch UMIORMError.queryError(let message) {
    print("Query error: ${message}")
} catch {
    print("Unexpected error: ${error}")
}
```

### 2. Validation Errors

```cangjie
let userData = [
    "username": "",  // Invalid: empty string
    "email": "invalid-email"  // Invalid: bad format
]

do {
    let userId = try await orm.insert("users", data: userData)
} catch UMIORMError.validationError(let errors) {
    for error in errors {
        print("Validation error in field '${error.field}': ${error.message}")
    }
}
```

## Performance Tips

### 1. Query Optimization

```cangjie
// Use indexes effectively
let users = try await orm.query("users")
    .where("email", .equals, "user@example.com")  // Uses index
    .where("active", .equals, true)               // Uses index
    .limit(100)                                   // Limits result set
    .all()

// Batch operations for better performance
let batchUpdates = users.map { user in
    ("id": user["id"], "last_seen": DateTime.now())
}

try await orm.updateBatch("users", data: batchUpdates)
```

### 2. Connection Management

```cangjie
// Configure connection pool for optimal performance
let config = DatabaseConfig(
    // ... other config
    poolSize: 20,           // Adjust based on load
    connectionTimeout: Duration.seconds(30),
    idleTimeout: Duration.minutes(5)
)
```

## Next Steps

1. **Explore Schema Definition**: Learn about advanced schema features like enums, arrays, and custom types
2. **Security Configuration**: Set up role-based access control and authentication
3. **Performance Tuning**: Configure caching, optimize queries, and monitor performance
4. **Integration Testing**: Write comprehensive tests for your data layer
5. **Production Deployment**: Configure production settings and monitoring

## Additional Resources

- [API Reference Documentation](https://umi-orm.dev/docs/api)
- [Schema Definition Guide](https://umi-orm.dev/docs/schema)
- [Migration Guide](https://umi-orm.dev/docs/migrations)
- [Performance Best Practices](https://umi-orm.dev/docs/performance)
- [Security Configuration](https://umi-orm.dev/docs/security)