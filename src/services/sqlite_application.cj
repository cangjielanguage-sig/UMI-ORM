// SQLite Schema Application Service
// Service for applying schema changes to a SQLite database

class SQLiteSchemaApplicationService {
    private var connection: DatabaseConnection
    
    new (connection: DatabaseConnection) {
        this.connection = connection
    }
    
    // Apply a schema definition to the SQLite database
    func applySchema(schema: PrismaCompatibleSchemaDefinition, options: PushOptions? = null): Bool {
        // First, compare the provided schema with the current database schema
        var comparisonService = new SchemaComparisonService()
        var diff = comparisonService.compareSchemaToDatabase(schema, this.connection)
        
        // Check for potentially destructive changes
        if (comparisonService.isPotentiallyDestructive(diff) && 
            (options == null || !options.acceptDataLoss)) {
            
            if (options == null || options.requiresConfirmation()) {
                // TODO: In a real implementation, we would prompt the user for confirmation
                // For now, we'll return false if data loss might occur without explicit permission
                console.error("Migration cancelled: Potentially destructive change. Use --accept-data-loss to ignore these errors.")
                return false
            }
        }
        
        // Apply the changes based on the diff
        return this.executeSchemaChanges(diff, schema, options)
    }
    
    // Execute the schema changes based on the diff
    private func executeSchemaChanges(diff: SchemaDiff, schema: PrismaCompatibleSchemaDefinition, 
                                     options: PushOptions?): Bool {
        try {
            // Connect to the database
            // This would use a SQLite-specific database adapter in a full implementation
            var introspector = new DatabaseIntrospector()
            var adapter = introspector.createAdapterForConnection(this.connection)
            if (adapter == null || !adapter.connect()) {
                console.error("Failed to connect to SQLite database")
                return false
            }
            
            // NOTE: SQLite has limitations on ALTER TABLE operations
            // We need to handle modifications that aren't supported directly
            
            // 1. Add new tables
            for (tableName in diff.addedTables) {
                var model = this.getModelByName(schema, tableName)
                if (model != null) {
                    if (!this.createTable(adapter, model, options)) {
                        console.error("Failed to create table: " + tableName)
                        adapter.disconnect()
                        return false
                    }
                }
            }
            
            // 2. Modify existing tables (with SQLite limitations)
            for (tableDiff in diff.modifiedTables) {
                if (!this.alterTable(adapter, tableDiff, schema, options)) {
                    console.error("Failed to alter table: " + tableDiff.tableName)
                    adapter.disconnect()
                    return false
                }
            }
            
            // 3. Remove tables (only if explicitly allowed)
            if (options != null && options.acceptDataLoss) {
                for (tableName in diff.removedTables) {
                    if (!this.dropTable(adapter, tableName, options)) {
                        console.error("Failed to drop table: " + tableName)
                        adapter.disconnect()
                        return false
                    }
                }
            } else if (!diff.removedTables.isEmpty()) {
                console.warn("The following tables were not dropped because --accept-data-loss was not specified:")
                for (table in diff.removedTables) {
                    console.warn("  - " + table)
                }
            }
            
            adapter.disconnect()
            return true
        } catch (e) {
            console.error("Error applying schema changes: " + e.message())
            return false
        }
    }
    
    // Create a new table in SQLite
    private func createTable(adapter: DatabaseAdapter, model: PrismaModelDefinition, 
                            options: PushOptions?): Bool {
        // Generate the CREATE TABLE SQL statement
        var sql = this.generateCreateTableSql(model)
        
        if (options != null && options.verbose) {
            console.log("Executing: " + sql)
        }
        
        // Execute the SQL statement
        var result = adapter.executeQuery(sql)
        return result != null  // If query executes without error, consider it successful
    }
    
