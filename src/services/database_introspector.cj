// Database Introspection Service
// Service for introspecting database schema and generating Prisma-compatible definitions

package umi.services

import std.io.File
import std.time.DateTime

class DatabaseIntrospector {
    
    // Main method to introspect a database and return Prisma-compatible schema models
    func introspectDatabase(connection: DatabaseConnection, options: PullOptions? = null): [PrismaModelDefinition]? {
        // Log the start of the introspection process
        var startTime = DateTime.now()
        console.log("Starting database introspection for: " + connection.getSafeConnectionUrl())

        // Create appropriate database adapter based on connection type
        var adapter = this.createAdapterForConnection(connection)
        if (adapter == null) {
            console.error("P1000: Introspection failed - Unsupported database type: " + connection.databaseType)
            return null
        }

        // Connect to the database
        if (!adapter.connect()) {
            console.error("P1001: Introspection failed - Unable to connect to database: " + connection.getSafeConnectionUrl())
            return null
        }

        try {
            // Get all table names
            var tableNames = adapter.getAllTableNames()
            if (tableNames.isEmpty()) {
                console.warn("No tables found in database: " + connection.getSafeConnectionUrl())
                adapter.disconnect()
                return []
            }

            console.log("Found " + tableNames.length() + " tables to introspect")

            // Get schema for each table
            var models: [PrismaModelDefinition] = []
            var errorCount = 0
            var successfulCount = 0

            for (tableName in tableNames) {
                console.log("Introspecting table: " + tableName)
                try {
                    var model = adapter.createModelFromTable(tableName)
                    if (model != null) {
                        models.add(model)
                        successfulCount++
                    } else {
                        console.warn("Failed to introspect table: " + tableName)
                        errorCount++
                    }
                } catch (tableError) {
                    console.error("Error introspecting table " + tableName + ": " + tableError.message())
                    errorCount++
                    // Continue with other tables
                }
            }

            // Disconnect from database
            adapter.disconnect()

            var endTime = DateTime.now()
            var duration = this.calculateDuration(startTime, endTime)

            console.log("Introspection completed in " + duration + "ms: " +
                       successfulCount + " successful, " + errorCount + " errors, " +
                       models.length() + " models created")

            if (options != null && options.verbose) {
                console.log("Successfully introspected " + models.length() + " models from database")
                if (errorCount > 0) {
                    console.warn(errorCount + " tables failed to introspect")
                }
            }

            if (models.isEmpty() && errorCount > 0) {
                console.error("All tables failed to introspect. Check database permissions and connectivity.")
                return null
            }

            return models
        } catch (e) {
            console.error("P1001: Introspection failed for an unexpected reason. Please create an issue at https://gitcode.com/Cangjie-SIG/UMI-ORM/issues stating the target database, the introspected schema and the error: " + e.message())
            adapter.disconnect()
            return null
        }
    }

    // Calculate duration in milliseconds
    private func calculateDuration(start: DateTime, end: DateTime): Int {
        // Calculate difference in milliseconds
        return ((end.toMillis() - start.toMillis())).toInt()
    }

    // Enhanced error handling method to wrap operations with detailed logging
    private func withErrorHandling<T>(operationName: String, operation: () -> T?): T? {
        try {
            var result = operation()
            return result
        } catch (e) {
            var errorMsg = "Error during " + operationName + ": " + e.message()
            console.error(errorMsg)
            // In a real implementation, we might want to throw a custom exception
            // or handle specific error types differently
            return null
        }
    }

