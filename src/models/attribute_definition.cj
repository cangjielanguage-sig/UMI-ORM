package umi.models
// PrismaAttribute model
// Represents an attribute applied to a field in Prisma schema format

class PrismaAttribute {
    var name: String                    // Name of the attribute (e.g., "id", "unique", "default")
    var arguments: [PrismaAttributeValue]?  // Arguments passed to the attribute
    var documentation: String?          // Documentation comment for the attribute

    new (name: String) {
        this.name = name
        
        // Initialize with defaults
        this.arguments = null
        this.documentation = null
    }

    // Validation method to check if attribute is valid
    func validate(): Bool {
        // name must be a valid Prisma attribute (@id, @unique, @default, @relation, etc.)
        var validAttributeNames = [
            "id", "unique", "default", "relation", "ignore", "map", 
            "updatedAt", "index", "fulltext", "cuid", "uuid", "dbgenerated"
        ]
        
        var isValidName = false
        for (validName in validAttributeNames) {
            if (this.name.toLowerCase() == validName) {
                isValidName = true
                break
            }
        }
        
        // For flexibility, we allow custom attributes as well
        // but standard attributes should be from the known list
        if (!isValidName) {
            // Allow custom attributes that start with valid characters
            if (!this.isValidIdentifier(this.name)) {
                return false
            }
        }
        
        // arguments must be valid for the specific attribute type
        if (this.arguments != null) {
            // Some attributes have specific requirements for arguments
            switch (this.name.toLowerCase()) {
                case "default":
                    // @default must have at least one argument
                    if (this.arguments!.isEmpty()) {
                        return false
                    }
                    break
                case "relation":
                    // @relation should have specific argument patterns
                    // e.g., @relation(fields: [userId], references: [id]) or @relation("customName")
                    break
                case "id":
                    // @id typically has no arguments
                    if (!this.arguments!.isEmpty()) {
                        // While @id usually has no arguments, some advanced usage might have them
                    }
                    break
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
    
    // Add an argument to the attribute
    func addArgument(argument: PrismaAttributeValue) {
        if (this.arguments == null) {
            this.arguments = []
        }
        this.arguments!.add(argument)
    }
    
    // Set multiple arguments at once
    func setArguments(args: [PrismaAttributeValue]) {
        this.arguments = args
    }
    
    // Check if this is a specific kind of attribute
    func isIdAttribute(): Bool {
        return this.name.toLowerCase() == "id"
    }
    
    func isUniqueAttribute(): Bool {
        return this.name.toLowerCase() == "unique"
    }
    
    func isDefaultAttribute(): Bool {
        return this.name.toLowerCase() == "default"
    }
    
    func isRelationAttribute(): Bool {
        return this.name.toLowerCase() == "relation"
    }
    
    func isIndexAttribute(): Bool {
        return this.name.toLowerCase() == "index"
    }
    
    // Get the attribute with proper formatting for schema
    func toSchemaString(): String {
        var result = "@" + this.name
        
        if (this.arguments != null && !this.arguments!.isEmpty()) {
            result += "("
            for (i in 0..this.arguments!.length()) {
                if (i > 0) {
                    result += ", "
                }
                result += this.arguments![i].value
            }
            result += ")"
        }
        
        return result
    }
    
    // Check if this attribute has a specific argument value
    func hasArgumentValue(value: String): Bool {
        if (this.arguments == null) {
            return false
        }
        
        for (arg in this.arguments!) {
            if (arg.value == value) {
                return true
            }
        }
        
        return false
    }
    
    // Get an argument by index
    func getArgument(index: Int): PrismaAttributeValue? {
        if (this.arguments == null || index < 0 || index >= this.arguments!.length()) {
            return null
        }
        return this.arguments![index]
    }
    
    // Get number of arguments
    func getArgumentCount(): Int {
        if (this.arguments == null) {
            return 0
        }
        return this.arguments!.length()
    }
}