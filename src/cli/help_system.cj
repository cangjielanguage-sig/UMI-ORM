/*
 * UMI-ORM CLI Help System
 *
 * Comprehensive help system for UMI-ORM command-line interface.
 * Provides contextual help, command documentation, and usage examples.
 */

package umi.orm.cli

import std.unsafe.*
import std.types.*
import std.cj.*
import umi.orm.*
import umi.orm.core.*
import umi.orm.utils.*
import std.string.*
import std.io.*
import std.fs.*

// CLI Help System
public class HelpSystem {
    // Help content registry
    private var helpContent: Dictionary<String, HelpTopic> = [:]

    // Constructor
    public init() {
        initializeHelpContent()
    }

    // Initialize with default help content
    private func initializeHelpContent() {
        // Add help topics for each major command area
        addHelpTopic(
            name: "overview",
            title: "UMI-ORM CLI Overview",
            description: "Introduction to the UMI-ORM command-line interface",
            content: getOverviewContent(),
            examples: []
        )
        
        addHelpTopic(
            name: "schema",
            title: "Schema Commands",
            description: "Commands for schema definition, validation, and code generation",
            content: getSchemaCommandsContent(),
            examples: [
                "umi-orm schema init --name myapp --database postgresql",
                "umi-orm schema validate --file ./schemas/myapp.json",
                "umi-orm schema generate --schema ./schemas/myapp.json --lang typescript"
            ]
        )
        
        addHelpTopic(
            name: "query",
            title: "Query Commands",
            description: "Commands for database operations (select, insert, update, delete)",
            content: getQueryCommandsContent(),
            examples: [
                "umi-orm query select --table users --where \"status = 'active'\" --limit 10",
                "umi-orm query insert --table users --data \"name=John,email=john@example.com\"",
                "umi-orm query update --table users --set \"status=inactive\" --where \"last_login < '2023-01-01'\"",
                "umi-orm query delete --table users --where \"inactive = true\" --force"
            ]
        )
        
        addHelpTopic(
            name: "sync",
            title: "Sync Commands",
            description: "Commands for data synchronization between sources",
            content: getSyncCommandsContent(),
            examples: [
                "umi-orm sync start --source postgresql://src --target mysql://target",
                "umi-orm sync run --tables users,orders --conflict last_write_wins",
                "umi-orm sync status --operation sync-12345",
                "umi-orm sync monitor --continuous --interval 5"
            ]
        )
        
        addHelpTopic(
            name: "admin",
            title: "Admin Commands",
            description: "Administrative commands for configuration, monitoring, and maintenance",
            content: getAdminCommandsContent(),
            examples: [
                "umi-orm admin config --get database.host",
                "umi-orm admin stats --component connection",
                "umi-orm admin health --detailed",
                "umi-orm admin perf --type insert --iterations 1000"
            ]
        )
        
        addHelpTopic(
            name: "config",
            title: "Configuration Management",
            description: "Managing UMI-ORM configuration settings",
            content: getConfigContent(),
            examples: [
                "umi-orm config --get database.type",
                "umi-orm config --set database.poolSize 20",
                "umi-orm admin config --file ./custom.json --validate"
            ]
        )
        
        addHelpTopic(
            name: "troubleshooting",
            title: "Troubleshooting",
            description: "Common issues and solutions",
            content: getTroubleshootingContent(),
            examples: [
                "umi-orm admin health",
                "umi-orm admin log --lines 100",
                "umi-orm admin stats --component connection"
            ]
        )
    }

    // Add a help topic
    private func addHelpTopic(name: String, title: String, description: String, content: String, examples: Array<String>) {
        let topic = HelpTopic(
            name: name,
            title: title,
            description: description,
            content: content,
            examples: examples
        )
        self.helpContent[name] = topic
    }

