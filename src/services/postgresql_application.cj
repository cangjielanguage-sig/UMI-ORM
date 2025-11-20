// PostgreSQL Schema Application Service
// Service for applying schema changes to a PostgreSQL database

class PostgreSQLSchemaApplicationService {
    private var connection: DatabaseConnection
    
    new (connection: DatabaseConnection) {
        this.connection = connection
    }
    
    // Apply a schema definition to the PostgreSQL database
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
            // This would use a PostgreSQL-specific database adapter in a full implementation
            var introspector = new DatabaseIntrospector()
            var adapter = introspector.createAdapterForConnection(this.connection)
            if (adapter == null || !adapter.connect()) {
                console.error("Failed to connect to PostgreSQL database")
                return false
            }
            
            // Apply changes in a safe order: 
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
            
            // 2. Modify existing tables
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
    
    // Create a new table in PostgreSQL
    private func createTable(adapter: DatabaseAdapter, model: PrismaModelDefinition, 
                            options: PushOptions?): Bool {
        var generator = new SchemaGenerator()
        
        // Generate the CREATE TABLE SQL statement
        var sql = this.generateCreateTableSql(model)
        
        if (options != null && options.verbose) {
            console.log("Executing: " + sql)
        }
        
        // Execute the SQL statement
        var result = adapter.executeQuery(sql)
        return result != null  // If query executes without error, consider it successful
    }
    
