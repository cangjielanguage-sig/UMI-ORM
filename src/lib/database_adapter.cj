// Database Adapter Utility
// Implements database connection and query execution adapters

package umi.lib

// Database Adapter Base
// Abstract base class for database adapters with common functionality

abstract class DatabaseAdapter {
    protected var connection: DatabaseConnection
    
    new (connection: DatabaseConnection) {
        this.connection = connection
    }
    
    // Abstract methods that must be implemented by concrete adapters
    abstract func connect(): Bool
    abstract func disconnect()
    abstract func isConnected(): Bool
    
    // Execute a query and return results
    abstract func executeQuery(query: String): QueryResult?
    
    // Get table information from the database
    abstract func getTableInfo(tableName: String): TableInfo?
    
    // Get all table names in the database
    abstract func getAllTableNames(): [String]
    
    // Get column information for a table
    abstract func getColumnInfos(tableName: String): [ColumnInfo]
    
    // Get foreign key information for a table
    abstract func getForeignKeyInfos(tableName: String): [ForeignKeyInfo]
    
    // Get index information for a table
    abstract func getIndexInfos(tableName: String): [IndexInfo]
    
    // Test the database connection
    func testConnection(): Bool {
        var connected = this.connect()
        if (connected) {
            this.disconnect()
        }
        return connected
    }
    
    // Get the database schema as Prisma-compatible definitions
    func getDatabaseSchema(): [PrismaModelDefinition] {
        var models: [PrismaModelDefinition] = []
        
        // Get all table names
        var tableNames = this.getAllTableNames()
        
        for (tableName in tableNames) {
            var model = this.createModelFromTable(tableName)
            if (model != null) {
                models.add(model)
            }
        }
        
        return models
    }
    
    // Create a Prisma model definition from database table info
    protected func createModelFromTable(tableName: String): PrismaModelDefinition? {
        // Get column information
        var columnInfos = this.getColumnInfos(tableName)
        var foreignKeys = this.getForeignKeyInfos(tableName)
        var indexes = this.getIndexInfos(tableName)
        
        if (columnInfos.isEmpty()) {
            return null  // No columns, invalid table
        }
        
        // Convert column info to field definitions
        var fields: [PrismaFieldDefinition] = []
        for (colInfo in columnInfos) {
            var fieldDef = this.createFieldDefinition(colInfo, foreignKeys, indexes)
            if (fieldDef != null) {
                fields.add(fieldDef)
            }
        }
        
        var model = new PrismaModelDefinition(tableName, fields)
        return model
    }
    
    // Create a Prisma field definition from column info
    protected func createFieldDefinition(colInfo: ColumnInfo, foreignKeys: [ForeignKeyInfo], indexes: [IndexInfo]): PrismaFieldDefinition? {
        // Map database type to Prisma type
        var prismaType = this.mapDatabaseTypeToPrisma(colInfo.dataType, colInfo.isList)
        
        // Determine if field is required (not nullable)
        var isRequired = !colInfo.isNullable
        var isOptional = colInfo.isNullable
        var isList = colInfo.isList  // For array types
        
        // Create the field
        var fieldDef = new PrismaFieldDefinition(
            colInfo.name, 
            prismaType, 
            isRequired, 
            isList, 
            isOptional
        )
        
        // Add attributes based on column properties
        var attributes: [PrismaAttribute] = []
        
        // Add @id attribute if it's a primary key
        if (colInfo.isPrimaryKey) {
            attributes.add(new PrismaAttribute("id"))
        }
        
        // Add @unique attribute if it's unique
        if (colInfo.isUnique) {
            attributes.add(new PrismaAttribute("unique"))
        }
        
        // Add @default attribute if it has a default value
        if (colInfo.defaultValue != null) {
            var defaultAttr = new PrismaAttribute("default")
            defaultAttr.arguments = [new PrismaAttributeValue(colInfo.defaultValue!)]
            attributes.add(defaultAttr)
        }
        
        // Add foreign key attribute if it's a foreign key
        for (fkInfo in foreignKeys) {
            if (fkInfo.columnName == colInfo.name) {
                var relationAttr = new PrismaAttribute("relation")
                relationAttr.arguments = [
                    new PrismaAttributeValue("references: [" + fkInfo.referencedColumn + "]"),
                    new PrismaAttributeValue("onDelete: " + fkInfo.onDeleteAction)
                ]
                attributes.add(relationAttr)
            }
        }
        
        // Add index-related attributes if needed
        for (idxInfo in indexes) {
            if (idxInfo.columns.contains(colInfo.name) && idxInfo.isUnique) {
                // Add @unique if this field is part of a unique index
                if (!attributes.exists(attr => attr.name == "unique")) {
                    attributes.add(new PrismaAttribute("unique"))
                }
            }
        }
        
        if (!attributes.isEmpty()) {
            fieldDef.attributes = attributes
        }
        
        return fieldDef
    }
    