    // Main help command execution
    public func execute(args: Array<String>) async throws {
        if args.isEmpty {
            showMainHelp()
            return
        }

        let topic = args[0].lowercased()

        // Special case for commands with subcommands like "schema", "query", etc.
        if args.length > 1 {
            let subcommand = args[1].lowercased()
            if topic == "schema" || topic == "query" || topic == "sync" || topic == "admin" {
                showCommandSpecificHelp(command: topic, subcommand: subcommand)
                return
            }
        }

        // Show help for the specific topic
        if let helpTopic = self.helpContent[topic] {
            showHelpTopic(topic: helpTopic)
        } else {
            // Try to find partial matches
            let matches = findSimilarTopics(topic: topic)
            if matches.length == 1 {
                showHelpTopic(topic: self.helpContent[matches[0]]!)
            } else if matches.length > 1 {
                print("Multiple similar topics found:")
                for match in matches {
                    print("  - \(match)")
                }
                print("\nDid you mean one of these?")
            } else {
                print("Help topic not found: \(topic)")
                showMainHelp()
            }
        }
    }

    // Show main help
    private func showMainHelp() {
        print("UMI-ORM Command-Line Interface Help")
        print("===================================")
        print("")
        print("Usage: umi-orm <command> [subcommand] [options]")
        print("")
        print("Commands:")
        print("  schema    Schema definition, validation, and code generation")
        print("  query     Database operations (select, insert, update, delete)")
        print("  sync      Data synchronization between sources")
        print("  admin     Administrative tools for configuration and monitoring")
        print("  help      Show this help information")
        print("")
        print("Common options:")
        print("  --help, -h     Show help for the specific command")
        print("  --verbose, -v  Enable verbose output")
        print("  --config, -c   Specify configuration file")
        print("")
        print("Help topics:")
        for (name, topic) in self.helpContent {
            print("  \(name) - \(topic.description)")
        }
        print("")
        print("Examples:")
        print("  umi-orm help schema           # Help for schema commands")
        print("  umi-orm help query            # Help for query commands")
        print("  umi-orm help sync             # Help for sync commands")
        print("  umi-orm help admin            # Help for admin commands")
        print("  umi-orm schema --help         # Schema command help")
        print("  umi-orm query select --help   # Query select help")
        print("")
        print("For detailed help on a topic, use: umi-orm help <topic>")
        print("For command-specific help, use: umi-orm <command> --help")
    }

    // Show help for a specific topic
    private func showHelpTopic(topic: HelpTopic) {
        print("\(topic.title)")
        print("=" * topic.title.length)
        print("")
        print(topic.content)
        
        if !topic.examples.isEmpty {
            print("")
            print("Examples:")
            for example in topic.examples {
                print("  \(example)")
            }
        }
    }

    // Show command-specific help (e.g., schema init, query select)
    private func showCommandSpecificHelp(command: String, subcommand: String) {
        print("Help for \(command) \(subcommand) command")
        print("=" * 35)
        print("")
        
        // Get the appropriate command handler to show its help
        match command {
            case "schema" => {
                let schemaCmd = SchemaCommands()
                schemaCmd.showHelpForCommand(command: subcommand)
            }
            case "query" => {
                let queryCmd = QueryCommands()
                queryCmd.showHelpForCommand(command: subcommand)
            }
            case "sync" => {
                let syncCmd = SyncCommands()
                syncCmd.showHelpForCommand(command: subcommand)
            }
            case "admin" => {
                let adminCmd = AdminCommands()
                adminCmd.showHelpForCommand(command: subcommand)
            }
            case _ => {
                print("Command '\(command)' does not have subcommand '\(subcommand)'")
            }
        }
        
        print("")
        print("Use 'umi-orm \(command) \(subcommand) --help' for more details")
    }

    // Find similar topics for fuzzy matching
    private func findSimilarTopics(topic: String) -> Array<String> {
        var matches: Array<String> = []
        let topicLower = topic.lowercased()
        
        for (name, _) in self.helpContent {
            if name.contains(topicLower) || topicLower.contains(name) {
                matches.append(name)
            }
        }
        
        return matches
    }

