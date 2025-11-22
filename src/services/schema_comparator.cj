package umi.services

import std.time.DateTime

// Schema Comparison Service
// Service for comparing schema definitions and identifying differences

class SchemaComparisonService {
    
    // Compare two Prisma-compatible schema definitions and return the differences
    func compareSchemas(schema1: PrismaCompatibleSchemaDefinition, 
                       schema2: PrismaCompatibleSchemaDefinition): SchemaDiff {
        var diff = new SchemaDiff()
        
        // Compare models (tables)
        var schema1ModelNames = this.getModelNames(schema1)
        var schema2ModelNames = this.getModelNames(schema2)
        
        // Find added and removed tables
        for (modelName in schema2ModelNames) {
            if (!schema1ModelNames.contains(modelName)) {
                diff.addedTables.add(modelName)
            }
        }
        
        for (modelName in schema1ModelNames) {
            if (!schema2ModelNames.contains(modelName)) {
                diff.removedTables.add(modelName)
            }
        }
        
        // Find modified tables (same name but different structure)
        for (modelName in schema1ModelNames) {
            if (schema2ModelNames.contains(modelName)) {
                var model1 = this.getModelByName(schema1, modelName)
                var model2 = this.getModelByName(schema2, modelName)
                
                if (model1 != null && model2 != null) {
                    var tableDiff = this.compareModels(model1, model2)
                    if (tableDiff != null) {
                        diff.modifiedTables.add(tableDiff)
                    }
                }
            }
        }
        
        return diff
    }
    
    // Compare a schema definition with a database's actual structure
    func compareSchemaToDatabase(schema: PrismaCompatibleSchemaDefinition, 
                                connection: DatabaseConnection): SchemaDiff {
        var diff = new SchemaDiff()
        
        // Use the database introspector to get the current database structure
        var introspector = new DatabaseIntrospector()
        var currentModels = introspector.introspectDatabase(connection)
        
        if (currentModels == null) {
            // If we can't introspect the database, we can't compare
            // This would be an error condition in a real implementation
            return diff
        }
        
        // Convert the introspected models to a schema definition for comparison
        var currentSchema = new PrismaCompatibleSchemaDefinition(
            "current_db_schema",
            "",  // Content will be generated
            DateTime.now(),
            currentModels,
            schema.datasource  // Use the same datasource configuration
        )
        
        // Generate content for the current schema
        var generator = new SchemaGenerator()
        var currentSchemaContent = generator.generateSchema(currentModels, schema.datasource)
        currentSchema.content = currentSchemaContent
        
        // Now compare the provided schema with the current database schema
        return this.compareSchemas(schema, currentSchema)
    }
    
    // Get a list of model names from a schema definition
    private func getModelNames(schema: PrismaCompatibleSchemaDefinition): [String] {
        var names: [String] = []
        for (model in schema.models) {
            names.add(model.name)
        }
        return names
    }
    
    // Get a model by name from a schema definition
    private func getModelByName(schema: PrismaCompatibleSchemaDefinition, name: String): PrismaModelDefinition? {
        for (model in schema.models) {
            if (model.name == name) {
                return model
            }
        }
        return null
    }
    
    // Compare two models and return the differences
    private func compareModels(model1: PrismaModelDefinition, model2: PrismaModelDefinition): ModifiedTableDiff? {
        var tableDiff = new ModifiedTableDiff(model1.name)
        
        var model1FieldNames = this.getFieldNames(model1)
        var model2FieldNames = this.getFieldNames(model2)
        
        // Find added and removed fields
        for (fieldName in model2FieldNames) {
            if (!model1FieldNames.contains(fieldName)) {
                tableDiff.addedColumns.add(fieldName)
            }
        }
        
        for (fieldName in model1FieldNames) {
            if (!model2FieldNames.contains(fieldName)) {
                tableDiff.removedColumns.add(fieldName)
            }
        }
        
        // Find modified fields (same name but different properties)
        for (fieldName in model1FieldNames) {
            if (model2FieldNames.contains(fieldName)) {
                var field1 = this.getFieldByName(model1, fieldName)
                var field2 = this.getFieldByName(model2, fieldName)
                
                if (field1 != null && field2 != null) {
                    var fieldDiff = this.compareFields(field1, field2)
                    if (fieldDiff != null) {
                        tableDiff.modifiedColumns.add(fieldDiff)
                    }
                }
            }
        }
        
        // If there are no modifications, return null
        if (tableDiff.addedColumns.isEmpty() && 
            tableDiff.removedColumns.isEmpty() && 
            tableDiff.modifiedColumns.isEmpty()) {
            return null
        }
        
        return tableDiff
    }
    
