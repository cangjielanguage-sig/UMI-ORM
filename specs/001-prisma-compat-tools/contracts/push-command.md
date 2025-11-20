# CLI Contract: umi-orm push Command (Prisma-compatible)

## Command Definition

```
umi-orm push [options]
```

## Arguments (Prisma-compatible parameters)

### Positional Arguments
- None

### Optional Arguments
- `--schema <path>` - Path to schema file (default: schema.umi)
- `--url <database_url>` - Database connection string (overrides datasource url in schema file)
- `--force` - Ignore data loss warnings
- `--skip-generate` - Skip triggering generate
- `--accept-data-loss` - Skip interactive data loss confirmation
- `--verbose` - Enable verbose logging
- `--help` - Show help message

## Input Format
- Schema file follows Prisma schema format with annotations (similar to docs/uctoo/schema.prisma)
- Database URL follows standard format: `protocol://username:password@host:port/database`
- Supported protocols: `postgresql:`, `mysql:`, `sqlite:`, `sqlserver:`

## Output Format
- Success: Database schema updated according to umi schema definition file
- Success message to stdout: `"Pushing changes..."` during operation, specific success message when complete
- Success message should include information about what changes were applied
- Progress information to stdout if verbose mode is enabled
- Errors to stderr in format: `"Error: <detailed error message>"`

## Exit Codes
- `0`: Success
- `1`: General error
- `2`: Invalid arguments
- `3`: Database connection error
- `4`: Schema validation error
- `5`: Schema application error
- `6`: Prisma compatibility error

## Examples

```
# Push schema to database (default schema.umi)
umi-orm push

# Push schema with specific schema file
umi-orm push --schema=./path/to/schema.umi

# Push schema with explicit database URL
umi-orm push --url postgresql://user:pass@localhost:5432/mydb

# Force push ignoring data loss warnings
umi-orm push --force

# Push without triggering generate
umi-orm push --skip-generate

# Accept potential data loss without confirmation
umi-orm push --accept-data-loss

# Verbose mode
umi-orm push --verbose
```

## Error Scenarios

1. **Invalid database URL**
   - Exit code: 2
   - Error message: "Error: Invalid database URL format"

2. **Invalid schema file**
   - Exit code: 4
   - Error message: "Error: P1012: Schema parsing failed: <specific reason>"

3. **Database connection failure**
   - Exit code: 3
   - Error message: "Error: P1001: Migration engine error: <specific reason>"

4. **Authentication failure**
   - Exit code: 3
   - Error message: "Error: P1000: Authentication failed against database server at `host:port`"

5. **Schema application conflict**
   - Exit code: 5
   - Error message: "Error: Cannot apply schema changes - <specific reason>"

6. **Insufficient permissions**
   - Exit code: 5
   - Error message: "Error: Insufficient permissions to modify database schema"

7. **Potential data loss without acceptance**
   - Exit code: 5
   - Error message: "Error: Migration cancelled: Potentially destructive change. Use --accept-data-loss to ignore these errors."

## Prisma Compatibility Requirements
- Command-line arguments must match Prisma's `db push` parameter names and behavior
- Error messages should follow Prisma's error code format where applicable
- Schema validation must follow Prisma's validation rules
- Confirmation prompts for data loss must match Prisma behavior
- Output format should be consistent with Prisma's push command

## Success Criteria
- Command completes with exit code 0
- Database schema matches the Prisma schema definition file
- All tables, columns, relationships, and constraints are applied correctly in Prisma format
- Data in existing tables is preserved (when applicable)
- Command-line parameters are compatible with Prisma's db push command
- Schema file corresponds to a single database as specified in requirements