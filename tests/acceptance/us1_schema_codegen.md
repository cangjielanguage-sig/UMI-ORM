# Schema Definition & Code Generation Acceptance Test

This test validates the complete workflow from schema definition through code generation to basic CRUD operations.

## Test Case: Complete Workflow

### 1. Schema Definition → 2. Code Generation → 3. Compilation → 4. CRUD Operations

## Prerequisites

- UMI-ORM installed and configured
- PostgreSQL database running (can be mocked for testing)
- Generated code compilation environment

## Test Steps

### Step 1: Schema Definition Validation

#### 1.1 Create Valid Schema
Create a comprehensive schema file that exercises all major features:

```json
{
  "name": "acceptance_test_schema",
  "version": "1.0.0",
  "description": "Comprehensive schema for acceptance testing",
  "database": {
    "type": "postgresql",
    "host": "localhost",
    "port": 5432,
    "database": "acceptance_test",
    "username": "test_user",
    "password": "test_password"
  },
  "tables": [
    {
      "name": "users",
      "comment": "User accounts for testing",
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
          "name": "first_name",
          "type": "varchar",
          "length": 50,
          "nullable": true,
          "comment": "User's first name"
        },
        {
          "name": "last_name",
          "type": "varchar",
          "length": 50,
          "nullable": true,
          "comment": "User's last name"
        },
        {
          "name": "created_at",
          "type": "datetime",
          "nullable": false,
          "defaultValue": "CURRENT_TIMESTAMP",
          "comment": "Account creation timestamp"
        },
        {
          "name": "updated_at",
          "type": "datetime",
          "nullable": false,
          "defaultValue": "CURRENT_TIMESTAMP",
          "comment": "Last update timestamp"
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
      "comment": "Blog posts for testing",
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
          "comment": "Foreign key to users table"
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
          "name": "fk_posts_users",
          "type": "foreignKey",
          "fields": ["author_id"],
          "referenceTable": "users",
          "referenceFields": ["id"],
          "onDelete": "cascade"
        },
        {
          "name": "fk_posts_status",
          "type": "check",
          "expression": "status IN ('draft', 'published', 'archived')"
        }
      ]
    }
  ]
}
```

#### 1.2 Validate Schema File
Execute schema validation to ensure the schema is well-formed:

```bash
umi-orm schema validate --file acceptance_test_schema.json --strict
```

**Expected Results:**
- Validation should pass with no errors
- All field types should be valid
- All relationships should be properly defined
- All constraints should be syntactically correct

### Step 2: Code Generation

#### 2.1 Generate Cangjie Code

```bash
umi-orm schema generate --file acceptance_test_schema.json --lang cangjie --output ./generated/cangjie
```

**Expected Results:**
- Code generation should complete successfully
- Generated files should include:
  - `UsersModel.cj` with all fields and relationships
  - `PostsModel.cj` with all fields and foreign keys
  - `UsersService.cj` with CRUD operations
  - `PostsService.cj` with CRUD operations
  - DTO classes for both entities

#### 2.2 Generate TypeScript Code

```bash
umi-orm schema generate --file acceptance_test_schema.json --lang typescript --output ./generated/typescript
```

**Expected Results:**
- Code generation should complete successfully
- Generated files should include:
  - `users.ts` interface and implementation
  - `posts.ts` interface and implementation
  - Service classes with TypeScript types
  - DTO classes with TypeScript types

#### 2.3 Validate Generated Code

**Cangjie Validation:**
- All generated `.cj` files should compile without errors
- All class annotations should be present
- Method signatures should match schema definition

**TypeScript Validation:**
- All generated `.ts` files should compile without TypeScript errors
- All type definitions should be complete
- Import statements should be correct

### Step 3: Compilation Testing

#### 3.1 Cangjie Compilation Test
```bash
# Compile generated Cangjie code
cjpm build ./generated/cangjie --target postgresql

# Expected output should show successful compilation
```

#### 3.2 TypeScript Compilation Test
```bash
# Compile generated TypeScript code
cd ./generated/typescript
tsc --noEmit --skipLibCheck

# Expected output should show successful compilation
```

### Step 4: CRUD Operations Testing

#### 4.1 Database Setup

```sql
-- Create test database
CREATE DATABASE acceptance_test;

-- Create users table
CREATE TABLE users (
    id BIGSERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create posts table
CREATE TABLE posts (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    content TEXT NOT NULL,
    author_id BIGINT REFERENCES users(id) ON DELETE CASCADE,
    status VARCHAR(20) DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'archived')),
    published_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (author_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT chk_posts_status CHECK (status IN ('draft', 'published', 'archived'))
);

-- Create indexes
CREATE UNIQUE INDEX idx_users_username ON users(username);
CREATE UNIQUE INDEX idx_users_email ON users(email);
CREATE INDEX idx_posts_author ON posts(author_id);
CREATE INDEX idx_posts_status ON posts(status);
CREATE INDEX idx_posts_published ON posts(published_at);
```

