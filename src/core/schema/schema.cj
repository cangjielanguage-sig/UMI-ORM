package umi.orm.core.schema

import umi.orm.core.SchemaValidationError
import umi.orm.utils.Array
import std.time.DateTime
import std.collections.Dictionary
import std.collections.Array
import std.convert

/// Schema Definition and Management
/// Core schema entities for UMI-ORM schema definition and code generation

// MARK: - Schema Entity

/// Schema Entity
/// Represents a database schema definition
public class Schema {
    public let name: String
    public let version: String
    public let description: String?
    public let tables: Array<Table>
    public let enums: Array<Enum>
    public let relationships: Array<Relationship>
    public let metadata: Dictionary<String, String>
    public let createdAt: DateTime
    public let updatedAt: DateTime
    
    public init(
        name: String,
        version: String,
        description: String? = None,
        tables: Array<Table> = Array<Table>(),
        enums: Array<Enum> = Array<Enum>(),
        relationships: Array<Relationship> = Array<Relationship>(),
        metadata: Dictionary<String, String> = Dictionary<String, String>(),
        createdAt: DateTime = DateTime.now(),
        updatedAt: DateTime = DateTime.now()
    ) {
        self.name = name
        self.version = version
        self.description = description
        self.tables = tables
        self.enums = enums
        self.relationships = relationships
        self.metadata = metadata
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    /// Add table to schema
    public func addTable(table: Table): Unit {
        let existingTable = findTable(name: table.name)
        if (existingTable != None) {
            throw SchemaValidationError(
                schemaName: name,
                validationIssues: ["Table '${table.name}' already exists in schema"]
            )
        }
        
        tables.append(table)
        updatedAt = DateTime.now()
    }
    
    /// Add enum to schema
    public func addEnum(enum: Enum): Unit {
        // enum parameter is intentionally unused as it's needed for interface compatibility
        _ = enum
        let existingEnum = findEnum(name: enum.name)
        if (existingEnum != None) {
            throw SchemaValidationError(
                schemaName: name,
                validationIssues: ["Enum '${enum.name}' already exists in schema"]
            )
        }
        
        enums.append(enum)
        updatedAt = DateTime.now()
    }
    
    /// Add relationship to schema
    public func addRelationship(relationship: Relationship): Unit {
        let existingRelationship = findRelationship(name: relationship.name)
        if (existingRelationship != None) {
            throw SchemaValidationError(
                schemaName: name,
                validationIssues: ["Relationship '${relationship.name}' already exists in schema"]
            )
        }
        
        relationships.append(relationship)
        updatedAt = DateTime.now()
    }
    
    /// Get table by name
    public func getTable(name: String): Table? {
        return findTable(name: name)
    }
    
    /// Get enum by name
    public func getEnum(name: String): Enum? {
        return findEnum(name: name)
    }
    
    /// Get relationship by name
    public func getRelationship(name: String): Relationship? {
        return findRelationship(name: name)
    }
    
    /// Validate schema structure
    public func Validate(): SchemaValidationResult {
        var issues = Array<String>()
        
        // Check basic requirements
        if (name.isEmpty) {
            issues.append("Schema name cannot be empty")
        }
        
        if (version.isEmpty) {
            issues.append("Schema version cannot be empty")
        }
        
        if (tables.size == 0) {
            issues.append("Schema must contain at least one table")
        }
        
        // Validate each table
        for (table in tables) {
            let tableValidation = table.Validate()
            if (!tableValidation.isValid) {
                issues.appendArray(contentsOf: tableValidation.errors)
            }
        }
        
        // Validate enums
        for (enum in enums) {
            let enumValidation = enum.Validate()
            if (!enumValidation.isValid) {
                issues.appendArray(contentsOf: enumValidation.errors)
            }
        }
        
        // Validate relationships
        for (relationship in relationships) {
            let relValidation = relationship.Validate()
            if (!relValidation.isValid) {
                issues.appendArray(contentsOf: relValidation.errors)
            }
        }
        
        return SchemaValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    // Private helper methods
    private func findTable(name: String): Table? {
        for (table in tables) {
            if (table.name == name) {
                return table
            }
        }
        return None
    }
    
    private func findEnum(name: String): Enum? {
        for (enum in enums) {
            if (enum.name == name) {
                return enum
            }
        }
        return None
    }
    
    private func findRelationship(name: String): Relationship? {
        for (relationship in relationships) {
            if (relationship.name == name) {
                return relationship
            }
        }
        return None
    }
}

/// Schema Validation Result
/// Result of schema validation
public class SchemaValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}

// MARK: - Table Entity

/// Table Entity
/// Represents a database table definition
public class Table {
    public let name: String
    public let dbName: String?
    public let description: String?
    public let fields: Array<Field>
    public let primaryKey: Array<String>
    public let indexes: Array<Index>
    public let constraints: Array<Constraint>
    public let options: TableOptions
    public let metadata: Dictionary<String, String>
    