    // Enhanced introspection method with more options
    func introspectDatabaseDetailed(connection: DatabaseConnection, options: PullOptions? = null,
                                  customLogger: (String) -> Void = console.log): [PrismaModelDefinition]? {
        // Use custom logger if provided, otherwise use console.log
        var logFunc = customLogger

        logFunc("Starting detailed database introspection for: " + connection.getSafeConnectionUrl())

        // Create appropriate database adapter based on connection type
        var adapter = this.createAdapterForConnection(connection)
        if (adapter == null) {
            var errorMsg = "P1000: Introspection failed - Unsupported database type: " + connection.databaseType
            console.error(errorMsg)
            return null
        }

        // Connect to the database
        if (!adapter.connect()) {
            var errorMsg = "P1001: Introspection failed - Unable to connect to database: " + connection.getSafeConnectionUrl()
            console.error(errorMsg)
            return null
        }

        try {
            // Get all table names
            var tableNames = adapter.getAllTableNames()
            if (tableNames.isEmpty()) {
                logFunc("No tables found in database: " + connection.getSafeConnectionUrl())
                adapter.disconnect()
                return []
            }

            logFunc("Found " + tableNames.length() + " tables to introspect")

            // Get schema for each table
            var models: [PrismaModelDefinition] = []
            var errorCount = 0
            var successfulCount = 0
            var startTime = DateTime.now()

            for (tableName in tableNames) {
                logFunc("Introspecting table: " + tableName)
                try {
                    var model = adapter.createModelFromTable(tableName)
                    if (model != null) {
                        models.add(model)
                        successfulCount++
                        if (options != null && options.verbose) {
                            logFunc("  - Successfully introspected table: " + tableName)
                        }
                    } else {
                        logFunc("  - Failed to introspect table: " + tableName)
                        errorCount++
                    }
                } catch (tableError) {
                    var errorMsg = "Error introspecting table " + tableName + ": " + tableError.message()
                    logFunc(errorMsg)
                    errorCount++
                    // Continue with other tables
                }
            }

            // Disconnect from database
            adapter.disconnect()

            var endTime = DateTime.now()
            var duration = this.calculateDuration(startTime, endTime)

            logFunc("Introspection completed in " + duration + "ms: " +
                   successfulCount + " successful, " + errorCount + " errors, " +
                   models.length() + " models created")

            if (options != null && options.verbose) {
                logFunc("Successfully introspected " + models.length() + " models from database")
                if (errorCount > 0) {
                    logFunc(errorCount + " tables failed to introspect")
                }
            }

            if (models.isEmpty() && errorCount > 0) {
                console.error("All tables failed to introspect. Check database permissions and connectivity.")
                return null
            }

            return models
        } catch (e) {
            var errorMsg = "P1001: Introspection failed for an unexpected reason. Please create an issue at https://gitcode.com/Cangjie-SIG/UMI-ORM/issues stating the target database, the introspected schema and the error: " + e.message()
            console.error(errorMsg)
            adapter.disconnect()
            return null
        }
    }
    
    // Create a database adapter based on the connection type
    private func createAdapterForConnection(connection: DatabaseConnection): DatabaseAdapter? {
        var dbType = connection.databaseType.toLowerCase()
        
        switch (dbType) {
            case "postgresql":
            case "postgres":
                return new PostgreSQLAdapter(connection)
            case "mysql":
                return new MySQLAdapter(connection)
            case "sqlite":
                return new SQLiteAdapter(connection)
            case "sqlserver":
            case "mssql":
                return new SQLServerAdapter(connection)
            case "oracle":
                return new OracleAdapter(connection)
            default:
                console.error("Unsupported database type: " + dbType)
                return null
        }
    }
    
    // Introspect and save schema to a file
    func introspectAndSave(connection: DatabaseConnection, outputPath: String, 
                          options: PullOptions? = null): Bool {
        var models = this.introspectDatabase(connection, options)
        if (models == null) {
            return false
        }
        
        // Create a basic datasource from the connection
        var provider = this.getPrismaProviderForDbType(connection.databaseType)
        var datasource = new PrismaDatasourceDefinition("db", provider, connection.connectionString)
        
        // Generate schema
        var generator = new SchemaGenerator()
        var schemaContent = generator.generateSimpleSchema(models, connection.connectionString, provider)
        
        // Format the schema content
        var formattedSchema = generator.formatSchemaContent(schemaContent)
        
        try {
            File.writeText(outputPath, formattedSchema)
            console.log("Schema successfully written to: " + outputPath)
            return true
        } catch (e) {
            console.error("Failed to write schema to file: " + outputPath + ", error: " + e.message())
            return false
        }
    }
    