#### 4.2 Cangjie Operations Test

```cangjie
import umi.orm.*
import generated.*

// Initialize ORM client
let config = DatabaseConfig(
    type: DatabaseType.PostgreSQL,
    host: "localhost",
    port: 5432,
    database: "acceptance_test",
    username: "test_user",
    password: "test_password"
)

let client = ORMClient(config: config)
try await client.initialize()

// Test CRUD operations
async func testCangjieOperations() {
    print("Testing Cangjie operations...")
    
    // Test user creation
    let user = UsersModel()
    user.username = "test_user"
    user.email = "test@example.com"
    user.passwordHash = "hashed_password"
    user.firstName = "Test"
    user.lastName = "User"
    
    let createdUser = try await client.insert(user, tableName: "users")
    print("Created user with ID: \(createdUser.getId())")
    
    // Test user retrieval
    let retrievedUser = try await client.findOne("users", condition: "id = ?", parameters: [createdUser.getId()])
    assertEqual(expected: createdUser.username, actual: retrievedUser?.username, message: "Retrieved user should match created user")
    
    // Test user update
    let updateUser = UsersModel()
    updateUser.firstName = "Updated"
    updateUser.id = createdUser.getId()
    
    try await client.update("users", setValues: ["first_name": "Updated"], condition: "id = ?", parameters: [createdUser.getId()])
    print("Updated user successfully")
    
    // Test post creation with relationship
    let post = PostsModel()
    post.title = "Test Post"
    post.content = "This is test content"
    post.authorId = createdUser.getId()
    post.status = "published"
    
    let createdPost = try await client.insert(post, tableName: "posts")
    print("Created post with ID: \(createdPost.getId())")
    
    // Test post retrieval with join
    let postWithAuthor = try await client.executeQuery("""
        SELECT p.*, u.username as author_name
        FROM posts p
        JOIN users u ON p.author_id = u.id
        WHERE p.id = ?
    """, parameters: [createdPost.getId()], returning: PostWithAuthor.self)
    
    assertNotNull(postWithAuthor, message: "Should retrieve post with author")
    assertEqual(expected: createdPost.title, actual: postWithAuthor?.title, message: "Post title should match")
    assertEqual(expected: createdUser.username, actual: postWithAuthor?.authorName, message: "Author name should match")
    
    // Test post update
    try await client.update("posts", setValues: ["title": "Updated Post"], condition: "id = ?", parameters: [createdPost.getId()])
    print("Updated post successfully")
    
    // Test post deletion with cascade
    try await client.delete("users", condition: "id = ?", parameters: [createdUser.getId()])
    print("Deleted user and associated posts")
    
    print("✓ All Cangjie CRUD operations completed successfully!")
}
```

#### 4.3 TypeScript Operations Test

```typescript
import { ORMClient, DatabaseConfig, DatabaseType } from 'umi-orm';
import { UsersModel, PostsModel, UsersService, PostsService } from './generated/services';

// Initialize ORM client
const config: DatabaseConfig = {
    type: DatabaseType.PostgreSQL,
    host: 'localhost',
    port: 5432,
    database: 'acceptance_test',
    username: 'test_user',
    password: 'test_password'
};

const client = new ORMClient(config);
await client.initialize();

// Test CRUD operations
async function testTypeScriptOperations(): Promise<void> {
    console.log("Testing TypeScript operations...");
    
    // Test user creation
    const user = new UsersModel();
    user.username = "test_user";
    user.email = "test@example.com";
    user.passwordHash = "hashed_password";
    user.firstName = "Test";
    user.lastName = "User";
    
    const createdUser = await client.insert(user, tableName: "users");
    console.log(`Created user with ID: ${createdUser.getId()}`);
    
    // Test user retrieval
    const retrievedUser = await client.findOne<UsersModel>("users", "id = ?", [createdUser.getId()]);
    if (retrievedUser) {
        assert.equal(createdUser.username, retrievedUser.username, "Retrieved user should match created user");
    }
    
    // Test user update
    const updateUser = new UsersModel();
    updateUser.firstName = "Updated";
    updateUser.id = createdUser.getId();
    
    await client.update("users", ["first_name": "Updated"], "id = ?", [createdUser.getId()]);
    console.log("Updated user successfully");
    
    // Test post creation with relationship
    const post = new PostsModel();
    post.title = "Test Post";
    post.content = "This is test content";
    post.authorId = createdUser.getId();
    post.status = "published";
    
    const createdPost = await client.insert(post, tableName: "posts");
    console.log(`Created post with ID: ${createdPost.getId()}`);
    
    // Test post retrieval with join
    interface PostWithAuthor extends PostsModel {
        authorName?: string;
    }
    
    const postWithAuthor = await client.executeQuery<PostWithAuthor>(`
        SELECT p.*, u.username as author_name
        FROM posts p
        JOIN users u ON p.author_id = u.id
        WHERE p.id = ?
    `, [createdPost.getId()]);
    
    if (postWithAuthor) {
        assert.equal(createdPost.title, postWithAuthor.title, "Post title should match");
        assert.equal(createdUser.username, postWithAuthor.authorName, "Author name should match");
    }
    
    // Test post update
    await client.update("posts", ["title": "Updated Post"], "id = ?", [createdPost.getId()]);
    console.log("Updated post successfully");
    
    // Test post deletion with cascade
    await client.delete("users", "id = ?", [createdUser.getId()]);
    console.log("Deleted user and associated posts");
    
    console.log("✓ All TypeScript CRUD operations completed successfully!");
}
```

