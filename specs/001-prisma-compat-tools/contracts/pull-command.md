# CLI Contract: umi-orm pull Command (Prisma-compatible)

## Command Definition

```
umi-orm pull [options]
```

## Arguments (Prisma-compatible parameters)

### Positional Arguments
- None

### Optional Arguments
- `--schema <path>` - Path to schema file (default: schema.umi)
- `--url <database_url>` - Database connection string (overrides datasource url in schema file)
- `--force` - Ignore current umi schema, force pull
- `--print` - Print the schema diff to stdout instead of writing to the file
- `--composite-type-depth <number>` - Set the introspection depth for composite types (0 to disable) (default: unlimited)
- `--verbose` - Enable verbose logging
- `--help` - Show help message

## Input Format
- Schema file follows Prisma schema format with annotations (similar to docs/uctoo/schema.prisma)
- Database URL follows standard format: `protocol://username:password@host:port/database`
- Supported protocols: `postgresql:`, `mysql:`, `sqlite:`, `sqlserver:`

## Output Format
- Success: Generates Prisma-compatible schema definition file at specified location
- Success message to stdout: `"Introspecting..."` during operation, `"Introspection finished & umi schema file was updated.` when complete
- When `--print` is used: Output schema to stdout instead of file
- Progress information to stdout if verbose mode is enabled
- Errors to stderr in format: `"Error: <detailed error message>"`

## Exit Codes
- `0`: Success
- `1`: General error
- `2`: Invalid arguments
- `3`: Database connection error
- `4`: Schema generation error
- `5`: Prisma compatibility error

## Examples

```
# Pull schema from database (default schema.umi)
umi-orm pull

# Pull schema with specific schema file
umi-orm pull --schema=./path/to/schema.umi

# Pull schema with explicit database URL
umi-orm pull --url postgresql://user:pass@localhost:5432/mydb

# Print schema to stdout instead of writing to file
umi-orm pull --print

# Pull with force option
umi-orm pull --force

# Verbose mode
umi-orm pull --verbose
```

## Error Scenarios

1. **Invalid database URL**
   - Exit code: 2
   - Error message: "Error: Invalid database URL format"

2. **Database connection failure**
   - Exit code: 3
   - Error message: "Error: P1001: Introspection failed for an unexpected reason. Please create an issue at https://gitcode.com/Cangjie-SIG/UMI-ORM/issues stating the target database, the introspected schema and the error."

3. **Authentication failure**
   - Exit code: 3
   - Error message: "Error: P1000: Authentication failed against database server at `host:port`"

4. **Insufficient permissions**
   - Exit code: 3
   - Error message: "Error: Cannot introspect: the database is not accessible."

5. **Output directory not writable**
   - Exit code: 4
   - Error message: "Error: Cannot write to schema file - <specific reason>"

## Prisma Compatibility Requirements
- Command-line arguments must match Prisma's `db pull` parameter names and behavior
- Error messages should follow Prisma's error code format where applicable
- Schema output must be compatible with Prisma schema format
- Each schema file corresponds to a single database as specified in requirements

## Success Criteria
- Command completes with exit code 0
- Prisma-compatible schema file is generated at specified location
- File contains valid Prisma schema definition with proper annotations
- All tables, columns, relationships, and constraints from source database are represented in Prisma format
- Command-line parameters are compatible with Prisma's db pull command