    // Get the Prisma provider name for a database type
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
    
    // Validate if a database is accessible and can be introspected
    func canIntrospect(connection: DatabaseConnection): Bool {
        var adapter = this.createAdapterForConnection(connection)
        if (adapter == null) {
            return false
        }
        
        var canConnect = adapter.testConnection()
        return canConnect
    }
    
    // Get database statistics for introspection report
    func getDatabaseStats(connection: DatabaseConnection): DatabaseStats? {
        var adapter = this.createAdapterForConnection(connection)
        if (adapter == null) {
            return null
        }
        
        if (!adapter.connect()) {
            return null
        }
        
        try {
            var tableNames = adapter.getAllTableNames()
            var totalTables = tableNames.length()
            var totalColumns = 0
            
            for (tableName in tableNames) {
                var columns = adapter.getColumnInfos(tableName)
                totalColumns += columns.length()
            }
            
            var stats = new DatabaseStats(totalTables, totalColumns, tableNames)
            adapter.disconnect()
            return stats
        } catch (e) {
            console.error("Error getting database stats: " + e.message())
            adapter.disconnect()
            return null
        }
    }
    
    // Introspect with progress reporting
    func introspectWithProgress(connection: DatabaseConnection, 
                               onProgress: (String, Int, Int) -> Void, 
                               options: PullOptions? = null): [PrismaModelDefinition]? {
        var adapter = this.createAdapterForConnection(connection)
        if (adapter == null) {
            console.error("Unsupported database type: " + connection.databaseType)
            return null
        }
        
        if (!adapter.connect()) {
            console.error("Failed to connect to database: " + connection.getSafeConnectionUrl())
            return null
        }
        
        try {
            var tableNames = adapter.getAllTableNames()
            var totalTables = tableNames.length()
            var models: [PrismaModelDefinition] = []
            
            for (i in 0..tableNames.length()) {
                var tableName = tableNames[i]
                
                onProgress("Introspecting table: " + tableName, i, totalTables)
                
                var model = adapter.createModelFromTable(tableName)
                if (model != null) {
                    models.add(model)
                }
            }
            
            adapter.disconnect()
            
            onProgress("Introspection completed", totalTables, totalTables)
            return models
        } catch (e) {
            console.error("Error during database introspection: " + e.message())
            adapter.disconnect()
            return null
        }
    }
    
    // Introspect only specific tables
    func introspectSpecificTables(connection: DatabaseConnection, tableNames: [String], 
                                options: PullOptions? = null): [PrismaModelDefinition]? {
        var adapter = this.createAdapterForConnection(connection)
        if (adapter == null) {
            console.error("Unsupported database type: " + connection.databaseType)
            return null
        }
        
        if (!adapter.connect()) {
            console.error("Failed to connect to database: " + connection.getSafeConnectionUrl())
            return null
        }
        
        try {
            var models: [PrismaModelDefinition] = []
            for (tableName in tableNames) {
                var model = adapter.createModelFromTable(tableName)
                if (model != null) {
                    models.add(model)
                }
            }
            
            adapter.disconnect()
            return models
        } catch (e) {
            console.error("Error during database introspection: " + e.message())
            adapter.disconnect()
            return null
        }
    }
}

// Database statistics class
class DatabaseStats {
    var tableCount: Int
    var columnCount: Int
    var tableNames: [String]
    
    new (tableCount: Int, columnCount: Int, tableNames: [String]) {
        this.tableCount = tableCount
        this.columnCount = columnCount
        this.tableNames = tableNames
    }
    
