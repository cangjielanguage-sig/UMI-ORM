package umi.orm.core.schema

import umi.orm.core.DatabaseType
import umi.orm.utils.Array
import std.time
import std.collections.Dictionary
import std.collections.Array

/// Index Entity
/// Represents a database index definition
public class Index {
    public let name: String
    public let fields: Array<String>
    public let unique: Bool
    public let type: IndexType
    public let description: String?
    public let metadata: Dictionary<String, String>
    
    public init(
        name: String,
        fields: Array<String>,
        unique: Bool = false,
        type: IndexType = IndexType.Btree,
        description: String? = None,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.name = name
        self.fields = fields
        self.unique = unique
        self.type = type
        self.description = description
        self.metadata = metadata
    }
    
    /// Validate index definition
    public func Validate(): IndexValidationResult {
        var issues = Array<String>()
        
        if (name.isEmpty) {
            issues.append("Index name cannot be empty")
        }
        
        if (fields.size == 0) {
            issues.append("Index must specify at least one field")
        }
        
        if (type == IndexType.FullText && fields.size != 1) {
            issues.append("Full-text index can only specify one field")
        }
        
        if (unique && fields.size > 1) {
            issues.append("Unique index with multiple fields not supported in all databases")
        }
        
        return IndexValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    /// Convert to dictionary for serialization
    public func ToDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["name"] = name
        result["fields"] = fields
        result["unique"] = unique
        result["type"] = type.GetName()
        if (description != None) {
            result["description"] = description
        }
        result["metadata"] = metadata
        
        return result
    }
    
    /// Get index creation SQL for different databases
    public func getCreateSql(databaseType: DatabaseType, tableName: String): String {
        // databaseType parameter is intentionally unused as it's needed for interface compatibility
        _ = databaseType
        match (databaseType) {
            case MySQL => {
                let uniqueClause = unique ? "UNIQUE " : ""
                let indexType = getIndexTypeClause(type: type)
                return "CREATE ${indexType} INDEX `${name}` ON `${tableName}`(${fields.join(", ")})${uniqueClause}"
            }
            case PostgreSQL => {
                let uniqueClause = unique ? "UNIQUE " : ""
                let indexType = getIndexTypeClause(type: type)
                return "CREATE ${indexType} INDEX `${name}` ON `${tableName}`(${fields.join(", ")})${uniqueClause}"
            }
            case SQLite => {
                let uniqueClause = unique ? "UNIQUE " : ""
                let indexType = getIndexTypeClause(type: type)
                return "CREATE ${indexType} INDEX `${name}` ON `${tableName}`(${fields.join(", ")})${uniqueClause}"
            }
            case Oracle => {
                let uniqueClause = unique ? "UNIQUE " : ""
                let indexType = getIndexTypeClause(type: type)
                return "CREATE ${indexType} INDEX `${name}` ON `${tableName}`(${fields.join(", ")})${uniqueClause}"
            }
            case MSSQL => {
                let uniqueClause = unique ? "UNIQUE " : ""
                let indexType = getIndexTypeClause(type: type)
                return "CREATE ${indexType} INDEX `${name}` ON `${tableName}`(${fields.join(", ")})${uniqueClause}"
            }
            case MongoDB => {
                // MongoDB index creation would be different
                return "db.${tableName}.createIndex(${getMongoDbIndexSpec(): "}"
            }
            case _ => {
                let uniqueClause = unique ? "UNIQUE " : ""
                let indexType = getIndexTypeClause(type: type)
                return "CREATE ${indexType} INDEX `${name}` ON `${tableName}`(${fields.join(", ")})${uniqueClause}"
            }
        }
    }
    
    /// Get drop SQL for different databases
    public func getDropSql(databaseType: DatabaseType, tableName: String): String {
        // databaseType parameter is intentionally unused as it's needed for interface compatibility
        _ = databaseType
        match (databaseType) {
            case MySQL | PostgreSQL | SQLite | Oracle | MSSQL => {
                return "DROP INDEX `${name}` ON `${tableName}`"
            }
            case MongoDB => {
                return "db.${tableName}.dropIndex('${name}')"
            }
            case _ => {
                return "DROP INDEX `${name}` ON `${tableName}`"
            }
        }
    }
    
    // Private helper methods
    private func getIndexTypeClause(type: IndexType): String {
        match (type) {
            case Btree => "BTREE"
            case Hash => "HASH"
            case Gist => "GIST"
            case FullText => "FULLTEXT"
            case Spatial => "SPATIAL"
        }
    }
    
    private func getMongoDbIndexSpec(): String {
        let fieldsSpec = fields.map { field -> "${field}: 1" }.join(", ")
        return "{ \"${name}\": { \"key\": { \"${fieldsSpec}\" } }"
    }
}

/// Index Type Enumeration
/// Defines different types of database indexes
public enum IndexType {
    case Btree          // Standard B-tree index
    case Hash            // Hash-based index
    case Gist            // GiST (Generalized Search Tree)
    case FullText        // Full-text search index
    case Spatial         // Spatial index
    case Unique          // Unique constraint (not really an index type)
    
    /// Get type name as string
    public func GetName(): String {
        match (self) {
            case Btree => "BTree"
            case Hash => "Hash"
            case Gist => "GiST"
            case FullText => "FullText"
            case Spatial => "Spatial"
            case Unique => "Unique"
        }
    }
}

/// Index Validation Result
/// Result of index validation
public class IndexValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}
