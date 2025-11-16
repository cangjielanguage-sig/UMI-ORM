# Schema Definition Format Documentation

This document describes the UMI-ORM schema definition format, validation rules, and best practices for creating database schemas.

## Overview

UMI-ORM uses JSON schema definitions to describe database structures. These schemas serve as the single source of truth for both database creation and client code generation.

## Schema Structure

### Top-Level Schema

```json
{
  "name": "schema_name",
  "version": "1.0.0",
  "description": "Schema description",
  "database": {
    "type": "postgresql|mysql|sqlite|oracle|mssql|mongodb",
    "host": "localhost",
    "port": 5432,
    "database": "database_name",
    "username": "db_user",
    "password": "db_password",
    "options": {
      "charset": "utf8",
      "timezone": "UTC"
    }
  },
  "tables": [...],
  "enums": [...],
  "relationships": [...],
  "metadata": {
    "author": "Schema author",
    "created_at": "2023-01-01T00:00:00Z",
    "updated_at": "2023-01-01T00:00:00Z"
  }
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Schema name (required) |
| `version` | String | Schema version in semantic versioning format (required) |
| `tables` | Array<Table> | Array of table definitions (required) |
| `database` | DatabaseConfig | Database connection configuration (optional) |

### Optional Fields

| Field | Type | Description |
|-------|------|-------------|
| `description` | String | Schema description and purpose |
| `enums` | Array<Enum> | Enumeration definitions |
| `relationships` | Array<Relationship> | Table relationship definitions |
| `metadata` | Object | Additional metadata as key-value pairs |

## Table Structure

```json
{
  "name": "table_name",
  "comment": "Table description",
  "options": {
    "engine": "InnoDB",
    "charset": "utf8mb4",
    "collation": "utf8mb4_unicode_ci",
    "autoIncrement": 1000,
    "rowFormat": "DYNAMIC"
  },
  "fields": [...],
  "primaryKey": ["field_name"],
  "indexes": [...],
  "constraints": [...]
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Table name (required, unique within schema) |
| `fields` | Array<Field> | Field definitions (required, at least one) |

### Optional Fields

| Field | Type | Description |
|-------|------|-------------|
| `comment` | String | Table description |
| `options` | TableOptions | Table-specific options |
| `primaryKey` | Array<String> | Primary key field names (auto-detected from fields if not specified) |
| `indexes` | Array<Index> | Index definitions |
| `constraints` | Array<Constraint> | Constraint definitions |

## Field Structure

```json
{
  "name": "field_name",
  "type": "field_type",
  "nullable": false,
  "length": 255,
  "precision": 10,
  "scale": 2,
  "defaultValue": "default_value",
  "autoIncrement": false,
  "unsigned": false,
  "unique": false,
  "indexed": false,
  "comment": "Field description",
  "metadata": {
    "validation": {
      "pattern": "^[a-zA-Z0-9]+$",
      "minLength": 8,
      "maxLength": 50
    }
  }
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Field name (required, unique within table) |
| `type` | String | Field type (required) |

### Optional Fields

| Field | Type | Description |
|-------|------|-------------|
| `nullable` | Boolean | Whether field allows NULL values (default: false) |
| `length` | Integer | Maximum length for string types |
| `precision` | Integer | Precision for decimal types |
| `scale` | Integer | Scale for decimal types |
| `defaultValue` | Any | Default value for field |
| `autoIncrement` | Boolean | Whether field auto-increments (default: false) |
| `unsigned` | Boolean | Whether numeric field is unsigned (default: false) |
| `unique` | Boolean | Whether field has unique constraint (default: false) |
| `indexed` | Boolean | Whether field should be indexed (default: false) |
| `comment` | String | Field description |
| `metadata` | Object | Additional metadata as key-value pairs |

## Field Types

| Type | Description | Database Mappings |
|------|-------------|-------------------|
| `tinyint` | 8-bit signed integer | TINYINT, SMALLINT |
| `smallint` | 16-bit signed integer | SMALLINT, INT |
| `int` | 32-bit signed integer | INT, INTEGER |
| `bigint` | 64-bit signed integer | BIGINT, BIGINT |
| `float` | 32-bit floating point | FLOAT |
| `double` | 64-bit floating point | DOUBLE, REAL |
| `decimal` | Fixed-point decimal | DECIMAL, NUMERIC |
| `varchar` | Variable-length string | VARCHAR, NVARCHAR |
| `char` | Fixed-length string | CHAR, NCHAR |
| `text` | Long text | TEXT, LONGTEXT |
| `boolean` | Boolean value | BOOLEAN, BIT |
| `date` | Date (no time) | DATE |
| `datetime` | Date with time | DATETIME, TIMESTAMP |
| `time` | Time (no date) | TIME |
| `json` | JSON document | JSON, JSONB |
| `binary` | Binary data | BLOB, BYTEA |
| `uuid` | UUID identifier | UUID, UNIQUEIDENTIFIER |
| `custom` | Custom database type | Database-specific |

### Type-Specific Properties

#### String Types
- `varchar`, `char`: Require `length` property
- `text`, `char`: Optional `length` for size limits
- All string types support `collation` in metadata

#### Numeric Types
- `tinyint`, `smallint`, `int`, `bigint`: Support `unsigned` property
- `float`, `double`: Support precision/scale for some databases
- `decimal`, `numeric`: Require `precision` and `scale` properties

#### Temporal Types
- `date`, `datetime`, `time`: Support timezone specification
- Precision can be specified in metadata

#### Special Types
- `json`: Supports schema validation in metadata
- `uuid`: Supports version specification in metadata
- `binary`: Supports encoding specification in metadata

## Index Structure

```json
{
  "name": "index_name",
  "type": "btree|hash|fulltext",
  "fields": ["field_name", "field_name2"],
  "unique": false,
  "comment": "Index description",
  "options": {
    "algorithm": "btree",
    "fillFactor": 70
  }
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Index name (required, unique within table) |
| `fields` | Array<String> | Field names to include (required, at least one) |
| `type` | String | Index type (default: "btree") |

### Optional Fields

| Field | Type | Description |
|-------|------|-------------|
| `unique` | Boolean | Whether index creates unique constraint |
| `comment` | String | Index description |
| `options` | Object | Index-specific options |

### Index Types

| Type | Description | Use Case |
|------|-------------|----------|
| `btree` | B-tree index | General purpose, range queries |
| `hash` | Hash index | Equality queries |
| `fulltext` | Full-text search | Text search operations |
| `spatial` | Spatial index | Geographic queries |

## Constraint Structure

```json
{
  "name": "constraint_name",
  "type": "primaryKey|foreignKey|unique|check",
  "fields": ["field_name"],
  "expression": "field_name > 0",
  "referenceTable": "other_table",
  "referenceFields": ["other_field"],
  "onDelete": "cascade|restrict|setNull",
  "onUpdate": "cascade|restrict|setNull",
  "comment": "Constraint description"
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Constraint name (required, unique within table) |
| `type` | String | Constraint type (required) |

### Type-Specific Fields

#### Primary Key (`primaryKey`)
| Field | Required |
|-------|----------|
| `fields` | ✓ |

#### Foreign Key (`foreignKey`)
| Field | Required | Description |
|-------|----------|-------------|
| `referenceTable` | ✓ | Referenced table |
| `referenceFields` | ✓ | Referenced fields |
| `onDelete` | Optional | Referential integrity action |
| `onUpdate` | Optional | Referential integrity action |

#### Unique (`unique`)
| Field | Required |
|-------|----------|
| `fields` | ✓ | Unique field names |

#### Check (`check`)
| Field | Required |
|-------|----------|
| `expression` | ✓ | Boolean expression |

## Enum Structure

```json
{
  "name": "enum_name",
  "values": ["value1", "value2", "value3"],
  "comment": "Enum description"
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Enum name (required, unique within schema) |
| `values` | Array<String> | Possible values (required, at least one) |

### Optional Fields

| Field | Type | Description |
|-------|------|-------------|
| `comment` | String | Enum description |

## Relationship Structure

```json
{
  "name": "relationship_name",
  "type": "oneToOne|oneToMany|manyToMany",
  "sourceTable": "source_table",
  "sourceField": "source_field",
  "targetTable": "target_table",
  "targetField": "target_field",
  "comment": "Relationship description"
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `name` | String | Relationship name (required, unique within schema) |
| `type` | String | Relationship type (required) |
| `sourceTable` | String | Source table name (required) |
| `targetTable` | String | Target table name (required) |

### Type-Specific Fields

#### One-to-One (`oneToOne`)
| Field | Required | Description |
|-------|----------|-------------|
| `sourceField` | ✓ | Source field (unique) |
| `targetField` | ✓ | Target field (unique) |

#### One-to-Many (`oneToMany`)
| Field | Required | Description |
|-------|----------|-------------|
| `sourceField` | ✓ | Source field (unique) |
| `targetField` | ✓ | Target field (unique) |

#### Many-to-Many (`manyToMany`)
| Field | Required | Description |
|-------|----------|-------------|
| `sourceField` | ✓ | Source field (unique) |
| `targetField` | ✓ | Target field (unique) |
| `additionalFields` | Optional | Additional join table fields |

## Database Configuration

```json
{
  "type": "postgresql|mysql|sqlite|oracle|mssql|mongodb",
  "host": "localhost",
  "port": 5432,
  "database": "database_name",
  "username": "db_user",
  "password": "db_password",
  "ssl": false,
  "timeout": 30,
  "poolSize": 10,
  "options": {
    "charset": "utf8",
    "timezone": "UTC",
    "maxConnections": 100,
    "connectionTimeout": 10000
  }
}
```

### Required Fields

| Field | Type | Description |
|-------|------|-------------|
| `type` | String | Database type (required) |
| `host` | String | Database host (required) |
| `username` | String | Database username (required) |
| `password` | String | Database password (required) |
| `database` | String | Database name (required) |

### Optional Fields

| Field | Type | Description |
|-------|------|-------------|
| `port` | Integer | Database port (default varies by type) |
| `ssl` | Boolean | Enable SSL/TLS (default: false) |
| `timeout` | Integer | Connection timeout in seconds (default: 30) |
| `poolSize` | Integer | Connection pool size (default: 10) |
| `options` | Object | Database-specific options |

### Database Types and Default Ports

| Type | Default Port | Description |
|------|---------------|-------------|
| `postgresql` | 5432 | PostgreSQL database |
| `mysql` | 3306 | MySQL database |
| `sqlite` | N/A | File-based database |
| `oracle` | 1521 | Oracle database |
| `mssql` | 1433 | Microsoft SQL Server |
| `mongodb` | 27017 | MongoDB NoSQL database |

## Validation Rules

### Schema Validation

1. **Structural Rules**
   - Schema name must be present and non-empty
   - Table names must be unique within schema
   - Field names must be unique within table
   - All required fields must be present
   - Field types must be valid

2. **Naming Conventions**
   - Schema names: snake_case
   - Table names: snake_case
   - Field names: snake_case
   - Index names: idx_table_name_field_name
   - Constraint names: constraint_type_table_name

3. **Type Validation**
   - String fields must have length if type requires it
   - Numeric fields must have precision/scale if type requires it
   - Foreign keys must reference existing tables
   - Check expressions must be valid boolean expressions

4. **Relationship Validation**
   - Referenced tables must exist
   - Field types must match between related tables
   - Circular references are not allowed
   - Many-to-many relationships require join table

### Field Type Validation

#### String Types
- `varchar`, `char`: Length must be positive integer
- `text`: Length is optional but recommended for performance

#### Numeric Types
- `decimal`, `numeric`: Precision must be >= 1, scale must be >= 0
- `integer` types: Only `tinyint`, `smallint`, `int`, `bigint` support `unsigned`

#### Date/Time Types
- `datetime`, `time`: Should be in valid date/time format
- Timezones should be supported by target database

#### Validation Metadata

```json
{
  "validation": {
    "pattern": "^[a-zA-Z0-9]+$",
    "minLength": 8,
    "maxLength": 50,
    "email": true
  },
  "format": {
    "mask": "xxx-xx-xxxx",
    "currency": "USD",
    "date": "YYYY-MM-DD"
  }
}
```

## Best Practices

### Schema Design

1. **Normalization**
   - Follow 3NF (Third Normal Form) when possible
   - Avoid data redundancy
   - Use appropriate data types

2. **Performance Optimization**
   - Add indexes for frequently queried columns
   - Use appropriate field types
   - Consider partitioning for large tables

3. **Security Considerations**
   - Never store plain text passwords
   - Use appropriate encryption for sensitive data
   - Implement proper access controls

4. **Migration Strategy**
   - Version all schema changes
   - Use backward-compatible changes when possible
   - Test migrations thoroughly

### Field Design

1. **Primary Keys**
   - Use `bigint` for high-volume tables
   - Use UUID for distributed systems
   - Add auto-increment appropriately

2. **Foreign Keys**
   - Define proper referential integrity
   - Choose appropriate cascade actions
   - Index foreign key columns

3. **Indexes**
   - Index foreign key columns
   - Index frequently queried columns
   - Avoid over-indexing

4. **Constraints**
   - Use database constraints for data integrity
   - Validate at application level too
   - Provide meaningful constraint names

## Schema Evolution

### Versioning

Use semantic versioning for schema versions:
- `MAJOR.MINOR.PATCH` (e.g., `1.2.3`)
- Increment MAJOR for breaking changes
- Increment MINOR for new features
- Increment PATCH for bug fixes

### Migration Strategy

1. **Forward Migration**
   ```json
   {
     "from": "1.0.0",
     "to": "1.1.0",
     "operations": [
       {
         "type": "addColumn",
         "table": "users",
         "column": "email_verified",
         "definition": {
           "type": "boolean",
           "nullable": false,
           "defaultValue": false
         }
       }
     ]
   }
   ```

2. **Rollback Strategy**
   ```json
   {
     "version": "1.0.0",
     "rollback": {
       "operations": [
         {
           "type": "dropColumn",
           "table": "users",
           "column": "email_verified"
         }
       ]
     }
   }
   ```

## Tooling

### Schema Validation

```bash
# Validate schema file
umi-orm schema validate --file schema.json --strict

# Validate entire directory
umi-orm schema validate --directory schemas/ --strict

# Validate with custom rules
umi-orm schema validate --file schema.json --rules custom_rules.json
```

### Code Generation

```bash
# Generate Cangjie code
umi-orm schema generate --file schema.json --lang cangjie --output ./generated

# Generate TypeScript code
umi-orm schema generate --file schema.json --lang typescript --output ./generated

# Generate all supported languages
umi-orm schema generate --file schema.json --all --output ./generated

# Use custom templates
umi-orm schema generate --file schema.json --templates ./templates --output ./generated
```

### Database Operations

```bash
# Generate database creation script
umi-orm schema migrate --file schema.json --target postgresql --output migrations/

# Compare schemas
umi-orm schema diff --from schema_v1.json --to schema_v2.json --format table
```

## Error Handling

### Validation Errors

| Error Code | Description | Resolution |
|-----------|-------------|------------|
| `SCHEMA_001` | Missing required field | Add the required field to schema |
| `SCHEMA_002` | Invalid field type | Use a valid field type |
| `SCHEMA_003` | Duplicate table name | Use a unique table name |
| `SCHEMA_004` | Invalid relationship | Fix relationship definition |
| `SCHEMA_005` | Invalid constraint | Correct constraint syntax |
| `SCHEMA_006` | Circular reference | Redesign schema relationships |

### Common Issues

1. **SQL Injection Prevention**
   - Always use parameterized queries
   - Validate input data types
   - Use appropriate escaping

2. **Performance Issues**
   - Missing indexes on foreign keys
   - Inefficient data types
   - Over-normalized schemas

3. **Data Integrity**
   - Missing foreign key constraints
   - Invalid check constraints
   - Unhandled null values

## Examples

### Complete Schema Example

```json
{
  "name": "blog_schema",
  "version": "1.0.0",
  "description": "Blog platform schema",
  "database": {
    "type": "postgresql",
    "host": "localhost",
    "port": 5432,
    "database": "blog_db"
  },
  "tables": [
    {
      "name": "users",
      "comment": "User accounts",
      "fields": [
        {
          "name": "id",
          "type": "bigint",
          "nullable": false,
          "autoIncrement": true,
          "comment": "Primary key identifier"
        },
        {
          "name": "username",
          "type": "varchar",
          "length": 50,
          "nullable": false,
          "unique": true,
          "comment": "Unique username for login"
        },
        {
          "name": "email",
          "type": "varchar",
          "length": 100,
          "nullable": false,
          "unique": true,
          "comment": "Unique email address"
        },
        {
          "name": "password_hash",
          "type": "varchar",
          "length": 255,
          "nullable": false,
          "comment": "Hashed password"
        },
        {
          "name": "created_at",
          "type": "datetime",
          "nullable": false,
          "defaultValue": "CURRENT_TIMESTAMP",
          "comment": "Account creation timestamp"
        }
      ],
      "primaryKey": ["id"],
      "indexes": [
        {
          "name": "idx_users_username",
          "fields": ["username"],
          "unique": true,
          "comment": "Unique index on username"
        },
        {
          "name": "idx_users_email",
          "fields": ["email"],
          "unique": true,
          "comment": "Unique index on email"
        }
      ],
      "constraints": [
        {
          "name": "pk_users",
          "type": "primaryKey",
          "fields": ["id"]
        },
        {
          "name": "uq_users_username",
          "type": "unique",
          "fields": ["username"]
        },
        {
          "name": "uq_users_email",
          "type": "unique",
          "fields": ["email"]
        }
      ]
    },
    {
      "name": "posts",
      "comment": "Blog posts",
      "fields": [
        {
          "name": "id",
          "type": "bigint",
          "nullable": false,
          "autoIncrement": true,
          "comment": "Primary key identifier"
        },
        {
          "name": "title",
          "type": "varchar",
          "length": 200,
          "nullable": false,
          "comment": "Post title"
        },
        {
          "name": "content",
          "type": "text",
          "nullable": false,
          "comment": "Post content"
        },
        {
          "name": "author_id",
          "type": "bigint",
          "nullable": false,
          "comment": "Foreign key to users"
        },
        {
          "name": "status",
          "type": "varchar",
          "length": 20,
          "nullable": false,
          "defaultValue": "draft",
          "comment": "Post status"
        },
        {
          "name": "published_at",
          "type": "datetime",
          "nullable": false,
          "defaultValue": "CURRENT_TIMESTAMP",
          "comment": "Publication timestamp"
        }
      ],
      "primaryKey": ["id"],
      "indexes": [
        {
          "name": "idx_posts_author",
          "fields": ["author_id"]
        },
        {
          "name": "idx_posts_status",
          "fields": ["status"]
        },
        {
          "name": "idx_posts_published",
          "fields": ["published_at"]
        }
      ],
      "constraints": [
        {
          "name": "pk_posts",
          "type": "primaryKey",
          "fields": ["id"]
        },
        {
          "name": "fk_posts_users",
          "type": "foreignKey",
          "fields": ["author_id"],
          "referenceTable": "users",
          "referenceFields": ["id"],
          "onDelete": "cascade"
        },
        {
          "name": "chk_posts_status",
          "type": "check",
          "expression": "status IN ('draft', 'published', 'archived')"
        }
      ]
    }
  ],
  "relationships": [
    {
      "name": "posts_author",
      "type": "manyToOne",
      "sourceTable": "posts",
      "sourceField": "author_id",
      "targetTable": "users",
      "targetField": "id",
      "comment": "Posts belong to users"
    }
  ],
  "enums": [
    {
      "name": "post_status",
      "values": ["draft", "published", "archived"],
      "comment": "Post publication status"
    }
  ]
}
```

## Integration Examples

### 1. Node.js Integration

```javascript
import { ORMClient } from 'umi-orm';

const client = new ORMClient({
  database: {
    type: 'postgresql',
    host: 'localhost',
    port: 5432,
    database: 'myapp',
    username: process.env.DB_USER,
    password: process.env.DB_PASSWORD
  }
});

await client.initialize();

// Load schema
const schema = await client.loadSchema('blog_schema');

// Create operations
const newPost = {
  title: 'My First Post',
  content: 'This is the content...',
  author_id: 1
};

const createdPost = await client.insert(newPost, 'posts');
console.log('Created post:', createdPost.id);
```

### 2. Cangjie Integration

```cangjie
import umi.orm.client.*

let config = DatabaseConfig(
    type: DatabaseType.PostgreSQL,
    host: "localhost",
    port: 5432,
    database: "myapp",
    username: "db_user",
    password: "db_password"
)

let client = ORMClient(config: config)
try await client.initialize()

// Load schema
let schema = try await client.loadSchema(name: "blog_schema")

// Create operations
let newPost = BlogPost()
newPost.title = "My First Post"
newPost.content = "This is the content..."
newPost.authorId = 1

let createdPost = try await client.insert(newPost, tableName: "posts")
print("Created post: \(createdPost.getId())")
```

## Reference

For complete API reference, see:
- [CLI Commands Documentation](cli_commands.md)
- [Code Generation Documentation](code_generation.md)
- [Database Adapters Documentation](database_adapters.md)