    func toString(): String {
        return "DatabaseStats{tables: " + this.tableCount + ", columns: " + this.columnCount + "}"
    }
}

// PostgreSQL-specific adapter
class PostgreSQLAdapter extends DatabaseAdapter {
    new (connection: DatabaseConnection) {
        super(connection)
    }
    
    override func connect(): Bool {
        // PostgreSQL-specific connection logic would go here
        // Using Cangjie's database connectivity features
        console.log("Connecting to PostgreSQL: " + this.connection.getSafeConnectionUrl())
        return true  // Placeholder - actual implementation would connect to PostgreSQL
    }
    
    override func disconnect() {
        console.log("Disconnecting from PostgreSQL")
    }
    
    override func isConnected(): Bool {
        // Actual implementation would check connection status
        return true  // Placeholder
    }
    
    override func executeQuery(query: String): QueryResult? {
        // PostgreSQL-specific query execution
        // This is a placeholder implementation
        console.log("Executing PostgreSQL query: " + query)
        return null
    }
    
    override func getTableInfo(tableName: String): TableInfo? {
        // Query PostgreSQL system tables to get table information
        var query = "SELECT table_name, table_schema FROM information_schema.tables " +
                   "WHERE table_name = '" + tableName + "' AND table_type = 'BASE TABLE'"
        var result = this.executeQuery(query)
        if (result != null && result.rowCount() > 0) {
            var tableInfo = new TableInfo(tableName)
            return tableInfo
        }
        return null
    }
    
    override func getAllTableNames(): [String] {
        // Query PostgreSQL system tables to get all table names
        var query = "SELECT table_name FROM information_schema.tables WHERE table_type = 'BASE TABLE' AND table_schema NOT IN ('information_schema', 'pg_catalog')"
        var result = this.executeQuery(query)
        if (result != null) {
            var tableNames: [String] = []
            for (row in 0..result.rowCount()) {
                var tableName = result.getValue(row, 0)
                if (tableName != null) {
                    tableNames.add(tableName!)
                }
            }
            return tableNames
        }
        return []
    }
    
    override func getColumnInfos(tableName: String): [ColumnInfo] {
        // Query PostgreSQL system tables to get column information for a table
        var query = "SELECT column_name, data_type, is_nullable, column_default, is_identity, identity_generation " +
                   "FROM information_schema.columns " +
                   "WHERE table_name = '" + tableName + "' " +
                   "ORDER BY ordinal_position"
        var result = this.executeQuery(query)
        
        var columnInfos: [ColumnInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                var dataType = result.getValue(row, 1)
                var isNullable = result.getValue(row, 2) == "YES"
                var defaultVal = result.getValue(row, 3)
                
                if (colName != null && dataType != null) {
                    var columnInfo = new ColumnInfo(colName!, dataType!, isNullable)
                    if (defaultVal != null) {
                        columnInfo.defaultValue = defaultVal
                    }
                    columnInfos.add(columnInfo)
                }
            }
        }
        
        // Enhance with primary key information
        this.addPrimaryKeyInfo(columnInfos, tableName)
        
        // Enhance with unique constraint information
        this.addUniqueConstraintInfo(columnInfos, tableName)
        
