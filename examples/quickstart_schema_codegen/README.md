# UMI-ORM Schema Definition & Code Generation Quickstart

This quickstart guide demonstrates how to define database schemas with UMI-ORM and generate type-safe client code.

## Prerequisites

- Cangjie 0.53.4 or later
- Installed UMI-ORM package
- Basic understanding of database concepts

## Getting Started

### 1. Initialize a New Schema Project

```bash
# Create a new schema project
umi-orm schema init --name my-app --database postgresql --output ./my-project

# Navigate to project directory
cd my-project
```

This creates the following structure:
```
my-project/
├── schemas/
│   └── my-app.json
├── generated/
├── umi-config.json
└── README.md
```

### 2. Define Your Schema

Edit `schemas/my-app.json`:

```json
{
  "name": "my_app",
  "version": "1.0.0",
  "description": "My application schema",
  "database": {
    "type": "postgresql",
    "host": "localhost",
    "port": 5432,
    "database": "my_app"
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
          "comment": "User email address"
        },
        {
          "name": "password_hash",
          "type": "varchar",
          "length": 255,
          "nullable": false,
          "comment": "Hashed password for authentication"
        },
        {
          "name": "created_at",
          "type": "datetime",
          "nullable": false,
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
    }
  ]
}
```

### 3. Validate Your Schema

```bash
# Validate the schema definition
umi-orm schema validate --file schemas/my-app.json --strict

# Validate all schemas in directory
umi-orm schema validate --directory schemas --strict
```

### 4. Generate Client Code

```bash
# Generate Cangjie code
umi-orm schema generate --file schemas/my-app.json --lang cangjie --output ./generated

# Generate TypeScript code
umi-orm schema generate --file schemas/my-app.json --lang typescript --output ./generated

# Generate both languages
umi-orm schema generate --file schemas/my-app.json --lang cangjie,typescript --output ./generated
```

### 5. Generated Code Structure

The generated code will be organized as follows:

#### Cangjie Code
```
generated/
├── models/
│   ├── UsersModel.cj
│   ├── UserProfileModel.cj
│   └── UserRoleModel.cj
├── services/
│   ├── UsersService.cj
│   ├── UserProfilesService.cj
│   └── UserRolesService.cj
└── dto/
    ├── UsersDTO.cj
    ├── UserProfileDTO.cj
    └── UserRoleDTO.cj
```

#### TypeScript Code
```
generated/
├── models/
│   ├── Users.ts
│   ├── UserProfile.ts
│   └── UserRole.ts
├── services/
│   ├── UsersService.ts
│   ├── UserProfilesService.ts
│   └── UserRolesService.ts
└── dto/
    ├── Users.dto.ts
    ├── UserProfile.dto.ts
    └── UserRole.dto.ts
```

### 6. Using Generated Code

#### Cangjie Usage

```cangjie
import umi.orm.*
import generated.models.*
import generated.services.*

// Initialize ORM client
let config = DatabaseConfig(
    type: DatabaseType.PostgreSQL,
    host: "localhost",
    port: 5432,
    database: "my_app",
    username: "db_user",
    password: "db_password"
)

let client = ORMClient(config: config)
try await client.initialize()

// Create service
let usersService = UsersService(client: client)

// Create a new user
let newUser = UsersModel()
newUser.username = "john_doe"
newUser.email = "john@example.com"
newUser.passwordHash = hashPassword("secure_password")

let createdUser = try await usersService.create(entity: newUser)
print("Created user with ID: \(createdUser.getId())")

// Find user by username
let user = try await usersService.findOne(
    tableName: "users",
    condition: "username = ?",
    parameters: ["john_doe"]
)

if let foundUser = user {
    print("Found user: \(foundUser.username)")
}

// Update user
let updateData = ["username": "john_updated"]
try await usersService.update(
    tableName: "users",
    setValues: updateData,
    condition: "id = ?",
    parameters: [createdUser.getId()]
)

// Delete user
try await usersService.delete(
    tableName: "users",
    condition: "id = ?",
    parameters: [createdUser.getId()]
)
```