    // Get a list of field names from a model
    private func getFieldNames(model: PrismaModelDefinition): [String] {
        var names: [String] = []
        for (field in model.fields) {
            names.add(field.name)
        }
        return names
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
    
    // Compare two fields and return the differences
    private func compareFields(field1: PrismaFieldDefinition, field2: PrismaFieldDefinition): ModifiedColumnDiff? {
        var oldDef = this.fieldToString(field1)
        var newDef = this.fieldToString(field2)
        
        // Check if fields are different
        if (oldDef != newDef) {
            // Check for potential data loss scenarios
            var potentialDataLoss = this.hasPotentialDataLoss(field1, field2)
            
            var fieldDiff = new ModifiedColumnDiff(field1.name, oldDef, newDef)
            fieldDiff.potentialDataLoss = potentialDataLoss
            
            return fieldDiff
        }
        
        return null
    }
    
    // Convert a field definition to a string representation
    private func fieldToString(field: PrismaFieldDefinition): String {
        var str = field.dataType
        
        if (field.isList) {
            str += "[]"
        }
        
        if (field.isOptional) {
            str += "?"
        }
        
        if (field.attributes != null) {
            for (attr in field.attributes!) {
                str += " " + attr.toSchemaString()
            }
        }
        
        return str
    }
    
    // Check if changing from field1 to field2 could cause data loss
    private func hasPotentialDataLoss(field1: PrismaFieldDefinition, field2: PrismaFieldDefinition): Bool {
        // Check for data loss scenarios:
        // 1. Changing from required to optional (no data loss)
        // 2. Changing from optional to required (potential data loss if NULL values exist)
        if (!field1.isRequired && field2.isRequired) {
            return true
        }
        
        // 3. Changing data type (e.g. String to Int)
        if (field1.dataType != field2.dataType) {
            return true
        }
        
        // 4. Changing from non-list to list or vice versa
        if (field1.isList != field2.isList) {
            return true
        }
        
        // 5. Changing column size constraints (e.g. String to String with smaller limit)
        // This would require more detailed type analysis
        
        return false
    }
    
    // Generate a SQL script that would transform schema1 to schema2
    func generateMigrationScript(schema1: PrismaCompatibleSchemaDefinition, 
                                schema2: PrismaCompatibleSchemaDefinition, 
                                databaseType: String): String {
        var diff = this.compareSchemas(schema1, schema2)
        var script = new StringBuilder()
        
        // Add SQL comments
        script.append("-- Migration script from schema version to new version\n")
        script.append("-- Generated on: " + DateTime.now().toString() + "\n\n")
        
        // Handle removed tables first
        for (tableName in diff.removedTables) {
            script.append("DROP TABLE IF EXISTS " + tableName + ";\n")
        }
        
        // Handle added tables
        for (tableName in diff.addedTables) {
            var model = this.getModelByName(schema2, tableName)
            if (model != null) {
                var tableSql = this.generateCreateTableSql(model, databaseType)
                script.append(tableSql)
                script.append("\n")
            }
        }
        
        // Handle modified tables
        for (tableDiff in diff.modifiedTables) {
            var alterSql = this.generateAlterTableSql(tableDiff, databaseType)
            script.append(alterSql)
            script.append("\n")
        }
        
        return script.toString()
    }
    
    // Generate CREATE TABLE SQL for a model
    private func generateCreateTableSql(model: PrismaModelDefinition, databaseType: String): String {
        var sql = new StringBuilder()
        sql.append("CREATE TABLE " + model.name + " (\n")
        
        var fieldSqls: [String] = []
        for (field in model.fields) {
            fieldSqls.add(this.generateFieldSql(field, databaseType))
        }
        
        sql.append(fieldSqls.join(",\n  "))
        
        // Add primary key constraint if needed
        var pkFields = this.getPrimaryKeyFields(model)
        if (!pkFields.isEmpty()) {
            sql.append(",\n  PRIMARY KEY (" + pkFields.join(", ") + ")")
        }
        
        sql.append("\n);")
        
        return sql.toString()
    }
    
    // Generate SQL for a single field
    private func generateFieldSql(field: PrismaFieldDefinition, databaseType: String): String {
        var sql = field.name + " " + this.mapPrismaTypeToDbType(field.dataType, databaseType)
        
        if (!field.isRequired) {
            sql += " NULL"
        } else {
            sql += " NOT NULL"
        }
        
        // Handle default values
        if (field.defaultValue != null) {
            sql += " DEFAULT " + field.defaultValue!
        }
        
        return sql
    }
    
    // Map Prisma data type to database-specific type
    private func mapPrismaTypeToDbType(prismaType: String, databaseType: String): String {
        var dbType = databaseType.toLowerCase()
        
        // Remove list and optional indicators for type mapping
        var baseType = prismaType.replace("[]", "").replace("?", "")
        
        switch (baseType) {
            case "String":
                switch (dbType) {
                    case "postgresql": return "TEXT"
                    case "mysql": return "VARCHAR(255)"
                    case "sqlite": return "TEXT"
                    case "sqlserver": return "NVARCHAR(255)"
                    case "oracle": return "VARCHAR2(255)"
                    default: return "TEXT"
                }
            case "Int":
                switch (dbType) {
                    case "postgresql": return "INTEGER"
                    case "mysql": return "INT"
                    case "sqlite": return "INTEGER"
                    case "sqlserver": return "INT"
                    case "oracle": return "NUMBER"
                    default: return "INTEGER"
                }
            case "BigInt":
                switch (dbType) {
                    case "postgresql": return "BIGINT"
                    case "mysql": return "BIGINT"
                    case "sqlite": return "INTEGER"
                    case "sqlserver": return "BIGINT"
                    case "oracle": return "NUMBER(19)"
                    default: return "BIGINT"
                }
            case "Float":
                switch (dbType) {
                    case "postgresql": return "REAL"
                    case "mysql": return "FLOAT"
                    case "sqlite": return "REAL"
                    case "sqlserver": return "REAL"
                    case "oracle": return "BINARY_FLOAT"
                    default: return "REAL"
                }
            case "Decimal":
                switch (dbType) {
                    case "postgresql": return "DECIMAL"
                    case "mysql": return "DECIMAL(10,5)"
                    case "sqlite": return "REAL"
                    case "sqlserver": return "DECIMAL(10,5)"
                    case "oracle": return "NUMBER"
                    default: return "DECIMAL"
                }
            case "Boolean":
                switch (dbType) {
                    case "postgresql": return "BOOLEAN"
                    case "mysql": return "TINYINT(1)"
                    case "sqlite": return "INTEGER"
                    case "sqlserver": return "BIT"
                    case "oracle": return "NUMBER(1)"
                    default: return "BOOLEAN"
                }
            case "DateTime":
                switch (dbType) {
                    case "postgresql": return "TIMESTAMP"
                    case "mysql": return "DATETIME"
                    case "sqlite": return "TEXT"  // SQLite doesn't have a native datetime type
                    case "sqlserver": return "DATETIME2"
                    case "oracle": return "TIMESTAMP"
                    default: return "TIMESTAMP"
                }
            case "Json":
                switch (dbType) {
                    case "postgresql": return "JSONB"
                    case "mysql": return "JSON"
                    case "sqlite": return "TEXT"
                    case "sqlserver": return "NVARCHAR(MAX)"
                    case "oracle": return "CLOB"
                    default: return "TEXT"
                }
            case "Bytes":
                switch (dbType) {
                    case "postgresql": return "BYTEA"
                    case "mysql": return "LONGBLOB"
                    case "sqlite": return "BLOB"
                    case "sqlserver": return "VARBINARY(MAX)"
                    case "oracle": return "BLOB"
                    default: return "BLOB"
                }
            default:
                // For unknown types, use TEXT as a safe default
                return "TEXT"
        }
    }
    
    // Generate ALTER TABLE SQL for a modified table
    private func generateAlterTableSql(tableDiff: ModifiedTableDiff, databaseType: String): String {
        var sql = new StringBuilder()
        sql.append("ALTER TABLE " + tableDiff.tableName + "\n")
        
        var clauses: [String] = []
        
        // Add new columns
        for (colName in tableDiff.addedColumns) {
            var model = this.findModelByName(tableDiff.tableName) // This would need access to original schema
            if (model != null) {
                var field = this.getFieldByName(model, colName)
                if (field != null) {
                    clauses.add("  ADD COLUMN " + this.generateFieldSql(field, databaseType))
                }
            }
        }
        
        // Remove columns
        for (colName in tableDiff.removedColumns) {
            clauses.add("  DROP COLUMN " + colName)
        }
        
        // Modify columns (this is database-specific and complex)
        for (fieldDiff in tableDiff.modifiedColumns) {
            // TODO: Implement column modification (varies significantly between databases)
            // This is a simplified approach
            clauses.add("  -- MODIFY COLUMN " + fieldDiff.columnName + " ... ; -- Implementation depends on specific changes")
        }
        
        sql.append(clauses.join(",\n"))
        sql.append(";")
        
        return sql.toString()
    }
    
    // Helper to find a model by name (would need schema access)
    private func findModelByName(modelName: String): PrismaModelDefinition? {
        // This method would need access to the original schema to work
        // It's included as a placeholder for completeness
        return null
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
    
    // Check if a schema change is potentially destructive
    func isPotentiallyDestructive(diff: SchemaDiff): Bool {
        // Any removal of tables or columns is potentially destructive
        if (!diff.removedTables.isEmpty()) {
            return true
        }
        
        // Check for removed columns in modified tables
        for (tableDiff in diff.modifiedTables) {
            if (!tableDiff.removedColumns.isEmpty()) {
                return true
            }
            
            // Check for modified columns that might cause data loss
            for (fieldDiff in tableDiff.modifiedColumns) {
                if (fieldDiff.potentialDataLoss) {
                    return true
                }
            }
        }
        
        return false
    }
}