        return columnInfos
    }
    
    private func addPrimaryKeyInfo(columnInfos: [ColumnInfo], tableName: String) {
        // Query PostgreSQL to find primary key columns
        var query = "SELECT kcu.column_name FROM information_schema.table_constraints tc " +
                   "JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name " +
                   "WHERE tc.table_name = '" + tableName + "' AND tc.constraint_type = 'PRIMARY KEY'"
        var result = this.executeQuery(query)
        
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                if (colName != null) {
                    for (colInfo in columnInfos) {
                        if (colInfo.name == colName!) {
                            colInfo.isPrimaryKey = true
                            break
                        }
                    }
                }
            }
        }
    }
    
    private func addUniqueConstraintInfo(columnInfos: [ColumnInfo], tableName: String) {
        // Query PostgreSQL to find unique constraint columns
        var query = "SELECT kcu.column_name FROM information_schema.table_constraints tc " +
                   "JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name " +
                   "WHERE tc.table_name = '" + tableName + "' AND tc.constraint_type = 'UNIQUE'"
        var result = this.executeQuery(query)
        
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                if (colName != null) {
                    for (colInfo in columnInfos) {
                        if (colInfo.name == colName!) {
                            colInfo.isUnique = true
                            break
                        }
                    }
                }
            }
        }
    }
    
    override func getForeignKeyInfos(tableName: String): [ForeignKeyInfo] {
        // Query PostgreSQL system tables to get foreign key information for a table
        var query = "SELECT kcu.column_name, ccu.table_name AS foreign_table_name, " +
                   "ccu.column_name AS foreign_column_name " +
                   "FROM information_schema.table_constraints tc " +
                   "JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name " +
                   "JOIN information_schema.constraint_column_usage ccu ON ccu.constraint_name = tc.constraint_name " +
                   "WHERE tc.constraint_type = 'FOREIGN KEY' AND tc.table_name = '" + tableName + "'"
        var result = this.executeQuery(query)
        
        var fkInfos: [ForeignKeyInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                var refTable = result.getValue(row, 1)
                var refCol = result.getValue(row, 2)
                
                if (colName != null && refTable != null && refCol != null) {
                    var fkInfo = new ForeignKeyInfo(colName!, refTable!, refCol!, "RESTRICT")
                    fkInfos.add(fkInfo)
                }
            }
        }
        
        return fkInfos
    }
    
    override func getIndexInfos(tableName: String): [IndexInfo] {
        // Query PostgreSQL to get index information for a table
        var query = "SELECT indexname, indexdef FROM pg_indexes WHERE tablename = '" + tableName + "'"
        var result = this.executeQuery(query)
        
        var indexInfos: [IndexInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var indexName = result.getValue(row, 0)
                var indexDef = result.getValue(row, 1)
                
                if (indexName != null && indexDef != null) {
                    // Simple parsing of index definition to extract column info
                    var isUnique = indexDef.toLowerCase().contains("unique")
                    // For now, just create an index with the name and whether it's unique
                    var indexInfo = new IndexInfo(indexName!, [], isUnique, false)
                    indexInfos.add(indexInfo)
                }
            }
        }
        
        return indexInfos
    }
}

// MySQL-specific adapter
class MySQLAdapter extends DatabaseAdapter {
    new (connection: DatabaseConnection) {
        super(connection)
    }
    
    override func connect(): Bool {
        console.log("Connecting to MySQL: " + this.connection.getSafeConnectionUrl())
        return true  // Placeholder
    }
    
    override func disconnect() {
        console.log("Disconnecting from MySQL")
    }
    
    override func isConnected(): Bool {
        return true  // Placeholder
    }
    
    override func executeQuery(query: String): QueryResult? {
        console.log("Executing MySQL query: " + query)
        return null
    }
    
    override func getTableInfo(tableName: String): TableInfo? {
        var query = "SELECT table_name, table_schema FROM information_schema.tables " +
                   "WHERE table_name = '" + tableName + "' AND table_type = 'BASE TABLE'"
        var result = this.executeQuery(query)
        if (result != null && result.rowCount() > 0) {
            var tableInfo = new TableInfo(tableName)
            return tableInfo
        }
        return null
    }
    
    override func getAllTableNames(): [String] {
        var query = "SELECT table_name FROM information_schema.tables WHERE table_type = 'BASE TABLE' AND table_schema = DATABASE()"
        var result = this.executeQuery(query)
        if (result != null) {
            var tableNames: [String] = []
            for (row in 0..result.rowCount()) {
                var tableName = result.getValue(row, 0)
                if (tableName != null) {
                    tableNames.add(tableName!)
                }
            }
            return tableNames
        }
        return []
    }
    
