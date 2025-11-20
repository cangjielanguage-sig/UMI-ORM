package umi.orm.core.schema

import umi.orm.core.SchemaValidationError
import umi.orm.utils.Array
import std.time
import std.collections.Dictionary
import std.collections.Array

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
        fields: Array<Field> = Array<Field>(),
        primaryKey: Array<String> = Array<String>(),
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
    
    /// Get field by name
    public func getField(name: String): Field? {
        for (field in fields) {
            if (field.name == name) {
                return field
            }
        }
        return None
    }
    
    /// Add primary key field
    public func addPrimaryKey(field: String): Unit {
        if (primaryKey.contains(field)) {
            return
        }
        
        primaryKey.append(field)
    }
    
    /// Add index to table
    public func addIndex(index: Index): Unit {
        indexes.append(index)
    }
    
    /// Add constraint to table
    public func addConstraint(constraint: Constraint): Unit {
        constraints.append(constraint)
    }
    
    /// Get primary key as array
    public func getPrimaryKeyFields(): Array<Field> {
        return primaryKey.map { pk -> getField(name: pk) }.filter { f -> f != None }.map { f -> f! }
    }
    
    /// Validate table structure
    public func Validate(): TableValidationResult {
        var issues = Array<String>()
        
        // Basic validation
        if (name.isEmpty) {
            issues.append("Table name cannot be empty")
        }
        
        if (fields.size == 0) {
            issues.append("Table must contain at least one field")
        }
        
        // Validate primary key
        if (primaryKey.size == 0) {
            issues.append("Table must have a primary key")
        }
        
        // Check primary key fields exist
        for (pk in primaryKey) {
            if (getField(name: pk) == None) {
                issues.append("Primary key field '${pk}' does not exist in table fields")
            }
        }
        
        // Validate indexes
        for (index in indexes) {
            let indexValidation = index.Validate(fields: fields)
            if (!indexValidation.isValid) {
                issues.appendArray(contentsOf: indexValidation.errors)
            }
        }
        
        // Validate constraints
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