    // Map database-specific type to Prisma type
    protected func mapDatabaseTypeToPrisma(dbType: String, isList: Bool): String {
        var lowerType = dbType.toLowerCase()
        
        // Common type mappings
        if (lowerType.contains("int") || lowerType == "integer") {
            return if (isList) "Int[]" else "Int"
        } else if (lowerType.contains("bigint")) {
            return if (isList) "BigInt[]" else "BigInt"
        } else if (lowerType.contains("char") || lowerType.contains("text") || lowerType.contains("clob")) {
            return if (isList) "String[]" else "String"
        } else if (lowerType.contains("bool")) {
            return if (isList) "Boolean[]" else "Boolean"
        } else if (lowerType.contains("float") || lowerType.contains("double") || lowerType.contains("real")) {
            return if (isList) "Float[]" else "Float"
        } else if (lowerType.contains("decimal") || lowerType.contains("numeric")) {
            return if (isList) "Decimal[]" else "Decimal"
        } else if (lowerType.contains("date") || lowerType.contains("time") || lowerType.lowerType.contains("timestamp")) {
            return if (isList) "DateTime[]" else "DateTime"
        } else if (lowerType.contains("json") || lowerType.contains("jsonb")) {
            return if (isList) "Json[]" else "Json"
        } else if (lowerType.contains("byte") || lowerType.contains("blob")) {
            return if (isList) "Bytes[]" else "Bytes"
        }
        
        // Default to String if type is unknown
        return if (isList) "String[]" else "String"
    }
    
    // Escape identifier to prevent SQL injection
    protected func escapeIdentifier(identifier: String): String {
        // For PostgreSQL, wrap in double quotes
        // For MySQL, wrap in backticks
        // For SQL Server, wrap in brackets
        // For SQLite, wrap in double quotes
        // This could be customized per database type
        
        // For now, using double quotes which work for most databases
        return "\"" + identifier.replace("\"", "\"\"") + "\""  // Escape internal quotes
    }
    
    // Build a proper SQL query with proper escaping
    protected func buildQuery(sqlTemplate: String, params: [String]): String {
        var query = sqlTemplate
        for (param in params) {
            // Replace first occurrence of placeholder with escaped value
            query = query.replaceFirst("?", this.escapeValue(param))
        }
        return query
    }
    
    // Escape a value to prevent SQL injection
    protected func escapeValue(value: String): String {
        // Escape single quotes in the value
        var escaped = value.replace("'", "''")
        return "'" + escaped + "'"
    }
}

// Result class for queries
class QueryResult {
    var columns: [String]
    var rows: [[String]]  // Each row is an array of column values
    
    new (columns: [String], rows: [[String]]) {
        this.columns = columns
        this.rows = rows
    }
    
    // Get number of rows in result
    func rowCount(): Int {
        return this.rows.length()
    }
    
    // Get value at specific row/column
    func getValue(row: Int, col: Int): String? {
        if (row < this.rows.length() && col < this.columns.length()) {
            var rowValues = this.rows[row]
            if (col < rowValues.length()) {
                return rowValues[col]
            }
        }
        return null
    }
    
    // Get value by column name
    func getValueByName(row: Int, columnName: String): String? {
        var colIndex = this.columns.findFirstIndex(col => col == columnName)
        if (colIndex != -1) {
            return this.getValue(row, colIndex)
        }
        return null
    }
}

// Information classes for database schema

class TableInfo {
    var name: String
    var schema: String?
    var comment: String?
    
    new (name: String) {
        this.name = name
    }
}

class ColumnInfo {
    var name: String
    var dataType: String
    var isNullable: Bool
    var isPrimaryKey: Bool
    var isUnique: Bool
    var defaultValue: String?
    var maxLength: Int?
    var isList: Bool  // For array types
    
    new (name: String, dataType: String, isNullable: Bool, isPrimaryKey: Bool = false, isUnique: Bool = false) {
        this.name = name
        this.dataType = dataType
        this.isNullable = isNullable
        this.isPrimaryKey = isPrimaryKey
        this.isUnique = isUnique
        this.isList = false
    }
}

class ForeignKeyInfo {
    var columnName: String
    var referencedTable: String
    var referencedColumn: String
    var onDeleteAction: String  // RESTRICT, CASCADE, SET NULL, etc.
    var constraintName: String?
    
    new (columnName: String, referencedTable: String, referencedColumn: String, onDeleteAction: String) {
        this.columnName = columnName
        this.referencedTable = referencedTable
        this.referencedColumn = referencedColumn
        this.onDeleteAction = onDeleteAction
    }
}

class IndexInfo {
    var name: String
    var columns: [String]
    var isUnique: Bool
    var isPrimary: Bool
    
    new (name: String, columns: [String], isUnique: Bool = false, isPrimary: Bool = false) {
        this.name = name
        this.columns = columns
        this.isUnique = isUnique
        this.isPrimary = isPrimary
    }
}