    override func getColumnInfos(tableName: String): [ColumnInfo] {
        var query = "SELECT column_name, data_type, is_nullable, column_default, extra " +
                   "FROM information_schema.columns " +
                   "WHERE table_name = '" + tableName + "' AND table_schema = DATABASE() " +
                   "ORDER BY ordinal_position"
        var result = this.executeQuery(query)
        
        var columnInfos: [ColumnInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                var dataType = result.getValue(row, 1)
                var isNullable = result.getValue(row, 2) == "YES"
                var defaultVal = result.getValue(row, 3)
                
                if (colName != null && dataType != null) {
                    var columnInfo = new ColumnInfo(colName!, dataType!, isNullable)
                    if (defaultVal != null) {
                        columnInfo.defaultValue = defaultVal
                    }
                    columnInfos.add(columnInfo)
                }
            }
        }
        
        this.addPrimaryKeyInfo(columnInfos, tableName)
        this.addUniqueConstraintInfo(columnInfos, tableName)
        
        return columnInfos
    }
    
    private func addPrimaryKeyInfo(columnInfos: [ColumnInfo], tableName: String) {
        var query = "SELECT k.column_name FROM information_schema.table_constraints tc " +
                   "JOIN information_schema.key_column_usage k ON tc.constraint_name = k.constraint_name " +
                   "WHERE tc.constraint_type = 'PRIMARY KEY' AND tc.table_name = '" + tableName + "' " +
                   "AND tc.table_schema = DATABASE()"
        var result = this.executeQuery(query)
        
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                if (colName != null) {
                    for (colInfo in columnInfos) {
                        if (colInfo.name == colName!) {
                            colInfo.isPrimaryKey = true
                            break
                        }
                    }
                }
            }
        }
    }
    
    private func addUniqueConstraintInfo(columnInfos: [ColumnInfo], tableName: String) {
        var query = "SELECT k.column_name FROM information_schema.table_constraints tc " +
                   "JOIN information_schema.key_column_usage k ON tc.constraint_name = k.constraint_name " +
                   "WHERE tc.constraint_type = 'UNIQUE' AND tc.table_name = '" + tableName + "' " +
                   "AND tc.table_schema = DATABASE()"
        var result = this.executeQuery(query)
        
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                if (colName != null) {
                    for (colInfo in columnInfos) {
                        if (colInfo.name == colName!) {
                            colInfo.isUnique = true
                            break
                        }
                    }
                }
            }
        }
    }
    
    override func getForeignKeyInfos(tableName: String): [ForeignKeyInfo] {
        var query = "SELECT kcu.column_name, kcu.referenced_table_name, kcu.referenced_column_name, rc.delete_rule " +
                   "FROM information_schema.key_column_usage kcu " +
                   "JOIN information_schema.referential_constraints rc ON kcu.constraint_name = rc.constraint_name " +
                   "WHERE kcu.table_name = '" + tableName + "' AND kcu.referenced_table_name IS NOT NULL " +
                   "AND kcu.table_schema = DATABASE()"
        var result = this.executeQuery(query)
        
        var fkInfos: [ForeignKeyInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 0)
                var refTable = result.getValue(row, 1)
                var refCol = result.getValue(row, 2)
                var onDeleteAction = result.getValue(row, 3) ?: "RESTRICT"
                
                if (colName != null && refTable != null && refCol != null) {
                    var fkInfo = new ForeignKeyInfo(colName!, refTable!, refCol!, onDeleteAction)
                    fkInfos.add(fkInfo)
                }
            }
        }
        
        return fkInfos
    }
    
    override func getIndexInfos(tableName: String): [IndexInfo] {
        var query = "SELECT index_name, column_name, non_unique FROM information_schema.statistics " +
                   "WHERE table_name = '" + tableName + "' AND table_schema = DATABASE() " +
                   "ORDER BY index_name, seq_in_index"
        var result = this.executeQuery(query)
        
        var indexMap: Map<String, IndexInfo> = new Map<String, IndexInfo>()
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var indexName = result.getValue(row, 0)
                var colName = result.getValue(row, 1)
                var isUnique = result.getValue(row, 2) == "0"  // 0 means unique in MySQL stats
                
                if (indexName != null && colName != null) {
                    if (!indexMap.containsKey(indexName!)) {
                        var indexInfo = new IndexInfo(indexName!, [colName!], isUnique, false)
                        indexMap[indexName!] = indexInfo
                    } else {
                        var existingIndex = indexMap[indexName!]
                        if (!existingIndex.columns.contains(colName!)) {
                            existingIndex.columns.add(colName!)
                        }
                    }
                }
            }
        }
        
        var indexInfos: [IndexInfo] = []
        for (indexInfo in indexMap.values()) {
            indexInfos.add(indexInfo)
        }
        
        return indexInfos
    }
}

