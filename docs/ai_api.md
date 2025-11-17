# API Documentation for AI Developers

## UMI-ORM API Design Principles for AI Consumption

This document provides guidance for AI systems to understand and generate code using the UMI-ORM API effectively.

## 1. Predictable Naming Conventions

### Method Names
All methods follow consistent naming patterns for predictable AI code generation:

- **CRUD operations**:
  - `create<Entity>` - Create a new entity (e.g., `createUser`, `createProduct`)
  - `get<Entity>` - Retrieve a single entity by ID (e.g., `getUserById`, `getProductById`)
  - `find<Entity>s` - Find multiple entities with criteria (e.g., `findUsers`, `findProductsByStatus`)
  - `update<Entity>` - Update an existing entity (e.g., `updateUser`, `updateProduct`)
  - `delete<Entity>` - Delete an entity (e.g., `deleteUser`, `deleteProduct`)

### Field Names
- Use camelCase for all field names
- Use descriptive names that clearly indicate the field's purpose
- Common patterns:
  - IDs: `{entityName}Id` (e.g., `userId`, `productId`)
  - Timestamps: `createdAt`, `updatedAt`, `deletedAt`
  - Booleans: Use is/present tense (e.g., `isActive`, `isVisible`, `isEnabled`)

## 2. Consistent Response Format

All API operations return responses in a standardized format:

```json
{
  "success": true,
  "data": { ... },  // Operation result or null
  "errors": [...],  // Array of errors if operation failed
  "warnings": [...], // Array of warnings
  "timestamp": "2025-11-17T10:30:00Z",
  "executionTimeMs": 123
}
```

### Error Response Format
When operations fail, errors follow this consistent structure:

```json
{
  "success": false,
  "data": null,
  "errors": [
    {
      "code": "ERROR_CODE",
      "message": "Human readable error message",
      "details": { ... }, // Additional error details
      "resolutionHints": [
        "Hint 1",
        "Hint 2"
      ]
    }
  ],
  "timestamp": "2025-11-17T10:30:00Z"
}
```

## 3. Type-Safe Interfaces

All interfaces use explicit type annotations to aid AI understanding:

```cangjie
// Example of well-typed method
public func createUser(userData: HashMap<String, Any>) -> Future<ApiResponse<User>, ApiError>
```

### Common Type Mappings

| Purpose | Cangjie Type | Common Usage |
|---------|--------------|--------------|
| Unique Identifiers | `String` or `Int64` | Primary keys, UUIDs |
| Text Fields | `String` | Names, descriptions, content |
| Numbers | `Int32`, `Int64`, `Double` | Counts, prices, measurements |
| Booleans | `Bool` | Flags, toggles, states |
| Timestamps | `DateTime` | Creation/modification times |
| Collections | `Array<T>` | Lists of items |
| Key-Value Pairs | `HashMap<String, Any>` | Flexible data structures |

## 4. Query Building Pattern

Use the fluent query builder for complex operations:

```cangjie
// Basic query pattern
let result = client.createQuery()
    .select("id", "name", "email")
    .from("users")
    .where("status", .Equals, "active")
    .orderBy("name", .Ascending)
    .limit(100)
    .execute()

// Join operations
let result = client.createQuery()
    .select("u.name", "p.title")
    .from("users u")
    .join("posts p", on: "u.id = p.userId")
    .where("u.active", .Equals, true)
    .execute()

// Complex conditions
let result = client.createQuery()
    .select("*")
    .from("products")
    .where("price", .GreaterThan, 100)
    .andWhere("category", .In, ["electronics", "books"])
    .orWhere("discount", .GreaterThan, 0.1)
    .execute()
```

## 5. Error Handling Patterns

AI systems should anticipate and handle errors using this pattern:

```cangjie
do {
    let result = try await client.createUser(userData: userData)
    if result.success {
        // Process successful result
        let user = result.data
        print("User created successfully: \(user)")
    } else {
        // Process error response
        for error in result.errors {
            print("Error: \(error.message)")
            print("Resolution: \(error.resolutionHints.joined(separator: ", "))")
        }
    }
} catch apiError as ApiError {
    // Handle API-level errors
    print("API Error: \(apiError.message)")
} catch error {
    // Handle other errors
    print("Unexpected error: \(error)")
}
```

## 6. Connection Management

Use the connection manager for proper resource management:

```cangjie
// Initialize client with configuration
let config = DatabaseConfig(
    type: .PostgreSQL,
    host: "localhost",
    port: 5432,
    database: "myapp",
    username: "user",
    password: "password",
    poolSize: 10
)

let client = ORMClient(config: config)
try await client.initialize()

// Use the client for operations
let users = try await client.findUsers(...)
// Operations...

// Clean up resources
try await client.close()
```

## 7. Synchronization Operations

For data synchronization across multiple sources:

```cangjie
// Create sync operation
let syncOp = SyncOperation(
    type: .IncrementalSync,
    source: "source_db_config",
    target: "target_db_config",
    tablesToSync: ["users", "products"],
    conflictResolution: .LastWriteWins
)

// Execute sync with monitoring
let monitor = SyncLatencyMonitor()
try await monitor.startTracking(operationId: syncOp.id)

let result = try await syncEngine.executeSync(operation: syncOp)

try await monitor.recordResult(operationId: syncOp.id, result: result)
```