## Success Criteria

The acceptance test passes when:

1. **Schema Validation**: ✅
   - Schema file validates without errors
   - All required fields are present
   - Relationships and constraints are properly defined

2. **Code Generation**: ✅
   - Cangjie code generates without errors
   - TypeScript code generates without errors
   - All entities and relationships are represented
   - All CRUD methods are generated

3. **Code Compilation**: ✅
   - Generated Cangjie code compiles successfully
   - Generated TypeScript code compiles successfully
   - All imports and dependencies are correct

4. **CRUD Operations**: ✅
   - Create operations work correctly
   - Read operations return expected data
   - Update operations modify data correctly
   - Delete operations work with proper cascading
   - Relationships are handled correctly
   - All operations complete within acceptable time limits

## Performance Benchmarks

### Code Generation Performance
- Schema validation: < 5 seconds
- Code generation: < 30 seconds per entity
- Total workflow: < 2 minutes

### Database Operations Performance
- Single record operations: < 50ms p95
- Batch operations: < 200ms for 100 records
- Complex queries with joins: < 100ms p95

## Test Execution

### Manual Testing
```bash
# Run the complete acceptance test
umi-orm acceptance-test

# Run individual components
umi-orm acceptance-test --component schema-validation
umi-orm acceptance-test --component code-generation
umi-orm acceptance-test --component compilation
umi-orm acceptance-test --component crud-operations
```

### Automated Testing
```bash
# Run full test suite
umi-orm test-acceptance --verbose
```

## Expected Output

Successful test execution should output:

```
🚀 Running UMI-ORM Acceptance Tests...

📋 Schema Validation
✅ Schema file validation passed
✅ All required fields present
✅ Relationships properly defined
✅ Constraints syntactically correct

📋 Code Generation
✅ Cangjie code generation successful (2.3s)
✅ TypeScript code generation successful (1.8s)
✅ Generated 8 files total
✅ All entities and relationships represented

📋 Code Compilation
✅ Cangjie compilation successful
✅ TypeScript compilation successful
✅ All imports and dependencies correct

📋 CRUD Operations
✅ Create operations working
✅ Read operations returning expected data
✅ Update operations modifying data correctly
✅ Delete operations with proper cascading
✅ Relationships handled correctly

📋 Performance Benchmarks
✅ Code generation: 2.3s (< 5s target)
✅ CRUD operations: 45ms p95 (< 50ms target)
✅ All components completed within performance targets

🎉 All Acceptance Tests Passed Successfully!
```

## Integration Test Files

The acceptance test should be implemented as:

- `tests/acceptance/us1_schema_codegen.cj` - Main test implementation
- `tests/acceptance/schema_test_data.sql` - Test data and schema
- `tests/acceptance/crud_operations_test.cj` - CRUD operation tests
- `tests/acceptance/performance_benchmark.cj` - Performance validation

## Troubleshooting

### Common Issues

1. **Schema Validation Errors**
   - Check JSON syntax
   - Verify all required fields
   - Validate relationship definitions

2. **Code Generation Failures**
   - Check template syntax
   - Verify file system permissions
   - Check for missing dependencies

3. **Compilation Errors**
   - Verify import paths
   - Check for syntax errors
   - Verify type definitions

4. **Database Connection Issues**
   - Check database configuration
   - Verify connection parameters
   - Check database server status

### Getting Help

```bash
# Get help with acceptance tests
umi-orm help acceptance-test

# Get detailed component help
umi-orm help acceptance-test --component schema-validation
```

This acceptance test validates that UMI-ORM can successfully:
1. Parse and validate complex schema definitions
2. Generate type-safe client code for multiple languages
3. Compile generated code without errors
4. Execute all CRUD operations with proper relationships
5. Handle complex queries and transactions
6. Maintain performance within specified benchmarks