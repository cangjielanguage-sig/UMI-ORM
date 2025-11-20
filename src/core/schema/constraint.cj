package umi.orm.core.schema

import umi.orm.core.DatabaseType
import umi.orm.utils.Array
import std.time
import std.collections.Dictionary
import std.collections.Array

/// Constraint Entity
/// Represents a database constraint definition
public class Constraint {
    public let name: String
    public let type: ConstraintType
    public let expression: String
    public let fields: Array<String>
    public let metadata: Dictionary<String, String>
    
    public init(
        name: String,
        type: ConstraintType,
        expression: String,
        fields: Array<String>,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.name = name
        self.type = type
        self.expression = expression
        self.fields = fields
        self.metadata = metadata
    }
    
    /// Get constraint SQL for different databases
    public func getSql(databaseType: DatabaseType): String {
        let constraintType = type.getName()
        let escapedFields = fields.map { field -> "\"${field}\"" }.join(", ")
        
        switch (databaseType) {
            case MySQL | PostgreSQL | SQLite | Oracle | MSSQL => {
                return "CONSTRAINT `${name}` ${constraintType} (${escapedFields}) ${expression}"
            }
            case MongoDB => {
                // MongoDB constraints are different
                return "{ \"${name}\": { \"${expression}\", \"fields\": [${escapedFields}] } }"
            }
        }
    }
    
    /// Get drop SQL for different databases
    public func getDropSql(databaseType: DatabaseType, tableName: String): String {
        // tableName parameter is intentionally unused as it's needed for interface compatibility
        _ = tableName
        switch (databaseType) {
            case MySQL | PostgreSQL | SQLite | Oracle | MSSQL => {
                return "DROP TABLE `${tableName}` DROP CONSTRAINT `${name}`"
            }
            case MongoDB => {
                return "db.${tableName}.dropIndex('${name}')"
            }
        }
    }
    
    /// Convert to dictionary for serialization
    public func ToDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["name"] = name
        result["type"] = type.ToDictionary()
        result["expression"] = expression
        result["fields"] = fields
        if (metadata.size > 0) {
            result["metadata"] = metadata
        }
        
        return result
    }
    
    /// Validate constraint definition
    public func validate(fields: Array<Field>): ConstraintValidationResult {
        var issues = Array<String>()
        
        // Basic validation
        if (name.isEmpty) {
            issues.append("Constraint name cannot be empty")
        }
        
        if (expression.isEmpty) {
            issues.append("Constraint expression cannot be empty")
        }
        
        // Validate fields exist
        for (field in fields) {
            // This would need table reference
            // For now, assume all fields exist
        }
        
        // Type-specific validation
        let typeValidation = validateConstraintType(type: type)
        if (!typeValidation.isValid) {
            issues.appendArray(contentsOf: typeValidation.errors)
        }
        
        return ConstraintValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    private func validateConstraintType(type: ConstraintType): ConstraintTypeValidationResult {
        match (type) {
            case Check => ConstraintTypeValidationResult(isValid: true, errors: Array<String>())
            case Unique => ConstraintTypeValidationResult(isValid: true, errors: Array<String>())
            case NotNull => {
                if (fields.size != 1) {
                    return ConstraintTypeValidationResult(
                        isValid: false,
                        errors: ["NOT NULL constraint can only specify one field"]
                    )
                } else {
                    return ConstraintTypeValidationResult(isValid: true, errors: Array<String>())
                }
            }
            case PrimaryKey => {
                if (fields.size == 0) {
                    return ConstraintTypeValidationResult(
                        isValid: false,
                        errors: ["Primary key constraint must specify at least one field"]
                    )
                } else {
                    return ConstraintTypeValidationResult(isValid: true, errors: Array<String>())
                }
            }
            case ForeignKey => {
                if (fields.size != 1) {
                    return ConstraintTypeValidationResult(
                        isValid: false,
                        errors: ["Foreign key constraint must specify one field"]
                    )
                } else {
                    return ConstraintTypeValidationResult(isValid: true, errors: Array<String>())
                }
            }
            case Custom => ConstraintTypeValidationResult(isValid: true, errors: Array<String>())
        }
    }
}

/// Constraint Type Enumeration
/// Defines different types of database constraints
public enum ConstraintType {
    case Check           // CHECK constraint
    case Unique          // UNIQUE constraint
    case NotNull         // NOT NULL constraint
    case PrimaryKey     // PRIMARY KEY constraint
    case ForeignKey      // FOREIGN KEY constraint
    case Custom          // Custom constraint (database-specific)
    
    /// Get type name as string
    public func GetName(): String {
        match (self) {
            case Check => "CHECK"
            case Unique => "UNIQUE"
            case NotNull => "NOT NULL"
            case PrimaryKey => "PRIMARY KEY"
            case ForeignKey => "FOREIGN KEY"
            case Custom => "CUSTOM"
        }
    }
}

/// Constraint Type Validation Result
/// Result of constraint type validation
public class ConstraintTypeValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}

/// Constraint Validation Result
/// Result of constraint validation
public class ConstraintValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}