#### TypeScript Usage

```typescript
import { ORMClient, DatabaseConfig, DatabaseType } from 'umi-orm';
import { UsersService, UsersModel } from './generated/services/UsersService';
import { UsersDTO } from './generated/dto/UsersDTO';

// Initialize ORM client
const config: DatabaseConfig = {
    type: DatabaseType.PostgreSQL,
    host: 'localhost',
    port: 5432,
    database: 'my_app',
    username: 'db_user',
    password: 'db_password'
};

const client = new ORMClient(config);
await client.initialize();

// Create service
const usersService = new UsersService(client);

// Create a new user
const newUser: UsersModel = {
    username: 'john_doe',
    email: 'john@example.com',
    passwordHash: hashPassword('secure_password')
};

const createdUser = await usersService.create(newUser);
console.log(`Created user with ID: ${createdUser.getId()}`);

// Find user by username
const user = await usersService.findOne('users', 'username = ?', ['john_doe']);

if (user) {
    console.log(`Found user: ${user.username}`);
}

// Update user
const updateData = { username: 'john_updated' };
await usersService.update('users', updateData, 'id = ?', [createdUser.getId()]);

// Delete user
await usersService.delete('users', 'id = ?', [createdUser.getId()]);
```

## Advanced Features

### Schema Relationships

Define complex relationships in your schema:

```json
{
  "name": "blog_schema",
  "version": "1.0.0",
  "tables": [
    {
      "name": "posts",
      "fields": [
        {
          "name": "id",
          "type": "bigint",
          "nullable": false,
          "autoIncrement": true
        },
        {
          "name": "title",
          "type": "varchar",
          "length": 200,
          "nullable": false
        },
        {
          "name": "content",
          "type": "text",
          "nullable": false
        },
        {
          "name": "author_id",
          "type": "bigint",
          "nullable": false
        },
        {
          "name": "created_at",
          "type": "datetime",
          "nullable": false
        }
      ],
      "primaryKey": ["id"],
      "indexes": [
        {
          "name": "idx_posts_author",
          "fields": ["author_id"]
        },
        {
          "name": "idx_posts_created",
          "fields": ["created_at"]
        }
      ],
      "constraints": [
        {
          "name": "fk_posts_users",
          "type": "foreignKey",
          "fields": ["author_id"],
          "referenceTable": "users",
          "referenceFields": ["id"],
          "onDelete": "cascade"
        }
      ]
    },
    {
      "name": "comments",
      "fields": [
        {
          "name": "id",
          "type": "bigint",
          "nullable": false,
          "autoIncrement": true
        },
        {
          "name": "post_id",
          "type": "bigint",
          "nullable": false
        },
        {
          "name": "content",
          "type": "text",
          "nullable": false
        },
        {
          "name": "author_id",
          "type": "bigint",
          "nullable": false
        },
        {
          "name": "created_at",
          "type": "datetime",
          "nullable": false
        }
      ],
      "primaryKey": ["id"],
      "constraints": [
        {
          "name": "fk_comments_posts",
          "type": "foreignKey",
          "fields": ["post_id"],
          "referenceTable": "posts",
          "referenceFields": ["id"],
          "onDelete": "cascade"
        }
      ]
    }
  ]
}
```

### Schema Validation Rules

UMI-ORM includes comprehensive validation:

1. **Field Validation**
   - Required fields must be present
   - Types must match database support
   - String fields must have valid length
   - Numeric fields must have valid precision

2. **Table Validation**
   - Primary keys must be non-nullable
   - Foreign keys must reference existing tables
   - Unique constraints must be properly defined

3. **Relationship Validation**
   - Referenced tables must exist
   - Field types must match between related tables
   - Cascading rules must be consistent

### Custom Templates

Create custom templates for code generation:

1. **Template Directory Structure**
   ```
   templates/
   ├── cangjie/
   │   ├── model.template
   │   ├── service.template
   │   └── dto.template
   └── typescript/
       ├── model.template
       ├── service.template
       └── dto.template
   ```

