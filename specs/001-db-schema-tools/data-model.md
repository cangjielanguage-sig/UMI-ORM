# Data Model: UMI-ORM Database Schema Tools

## Entities

### DatabaseConnection
- **Fields**:
  - connectionString: String (required) - The database connection string
  - host: String (optional) - Database host address
  - port: Integer (optional) - Database port number
  - username: String (optional) - Database username
  - password: String (optional) - Database password
  - databaseName: String (optional) - Name of the specific database
  - databaseType: String (required) - Type of database (PostgreSQL, MySQL, SQLite, SQL Server, Oracle)
  - sslEnabled: Boolean (optional) - Whether SSL is enabled for connection

- **Validation Rules**:
  - connectionString must follow standard database connection URI format
  - port must be between 1 and 65535
  - databaseType must be one of the supported types

- **Relationships**: Used by PullOperation and PushOperation entities

### SchemaDefinition
- **Fields**:
  - fileName: String (required) - Path to the schema definition file
  - content: String (required) - The actual schema content
  - version: String (optional) - Version of the schema format
  - createdAt: DateTime (required) - When the schema was created
  - updatedAt: DateTime (optional) - When the schema was last modified
  - entities: Array[EntityDefinition] (required) - Collection of entity definitions in the schema

- **Validation Rules**:
  - fileName must have appropriate extension (e.g., .cj, .schema)
  - content must be valid UMI-ORM schema definition
  - entities array must not be empty

### EntityDefinition
- **Fields**:
  - name: String (required) - Name of the entity/table
  - fields: Array[FieldDefinition] (required) - Collection of field definitions
  - primaryKey: Array[String] (required) - Names of primary key fields
  - indexes: Array[IndexDefinition] (optional) - Collection of index definitions
  - relationships: Array[RelationshipDefinition] (optional) - Collection of relationship definitions

- **Validation Rules**:
  - name must be a valid identifier
  - primaryKey fields must exist in the fields array
  - field names must be unique

### FieldDefinition
- **Fields**:
  - name: String (required) - Name of the field/column
  - dataType: String (required) - Data type of the field
  - isNullable: Boolean (optional) - Whether the field allows null values
  - isUnique: Boolean (optional) - Whether the field has a unique constraint
  - defaultValue: String (optional) - Default value for the field
  - constraints: Array[String] (optional) - Additional field constraints

- **Validation Rules**:
  - name must be a valid identifier
  - dataType must be a supported data type in the target database

### IndexDefinition
- **Fields**:
  - name: String (optional) - Name of the index
  - fields: Array[String] (required) - Field names included in the index
  - isUnique: Boolean (optional) - Whether the index is unique
  - isClustered: Boolean (optional) - Whether the index is clustered

- **Validation Rules**:
  - fields array must not be empty
  - Each field must exist in the entity

### RelationshipDefinition
- **Fields**:
  - name: String (optional) - Name of the relationship
  - type: String (required) - Type of relationship (one-to-one, one-to-many, many-to-many)
  - fromEntity: String (required) - Source entity name
  - toEntity: String (required) - Target entity name
  - foreignKey: String (optional) - Foreign key field name
  - onDelete: String (optional) - Action on delete (CASCADE, SET NULL, etc.)
  - onUpdate: String (optional) - Action on update (CASCADE, SET NULL, etc.)

- **Validation Rules**:
  - type must be one of the supported relationship types
  - fromEntity and toEntity must exist in the schema

### PullOperation
- **Fields**:
  - sourceConnection: DatabaseConnection (required) - Connection to source database
  - outputSchema: SchemaDefinition (required) - Generated schema definition
  - options: PullOptions (optional) - Additional pull operation options

- **Validation Rules**:
  - sourceConnection must be valid and accessible
  - outputSchema must have valid file path

### PushOperation
- **Fields**:
  - targetConnection: DatabaseConnection (required) - Connection to target database
  - inputSchema: SchemaDefinition (required) - Schema to apply to database
  - options: PushOptions (optional) - Additional push operation options
  - isDryRun: Boolean (optional) - Whether this is a dry-run operation

- **Validation Rules**:
  - targetConnection must be valid and accessible
  - inputSchema must be valid and exist

### PullOptions
- **Fields**:
  - includeTables: Array[String] (optional) - Specific tables to include
  - excludeTables: Array[String] (optional) - Tables to exclude
  - outputFormat: String (optional) - Format for output schema
  - verbose: Boolean (optional) - Whether to provide verbose output

### PushOptions
- **Fields**:
  - force: Boolean (optional) - Force push even with potential conflicts
  - skipConfirmation: Boolean (optional) - Skip user confirmation prompts
  - applyMigrations: Boolean (optional) - Apply pending migrations
  - verbose: Boolean (optional) - Whether to provide verbose output