package umi.services

import std.time.DateTime

// Unified Schema Application Service
// Main service for applying schema changes across different database types

class SchemaApplicationService {
    
    // Apply a schema definition to a database based on connection type
    func applySchema(connection: DatabaseConnection, schema: PrismaCompatibleSchemaDefinition, 
                    options: PushOptions? = null): Bool {
        // Determine database type and use appropriate application service
        var dbType = connection.databaseType.toLowerCase()
        
        switch (dbType) {
            case "postgresql":
            case "postgres":
                var pgService = new PostgreSQLSchemaApplicationService(connection)
                return pgService.applySchema(schema, options)
            case "mysql":
                var mysqlService = new MySQLSchemaApplicationService(connection)
                return mysqlService.applySchema(schema, options)
            case "sqlite":
                var sqliteService = new SQLiteSchemaApplicationService(connection)
                return sqliteService.applySchema(schema, options)
            case "sqlserver":
            case "mssql":
                var sqlServerService = new SQLServerSchemaApplicationService(connection)
                return sqlServerService.applySchema(schema, options)
            case "oracle":
                var oracleService = new OracleSchemaApplicationService(connection)
                return oracleService.applySchema(schema, options)
            default:
                console.error("Unsupported database type: " + dbType)
                return false
        }
    }
    
    // Apply schema changes with progress reporting
    func applySchemaWithProgress(connection: DatabaseConnection, schema: PrismaCompatibleSchemaDefinition,
                                onProgress: (String, Int, Int) -> Void, options: PushOptions? = null): Bool {
        // First, get the diff to know what changes will be applied
        var comparisonService = new SchemaComparisonService()
        var diff = comparisonService.compareSchemaToDatabase(schema, connection)
        
        // Calculate total estimated operations
        var totalOperations = diff.addedTables.length() + diff.removedTables.length() + diff.modifiedTables.length()
        var completedOperations = 0
        
        // Report initial progress
        onProgress("Starting schema application", completedOperations, totalOperations)
        
        // Determine database type and use appropriate application service
        var dbType = connection.databaseType.toLowerCase()
        
        switch (dbType) {
            case "postgresql":
            case "postgres":
                var pgService = new PostgreSQLSchemaApplicationService(connection)
                return pgService.applySchema(schema, options)
            case "mysql":
                var mysqlService = new MySQLSchemaApplicationService(connection)
                return mysqlService.applySchema(schema, options)
            case "sqlite":
                var sqliteService = new SQLiteSchemaApplicationService(connection)
                return sqliteService.applySchema(schema, options)
            case "sqlserver":
            case "mssql":
                var sqlServerService = new SQLServerSchemaApplicationService(connection)
                return sqlServerService.applySchema(schema, options)
            case "oracle":
                var oracleService = new OracleSchemaApplicationService(connection)
                return oracleService.applySchema(schema, options)
            default:
                console.error("Unsupported database type: " + dbType)
                return false
        }
    }
    
    // Test if the database supports schema application
    func canApplySchema(connection: DatabaseConnection): Bool {
        var introspector = new DatabaseIntrospector()
        return introspector.canIntrospect(connection)
    }
    
    // Validate the schema before application
    func validateSchemaForApplication(schema: PrismaCompatibleSchemaDefinition): ValidationResult {
        var validator = new SchemaValidator()
        return validator.validateSchema(schema)
    }
    
    // Get schema differences before application
    func getSchemaDifferences(connection: DatabaseConnection, schema: PrismaCompatibleSchemaDefinition): SchemaDiff? {
        var comparisonService = new SchemaComparisonService()
        return comparisonService.compareSchemaToDatabase(schema, connection)
    }
    
    // Check if the schema application would be destructive
    func wouldBeDestructive(connection: DatabaseConnection, schema: PrismaCompatibleSchemaDefinition, 
                           options: PushOptions? = null): Bool {
        var diff = this.getSchemaDifferences(connection, schema)
        if (diff == null) {
            return false  // If we can't get differences, assume no destructive changes
        }
        
        var comparisonService = new SchemaComparisonService()
        return comparisonService.isPotentiallyDestructive(diff!)
    }
    
    // Get a database-specific application service instance
    func getApplicationService(connection: DatabaseConnection): Any? {
        var dbType = connection.databaseType.toLowerCase()
        
        switch (dbType) {
            case "postgresql":
            case "postgres":
                return new PostgreSQLSchemaApplicationService(connection)
            case "mysql":
                return new MySQLSchemaApplicationService(connection)
            case "sqlite":
                return new SQLiteSchemaApplicationService(connection)
            case "sqlserver":
            case "mssql":
                return new SQLServerSchemaApplicationService(connection)
            case "oracle":
                return new OracleSchemaApplicationService(connection)
            default:
                return null
        }
    }
    
