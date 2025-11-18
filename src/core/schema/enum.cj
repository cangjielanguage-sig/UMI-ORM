package umi.orm.core.schema

import umi.orm.core.*
import umi.orm.utils.*
import std.time.*
import std.collections.*

/// Enum Entity
/// Represents a database enum definition
public class Enum {
    public let name: String
    public let values: Array<EnumValue>
    public let metadata: Dictionary<String, String>
    
    public init(
        name: String,
        values: Array<EnumValue>,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.name = name
        self.values = values
        self.metadata = metadata
    }
    
    /// Add value to enum
    public func addValue(value: EnumValue): Unit {
        let existingValue = getValue(value: value.value)
        if (existingValue != None) {
            throw SchemaValidationError(
                schemaName: name,
                validationIssues: ["Value '${value.value}' already exists in enum '${name}'"]
            )
        }
        
        values.append(value)
    }
    
    /// Get value by value
    public func getValue(value: String): EnumValue? {
        for (enumValue in values) {
            if (enumValue.value == value) {
                return enumValue
            }
        }
        return None
    }
    
    /// Validate enum definition
    public func validate(): EnumValidationResult {
        var issues = Array<String>()
        
        // Basic validation
        if (name.isEmpty) {
            issues.append("Enum name cannot be empty")
        }
        
        if (values.size == 0) {
            issues.append("Enum must contain at least one value")
        }
        
        // Validate each value
        for (value in values) {
            let valueValidation = value.validate()
            if (!valueValidation.isValid) {
                issues.appendArray(contentsOf: valueValidation.errors)
            }
        }
        
        return EnumValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    /// Convert to dictionary for serialization
    public func toDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["name"] = name
        result["values"] = values.map { v -> v.toDictionary() }
        if (metadata.size > 0) {
            result["metadata"] = metadata
        }
        
        return result
    }
}

/// Enum Value
/// Represents a single value in an enum
public class EnumValue {
    public let value: String
    public let label: String?
    public let description: String?
    public let metadata: Dictionary<String, String>
    
    public init(
        value: String,
        label: String? = None,
        description: String? = None,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.value = value
        self.label = label
        self.description = description
        self.metadata = metadata
    }
    
    /// Validate enum value
    public func validate(): EnumValueValidationResult {
        var issues = Array<String>()
        
        // Basic validation
        if (value.isEmpty) {
            issues.append("Enum value cannot be empty")
        }
        
        // Check for invalid characters
        let invalidChars = Array<Char>("'\"`[]{}()\\|/")
        for (char in value.toCharArray()) {
            if (invalidChars.contains(char)) {
                issues.append("Enum value contains invalid characters")
            }
        }
        
        return EnumValueValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    /// Convert to dictionary for serialization
    public func toDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["value"] = value
        if (label != None) {
            result["label"] = label
        }
        if (description != None) {
            result["description"] = description
        }
        if (metadata.size > 0) {
            result["metadata"] = metadata
        }
        
        return result
    }
}

/// Enum Validation Result
/// Result of enum validation
public class EnumValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}

/// Enum Validation Result
/// Result of enum value validation
public class EnumValueValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}

/// Enum Validation Result
/// Result of enum validation
public class EnumValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}
