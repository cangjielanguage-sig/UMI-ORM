package umi.orm.core.schema

import umi.orm.core.DatabaseType
import umi.orm.utils.Array
import std.time.DateTime
import std.time.TimeOfDay
import std.collections.Dictionary
import std.collections.Array

/// Field Type Enumeration
/// Defines all supported field types in UMI-ORM
public enum FieldType {
    case String(maxLength: Int64?)                  // Variable-length text
    case Integer                                   // 32-bit integer
    case Long                                      // 64-bit integer
    case Float                                     // Single-precision float
    case Double                                    // Double-precision float
    case Boolean                                   // Boolean value
    case Date                                      // Date only (no time)
    case DateTime                                  // Date and time
    case Json                                      // JSON data
    case Binary                                    // Binary data
    case Custom(name: String, params: Array<String>)  // Custom database-specific type
    
    /// Get type name as string
    public func GetName(): String {
        match (self) {
            case String(_) => "String"
            case Integer => "Integer"
            case Long => "Long"
            case Float => "Float"
            case Double => "Double"
            case Boolean => "Boolean"
            case Date => "Date"
            case DateTime => "DateTime"
            case Json => "Json"
            case Binary => "Binary"
            case Custom(name, _) => name
        }
    }
    
    /// Check if type is numeric
    public func isNumeric(): Bool {
        match (self) {
            case Integer | Long | Float | Double => true
            case _ => false
        }
    }
    
    /// Check if type is temporal
    public func isTemporal(): Bool {
        match (self) {
            case Date | DateTime => true
            case _ => false
        }
    }
    
    /// Check if type is textual
    public func isTextual(): Bool {
        match (self) {
            case String(_) => true
            case _ => false
        }
    }
    
    /// Get default value for type
    public func GetDefaultValue(): Any? {
        match (self) {
            case Integer => 0
            case Long => 0L
            case Float => 0.0f
            case Double => 0.0
            case Boolean => false
            case Date => DateTime.now().date()
            case DateTime => DateTime.now()
            case _ => None
        }
    }
    
    /// Validate value against type constraints
    public func ValidateValue(value: Any): ValidationResult {
        match (self) {
            case String(maxLength) => {
                if (value is String) {
                    let stringValue = value as! String
                    if (maxLength != None && stringValue.size > maxLength) {
                        return ValidationResult(
                            isValid: false,
                            errorMessage: "String value exceeds maximum length of ${maxLength}"
                        )
                    }
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not a string")
                }
            }
            case Integer => {
                if (value is Int32) {
                    return ValidationResult(isValid: true)
                } else if (value is Int64) {
                    let intValue = value as! Int64
                    if (intValue > Int32.maxValue() || intValue < Int32.minValue()) {
                        return ValidationResult(
                            isValid: false,
                            errorMessage: "Integer value out of 32-bit range"
                        )
                    }
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not an integer")
                }
            }
            case Long => {
                if (value is Int64) {
                    return ValidationResult(isValid: true)
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not a long integer")
                }
            }
            case Float => {
                if (value is Float32) {
                    return ValidationResult(isValid: true)
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not a float")
                }
            }
            case Double => {
                if (value is Float64) {
                    return ValidationResult(isValid: true)
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not a double")
                }
            }
            case Boolean => {
                if (value is Bool) {
                    return ValidationResult(isValid: true)
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not a boolean")
                }
            }
            case Date => {
                if (value is DateTime) {
                    let dateValue = value as! DateTime
                    if (dateValue.time() != TimeOfDay(0, 0, 0)) {
                        return ValidationResult(
                            isValid: false,
                            errorMessage: "Date value cannot contain time information"
                        )
                    }
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not a date")
                }
            }
            case DateTime => {
                if (value is DateTime) {
                    return ValidationResult(isValid: true)
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not a datetime")
                }
            }
            case Json => {
                // JSON validation would require proper JSON library
                // For now, accept string or object
                if (value is String || value is Dictionary<String, Any>) {
                    return ValidationResult(isValid: true)
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not valid JSON data")
                }
            }
            case Binary => {
                if (value is Array<UInt8>) {
                    return ValidationResult(isValid: true)
                } else {
                    return ValidationResult(isValid: false, errorMessage: "Value is not binary data")
                }
            }
            case Custom(_, _) => {
                // Custom type validation would depend on type-specific rules
                return ValidationResult(isValid: true)
            }
        }
    }
    
