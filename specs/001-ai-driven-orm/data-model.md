# Data Model: AI驱动的通用模型接口ORM

**Branch**: `001-ai-driven-orm` | **Date**: 2025-11-16
**Phase**: Phase 1 - Design & Contracts

## Core Entities

### 1. Schema Definition

#### Entity: Schema
```cangjie
public class Schema {
    public let name: String                    // Schema name
    public let version: String                 // Schema version
    public let tables: Array<Table>           // Table definitions
    public let enums: Array<Enum>              // Enum definitions
    public let relationships: Array<Relationship>  // Relationships
    public let metadata: Dictionary<String, String>  // Additional metadata
}
```

#### Entity: Table
```cangjie
public class Table {
    public let name: String                    // Table name
    public let dbName: String?                  // Database-specific name
    public let fields: Array<Field>            // Field definitions
    public let primaryKey: Array<String>       // Primary key fields
    public let indexes: Array<Index>          // Index definitions
    public let constraints: Array<Constraint> // Constraints
    public let options: TableOptions          // Table options
}
```

#### Entity: Field
```cangjie
public class Field {
    public let name: String                    // Field name
    public let type: FieldType                 // Field type
    public let nullable: Bool                  // Allow null values
    public let defaultValue: Any?              // Default value
    public let unique: Bool                    // Unique constraint
    public let indexed: Bool                    // Create index
    public let metadata: Dictionary<String, String>  // Field metadata
}
```

#### FieldType Enumeration
```cangjie
public enum FieldType {
    case String(maxLength: Int64?)
    case Integer
    case Long
    case Float
    case Double
    case Boolean
    case Date
    case DateTime
    case Json
    case Binary
    case Custom(name: String, params: Array<String>)
}
```

### 2. Database Connection

#### Entity: DatabaseConfig
```cangjie
public class DatabaseConfig {
    public let type: DatabaseType              // Database type
    public let host: String                    // Host address
    public let port: Int32                     // Port number
    public let database: String                // Database name
    public let username: String                 // Username
    public let password: String                // Password
    public let options: Dictionary<String, String>  // Additional options
    public let poolSize: Int32                  // Connection pool size
}
```

#### DatabaseType Enumeration
```cangjie
public enum DatabaseType {
    case MySQL
    case PostgreSQL
    case SQLite
    case Oracle
    case MSSQL
    case MongoDB
}
```

#### Entity: ConnectionPool
```cangjie
public class ConnectionPool {
    public let config: DatabaseConfig          // Database configuration
    public let maxSize: Int32                   // Maximum pool size
    public let timeout: Duration                // Connection timeout
    public let idleTimeout: Duration             // Idle timeout
}
```

### 3. Query Builder

#### Entity: Query
```cangjie
public class Query {
    public let table: String                    // Target table
    public let selects: Array<String>           // Selected fields
    public let whereClause: WhereClause?        // WHERE conditions
    public let joins: Array<Join>               // JOIN clauses
    public let groupBy: Array<String>           // GROUP BY fields
    public let having: WhereClause?             // HAVING conditions
    public let orderBy: Array<OrderBy>          // ORDER BY fields
    public let limit: Int64?                    // LIMIT value
    public let offset: Int64?                   // OFFSET value
}
```

#### Entity: WhereClause
```cangjie
public class WhereClause {
    public let conditions: Array<Condition>    // Conditions
    public let operator: LogicalOperator        // AND/OR operator
}
```

#### Entity: Condition
```cangjie
public class Condition {
    public let field: String                    // Field name
    public let operator: ComparisonOperator     // Comparison operator
    public let value: Any                       // Comparison value
}
```

### 4. Data Synchronization

#### Entity: SyncOperation
```cangjie
public class SyncOperation {
    public let id: String                       // Operation ID
    public let type: SyncType                   // Sync type
    public let source: DataSource               // Source data source
    public let target: DataSource               // Target data source
    public let timestamp: DateTime               // Operation timestamp
    public let status: SyncStatus               // Current status
    public let conflicts: Array<Conflict>       // Detected conflicts
    public let resolution: ConflictResolution?   // Resolution strategy
}
```