    // Get help content for each topic
    private func getOverviewContent() -> String {
        return """
        UMI-ORM is an AI-Driven Universal Model Interface ORM designed for the Cangjie programming language.
        
        Key Features:
        - Multi-database support (MySQL, PostgreSQL, SQLite, Oracle, MSSQL, MongoDB)
        - Schema definition and code generation
        - Data synchronization with conflict resolution
        - AI-friendly API design
        - Comprehensive CLI tools
        
        The CLI provides commands for:
        - Schema management and code generation
        - Direct database operations
        - Data synchronization
        - System administration and monitoring
        - Configuration management
        
        Getting Started:
        1. Initialize a new project: umi-orm schema init --name myapp
        2. Define your schema in JSON format
        3. Validate your schema: umi-orm schema validate --file myapp.json
        4. Generate code: umi-orm schema generate --schema myapp.json --lang cangjie
        5. Connect to your database and run operations: umi-orm query select --table users
        """
    }

    private func getSchemaCommandsContent() -> String {
        return """
        Schema commands manage your database schema definitions and code generation.
        
        Available Subcommands:
        - init: Initialize a new schema project
        - validate: Validate schema definitions against rules
        - generate: Generate client code from schema
        - list: List schemas, tables, fields, indexes, or constraints
        - show: Show detailed schema information
        - import: Import schema from file
        - export: Export schema to file
        - diff: Compare two schemas
        - migrate: Execute schema migration
        
        Options:
        --name, -n: Project name
        --database, --db: Database type
        --file, -f: Schema file path
        --output, -o: Output directory
        --lang, -l: Target language (cangjie, typescript, python, java)
        --overwrite, -f: Overwrite existing files
        --strict, -s: Enable strict validation
        --filter, -f: Filter results
        
        Schema Definition Format:
        The schema definition is a JSON file containing:
        - Schema name and version
        - Table definitions with fields, indexes, and constraints
        - Relationship definitions between tables
        - Enumerations if needed
        
        Code Generation:
        The CLI can generate type-safe client code for multiple languages based on your schema definition.
        Generated code includes:
        - Model classes with proper types
        - Repository/DAO classes for data access
        - Query builder utilities
        """
    }

    private func getQueryCommandsContent() -> String {
        return """
        Query commands provide direct access to database operations.
        
        Available Subcommands:
        - select/query: Execute SELECT queries
        - insert: Insert new records
        - update: Update existing records
        - delete: Delete records
        - count: Count records matching conditions
        - raw: Execute raw SQL queries
        
        Common Options:
        --table, -t: Target table name
        --fields, -f: Comma-separated field list (default: *)
        --where, -w: WHERE condition
        --order, -o: ORDER BY clause (field direction)
        --limit, -l: Limit number of results
        --offset, -s: Skip number of results
        --format, -F: Output format (json, table, csv)
        --data, -d: Data for insert/update in key=value format
        --set, -s: Set values for update in key=value format
        --query, -q: Raw SQL query string
        --json: Provide data in JSON format
        
        Query Building:
        The CLI supports complex queries with:
        - JOIN operations
        - Aggregation functions
        - Subqueries
        - Transactions
        - Parameterized queries to prevent injection
        
        Examples:
        - Select with conditions: --table users --where "age > 18" --order "name asc" --limit 10
        - Insert multiple records: --table users --data "name=John,email=john@example.com" --data "name=Jane,email=jane@example.com"
        - Update with WHERE: --table users --set "status=active" --where "last_login > '2023-01-01'"
        """
    }

    private func getSyncCommandsContent() -> String {
        return """
        Sync commands manage data synchronization between different data sources.
        
        Available Subcommands:
        - start: Start continuous synchronization
        - stop: Stop continuous synchronization
        - status: Show synchronization status
        - run: Execute one-time synchronization
        - list: List synchronization operations
        - create: Create sync configuration
        - delete: Delete sync operation
        - config: Show or modify sync configuration
        - monitor: Monitor sync operations
        
        Synchronization Options:
        --source, -s: Source database connection string
        --target, -t: Target database connection string
        --type, -T: Sync type (full, incremental, realtime)
        --tables, -l: Comma-separated list of tables to sync
        --conflict, -c: Conflict resolution strategy
        --interval, -i: Sync interval in seconds
        --batch-size, -b: Number of records processed per batch
        --operation, -o: Specific operation ID
        
        Conflict Resolution Strategies:
        - lastWriteWins: Use most recent timestamp
        - manual: Flag conflicts for manual resolution
        - merge: Attempt to merge changes intelligently
        - sourceWins: Always prefer source values
        - targetWins: Always prefer target values
        
        Sync Types:
        - full: Complete data copy from source to target
        - incremental: Only synchronize changes since last sync
        - realtime: Continuous synchronization with low latency
        
        Performance Considerations:
        - Use appropriate batch sizes for your system
        - Monitor network and database performance during sync
        - Consider using off-peak hours for full sync operations
        """
    }