    public init(
        name: String,
        dbName: String? = None,
        description: String? = None,
        fields: Array<Field>,
        primaryKey: Array<String>,
        indexes: Array<Index> = Array<Index>(),
        constraints: Array<Constraint> = Array<Constraint>(),
        options: TableOptions = TableOptions(),
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.name = name
        self.dbName = dbName
        self.description = description
        self.fields = fields
        self.primaryKey = primaryKey
        self.indexes = indexes
        self.constraints = constraints
        self.options = options
        self.metadata = metadata
    }
    
    /// Get field by name
    public func getField(name: String): Field? {
        for (field in fields) {
            if (field.name == name) {
                return field
            }
        }
        return None
    }
    
    /// Get primary key fields
    public func getPrimaryKeyFields(): Array<Field> {
        return primaryKey.map { pk -> getField(name: pk) }.filter { f -> f != None }.map { f -> f! }
    }
    
    /// Add field to table
    public func addField(field: Field): Unit {
        let existingField = getField(name: field.name)
        if (existingField != None) {
            throw SchemaValidationError(
                schemaName: name,
                validationIssues: ["Field '${field.name}' already exists in table '${name}'"]
            )
        }
        
        fields.append(field)
    }
    
    /// Validate table structure
    public func Validate(): TableValidationResult {
        var issues = Array<String>()
        
        // Check basic requirements
        if (name.isEmpty) {
            issues.append("Table name cannot be empty")
        }
        
        if (fields.size == 0) {
            issues.append("Table must contain at least one field")
        }
        
        if (primaryKey.size == 0) {
            issues.append("Table must have a primary key")
        }
        
        // Validate each field
        for (field in fields) {
            let fieldValidation = field.Validate()
            if (!fieldValidation.isValid) {
                issues.appendArray(contentsOf: fieldValidation.errors)
            }
        }
        
        // Check primary key fields exist
        for (pk in primaryKey) {
            if (getField(name: pk) == None) {
                issues.append("Primary key field '${pk}' does not exist in table")
            }
        }
        
        // Check index validity
        for (index in indexes) {
            let indexValidation = index.Validate(fields: fields)
            if (!indexValidation.isValid) {
                issues.appendArray(contentsOf: indexValidation.errors)
            }
        }
        
        // Check constraint validity
        for (constraint in constraints) {
            let constraintValidation = constraint.Validate(fields: fields)
            if (!constraintValidation.isValid) {
                issues.appendArray(contentsOf: constraintValidation.errors)
            }
        }
        
        return TableValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    /// Convert to dictionary for serialization
    public func ToDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["name"] = name
        if (dbName != None) {
            result["dbName"] = dbName
        }
        if (description != None) {
            result["description"] = description
        }
        result["fields"] = fields.map { f -> f.ToDictionary() }
        result["primaryKey"] = primaryKey
        result["indexes"] = indexes.map { i -> i.ToDictionary() }
        result["constraints"] = constraints.map { c -> c.ToDictionary() }
        result["options"] = options.ToDictionary()
        result["metadata"] = metadata
        
        return result
    }
}

/// Table Validation Result
/// Result of table validation
public class TableValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}
