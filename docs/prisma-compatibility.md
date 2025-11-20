# Prisma Compatibility in UMI-ORM

This document outlines how UMI-ORM maintains compatibility with Prisma ORM features, particularly focusing on schema definition and command-line interface compatibility.

## Schema Format Compatibility

UMI-ORM maintains full compatibility with Prisma schema format, allowing developers to use familiar Prisma schema definitions with minimal changes.

### Supported Prisma Features

- **Model Definitions**: Standard Prisma model syntax with fields, types, and attributes
- **Data Types**: All standard Prisma scalar types (String, Int, Float, Boolean, DateTime, Json, etc.)
- **Attributes**: Common Prisma field attributes like `@id`, `@unique`, `@default`, `@relation`
- **Annotations**: Model-level annotations like `@@index`, `@@unique`
- **Datasources**: Standard datasource configuration with supported database providers
- **Generators**: Generator configuration blocks

### Datasource Configuration

UMI-ORM supports the standard Prisma datasource configuration format:

```prisma
datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}
```

Supported database providers include:
- `postgresql`
- `mysql`
- `sqlite`
- `sqlserver`
- `oracle`

## Command-Line Interface Compatibility

UMI-ORM provides Prisma-compatible command-line interfaces:

### Pull Command

The `umi-orm pull` command mirrors `npx prisma db pull` functionality:

```bash
# Basic usage
umi-orm pull

# With specific schema file
umi-orm pull --schema=./path/to/schema.prisma

# With explicit database URL
umi-orm pull --url postgresql://user:pass@localhost:5432/mydb

# Print to stdout instead of writing to file
umi-orm pull --print

# Force operation
umi-orm pull --force
```

### Push Command

The `umi-orm push` command mirrors `npx prisma db push` functionality:

```bash
# Basic usage
umi-orm push

# With specific schema file
umi-orm push --schema=./path/to/schema.prisma

# With explicit database URL
umi-orm push --url postgresql://user:pass@localhost:5432/mydb

# Force operation without confirmation
umi-orm push --force

# Skip code generation
umi-orm push --skip-generate

# Accept data loss
umi-orm push --accept-data-loss
```

## Database Support

UMI-ORM supports the same databases as Prisma with equivalent connection string formats:

- **PostgreSQL**: `postgresql://user:pass@host:port/database`
- **MySQL**: `mysql://user:pass@host:port/database`
- **SQLite**: `file:./path/to/database.db`
- **SQL Server**: `sqlserver://server:port;database=database`
- **Oracle**: `oracle://user:pass@host:port/service`

## Type Mapping

UMI-ORM maintains Prisma-compatible type mappings:

| Prisma Type | Description |
|-------------|-------------|
| String | Variable-length string |
| Int | 32-bit signed integer |
| BigInt | 64-bit signed integer |
| Float | Double precision floating point |
| Decimal | Precise decimal value |
| Boolean | True or false value |
| DateTime | Timestamp with timezone |
| Json | JSON data |
| Bytes | Binary data |

## Attributes and Annotations

UMI-ORM supports common Prisma attributes:

- `@id` - Primary key indicator
- `@unique` - Unique constraint
- `@default` - Default value
- `@relation` - Relationship definition
- `@@index` - Model-level index annotation
- `@@unique` - Model-level unique constraint annotation

This compatibility allows developers transitioning from Prisma to use familiar patterns and syntax with UMI-ORM.