    // Alter an existing table in SQLite (with limitations)
    private func alterTable(adapter: DatabaseAdapter, tableDiff: ModifiedTableDiff,
                           schema: PrismaCompatibleSchemaDefinition, options: PushOptions?): Bool {
        var changesApplied = 0
        
        // SQLite only supports ADD COLUMN and RENAME COLUMN/TABLE operations directly
        // For other changes, we need to recreate the table (complex process)
        
        // Handle add columns (directly supported by SQLite)
        for (columnName in tableDiff.addedColumns) {
            var model = this.getModelByName(schema, tableDiff.tableName)
            if (model != null) {
                var field = this.getFieldByName(model, columnName)
                if (field != null) {
                    var sql = "ALTER TABLE `" + tableDiff.tableName + "` ADD COLUMN " + 
                             this.generateColumnDefinition(field) + ";"
                    
                    if (options != null && options.verbose) {
                        console.log("Executing: " + sql)
                    }
                    
                    var result = adapter.executeQuery(sql)
                    if (result == null) {
                        console.error("Failed to add column: " + columnName + " to table: " + tableDiff.tableName)
                        return false
                    }
                    changesApplied++
                }
            }
        }
        
        // For other modifications (change column type, drop column, etc.), 
        // SQLite requires the table-recreation approach
        var hasUnsupportedChanges = false
        var unsupportedOperations: [String] = []
        
        if (!tableDiff.removedColumns.isEmpty()) {
            hasUnsupportedChanges = true
            for (col in tableDiff.removedColumns) {
                unsupportedOperations.add("DROP COLUMN `" + col + "`")
            }
        }
        
        if (!tableDiff.modifiedColumns.isEmpty()) {
            for (fieldDiff in tableDiff.modifiedColumns) {
                if (fieldDiff.potentialDataLoss && (options == null || !options.acceptDataLoss)) {
                    console.warn("Skipping column modification for " + fieldDiff.columnName + 
                               " in table " + tableDiff.tableName + 
                               " because it may cause data loss and --accept-data-loss was not specified")
                    continue
                }
                
                hasUnsupportedChanges = true
                unsupportedOperations.add("MODIFY COLUMN `" + fieldDiff.columnName + "`")
            }
        }
        
        if (hasUnsupportedChanges) {
            // For SQLite, we need to recreate the table when we have unsupported changes
            if (options != null && options.acceptDataLoss) {
                if (!this.recreateTableWithChanges(adapter, tableDiff, schema, options, unsupportedOperations)) {
                    console.error("Failed to apply unsupported changes to table: " + tableDiff.tableName)
                    return false
                }
                changesApplied += unsupportedOperations.length()
            } else {
                console.warn("The following changes to table '" + tableDiff.tableName + 
                           "' were not applied because they require table recreation and --accept-data-loss was not specified:")
                for (op in unsupportedOperations) {
                    console.warn("  - " + op)
                }
            }
        }
        
        return changesApplied > 0
    }
    