## 8. Performance Considerations for AI

### Batch Operations
For multiple operations, use batch methods:

```cangjie
// Efficient: Batch operation
let ids = try await client.batchInsert(
    into: "users",
    data: [
        ["name": "User1", "email": "user1@example.com"],
        ["name": "User2", "email": "user2@example.com"],
        ...
    ]
)

// Less efficient: Multiple individual operations
for userData in userDatas {
    let id = try await client.insert(into: "users", data: userData)  // Avoid this pattern
}
```

### Connection Pooling
All clients implement connection pooling automatically, but AI should:

- Reuse client instances across operations
- Close clients when no longer needed
- Consider using transactions for related operations

### Caching
Enable caching for frequently accessed data:

```cangjie
// Enable result caching
client.enableCaching(enabled: true, ttl: Duration.minutes(10))

// For schema caching
SchemaCache.sharedInstance().setEnabled(enabled: true)
```

## 9. Common AI-Generated Code Patterns

### Valid Patterns
```cangjie
// Pattern 1: Simple CRUD
func getUserById(id: String) async throws -> User? {
    let result = try await client.findOne(
        from: "users",
        where: "id = ?",
        parameters: [id]
    )
    return result as? User
}

// Pattern 2: Conditional Operations
func activateUsersWithEmails(containing: String) async throws -> Int64 {
    let result = try await client.update(
        table: "users",
        set: ["active": true],
        where: "email LIKE ? AND active = ?",
        parameters: ["%\(containing)%", false]
    )
    return result.affectedRows
}

// Pattern 3: Validation before Operation
func createValidatedUser(userData: HashMap<String, Any>) async throws -> ApiResponse<User> {
    // Validate input
    let validation = UserValidator.validate(data: userData)
    if !validation.isValid {
        return ApiResponse.error(errors: validation.errors)
    }
    
    // Perform operation
    return try await client.create(entity: userData, table: "users")
}
```

### Anti-Patterns to Avoid
```cangjie
// Anti-pattern 1: Magic strings instead of constants
// Don't do this:
let result = try await client.execute(sql: "SELECT * FROM UsErS WHERE StAtUs = 'ACTIVE'")  // Not resilient to schema changes

// Do this instead:
let result = try await client.createQuery()
    .select("*")
    .from("users") 
    .where("status", .Equals, UserStatus.Active.rawValue)
    .execute()

// Anti-pattern 2: Hard-coded values that should be parameters
// Don't do this:
let result = try await client.execute(sql: "UPDATE users SET status = 'active' WHERE created_at > '2023-01-01'")

// Do this instead:
let result = try await client.createQuery()
    .update("users")
    .set("status", .Equals, UserStatus.Active.rawValue)
    .where("created_at", .GreaterThan, startDate)
    .execute()
```

## 10. Testing Guidelines for AI

### Unit Testing Pattern
```cangjie
@Test
public func testUserCreation() async throws {
    // Arrange
    let userData = ["name": "Test User", "email": "test@example.com"]
    let expectedUser = User(name: "Test User", email: "test@example.com")
    
    // Act
    let result = try await client.create(entity: userData, table: "users")
    
    // Assert
    assertTrue(result.success)
    if let user = result.data as? User {
        assertEquals(expectedUser.name, user.name)
        assertEquals(expectedUser.email, user.email)
    }
}
```

## 11. Performance Targets

AI-generated operations should meet these targets:

- **CRUD Operations**: < 200ms average latency
- **Complex Queries**: < 500ms average latency
- **Batch Operations**: < 50ms per record
- **Sync Operations**: < 1000ms for small datasets (< 1000 records)

### Monitoring Performance
```cangjie
// Monitor operation performance
let startTime = DateTime.now()
let result = try await client.findUsers(...)
let duration = DateTime.now().timeIntervalSince(startTime)

if duration > Duration.milliseconds(500) {
    // Log slow operation for optimization
    print("Slow operation detected: \(duration)ms")
}
```

## 12. Troubleshooting Common Issues

### Connection Errors
**Problem**: "Cannot establish database connection"  
**Solution**: 
1. Verify database server is running
2. Check connection parameters (host, port, credentials)
3. Ensure network connectivity
4. Check firewall settings

### Query Performance Issues
**Problem**: Operations taking too long  
**Solutions**:
1. Add appropriate indexes to database
2. Limit result sets with `LIMIT` clause
3. Optimize WHERE conditions with indexed fields
4. Use batch operations for multiple records

### Schema Validation Errors
**Problem**: "Field X does not exist on entity Y"  
**Solutions**:
1. Verify the field name spelling
2. Regenerate schema if structure changed
3. Check for proper entity mapping
4. Consult the current schema definition

## 13. API Evolution Guidelines

When the API evolves, AI systems should:

1. Check the version compatibility
2. Use backward-compatible methods when available
3. Gradually migrate to new methods
4. Implement fallbacks for deprecated methods

## 14. Security Considerations

- Always use parameterized queries to prevent injection attacks
- Validate input before database operations
- Implement proper authentication/authorization
- Use encrypted connections when available
- Sanitize output before returning to clients