// SQLite-specific adapter
class SQLiteAdapter extends DatabaseAdapter {
    new (connection: DatabaseConnection) {
        super(connection)
    }
    
    override func connect(): Bool {
        console.log("Connecting to SQLite: " + this.connection.getSafeConnectionUrl())
        return true  // Placeholder
    }
    
    override func disconnect() {
        console.log("Disconnecting from SQLite")
    }
    
    override func isConnected(): Bool {
        return true  // Placeholder
    }
    
    override func executeQuery(query: String): QueryResult? {
        console.log("Executing SQLite query: " + query)
        return null
    }
    
    override func getTableInfo(tableName: String): TableInfo? {
        // SQLite doesn't have a direct way to get table info, so we just check if table exists
        var query = "SELECT name FROM sqlite_master WHERE type='table' AND name='" + tableName + "'"
        var result = this.executeQuery(query)
        if (result != null && result.rowCount() > 0) {
            var tableInfo = new TableInfo(tableName)
            return tableInfo
        }
        return null
    }
    
    override func getAllTableNames(): [String] {
        var query = "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'"
        var result = this.executeQuery(query)
        if (result != null) {
            var tableNames: [String] = []
            for (row in 0..result.rowCount()) {
                var tableName = result.getValue(row, 0)
                if (tableName != null) {
                    tableNames.add(tableName!)
                }
            }
            return tableNames
        }
        return []
    }
    
    override func getColumnInfos(tableName: String): [ColumnInfo] {
        // Use PRAGMA to get table info in SQLite
        var query = "PRAGMA table_info(" + tableName + ")"
        var result = this.executeQuery(query)
        
        var columnInfos: [ColumnInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colId = result.getValue(row, 0)  // Not used
                var colName = result.getValue(row, 1)
                var dataType = result.getValue(row, 2)
                var notNull = result.getValue(row, 3) == "1"
                var defaultVal = result.getValue(row, 4)
                var isPk = result.getValue(row, 5) == "1"
                
                if (colName != null && dataType != null) {
                    var columnInfo = new ColumnInfo(colName!, dataType!, !notNull)  // isNullable
                    columnInfo.isPrimaryKey = isPk == "1"
                    if (defaultVal != null) {
                        columnInfo.defaultValue = defaultVal
                    }
                    columnInfos.add(columnInfo)
                }
            }
        }
        
