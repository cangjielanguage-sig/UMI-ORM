# Example Schema for Users

This is a simple user management schema example for UMI-ORM.

## Schema Details

- **Name**: users_schema
- **Version**: 1.0.0
- **Database**: PostgreSQL
- **Description**: User accounts management system

## Tables

### users

User accounts table with basic profile information.

#### Fields

| Name | Type | Nullable | Auto Increment | Unique | Default | Description |
|-------|------|----------|---------------|--------|---------|-------------|
| id | bigint | No | Yes | No | | Primary key for users |
| username | varchar(50) | No | No | Yes | | Unique username |
| email | varchar(100) | No | No | Yes | | Unique email address |
| password_hash | varchar(255) | No | No | No | | Hashed password |
| first_name | varchar(50) | Yes | No | No | | User's first name |
| last_name | varchar(50) | Yes | No | No | | User's last name |
| created_at | datetime | No | No | No | CURRENT_TIMESTAMP | Account creation time |
| updated_at | datetime | No | No | No | CURRENT_TIMESTAMP | Last update time |
| is_active | boolean | No | No | No | true | Account status |
| last_login_at | datetime | Yes | No | No | | Last login timestamp |

#### Primary Key

- `id` (bigint, auto increment)

#### Indexes

| Name | Fields | Unique | Description |
|------|--------|--------|-------------|
| idx_users_username | username | Yes | Unique index on username |
| idx_users_email | email | Yes | Unique index on email |
| idx_users_last_login | last_login_at | No | Index for finding recently active users |
| idx_users_active | is_active | No | Index for filtering active users |

#### Constraints

| Name | Type | Fields | Description |
|------|------|--------|-------------|
| pk_users | PRIMARY KEY | id | Primary key constraint |
| uq_users_username | UNIQUE | username | Unique constraint on username |
| uq_users_email | UNIQUE | email | Unique constraint on email |
| chk_users_active | CHECK | is_active | Ensures is_active is either true or false |

---

### user_profiles

Extended user profile information.

#### Fields

| Name | Type | Nullable | Default | Description |
|-------|------|----------|-------------|
| id | bigint | No | | Profile primary key |
| user_id | bigint | No | | Foreign key to users table |
| avatar_url | varchar(255) | Yes | | Profile avatar URL |
| bio | text | Yes | | User biography |
| phone | varchar(20) | Yes | | Phone number |
| date_of_birth | date | Yes | | Date of birth |
| created_at | datetime | No | CURRENT_TIMESTAMP | Profile creation time |
| updated_at | datetime | No | CURRENT_TIMESTAMP | Profile update time |

#### Primary Key

- `id` (bigint, auto increment)

#### Foreign Key

| Name | Referenced Table | Referenced Column | On Delete | On Update |
|------|----------------|----------------|-----------|-----------|
| fk_user_profiles_user_id | users | id | CASCADE | CASCADE |

#### Indexes

| Name | Fields | Unique | Description |
|------|--------|--------|-------------|
| fk_user_profiles_user_id | user_id | No | Foreign key index |

#### Constraints

| Name | Type | Fields | Description |
|------|------|--------|-------------|
| pk_user_profiles | PRIMARY KEY | id | Primary key constraint |
| fk_user_profiles_user_id | FOREIGN KEY | user_id | Foreign key constraint |

---

### user_roles

Many-to-many relationship between users and roles.

#### Fields

| Name | Type | Nullable | Description |
|-------|------|----------|-------------|
| id | bigint | No | Composite primary key part 1 |
| user_id | bigint | No | Foreign key to users table |
| role_id | bigint | No | Foreign key to roles table |
| assigned_at | datetime | No | CURRENT_TIMESTAMP | Assignment timestamp |

#### Primary Key

- Composite: `(user_id, role_id)`

#### Foreign Keys

| Name | Referenced Table | Referenced Column | On Delete | On Update |
|------|----------------|----------------|-----------|-----------|
| fk_user_roles_user_id | users | id | CASCADE | CASCADE |
| fk_user_roles_role_id | roles | id | CASCADE | CASCADE |

#### Constraints

| Name | Type | Fields | Description |
|------|------|--------|-------------|
| pk_user_roles | PRIMARY KEY | user_id, role_id | Composite primary key |
| fk_user_roles_user_id | FOREIGN KEY | user_id | Foreign key constraint |
| fk_user_roles_role_id | FOREIGN KEY | role_id | Foreign key constraint |

---

### roles

Role definitions for user permissions.

#### Fields

| Name | Type | Nullable | Default | Description |
|-------|------|----------|-------------|
| id | bigint | No | | Primary key |
| name | varchar(50) | No | | Role name |
| description | text | Yes | | Role description |
| created_at | datetime | No | CURRENT_TIMESTAMP | Creation timestamp |
| updated_at | datetime | No | CURRENT_TIMESTAMP | Update timestamp |

#### Primary Key

- `id` (bigint, auto increment)

#### Indexes