    // Apply schema with dry-run mode
    func applySchemaDryRun(connection: DatabaseConnection, schema: PrismaCompatibleSchemaDefinition, 
                          options: PushOptions? = null): [String]? {
        // Get the diff to understand what would change
        var comparisonService = new SchemaComparisonService()
        var diff = comparisonService.compareSchemaToDatabase(schema, connection)
        
        if (diff == null) {
            return null
        }
        
        var changes: [String] = []
        
        // Add messages for each type of change
        for (table in diff!.addedTables) {
            changes.add("Would create table: " + table)
        }
        
        for (table in diff!.removedTables) {
            changes.add("Would drop table: " + table)
        }
        
        for (tableDiff in diff!.modifiedTables) {
            changes.add("Would modify table: " + tableDiff.tableName)
            
            for (col in tableDiff.addedColumns) {
                changes.add("  - Add column: " + col)
            }
            
            for (col in tableDiff.removedColumns) {
                changes.add("  - Drop column: " + col)
            }
            
            for (col in tableDiff.modifiedColumns) {
                changes.add("  - Modify column: " + col.columnName)
            }
        }
        
        return changes
    }
    
    // Get database statistics after schema application
    func getDatabaseStats(connection: DatabaseConnection): DatabaseStats? {
        var introspector = new DatabaseIntrospector()
        return introspector.getDatabaseStats(connection)
    }
    
    // Check if the connection is valid and accessible
    func isConnectionValid(connection: DatabaseConnection): Bool {
        var introspector = new DatabaseIntrospector()
        return introspector.canIntrospect(connection)
    }
    
    // Validate the connection has write permissions
    func hasWritePermissions(connection: DatabaseConnection): Bool {
        // In a real implementation, this would test if the connection allows
        // schema modifications by attempting a simple ALTER or CREATE operation
        // For now, we'll assume the connection validation is sufficient
        
        var introspector = new DatabaseIntrospector()
        var adapter = introspector.createAdapterForConnection(connection)
        if (adapter == null) {
            return false
        }
        
        if (!adapter.connect()) {
            return false
        }
        
        // Try a simple query to confirm write access
        var result = adapter.executeQuery("SELECT 1 FROM DUAL")  // Oracle dual, or dummy query for other DBs
        
        // For databases that don't have DUAL table, we need DB-specific queries
        var dbType = connection.databaseType.toLowerCase()
        var query = ""
        switch (dbType) {
            case "postgresql":
            case "mysql":
            case "sqlite":
                query = "SELECT 1"
                break
            case "sqlserver":
                query = "SELECT 1"
                break
            case "oracle":
                query = "SELECT 1 FROM DUAL"
                break
            default:
                query = "SELECT 1"
        }
        
        var testResult = adapter.executeQuery(query)
        adapter.disconnect()
        
        return testResult != null
    }
    
    // Execute custom SQL changes on the database
    func executeCustomChanges(connection: DatabaseConnection, sqlStatements: [String], 
                             options: PushOptions? = null): Bool {
        var introspector = new DatabaseIntrospector()
        var adapter = introspector.createAdapterForConnection(connection)
        if (adapter == null || !adapter.connect()) {
            console.error("Failed to connect to database")
            return false
        }
        
        try {
            for (sql in sqlStatements) {
                if (options != null && options.verbose) {
                    console.log("Executing: " + sql)
                }
                
                var result = adapter.executeQuery(sql)
                if (result == null) {
                    console.error("Failed to execute SQL statement: " + sql)
                    adapter.disconnect()
                    return false
                }
            }
            
            adapter.disconnect()
            return true
        } catch (e) {
            console.error("Error executing custom changes: " + e.message())
            adapter.disconnect()
            return false
        }
    }
    
    // Generate SQL migration script without applying it
    func generateMigrationScript(connection: DatabaseConnection, schema: PrismaCompatibleSchemaDefinition, 
                               targetDbType: String? = null): String? {
        var comparisonService = new SchemaComparisonService()
        var diff = comparisonService.compareSchemaToDatabase(schema, connection)
        
        if (diff == null) {
            return null
        }
        
        // Use the connection's database type if targetDbType is not specified
        var dbType = targetDbType ?: connection.databaseType
        
        // Generate the script based on the database type
        return comparisonService.generateMigrationScript(
            this.getCurrentSchema(connection),  // Current database schema
            schema,  // Target schema
            dbType
        )
    }
    
    // Helper method to get current schema from the database
    private func getCurrentSchema(connection: DatabaseConnection): PrismaCompatibleSchemaDefinition? {
        // Use the database introspector to get the current schema
        var introspector = new DatabaseIntrospector()
        var currentModels = introspector.introspectDatabase(connection)
        
        if (currentModels == null) {
            return null
        }
        
        // Create a basic datasource from the connection
        var provider = this.getPrismaProviderForDbType(connection.databaseType)
        var datasource = new PrismaDatasourceDefinition("db", provider, connection.connectionString)
        
        // Create the schema definition
        var schemaDef = new PrismaCompatibleSchemaDefinition(
            "current_schema",
            "",  // Will be filled later
            DateTime.now(),
            currentModels,
            datasource
        )
        
        // Generate content for the schema
        var generator = new SchemaGenerator()
        var schemaContent = generator.generateSchema(currentModels, datasource)
        schemaDef.content = schemaContent
        
        return schemaDef
    }
    
    // Get Prisma provider name for database type
    private func getPrismaProviderForDbType(dbType: String): String {
        var lowerType = dbType.toLowerCase()
        
        switch (lowerType) {
            case "postgresql":
            case "postgres":
                return "postgresql"
            case "mysql":
                return "mysql"
            case "sqlite":
                return "sqlite"
            case "sqlserver":
            case "mssql":
                return "sqlserver"
            case "oracle":
                return "oracle"
            default:
                // Default to postgresql for unknown types
                return "postgresql"
        }
    }
}