    /// Get database type mapping
    public func GetDatabaseMapping(databaseType: DatabaseType): String {
        // databaseType parameter is intentionally unused as it's needed for interface compatibility
        _ = databaseType
        match (databaseType) {
            case MySQL => {
                return getMySQLType()
            }
            case PostgreSQL => {
                return getPostgreSQLType()
            }
            case SQLite => {
                return getSQLiteType()
            }
            case Oracle => {
                return getOracleType()
            }
            case MSSQL => {
                return getMSSQLType()
            }
            case MongoDB => {
                return getMongoDBType()
            }
        }
    }
    
    // Private database-specific type mappings
    private func getMySQLType(): String {
        match (self) {
            case String(maxLength) => {
                let length = maxLength ?? 255
                return "VARCHAR(${length > 0 ? length : 255})"
            }
            case Integer => "INT"
            case Long => "BIGINT"
            case Float => "FLOAT"
            case Double => "DOUBLE"
            case Boolean => "TINYINT(1)"
            case Date => "DATE"
            case DateTime => "DATETIME"
            case Json => "JSON"
            case Binary => "LONGBLOB"
            case Custom(_, _) => "VARCHAR(255)"
        }
    }
    
    private func getPostgreSQLType(): String {
        match (self) {
            case String(maxLength) => {
                let length = maxLength ?? 255
                return "VARCHAR(${length > 0 ? length : 255})"
            }
            case Integer => "INTEGER"
            case Long => "BIGINT"
            case Float => "REAL"
            case Double => "DOUBLE PRECISION"
            case Boolean => "BOOLEAN"
            case Date => "DATE"
            case DateTime => "TIMESTAMP"
            case Json => "JSONB"
            case Binary => "BYTEA"
            case Custom(_, _) => "TEXT"
        }
    }
    
    private func getSQLiteType(): String {
        match (self) {
            case String(maxLength) => {
                let length = maxLength ?? 255
                return "TEXT"
            }
            case Integer => "INTEGER"
            case Long => "BIGINT"
            case Float => "REAL"
            case Double => "REAL"
            case Boolean => "INTEGER"
            case Date => "TEXT"
            case DateTime => "TEXT"
            case Json => "TEXT"
            case Binary => "BLOB"
            case Custom(_, _) => "TEXT"
        }
    }
    
    private func getOracleType(): String {
        match (self) {
            case String(maxLength) => {
                let length = maxLength ?? 4000
                return "VARCHAR2(${length > 0 ? length : 4000})"
            }
            case Integer => "NUMBER(10)"
            case Long => "NUMBER(20)"
            case Float => "BINARY_FLOAT"
            case Double => "BINARY_DOUBLE"
            case Boolean => "NUMBER(1)"
            case Date => "DATE"
            case DateTime => "TIMESTAMP"
            case Json => "CLOB"
            case Binary => "BLOB"
            case Custom(_, _) => "VARCHAR2(4000)"
        }
    }
    
    private func getMSSQLType(): String {
        match (self) {
            case String(maxLength) => {
                let length = maxLength ?? 8000
                return "NVARCHAR(MAX)"
            }
            case Integer => "INT"
            case Long => "BIGINT"
            case Float => "REAL"
            case Double => "FLOAT"
            case Boolean => "BIT"
            case Date => "DATE"
            case DateTime => "DATETIME"
            case Json => "NVARCHAR(MAX)"
            case Binary => "VARBINARY(MAX)"
            case Custom(_, _) => "NVARCHAR(4000)"
        }
    }
    
    private func getMongoDBType(): String {
        match (self) {
            case String(maxLength) => "String"
            case Integer => "NumberInt"
            case Long => "NumberLong"
            case Float => "NumberDouble"
            case Double => "NumberDecimal"
            case Boolean => "Boolean"
            case Date => "Date"
            case DateTime => "Date"
            case Json => "Object"
            case Binary => "BinData"
            case Custom(_, _) => "Mixed"
        }
    }
}

/// Validation Result
/// Result of type validation
public class ValidationResult {
    public let isValid: Bool
    public let errorMessage: String?
    
    public init(isValid: Bool, errorMessage: String? = None) {
        self.isValid = isValid
        self.errorMessage = errorMessage
    }
}