    // Recreate a table with the applied changes (for unsupported SQLite operations)
    private func recreateTableWithChanges(adapter: DatabaseAdapter, tableDiff: ModifiedTableDiff,
                                         schema: PrismaCompatibleSchemaDefinition, 
                                         options: PushOptions?, operations: [String]): Bool {
        var tableName = tableDiff.tableName
        
        // Get the updated model definition
        var updatedModel = this.getModelByName(schema, tableName)
        if (updatedModel == null) {
            console.error("Could not find updated model for table: " + tableName)
            return false
        }
        
        try {
            // 1. Begin transaction
            adapter.executeQuery("BEGIN TRANSACTION;")
            
            // 2. Rename current table to temporary name
            var tempTableName = tableName + "_temp_recreate"
            var sql1 = "ALTER TABLE `" + tableName + "` RENAME TO `" + tempTableName + "`;"
            adapter.executeQuery(sql1)
            
            // 3. Create new table with updated schema
            var createSql = this.generateCreateTableSql(updatedModel)
            // Replace the table name in the create statement
            createSql = createSql.replace("CREATE TABLE IF NOT EXISTS `" + updatedModel.name + "`", 
                                        "CREATE TABLE `" + tableName + "`")
            adapter.executeQuery(createSql)
            
            // 4. Copy data from old table to new table (matching column names)
            var commonColumns = this.getCommonColumns(adapter, tempTableName, updatedModel)
            var columnsList = commonColumns.join(", ")
            var insertSql = "INSERT INTO `" + tableName + "` (" + columnsList + ") SELECT " + 
                           columnsList + " FROM `" + tempTableName + "`;"
            adapter.executeQuery(insertSql)
            
            // 5. Drop old table
            var sql2 = "DROP TABLE `" + tempTableName + "`;"
            adapter.executeQuery(sql2)
            
            // 6. Commit transaction
            adapter.executeQuery("COMMIT;")
            
            if (options != null && options.verbose) {
                console.log("Successfully recreated table " + tableName + " with schema changes")
                for (op in operations) {
                    console.log("Applied operation: " + op)
                }
            }
            
            return true
        } catch (e) {
            // Rollback transaction if error occurs
            try {
                adapter.executeQuery("ROLLBACK;")
            } catch (rollbackError) {
                // Ignore rollback errors if they occur
            }
            
            console.error("Error during table recreation: " + e.message())
            return false
        }
    }
    
    // Get common columns between a temp table and updated model
    private func getCommonColumns(adapter: DatabaseAdapter, tempTableName: String, 
                                 updatedModel: PrismaModelDefinition): [String] {
        var commonColumns: [String] = []
        
        // Get the column names from the temp table
        var pragmaSql = "PRAGMA table_info(`" + tempTableName + "`);"
        var result = adapter.executeQuery(pragmaSql)
        
        if (result != null) {
            for (row in 0..result.rowCount()) {
                var colName = result.getValue(row, 1)  // column name is at index 1 in pragma result
                if (colName != null) {
                    // Check if this column exists in the updated model
                    for (field in updatedModel.fields) {
                        if (field.name == colName!) {
                            commonColumns.add("`" + colName! + "`")
                            break
                        }
                    }
                }
            }
        }
        
        return commonColumns
    }
    
    // Drop a table from SQLite
    private func dropTable(adapter: DatabaseAdapter, tableName: String, options: PushOptions?): Bool {
        var sql = "DROP TABLE IF EXISTS `" + tableName + "`;"
        
        if (options != null && options.verbose) {
            console.log("Executing: " + sql)
        }
        
        var result = adapter.executeQuery(sql)
        return result != null
    }
    
    // Generate CREATE TABLE SQL for SQLite
    private func generateCreateTableSql(model: PrismaModelDefinition): String {
        var sql = new StringBuilder()
        sql.append("CREATE TABLE IF NOT EXISTS `" + model.name + "` (\n")
        
        var columnDefs: [String] = []
        for (field in model.fields) {
            columnDefs.add(this.generateColumnDefinition(field))
        }
        
        sql.append(columnDefs.join(",\n  "))
        
        // Add primary key constraint if needed
        var pkFields = this.getPrimaryKeyFields(model)
        if (!pkFields.isEmpty()) {
            sql.append(",\n  PRIMARY KEY (" + pkFields.map(field -> "`" + field + "`").join(", ") + ")")
        }
        
        sql.append("\n);")
        
        // Add indexes for fields with @unique attributes
        for (field in model.fields) {
            if (field.attributes != null) {
                for (attr in field.attributes!) {
                    if (attr.name.toLowerCase() == "unique") {
                        var indexSql = "\nCREATE UNIQUE INDEX IF NOT EXISTS `" + "idx_" + model.name + "_" + 
                                     field.name + "` ON `" + model.name + "` (`" + field.name + "`);"
                        sql.append(indexSql)
                    }
                }
            }
        }
        
        return sql.toString()
    }
    
