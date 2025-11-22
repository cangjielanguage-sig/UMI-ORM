package umi.models

// PrismaFieldDefinition model
// Represents a field/column definition in a Prisma model

class PrismaFieldDefinition {
    var name: String      // Name of the field/column
    var dataType: String  // Cangjie data type (String, Int64 etc.)
    var isRequired: Bool  // Whether the field is required (no ? suffix)
    var isList: Bool      // Whether the field is a list (with [] suffix)
    var isOptional: Bool  // Whether the field is optional (with ? suffix)
    var defaultValue: String?  // Default value for the field
    var attributes: [PrismaAttribute]?  // Collection of field attributes (@id, @unique, etc.)
    var documentation: String?  // Documentation comment for the field

    new (name: String, dataType: String, isRequired: Bool = true, isList: Bool = false, isOptional: Bool = false) {
        this.name = name
        this.dataType = dataType
        this.isRequired = isRequired
        this.isList = isList
        this.isOptional = isOptional
        
        // Initialize with defaults
        this.defaultValue = null
        this.attributes = null
        this.documentation = null
    }

    // Validation method to check if field definition is valid
    func validate(): Bool {
        // name must be a valid identifier
        if (!this.isValidIdentifier(this.name)) {
            return false
        }
        
        // dataType must be a supported Cangjie data type
        if (!this.isSupportedDataType(this.dataType)) {
            return false
        }
        
        // Only one of isRequired, isList, or isOptional can be true for scalar types
        var trueCount = 0
        if (this.isRequired) trueCount++
        if (this.isList) trueCount++
        if (this.isOptional) trueCount++
        
        if (trueCount > 1) {
            // For scalar types, only one can be true
            // For list types, isList should be true and isOptional may also be true
            if (this.isList) {
                // When isList is true, isRequired should be false
                if (this.isRequired) {
                    return false
                }
            } else {
                // If it's not a list, only one of isRequired or isOptional should be true
                if (trueCount > 1) {
                    return false
                }
            }
        }
        
        return true
    }
    
    // Helper method to check if a string is a valid identifier
    private func isValidIdentifier(name: String): Bool {
        if (name.isEmpty()) {
            return false
        }
        
        // Check if first character is a letter or underscore
        var firstChar = name.charAt(0)
        if (!firstChar.isAlpha() && firstChar != '_') {
            return false
        }
        
        // Check if remaining characters are alphanumeric or underscore
        for (i in 1..name.length()) {
            var char = name.charAt(i)
            if (!char.isAlphaNum() && char != '_') {
                return false
            }
        }
        
        return true
    }
    
    // Helper method to check if data type is supported
    private func isSupportedDataType(dataType: String): Bool {
        // List of commonly supported Prisma/Cangjie data types
        var supportedTypes = [
            "String", "Int", "Int32", "Int64", "BigInt", "Float", "Decimal", 
            "Boolean", "DateTime", "Json", "Bytes", "Unsupported"
        ]
        
        return supportedTypes.contains(dataType)
    }
    
    // Get the field type representation as it would appear in a Prisma schema
    func getTypeString(): String {
        var typeStr = this.dataType
        
        if (this.isList) {
            typeStr += "[]"
        }
        
        if (this.isOptional) {
            typeStr += "?"
        }
        
        return typeStr
    }
    
    // Check if this field has a specific attribute
    func hasAttribute(attrName: String): Bool {
        if (this.attributes == null) {
            return false
        }
        
        for (attr in this.attributes!) {
            if (attr.name == attrName) {
                return true
            }
        }
        
        return false
    }
    
    // Get a specific attribute by name
    func getAttribute(attrName: String): PrismaAttribute? {
        if (this.attributes == null) {
            return null
        }
        
        for (attr in this.attributes!) {
            if (attr.name == attrName) {
                return attr
            }
        }
        
        return null
    }
}