    private func getAdminCommandsContent() -> String {
        return """
        Admin commands provide system administration and monitoring tools.
        
        Available Subcommands:
        - config: Manage configuration settings
        - monitor: Monitor system status continuously
        - stats: Show system statistics
        - health: Check system health
        - cache: Manage cache operations
        - log: Manage log files
        - perf: Run performance tests
        - migrate: Database migration operations
        - backup: Create database backups
        - restore: Restore from backups
        - cleanup: Clean up system files
        - version: Show version information
        
        Configuration Management:
        --get: Get configuration value
        --set: Set configuration value
        --file: Specify configuration file
        --validate: Validate configuration
        --reset: Reset to default values
        
        Monitoring and Statistics:
        --continuous, -c: Run continuously
        --interval, -i: Refresh interval in seconds
        --component, -C: Specific component to monitor
        --detailed, -d: Show detailed information
        
        Performance Testing:
        --type, -t: Test type (basic, insert, update, delete, stress)
        --iterations, -i: Number of test iterations
        --concurrency, -c: Concurrency level
        --table, -T: Table to test against
        
        Backup and Restore:
        --path, -p: Backup/restore path
        --database, -d: Specific database
        --format, -f: Backup format
        --compress, -C: Enable compression
        
        System Maintenance:
        --older-than, -o: Days for cleanup operations
        --type, -t: Type of cleanup (temp, logs, cache, old_backups, all)
        """
    }

    private func getConfigContent() -> String {
        return """
        UMI-ORM uses a hierarchical configuration system with multiple sources:
        1. Default values embedded in the application
        2. Configuration files (JSON format)
        3. Environment variables
        4. Command-line options (highest priority)
        
        Configuration Properties:
        Database Configuration:
        - database.type: Database type (mysql, postgresql, sqlite, oracle, mssql, mongodb)
        - database.host: Database server host
        - database.port: Database server port
        - database.database: Database name
        - database.username: Authentication username
        - database.password: Authentication password
        - database.poolSize: Connection pool size
        - database.timeout: Connection timeout in seconds
        - database.options: Additional database-specific options
        
        Sync Configuration:
        - sync.conflictResolution: Conflict resolution strategy
        - sync.batchSize: Number of records per sync batch
        - sync.interval: Sync interval in seconds
        - sync.maxRetries: Maximum retry attempts for failed operations
        
        Performance Configuration:
        - performance.queryTimeout: Query timeout in seconds
        - performance.maxConnections: Maximum database connections
        - performance.cacheSize: Size of result cache
        
        Environment Variables:
        All configuration properties can be overridden using environment variables.
        Prefix with 'UMI_' and convert to uppercase with underscores:
        UMI_DATABASE_HOST, UMI_DATABASE_PORT, etc.
        
        Multiple Configuration Files:
        You can specify different configuration files for different environments:
        - Development: umi-config.dev.json
        - Staging: umi-config.staging.json
        - Production: umi-config.prod.json
        """
    }