| Name | Fields | Unique | Description |
|------|--------|--------|-------------|
| uq_roles_name | name | Yes | Unique index on role name |

#### Constraints

| Name | Type | Fields | Description |
|------|------|--------|-------------|
| pk_roles | PRIMARY KEY | id | Primary key constraint |
| uq_roles_name | UNIQUE | name | Unique constraint on role name |

---

## Relationships

### One-to-Many Relationships

1. **users → user_profiles**
   - Type: One-to-Many
   - Description: One user can have multiple profile records (historical)
   - Local Key: users.id
   - Foreign Key: user_profiles.user_id

2. **roles → user_roles**
   - Type: One-to-Many
   - Description: One role can be assigned to many users
   - Local Key: roles.id
   - Foreign Key: user_roles.role_id

3. **users → user_roles**
   - Type: One-to-Many
   - Description: One user can have multiple roles
   - Local Key: users.id
   - Foreign Key: user_roles.user_id

## Enums

### user_status

User account status enumeration.

#### Values

| Value | Description |
|--------|-------------|
| pending | User account is pending verification |
| active | User account is active |
| suspended | User account is temporarily suspended |
| deactivated | User account is deactivated |

---

### role_type

Role type enumeration for user permissions.

#### Values

| Value | Description |
|--------|-------------|
| system | System-level roles with full permissions |
| admin | Administrator roles with extended permissions |
| moderator | Moderator roles with limited administrative permissions |
| user | Regular user role with standard permissions |
| guest | Guest role with read-only permissions |

---

## Sample Data

### Users

| username | email | first_name | last_name | is_active |
|----------|-------|-------------|------------|------------|
| admin | admin@example.com | Admin | User | true |
| john_doe | john@example.com | John | Doe | true |
| jane_smith | jane@example.com | Jane | Smith | true |

### Roles

| name | description | type |
|------|-------------|------|
| administrator | Full system administrator | system |
| moderator | Content moderator | admin |
| user | Regular user | user |
| guest | Guest user | guest |

---

## Usage Examples

### Basic CRUD Operations

```cangjie
// Create user
let user = User()
user.username = "newuser"
user.email = "newuser@example.com"
user.password_hash = hashPassword("password123")
user.first_name = "New"
user.last_name = "User"

try await client.insert(user, tableName: "users")

// Query user
let user = try await client.findOne<User>(
    tableName: "users",
    condition: "username = ?",
    parameters: ["newuser"]
)

// Update user
let updateData = ["first_name": "Updated", "last_name": "User"]
try await client.update("users", setValues: updateData, condition: "id = ?", parameters: [userId])

// Delete user
try await client.delete("users", condition: "id = ?", parameters: [userId])
```

### Advanced Queries

```cangjie
// Join with profile information
let userWithProfile = try await client.executeQuery<UserWithProfile>(
    sql: """
    SELECT u.*, p.avatar_url, p.bio
    FROM users u
    LEFT JOIN user_profiles p ON u.id = p.user_id AND p.is_current = true
    WHERE u.is_active = true
    ORDER BY u.created_at DESC
    LIMIT 10
    """
)

// Complex filtering with pagination
let usersPage = try await client.findMany<User>(
    tableName: "users",
    condition: "is_active = true AND last_login_at >= ?",
    parameters: [Date.from(daysAgo: 30)],
    page: 1,
    pageSize: 20
)

// User role assignment
let userRole = try await client.findOne<UserRole>(
    tableName: "user_roles",
    condition: "user_id = ? AND role_id = ?",
    parameters: [userId, roleId]
)
```

---

## Database-Specific Notes

### PostgreSQL

- Uses `SERIAL` for auto-increment fields
- Uses `TEXT` type for long text fields
- Uses `TIMESTAMP WITH TIME ZONE` for datetime fields
- Supports `INSERT ... ON CONFLICT` for upsert operations

### MySQL

- Uses `INT AUTO_INCREMENT` for auto-increment fields
- Uses `VARCHAR` for character fields with length
- Uses `DATETIME` for datetime fields
- Supports `ON DUPLICATE KEY UPDATE` for upsert operations

### SQLite

- Uses `INTEGER PRIMARY KEY AUTOINCREMENT` for auto-increment fields
- Uses `TEXT` for text fields
- Uses `DATETIME` for datetime fields
- Limited foreign key support

---

## Performance Considerations

1. **Indexes**: Essential for query performance on large datasets
2. **Partitions**: Consider date-based partitioning for very large tables
3. **Normalization**: Current design follows 3NF principles
4. **Queries**: Use indexed columns in WHERE clauses

---

## Security Notes

1. **Password Storage**: Always store hashed passwords, never plain text
2. **SQL Injection**: Use parameterized queries only
3. **Data Access**: Implement proper RBAC controls
4. **Audit Logging**: Log all sensitive operations

---

## Migration Strategy

1. **Version Control**: Track schema versions for migrations
2. **Backward Compatibility**: Maintain compatibility with existing data
3. **Rollback Support**: Always include rollback procedures
4. **Testing**: Test migrations with real data before deployment