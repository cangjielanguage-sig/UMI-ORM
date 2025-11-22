package umi.models

// PrismaModelDefinition model
// Represents a model/table definition in the Prisma schema

class PrismaModelDefinition {
    var name: String  // Name of the model/table
    var fields: [PrismaFieldDefinition]  // Collection of field definitions
    var annotations: [PrismaAnnotation]?  // Collection of model-level annotations
    var documentation: String?  // Documentation comment for the model

    new (name: String, fields: [PrismaFieldDefinition]) {
        this.name = name
        this.fields = fields
        
        // Initialize with defaults
        this.annotations = null
        this.documentation = null
    }

    // Validation method to check if model definition is valid
    func validate(): Bool {
        // name must be a valid Prisma identifier
        if (!this.isValidIdentifier(this.name)) {
            return false
        }
        
        // Check for duplicate field names and validate each field
        // Move fieldNames declaration closer to where it's used to satisfy G.VAR.02
        {
            var fieldNames = []  // Define variable in minimal scope
            for (field in this.fields) {
                // field names must be unique within the model
                if (fieldNames.contains(field.name)) {
                    return false  // Duplicate field name
                }
                fieldNames.add(field.name)
                
                // Validate each field
                if (!field.validate()) {
                    return false
                }
            }
        }  // End of scope for fieldNames
        
        // field names must follow Prisma naming conventions
        for (field in this.fields) {
            if (!this.isValidIdentifier(field.name)) {
                return false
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
    
    // Add a field to the model
    func addField(field: PrismaFieldDefinition) {
        this.fields.add(field)
    }
    
    // Find a field by name
    func findField(name: String): PrismaFieldDefinition? {
        for (field in this.fields) {
            if (field.name == name) {
                return field
            }
        }
        return null
    }
}