        return columnInfos
    }
    
    override func getForeignKeyInfos(tableName: String): [ForeignKeyInfo] {
        // Use PRAGMA to get foreign key info in SQLite
        var query = "PRAGMA foreign_key_list(" + tableName + ")"
        var result = this.executeQuery(query)
        
        var fkInfos: [ForeignKeyInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var id = result.getValue(row, 0)  // Not used
                var seq = result.getValue(row, 1)  // Not used
                var refTable = result.getValue(row, 2)
                var colName = result.getValue(row, 3)
                var refCol = result.getValue(row, 4)
                var onUpdate = result.getValue(row, 5)  // Not used
                var onDelete = result.getValue(row, 6) ?: "RESTRICT"
                var match = result.getValue(row, 7)  // Not used
                
                if (colName != null && refTable != null && refCol != null) {
                    var fkInfo = new ForeignKeyInfo(colName!, refTable!, refCol!, onDelete!)
                    fkInfos.add(fkInfo)
                }
            }
        }
        
        return fkInfos
    }
    
    override func getIndexInfos(tableName: String): [IndexInfo] {
        var query = "PRAGMA index_list(" + tableName + ")"
        var result = this.executeQuery(query)
        
        var indexInfos: [IndexInfo] = []
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var seq = result.getValue(row, 0)  // Not used
                var indexName = result.getValue(row, 1)
                var isUnique = result.getValue(row, 2) == "1"
                
                if (indexName != null) {
                    // Get column names for this index
                    var colQuery = "PRAGMA index_info(" + indexName! + ")"
                    var colResult = this.executeQuery(colQuery)
                    
                    var columns: [String] = []
                    if (colResult != null) {
                        for (colRow in 0..colResult.rowCount()) {
                            var colName = colResult.getValue(colRow, 2)  // cid is at index 2
                            if (colName != null) {
                                columns.add(colName!)
                            }
                        }
                    }
                    
                    var indexInfo = new IndexInfo(indexName!, columns, isUnique, false)
                    indexInfos.add(indexInfo)
                }
            }
        }
        
        return indexInfos
    }
}

// Placeholder classes for SQL Server and Oracle adapters (implementation would follow similar pattern)
class SQLServerAdapter extends DatabaseAdapter {
    new (connection: DatabaseConnection) {
        super(connection)
    }
    
    override func connect(): Bool {
        console.log("Connecting to SQL Server: " + this.connection.getSafeConnectionUrl())
        return true  // Placeholder
    }
    
    override func disconnect() {
        console.log("Disconnecting from SQL Server")
    }
    
    override func isConnected(): Bool {
        return true  // Placeholder
    }
    
    override func executeQuery(query: String): QueryResult? {
        console.log("Executing SQL Server query: " + query)
        return null  // Placeholder
    }
    
    override func getTableInfo(tableName: String): TableInfo? {
        // Placeholder implementation
        return null
    }
    
    override func getAllTableNames(): [String] {
        // Placeholder implementation
        return []
    }
    
    override func getColumnInfos(tableName: String): [ColumnInfo] {
        // Placeholder implementation
        return []
    }
    
    override func getForeignKeyInfos(tableName: String): [ForeignKeyInfo] {
        // Placeholder implementation
        return []
    }
    
    override func getIndexInfos(tableName: String): [IndexInfo] {
        // Placeholder implementation
        return []
    }
}

class OracleAdapter extends DatabaseAdapter {
    new (connection: DatabaseConnection) {
        super(connection)
    }
    
    override func connect(): Bool {
        console.log("Connecting to Oracle: " + this.connection.getSafeConnectionUrl())
        return true  // Placeholder
    }
    
    override func disconnect() {
        console.log("Disconnecting from Oracle")
    }
    
    override func isConnected(): Bool {
        return true  // Placeholder
    }
    
    override func executeQuery(query: String): QueryResult? {
        console.log("Executing Oracle query: " + query)
        return null  // Placeholder
    }
    
    override func getTableInfo(tableName: String): TableInfo? {
        // Placeholder implementation
        return null
    }
    
    override func getAllTableNames(): [String] {
        // Placeholder implementation
        return []
    }
    
    override func getColumnInfos(tableName: String): [ColumnInfo] {
        // Placeholder implementation
        return []
    }
    
    override func getForeignKeyInfos(tableName: String): [ForeignKeyInfo] {
        // Placeholder implementation
        return []
    }
    
    override func getIndexInfos(tableName: String): [IndexInfo] {
        // Placeholder implementation
        return []
    }
}