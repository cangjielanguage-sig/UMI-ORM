package umi.orm.core.schema

import umi.orm.core.DatabaseType
import umi.orm.utils.Array
import std.time.DateTime
import std.collections.Dictionary
import std.collections.Array

/// Field Entity
/// Represents a database field definition
public class Field {
    public let name: String
    public let type: FieldType
    public let nullable: Bool
    public let defaultValue: Any?
    public let unique: Bool
    public let indexed: Bool
    public let autoIncrement: Bool
    public let description: String?
    public let metadata: Dictionary<String, String>
    
    public init(
        name: String,
        type: FieldType,
        nullable: Bool = false,
        defaultValue: Any? = None,
        unique: Bool = false,
        indexed: Bool = false,
        autoIncrement: Bool = false,
        description: String? = None,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.name = name
        self.type = type
        self.nullable = nullable
        self.defaultValue = defaultValue
        self.unique = unique
        self.indexed = indexed
        self.autoIncrement = autoIncrement
        self.description = description
        self.metadata = metadata
    }
    
    /// Check if field is part of primary key
    public func isPrimaryKey(): Bool {
        // This would need the table reference
        return false
    }
    
    /// Get database-specific type
    public func getDatabaseType(databaseType: DatabaseType): String {
        // databaseType parameter is intentionally unused as it's needed for interface compatibility
        _ = databaseType
        // Map FieldType to database-specific type
        match (type) {
            case String(maxLength) => "VARCHAR(${maxLength > 0 ? maxLength : "255"})"
            case Integer => "INT"
            case Long => "BIGINT"
            case Float => "FLOAT"
            case Double => "DOUBLE"
            case Boolean => "BOOLEAN"
            case Date => "DATE"
            case DateTime => "TIMESTAMP"
            case Json => "JSON"
            case Binary => "BLOB"
            case Custom(name, _) => {
                // Handle custom types based on database
                match (databaseType) {
                    case MySQL => "JSON"
                    case PostgreSQL => "JSONB"
                    case SQLite => "TEXT"
                    case MongoDB => "Object"
                    case _ => "VARCHAR(255)"
                }
            }
        }
    }
    
    /// Get SQL constraint
    public func getSqlConstraints(databaseType: DatabaseType): String {
        var constraints = Array<String>()
        
        if (nullable) {
            constraints.append("NULL")
        }
        
        if (unique) {
            constraints.append("UNIQUE")
        }
        
        if (defaultValue != None) {
            constraints.append("DEFAULT ${getDefaultValueSql(databaseType: databaseType)}")
        }
        
        return constraints.join(" ")
    }
    
    /// Get default value as SQL
    private func getDefaultValueSql(databaseType: DatabaseType): String {
        if (defaultValue == None) {
            return "NULL"
        }
        
        match (defaultValue) {
            case String(s) => "'${s}'"
            case Integer(i) => i.toString()
            case Long(l) => l.toString()
            case Float32(f) => f.toString()
            case Float64(d) => d.toString()
            case Bool(b) => b ? "1" : "0"
            case DateTime(dt) => "'${dt.toString()}'"
            case _ => "NULL"
        }
    }
    
    /// Validate field definition
    public func Validate(): FieldValidationResult {
        var issues = Array<String>()
        
        // Basic validation
        if (name.isEmpty) {
            issues.append("Field name cannot be empty")
        }
        
        if (name.length < 1) {
            issues.append("Field name must be at least 1 character")
        }
        
        if (name.length > 64) {
            issues.append("Field name cannot exceed 64 characters")
        }
        
        // Check for invalid characters
        let invalidChars = Array<Char>("'\"`[]{}()\\|/")
        for (char in name.toCharArray()) {
            if (invalidChars.contains(char)) {
                issues.append("Field name contains invalid characters: ' \" ` [ ] { } ( ) \\ | /")
                break
            }
        }
        
        // Type-specific validation
        let typeValidation = type.Validate()
        if (!typeValidation.isValid) {
            issues.appendArray(contentsOf: typeValidation.errors)
        }
        
        // Validation for string fields
        if (type.isTextual() && defaultValue != None && !(defaultValue is String)) {
            issues.append("Default value for text field must be a string")
        }
        
        // Validation for numeric fields
        if (type.isNumeric() && defaultValue != None && !isNumericValue(value: defaultValue)) {
            issues.append("Default value for numeric field must be a number")
        }
        
        return FieldValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    /// Convert to dictionary for serialization
    public func ToDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["name"] = name
        result["type"] = type.ToDictionary()
        result["nullable"] = nullable
        result["defaultValue"] = defaultValue
        result["unique"] = unique
        result["indexed"] = indexed
        result["autoIncrement"] = autoIncrement
        if (description != None) {
            result["description"] = description
        }
        result["metadata"] = metadata
        
        return result
    }
}