2. **Template Variables**
   - `{{className}}` - Class name for the entity
   - `{{tableName}}` - Database table name
   - `{{schemaName}}` - Schema name
   - `{{fields}}` - Formatted field definitions
   - `{{primaryKey}}` - Primary key information
   - `{{indexes}}` - Index definitions
   - `{{constraints}}` - Constraint definitions

3. **Using Custom Templates**
   ```bash
   umi-orm schema generate \
       --file schemas/my-app.json \
       --lang cangjie \
       --templates ./templates \
       --output ./generated
   ```

### Schema Migration

Manage schema evolution with built-in migration tools:

```bash
# Create migration
umi-orm schema migrate \
    --from 1.0.0 \
    --to 1.1.0 \
    --name "add_user_profiles" \
    --description "Add user profile support"

# Apply migration
umi-orm schema migrate \
    --apply 1.1.0 \
    --database postgresql \
    --backup true

# Rollback migration
umi-orm schema migrate \
    --rollback 1.1.0 \
    --database postgresql
```

## Database Configuration

Configure database connections for different environments:

```json
{
  "development": {
    "type": "postgresql",
    "host": "localhost",
    "port": 5432,
    "database": "my_app_dev",
    "username": "dev_user",
    "password": "dev_password",
    "poolSize": 5,
    "ssl": false
  },
  "staging": {
    "type": "postgresql",
    "host": "staging-db.example.com",
    "port": 5432,
    "database": "my_app_staging",
    "username": "staging_user",
    "password": "staging_password",
    "poolSize": 10,
    "ssl": true
  },
  "production": {
    "type": "postgresql",
    "host": "prod-db.example.com",
    "port": 5432,
    "database": "my_app",
    "username": "${DB_USERNAME}",
    "password": "${DB_PASSWORD}",
    "poolSize": 20,
    "ssl": true,
    "timeout": 30
  }
}
```

## Best Practices

### Schema Design

1. **Naming Conventions**
   - Use snake_case for table names
   - Use descriptive, meaningful names
   - Avoid reserved keywords

2. **Field Types**
   - Choose appropriate data types
   - Set reasonable length limits
   - Use appropriate defaults

3. **Relationships**
   - Define clear foreign key relationships
   - Use appropriate cascade rules
   - Consider indexing for foreign keys

4. **Indexing Strategy**
   - Index frequently queried fields
   - Avoid over-indexing
   - Consider composite indexes for multi-column queries

### Performance Optimization

1. **Query Optimization**
   - Use indexed columns in WHERE clauses
   - Select only needed columns
   - Use appropriate JOIN types

2. **Data Types**
   - Use appropriate field sizes
   - Consider data compression
   - Normalize where appropriate

3. **Connection Pooling**
   - Configure appropriate pool sizes
   - Use connection timeouts
   - Monitor connection usage

## Troubleshooting

### Common Issues

1. **Schema Validation Errors**
   ```bash
   # Enable verbose output
   umi-orm schema validate --file schemas/my-app.json --verbose
   ```

2. **Code Generation Failures**
   ```bash
   # Check for template errors
   umi-orm schema generate --file schemas/my-app.json --lang cangjie --verbose
   ```

3. **Database Connection Issues**
   ```bash
   # Test database connection
   umi-orm schema test-connection --database postgresql
   ```

### Getting Help

```bash
# Get help for schema commands
umi-orm schema help

# Get help for specific command
umi-orm schema help validate
umi-orm schema help generate
```

## Next Steps

1. Explore the [examples/schemas](./examples/schemas) directory for more schema examples
2. Read the [schema definition documentation](docs/schema_definition.md) for detailed reference
3. Check the [API documentation](docs/api.md) for advanced usage
4. Run the integration tests to validate your setup

## Resources

- [Schema Definition Documentation](docs/schema_definition.md)
- [API Reference](docs/api.md)
- [Examples Repository](examples/)
- [Troubleshooting Guide](docs/troubleshooting.md)
- [Community Forum](https://forum.umi-orm.dev)
- [GitHub Repository](https://github.com/umi-orm/umi-orm)