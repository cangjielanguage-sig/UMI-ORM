# CLI Contract: umi-orm push Command

## Command Definition

```
umi-orm push [options]
```

## Arguments

### Positional Arguments
- None

### Optional Arguments
- `--database-url <url>` - Database connection URL (required)
- `--schema-file <path>` - Path to schema definition file (default: schema.cj)
- `--force` - Force push without confirmation prompts
- `--dry-run` - Show what would be pushed without making changes
- `--verbose` - Enable verbose output
- `--apply-migrations` - Apply pending migrations during push
- `--help` - Show help message

## Input Format
- Database URL follows standard format: `protocol://username:password@host:port/database`
- Supported protocols: `postgresql:`, `mysql:`, `sqlite:`, `sqlserver:`, `oracle:`
- Schema file must be a valid UMI-ORM schema definition file

## Output Format
- Success: Database schema updated according to schema definition file
- Success message to stdout: `"Schema successfully pushed to database"`
- Dry-run output to stdout: List of changes that would be applied
- Progress information to stdout if verbose mode is enabled
- Errors to stderr in format: `"Error: <detailed error message>"`

## Exit Codes
- `0`: Success
- `1`: General error
- `2`: Invalid arguments
- `3`: Database connection error
- `4`: Schema validation error
- `5`: Schema application error

## Examples

```
# Push schema to PostgreSQL database
umi-orm push --database-url postgresql://user:pass@localhost:5432/mydb

# Push schema from custom file
umi-orm push --database-url mysql://user:pass@localhost:3306/mydb --schema-file my-schema.cj

# Dry run to see changes without applying them
umi-orm push --database-url postgresql://user:pass@localhost:5432/mydb --dry-run

# Force push without confirmation
umi-orm push --database-url sqlite://./mydb.sqlite --force --verbose
```

## Error Scenarios

1. **Invalid database URL**
   - Exit code: 2
   - Error message: "Error: Invalid database URL format"

2. **Invalid schema file**
   - Exit code: 4
   - Error message: "Error: Invalid schema file format - <specific reason>"

3. **Database connection failure**
   - Exit code: 3
   - Error message: "Error: Failed to connect to database - <specific reason>"

4. **Authentication failure**
   - Exit code: 3
   - Error message: "Error: Database authentication failed"

5. **Schema application conflict**
   - Exit code: 5
   - Error message: "Error: Schema conflict detected - <specific reason>"

6. **Insufficient permissions**
   - Exit code: 5
   - Error message: "Error: Insufficient permissions to modify database schema"

## Success Criteria
- Command completes with exit code 0
- Database schema matches the schema definition file
- All tables, columns, relationships, and constraints are applied correctly
- Data in existing tables is preserved (when applicable)