/// Field Validation Result
/// Result of field validation
public class FieldValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}

/// Field Type Specific Validation
/// Validation rules for specific field types
public class FieldTypeValidationRules {
    /// Validate string field
    public static func validateStringField(field: Field, maxLength: Int64?): Array<String> {
        // maxLength parameter is intentionally unused as it's needed for interface compatibility
        _ = maxLength
        var issues = Array<String>()
        
        if (maxLength != None && maxLength <= 0) {
            issues.append("Maximum length must be positive")
        }
        
        if (field.defaultValue != None && !(field.defaultValue is String)) {
            issues.append("Default value must be a string")
        }
        
        if (field.unique && field.defaultValue != None) {
            issues.append("String fields with default values cannot be unique")
        }
        
        return issues
    }
    
    /// Validate numeric field
    public static func validateNumericField(field: Field): Array<String> {
        var issues = Array<String>()
        
        if (field.defaultValue != None && !isNumericValue(value: field.defaultValue)) {
            issues.append("Default value must be a number")
        }
        
        if (field.type == Integer) {
            if (field.defaultValue != None) {
                let value = field.defaultValue as! Int32
                if (value < Int32.minValue() || value > Int32.maxValue()) {
                    issues.append("Default integer value out of range (-2147483648 to 2147483647)")
                }
            }
        } else if (field.type == Long) {
            if (field.defaultValue != None) {
                let value = field.defaultValue as! Int64
                if (value < Int64.minValue() || value > Int64.maxValue()) {
                    issues.append("Default long integer value out of range")
                }
            }
        }
        
        return issues
    }
    
    /// Validate date field
    public static func validateDateField(field: Field): Array<String> {
        var issues = Array<String>()
        
        if (field.defaultValue != None && !(field.defaultValue is DateTime)) {
            issues.append("Default value must be a DateTime")
        }
        
        return issues
    }
    
    /// Check if value is numeric
    private static func isNumericValue(value: Any): Bool {
        return value is Int32 || value is Int64 || value is Float32 || value is Float64
    }
}

/// Default Field Configurations
/// Predefined field configurations
public class FieldDefaults {
    /// Common default field configurations
    public static func defaultIdField(): Field {
        // This function intentionally doesn't have an explicit return type annotation
        // as it's a simple factory method
        return Field(
            name: "id",
            type: FieldType.Long,
            nullable: false,
            unique: true,
            autoIncrement: true,
            description: "Primary key identifier"
        )
    }
    
    public static func defaultCreatedAtField(): Field {
        return Field(
            name: "created_at",
            type: FieldType.DateTime,
            nullable: false,
            defaultValue: DateTime.now(),
            description: "Record creation timestamp"
        )
    }
    
    public static func defaultUpdatedAtField(): Field {
        return Field(
            name: "updated_at",
            type: FieldType.DateTime,
            nullable: false,
            defaultValue: DateTime.now(),
            description: "Record update timestamp"
        )
    }
    
    public static func defaultDeletedAtField(): Field {
        return Field(
            name: "deleted_at",
            type: FieldType.DateTime,
            nullable: true,
            description: "Soft delete timestamp"
        )
    }
    
    /// String field factory
    public static func stringField(name: String, maxLength: Int64? = None, required: Bool = false, unique: Bool = false): Field {
        return Field(
            name: name,
            type: FieldType.String(maxLength: maxLength),
            nullable: !required,
            unique: unique,
            description: "${name} field"
        )
    }
    
    /// Numeric field factory
    public static func numericField(name: String, type: FieldType, required: Bool = false): Field {
        // required parameter is intentionally unused as it's needed for interface compatibility
        _ = required
        return Field(
            name: name,
            type: type,
            nullable: !required,
            description: "${name} field"
        )
    }
}
