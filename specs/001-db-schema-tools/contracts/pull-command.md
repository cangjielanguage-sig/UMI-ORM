# CLI Contract: umi-orm pull Command

## Command Definition

```
umi-orm pull [options]
```

## Arguments

### Positional Arguments
- None

### Optional Arguments
- `--database-url <url>` - Database connection URL (required)
- `--schema-file <path>` - Path to output schema file (default: schema.cj)
- `--include-tables <table1,table2...>` - Only include specific tables
- `--exclude-tables <table1,table2...>` - Exclude specific tables
- `--dry-run` - Show what would be pulled without making changes
- `--verbose` - Enable verbose output
- `--help` - Show help message

## Input Format
- Database URL follows standard format: `protocol://username:password@host:port/database`
- Supported protocols: `postgresql:`, `mysql:`, `sqlite:`, `sqlserver:`, `oracle:`

## Output Format
- Success: Generates schema definition file at specified location
- Success message to stdout: `"Schema successfully pulled from database to <path>"`
- Progress information to stdout if verbose mode is enabled
- Errors to stderr in format: `"Error: <detailed error message>"`

## Exit Codes
- `0`: Success
- `1`: General error
- `2`: Invalid arguments
- `3`: Database connection error
- `4`: Schema generation error

## Examples

```
# Pull schema from PostgreSQL database
umi-orm pull --database-url postgresql://user:pass@localhost:5432/mydb

# Pull schema with custom output file
umi-orm pull --database-url mysql://user:pass@localhost:3306/mydb --schema-file my-schema.cj

# Pull only specific tables
umi-orm pull --database-url postgresql://user:pass@localhost:5432/mydb --include-tables users,posts

# Verbose mode
umi-orm pull --database-url sqlite://./mydb.sqlite --verbose
```

## Error Scenarios

1. **Invalid database URL**
   - Exit code: 2
   - Error message: "Error: Invalid database URL format"

2. **Database connection failure**
   - Exit code: 3
   - Error message: "Error: Failed to connect to database - <specific reason>"

3. **Authentication failure**
   - Exit code: 3
   - Error message: "Error: Database authentication failed"

4. **Insufficient permissions**
   - Exit code: 3
   - Error message: "Error: Insufficient permissions to read database schema"

5. **Output directory not writable**
   - Exit code: 4
   - Error message: "Error: Cannot write to output directory - <specific reason>"

## Success Criteria
- Command completes with exit code 0
- Schema file is generated at specified location
- File contains valid UMI-ORM schema definition
- All tables, columns, relationships, and constraints from source database are represented