    // Alter an existing table in PostgreSQL
    private func alterTable(adapter: DatabaseAdapter, tableDiff: ModifiedTableDiff,
                           schema: PrismaCompatibleSchemaDefinition, options: PushOptions?): Bool {
        var changesApplied = 0
        
        // Add new columns
        for (columnName in tableDiff.addedColumns) {
            var model = this.getModelByName(schema, tableDiff.tableName)
            if (model != null) {
                var field = this.getFieldByName(model, columnName)
                if (field != null) {
                    var sql = this.generateAddColumnSql(tableDiff.tableName, field)
                    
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
        
        // Remove columns (only if explicitly allowed)
        if (options != null && options.acceptDataLoss) {
            for (columnName in tableDiff.removedColumns) {
                var sql = this.generateDropColumnSql(tableDiff.tableName, columnName)
                
                if (options != null && options.verbose) {
                    console.log("Executing: " + sql)
                }
                
                var result = adapter.executeQuery(sql)
                if (result == null) {
                    console.error("Failed to drop column: " + columnName + " from table: " + tableDiff.tableName)
                    return false
                }
                changesApplied++
            }
        } else if (!tableDiff.removedColumns.isEmpty()) {
            console.warn("The following columns in table '" + tableDiff.tableName + 
                        "' were not dropped because --accept-data-loss was not specified:")
            for (column in tableDiff.removedColumns) {
                console.warn("  - " + column)
            }
        }
        
        // Modify columns
        for (fieldDiff in tableDiff.modifiedColumns) {
            if (fieldDiff.potentialDataLoss && (options == null || !options.acceptDataLoss)) {
                console.warn("Skipping column modification for " + fieldDiff.columnName + 
                           " in table " + tableDiff.tableName + 
                           " because it may cause data loss and --accept-data-loss was not specified")
                continue
            }
            
            var model = this.getModelByName(schema, tableDiff.tableName)
            if (model != null) {
                var field = this.getFieldByName(model, fieldDiff.columnName)
                if (field != null) {
                    var sql = this.generateAlterColumnSql(tableDiff.tableName, field)
                    
                    if (options != null && options.verbose) {
                        console.log("Executing: " + sql)
                    }
                    
                    var result = adapter.executeQuery(sql)
                    if (result == null) {
                        console.error("Failed to alter column: " + fieldDiff.columnName + " in table: " + tableDiff.tableName)
                        return false
                    }
                    changesApplied++
                }
            }
        }
        
        return changesApplied > 0
    }
    
    // Drop a table from PostgreSQL
    private func dropTable(adapter: DatabaseAdapter, tableName: String, options: PushOptions?): Bool {
        var sql = "DROP TABLE IF EXISTS \"" + tableName + "\";"
        
        if (options != null && options.verbose) {
            console.log("Executing: " + sql)
        }
        
        var result = adapter.executeQuery(sql)
        return result != null
    }
    
    // Generate CREATE TABLE SQL for PostgreSQL
    private func generateCreateTableSql(model: PrismaModelDefinition): String {
        var sql = new StringBuilder()
        sql.append("CREATE TABLE IF NOT EXISTS \"" + model.name + "\" (\n")
        
        var columnDefs: [String] = []
        for (field in model.fields) {
            columnDefs.add(this.generateColumnDefinition(field))
        }
        
        sql.append(columnDefs.join(",\n  "))
        
        // Add primary key constraint if needed
        var pkFields = this.getPrimaryKeyFields(model)
        if (!pkFields.isEmpty()) {
            sql.append(",\n  CONSTRAINT pk_" + model.name + " PRIMARY KEY (" + 
                      pkFields.map(field -> "\"" + field + "\"").join(", ") + ")")
        }
        
        sql.append("\n);")
        
        // Add indexes for fields with @unique attributes
        for (field in model.fields) {
            if (field.attributes != null) {
                for (attr in field.attributes!) {
                    if (attr.name.toLowerCase() == "unique") {
                        var indexSql = "\nCREATE UNIQUE INDEX IF NOT EXISTS idx_" + model.name + "_" + 
                                     field.name + " ON \"" + model.name + "\" (\"" + field.name + "\");"
                        sql.append(indexSql)
                    }
                }
            }
        }
        
        return sql.toString()
    }
    
    // Generate column definition SQL
    private func generateColumnDefinition(field: PrismaFieldDefinition): String {
        var sql = "\"" + field.name + "\" " + this.mapPrismaTypeToPostgreSQL(field.dataType)
        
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
    
    // Map Prisma data type to PostgreSQL type
    private func mapPrismaTypeToPostgreSQL(prismaType: String): String {
        // Remove list and optional indicators for type mapping
        var baseType = prismaType.replace("[]", "").replace("?", "")
        
        switch (baseType) {
            case "String":
                return "TEXT"
            case "Int":
                return "INTEGER"
            case "BigInt":
                return "BIGINT"
            case "Float":
                return "REAL"
            case "Decimal":
                return "DECIMAL"
            case "Boolean":
                return "BOOLEAN"
            case "DateTime":
                return "TIMESTAMPTZ"
            case "Json":
                return "JSONB"
            case "Bytes":
                return "BYTEA"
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
            // Boolean value
            return value.toUpperCase()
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
    
    // Generate ADD COLUMN SQL
    private func generateAddColumnSql(tableName: String, field: PrismaFieldDefinition): String {
        var columnDef = this.generateColumnDefinition(field)
        return "ALTER TABLE \"" + tableName + "\" ADD COLUMN " + columnDef + ";"
    }
    
    // Generate DROP COLUMN SQL
    private func generateDropColumnSql(tableName: String, columnName: String): String {
        return "ALTER TABLE \"" + tableName + "\" DROP COLUMN \"" + columnName + "\";"
    }
    
    // Generate ALTER COLUMN SQL
    private func generateAlterColumnSql(tableName: String, field: PrismaFieldDefinition): String {
        var sql = new StringBuilder()
        sql.append("ALTER TABLE \"" + tableName + "\" ALTER COLUMN \"" + field.name + "\" TYPE ")
        sql.append(this.mapPrismaTypeToPostgreSQL(field.dataType))
        
        // Add USING clause if changing data type to handle existing data
        // For simplicity in this example, we'll add a generic USING clause
        sql.append(" USING \"" + field.name + "\"::" + this.mapPrismaTypeToPostgreSQL(field.dataType))
        
        // Handle NOT NULL constraint
        if (field.isRequired) {
            sql.append(";\nALTER TABLE \"" + tableName + "\" ALTER COLUMN \"" + field.name + "\" SET NOT NULL;")
        } else {
            sql.append(";\nALTER TABLE \"" + tableName + "\" ALTER COLUMN \"" + field.name + "\" DROP NOT NULL;")
        }
        
        // Handle default value
        if (field.defaultValue != null) {
            sql.append("\nALTER TABLE \"" + tableName + "\" ALTER COLUMN \"" + field.name + "\" SET DEFAULT " + 
                      this.formatDefaultValue(field.defaultValue!) + ";")
        } else {
            sql.append("\nALTER TABLE \"" + tableName + "\" ALTER COLUMN \"" + field.name + "\" DROP DEFAULT;")
        }
        
        return sql.toString()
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
    
    // Execute a raw SQL statement on the PostgreSQL database
    func executeRawSql(sql: String, options: PushOptions? = null): QueryResult? {
        var introspector = new DatabaseIntrospector()
        var adapter = introspector.createAdapterForConnection(this.connection)
        if (adapter == null || !adapter.connect()) {
            console.error("Failed to connect to PostgreSQL database")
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