    private func getTroubleshootingContent() -> String {
        return """
        Common Issues and Solutions:
        
        1. Connection Issues:
           Problem: Cannot connect to database
           Solution: Check host, port, username, password, and database name
                    Verify database server is running
                    Check network connectivity
        
        2. Authentication Issues:
           Problem: Authentication failed
           Solution: Verify credentials are correct
                    Check if user has required permissions
                    Ensure password doesn't contain special characters that need escaping
        
        3. Schema Validation Errors:
           Problem: Schema validation fails
           Solution: Ensure all required fields are present
                    Check data types match database requirements
                    Verify foreign key relationships are correct
        
        4. Performance Issues:
           Problem: Slow query performance
           Solution: Check for missing indexes
                    Optimize query conditions
                    Increase connection pool size if needed
                    Monitor database resources
        
        5. Sync Conflicts:
           Problem: Data conflicts during synchronization
           Solution: Review conflict resolution strategy
                    Consider using 'manual' strategy for critical data
                    Ensure proper timestamp fields exist
        
        6. Code Generation Issues:
           Problem: Generated code doesn't compile
           Solution: Check schema definition syntax
                    Verify target language support
                    Update templates if using custom ones
        
        Debugging Commands:
        - Enable verbose logging: Add --verbose or -v flag to any command
        - Check system health: umi-orm admin health --detailed
        - View recent logs: umi-orm admin log --lines 50
        - Check configuration: umi-orm admin config --get database.host
        
        Getting More Help:
        - Check the online documentation
        - Review the configuration and schema examples
        - Use the --help flag with any command
        - Contact support with specific error messages
        """
    }

    // Helper method for command-specific help - Schema Commands
    public func showHelpForCommand(command: String) {
        match command {
            case "init" => {
                print("schema init - Initialize a new schema project")
                print("")
                print("Usage: umi-orm schema init [OPTIONS]")
                print("")
                print("Options:")
                print("  --name, -n NAME          Project name")
                print("  --database, --db TYPE    Database type (default: postgresql)")
                print("  --output, -o PATH        Output directory (default: ./schemas)")
                print("  --overwrite, -f          Overwrite existing files")
                print("")
                print("Examples:")
                print("  umi-orm schema init --name myapp --database mysql")
                print("  umi-orm schema init --name ecommerce --output ./my-schemas")
            }
            case "validate" => {
                print("schema validate - Validate schema definitions")
                print("")
                print("Usage: umi-orm schema validate [OPTIONS] --file SCHEMA_FILE")
                print("")
                print("Options:")
                print("  --file, -f FILE      Schema file to validate")
                print("  --strict, -s         Enable strict validation mode")
                print("  --quiet, -q          Suppress warning messages")
                print("")
                print("Examples:")
                print("  umi-orm schema validate --file ./schemas/myapp.json")
                print("  umi-orm schema validate --file ./schemas/myapp.json --strict")
            }
            case "generate" => {
                print("schema generate - Generate client code from schema")
                print("")
                print("Usage: umi-orm schema generate [OPTIONS] --schema SCHEMA_FILE")
                print("")
                print("Options:")
                print("  --schema, -s FILE      Schema file to generate from")
                print("  --lang, -l LANGUAGE    Target language (cangjie, typescript, python, java)")
                print("  --output, -o PATH      Output directory (default: ./generated)")
                print("  --templates, -t PATH   Custom templates directory")
                print("  --overwrite, -f        Overwrite existing files")
                print("")
                print("Examples:")
                print("  umi-orm schema generate --schema ./schemas/myapp.json --lang cangjie")
                print("  umi-orm schema generate --schema ./schemas/myapp.json --lang typescript --output ./src/models")
            }
            case "list" => {
                print("schema list - List schemas, tables, fields, indexes, or constraints")
                print("")
                print("Usage: umi-orm schema list [OPTIONS]")
                print("")
                print("Options:")
                print("  --type, -t TYPE      Type to list (schemas, tables, fields, indexes, constraints)")
                print("  --filter, -f FILTER  Filter results")
                print("")
                print("Examples:")
                print("  umi-orm schema list --type tables")
                print("  umi-orm schema list --type indexes --filter user")
            }
            case _ => {
                print("schema \(command) - Help for schema subcommand \(command)")
            }
        }
    }
}

// Help topic data structure
public class HelpTopic {
    public let name: String
    public let title: String
    public let description: String
    public let content: String
    public let examples: Array<String>

    public init(name: String, title: String, description: String, content: String, examples: Array<String>) {
        self.name = name
        self.title = title
        self.description = description
        self.content = content
        self.examples = examples
    }
}

// Extension to add command-specific help to existing command classes
extension SchemaCommands {
    public func showHelpForCommand(command: String) {
        let helpSystem = HelpSystem()
        helpSystem.showHelpForCommand(command: command)
    }
}

// For other command classes, we would need to add similar extensions if needed
// But for now, the HelpSystem class is complete and can provide comprehensive help