#### SyncType Enumeration
```cangjie
public enum SyncType {
    case FullSync                               // Complete synchronization
    case IncrementalSync                        // Incremental changes only
    case RealTimeSync                           // Real-time synchronization
}
```

#### Entity: Conflict
```cangjie
public class Conflict {
    public let id: String                       // Conflict ID
    public let field: String                    // Conflicted field
    public let sourceValue: Any                 // Source value
    public let targetValue: Any                 // Target value
    public let timestamp: DateTime               // Conflict timestamp
    public let severity: ConflictSeverity       // Conflict severity
}
```

### 5. Security & Access Control

#### Entity: User
```cangjie
public class User {
    public let id: String                       // User ID
    public let username: String                 // Username
    public let email: String                    // Email address
    public let roles: Array<Role>               // User roles
    public let permissions: Array<Permission>   // Direct permissions
    public let active: Bool                     // Active status
    public let lastLogin: DateTime?             // Last login time
}
```

#### Entity: Role
```cangjie
public class Role {
    public let id: String                       // Role ID
    public let name: String                     // Role name
    public let description: String?             // Role description
    public let permissions: Array<Permission>   // Role permissions
    public let hierarchical: Bool               // Hierarchical role
}
```

#### Entity: Permission
```cangjie
public class Permission {
    public let id: String                       // Permission ID
    public let resource: String                 // Resource identifier
    public let action: String                   // Action (READ, WRITE, DELETE, etc.)
    public let conditions: Array<String>        // Access conditions
}
```

## Relationships

### 1. Schema Relationships
- Schema 1-* Table (contains tables)
- Table 1-* Field (has fields)
- Table 1-* Index (has indexes)
- Table 1-* Constraint (has constraints)
- Schema 1-* Relationship (defines relationships)

### 2. Database Relationships
- DatabaseConfig 1-* ConnectionPool (manages connections)
- ConnectionPool 1-* DatabaseConnection (active connections)

### 3. Query Relationships
- Query 1-* WhereClause (contains conditions)
- WhereClause 1-* Condition (has conditions)
- Query 1-* Join (contains joins)

### 4. Sync Relationships
- SyncOperation 1-* Conflict (may have conflicts)
- DataSource 1-* SyncOperation (participates in sync)

### 5. Security Relationships
- User *-* Role (many-to-many)
- Role 1-* Permission (has permissions)
- User 1-* Permission (direct permissions)

## Validation Rules

### 1. Schema Validation
- Table names must be unique within schema
- Field names must be unique within table
- Primary key fields must be non-nullable
- Foreign key references must be valid

### 2. Query Validation
- Selected fields must exist in target table
- JOIN conditions must reference valid fields
- Aggregation requires GROUP BY clauses

### 3. Data Validation
- String fields respect maximum length
- Numeric fields respect value ranges
- Date fields respect format constraints

### 4. Sync Validation
- Source and target must be accessible
- Sync operations must be idempotent
- Conflict resolution must be deterministic

## State Transitions

### 1. Sync Operation States
```
Pending → InProgress → Completed
         ↓            ↘
       Failed        ↘ Cancelled
```

### 2. Conflict Resolution States
```
Detected → Resolving → Resolved
         ↓           ↘
       Escalated   ↘ Ignored
```

### 3. Connection Pool States
```
Idle → Active → Releasing → Idle
      ↓         ↓
   Error    Timeout
```

## Index Strategy

### 1. Primary Indexes
- Automatically created for primary key fields
- Unique constraint enforced
- Optimized for equality lookups

### 2. Secondary Indexes
- Created for frequently queried fields
- Support single and composite indexes
- Configurable uniqueness constraints

### 3. Specialized Indexes
- Full-text indexes for text search
- Geospatial indexes for location data
- JSON indexes for document queries

## Performance Considerations

### 1. Query Optimization
- Index-aware query planning
- Predicate pushdown optimization
- Join ordering optimization
- Result set pagination

### 2. Caching Strategy
- Query result caching
- Metadata caching
- Connection caching
- Schema definition caching

### 3. Batch Operations
- Bulk insert optimization
- Batch update operations
- Transaction batching
- Parallel query execution