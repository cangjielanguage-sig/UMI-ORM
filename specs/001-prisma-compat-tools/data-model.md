# Data Model: UMI-ORM Prisma-Compatible Schema Tools

## Entities

### PrismaCompatibleSchemaDefinition
- **Fields**:
  - fileName: String (required) - Path to the schema definition file (e.g., schema.umi)
  - content: String (required) - The actual Prisma-compatible schema content
  - version: String (optional) - Version of the schema format
  - createdAt: DateTime (required) - When the schema was created
  - updatedAt: DateTime (optional) - When the schema was last modified
  - models: Array[PrismaModelDefinition] (required) - Collection of model definitions in the schema
  - datasource: PrismaDatasourceDefinition (required) - Database connection configuration
  - generators: Array[PrismaGeneratorDefinition] (optional) - Code generation configurations

- **Validation Rules**:
  - fileName must have .umi extension
  - content must follow Prisma schema format with annotations
  - models array must not be empty
  - datasource must be properly configured with required fields

- **Relationships**: Contains PrismaModelDefinition, PrismaDatasourceDefinition, and PrismaGeneratorDefinition

### PrismaModelDefinition
- **Fields**:
  - name: String (required) - Name of the model/table
  - fields: Array[PrismaFieldDefinition] (required) - Collection of field definitions
  - annotations: Array[PrismaAnnotation] (optional) - Collection of model-level annotations
  - documentation: String (optional) - Documentation comment for the model

- **Validation Rules**:
  - name must be a valid Prisma identifier
  - field names must be unique within the model
  - field names must follow Prisma naming conventions
  - field names default is the same as the database column name unless specified otherwise

### PrismaFieldDefinition
- **Fields**:
  - name: String (required) - Name of the field/column
  - dataType: String (required) - Cangjie data type (String, Int64 etc.)
  - isRequired: Bool (required) - Whether the field is required (no ? suffix)
  - isList: Bool (required) - Whether the field is a list (with [] suffix)
  - isOptional: Bool (required) - Whether the field is optional (with ? suffix)
  - defaultValue: String (optional) - Default value for the field
  - attributes: Array[PrismaAttribute] (optional) - Collection of field attributes (@id, @unique, etc.)
  - documentation: String (optional) - Documentation comment for the field

- **Validation Rules**:
  - name must be a valid identifier
  - dataType must be a supported Cangjie data type
  - Only one of isRequired, isList, or isOptional can be true for scalar types
  - At least one attribute must be @id for primary key or model must have an implicit ID

### PrismaDatasourceDefinition
- **Fields**:
  - name: String (required) - Name of the datasource (typically "db")
  - provider: String (required) - Database provider (postgresql, mysql, sqlite, sqlserver)
  - url: String (required) - Database connection URL (can be env var reference)
  - shadowDatabaseUrl: String (optional) - Shadow database URL for migrations

- **Validation Rules**:
  - name must be "db" (standard Prisma convention)
  - provider must be one of the supported Prisma database providers
  - url must follow Prisma connection string format

### PrismaGeneratorDefinition
- **Fields**:
  - name: String (required) - Name of the generator (typically "client")
  - provider: String (required) - Generator provider name
  - output: String (optional) - Output directory for generated files
  - binaryTargets: Array[String] (optional) - Binary targets for different platforms

- **Validation Rules**:
  - name should be "client" for the main ORM client
  - provider must be a valid Prisma generator

### PrismaAttribute
- **Fields**:
  - name: String (required) - Name of the attribute (e.g., "id", "unique", "default")
  - arguments: Array[PrismaAttributeValue] (optional) - Arguments passed to the attribute
  - documentation: String (optional) - Documentation comment for the attribute

- **Validation Rules**:
  - name must be a valid Prisma attribute (@id, @unique, @default, @relation, etc.)
  - arguments must be valid for the specific attribute type

### PrismaAnnotation
- **Fields**:
  - type: String (required) - Type of annotation (e.g., "map", "index", "unique")
  - parameters: Array[PrismaAttributeValue] (optional) - Parameters for the annotation

- **Validation Rules**:
  - type must be a valid Prisma annotation type
  - parameters must be valid for the specific annotation type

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

### PullOperation
- **Fields**:
  - sourceConnection: DatabaseConnection (required) - Connection to source database
  - outputSchema: PrismaCompatibleSchemaDefinition (required) - Generated Prisma-compatible schema definition
  - prismaCompatibleOptions: PullOptions (optional) - Additional pull operation options matching Prisma parameters

- **Validation Rules**:
  - sourceConnection must be valid and accessible
  - outputSchema must have valid file path with .prisma extension
  - options must be compatible with Prisma's pull command parameters

### PushOperation
- **Fields**:
  - targetConnection: DatabaseConnection (required) - Connection to target database
  - inputSchema: PrismaCompatibleSchemaDefinition (required) - Prisma-compatible schema to apply to database
  - prismaCompatibleOptions: PushOptions (optional) - Additional push operation options matching Prisma parameters
  - isDryRun: Boolean (optional) - Whether this is a dry-run operation

- **Validation Rules**:
  - targetConnection must be valid and accessible
  - inputSchema must be valid and exist
  - options must be compatible with Prisma's push command parameters

### PullOptions
- **Fields**:
  - schemaFile: String (optional) - Path to schema file (default: schema.umi)
  - url: String (optional) - Database URL (overrides datasource in schema)
  - force: Bool (optional) - Force pull even with warnings
  - print: Bool (optional) - Print the schema to stdout instead of writing to file
  - verbose: Bool (optional) - Enable verbose output

- **Validation Rules**:
  - Parameters must match Prisma's db pull command options

### PushOptions
- **Fields**:
  - schemaFile: String (optional) - Path to schema file (default: schema.umi)
  - url: String (optional) - Database URL (overrides datasource in schema)
  - force: Bool (optional) - Force push without confirmation
  - skipGenerate: Bool (optional) - Skip triggering generate
  - acceptDataLoss: Bool (optional) - Accept potential data loss
  - verbose: Bool (optional) - Enable verbose output

- **Validation Rules**:
  - Parameters must match Prisma's db push command options