    // Generate column definition SQL
    private func generateColumnDefinition(field: PrismaFieldDefinition): String {
        var sql = "`" + field.name + "` " + this.mapPrismaTypeToSQLite(field.dataType)
        
        if (field.isRequired) {
            sql += " NOT NULL"
        } else {
            sql += " NULL"
        }
        
        // Handle default values
        if (field.defaultValue != null) {
            sql += " DEFAULT " + this.formatDefaultValue(field.defaultValue!)
        }
        
        // Handle unique constraint (if not using @unique attribute for index)
        if (field.attributes != null) {
            for (attr in field.attributes!) {
                if (attr.name.toLowerCase() == "unique") {
                    sql += " UNIQUE"
                }
            }
        }
        
        return sql
    }
    
    // Map Prisma data type to SQLite type
    private func mapPrismaTypeToSQLite(prismaType: String): String {
        // Remove list and optional indicators for type mapping
        var baseType = prismaType.replace("[]", "").replace("?", "")
        
        switch (baseType) {
            case "String":
                return "TEXT"
            case "Int":
                return "INTEGER"
            case "BigInt":
                return "INTEGER"  // SQLite uses INTEGER for all integer sizes
            case "Float":
                return "REAL"
            case "Decimal":
                return "TEXT"  // SQLite doesn't have a dedicated decimal type
            case "Boolean":
                return "INTEGER"  // Boolean stored as INTEGER (0/1)
            case "DateTime":
                return "TEXT"  // Store as ISO 8601 string format
            case "Json":
                return "TEXT"  // JSON stored as text in SQLite
            case "Bytes":
                return "BLOB"
            default:
                return "TEXT"  // Default to TEXT for unknown types
        }
    }
    
    // Format default value for SQL
    private func formatDefaultValue(value: String): String {
        // If the value looks like a string literal (wrapped in quotes), use as is
        if (value.startsWith("\"") && value.endsWith("\"")) {
            return value
        } else if (value.toLowerCase() == "true" || value.toLowerCase() == "false") {
            // Boolean value - convert to 0/1 for SQLite
            return if (value.toLowerCase() == "true") "1" else "0"
        } else if (this.isNumeric(value)) {
            // Numeric value
            return value
        } else {
            // Assume it's a string and wrap in quotes
            return "'" + value + "'"
        }
    }
    
    // Check if a string represents a numeric value
    private func isNumeric(value: String): Bool {
        try {
            Float.parseFloat(value)
            return true
        } catch (e) {
            return false
        }
    }
    
    // Get primary key fields from a model
    private func getPrimaryKeyFields(model: PrismaModelDefinition): [String] {
        var pkFields: [String] = []
        
        for (field in model.fields) {
            if (field.attributes != null) {
                for (attr in field.attributes!) {
                    if (attr.name.toLowerCase() == "id") {
                        pkFields.add(field.name)
                        break
                    }
                }
            }
        }
        
        return pkFields
    }
    
    // Get a model by name from a schema
    private func getModelByName(schema: PrismaCompatibleSchemaDefinition, name: String): PrismaModelDefinition? {
        for (model in schema.models) {
            if (model.name == name) {
                return model
            }
        }
        return null
    }
    
    // Get a field by name from a model
    private func getFieldByName(model: PrismaModelDefinition, name: String): PrismaFieldDefinition? {
        for (field in model.fields) {
            if (field.name == name) {
                return field
            }
        }
        return null
    }
    
    // Execute a raw SQL statement on the SQLite database
    func executeRawSql(sql: String, options: PushOptions? = null): QueryResult? {
        var introspector = new DatabaseIntrospector()
        var adapter = introspector.createAdapterForConnection(this.connection)
        if (adapter == null || !adapter.connect()) {
            console.error("Failed to connect to SQLite database")
            return null
        }
        
        if (options != null && options.verbose) {
            console.log("Executing: " + sql)
        }
        
        var result = adapter.executeQuery(sql)
        adapter.disconnect()
        return result
    }
    
    // Check if the connection is valid
    func validateConnection(): Bool {
        var introspector = new DatabaseIntrospector()
        return introspector.canIntrospect(this.connection)
    }
}