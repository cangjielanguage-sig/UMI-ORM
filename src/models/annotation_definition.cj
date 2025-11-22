package umi.models
// PrismaAnnotation model
// Represents an annotation applied to a model in Prisma schema format

class PrismaAnnotation {
    var type: String                    // Type of annotation (e.g., "map", "index", "unique")
    var parameters: [PrismaAttributeValue]?  // Parameters for the annotation
    var documentation: String?          // Documentation comment for the annotation

    new (type: String) {
        this.type = type
        
        // Initialize with defaults
        this.parameters = null
        this.documentation = null
    }

    // Validation method to check if annotation is valid
    func validate(): Bool {
        // type must be a valid Prisma annotation type
        if (!this.isValidAnnotationType()) {
            return false
        }
        
        // parameters must be valid for the specific annotation type
        if (this.parameters != null) {
            // Some annotations have specific requirements for parameters
            if (!this.validateParametersForType()) {
                return false
            }
        }
        
        return true
    }
    
    // Check if annotation type is valid
    private func isValidAnnotationType(): Bool {
        var validAnnotationTypes = [
            "index", "unique", "map", "ignore"
        ]
        
        var isValidType = false
        for (validType in validAnnotationTypes) {
            if (this.type.toLowerCase() == validType) {
                isValidType = true
                break
            }
        }
        
        // For flexibility, we allow custom annotations as well
        if (!isValidType) {
            // Allow custom annotations that start with valid characters
            if (!this.isValidIdentifier(this.type)) {
                return false
            }
        }
        
        return true
    }
    
    // Validate parameters based on annotation type
    private func validateParametersForType(): Bool {
        switch (this.type.toLowerCase()) {
            case "index":
                // @@index should have field parameters
                // e.g., @@index([columnA, columnB], name: "idx_name")
                break
            case "unique":
                // @@unique should have field parameters
                // e.g., @@unique([columnA, columnB], name: "unique_constraint")
                break
            case "map":
                // @@map should have a name parameter
                break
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
    
    // Add a parameter to the annotation
    func addParameter(parameter: PrismaAttributeValue) {
        if (this.parameters == null) {
            this.parameters = []
        }
        this.parameters!.add(parameter)
    }
    
    // Set multiple parameters at once
    func setParameters(params: [PrismaAttributeValue]) {
        this.parameters = params
    }
    
    // Check if this is a specific kind of annotation
    func isIndexAnnotation(): Bool {
        return this.type.toLowerCase() == "index"
    }
    
    func isUniqueAnnotation(): Bool {
        return this.type.toLowerCase() == "unique"
    }
    
    func isMapAnnotation(): Bool {
        return this.type.toLowerCase() == "map"
    }
    
    func isIgnoreAnnotation(): Bool {
        return this.type.toLowerCase() == "ignore"
    }
    
    // Get the annotation with proper formatting for schema
    func toSchemaString(): String {
        var result = "@@" + this.type
        
        if (this.parameters != null && !this.parameters!.isEmpty()) {
            result += "("
            for (i in 0..this.parameters!.length()) {
                if (i > 0) {
                    result += ", "
                }
                result += this.parameters![i].value
            }
            result += ")"
        }
        
        return result
    }
    
    // Check if this annotation has a specific parameter value
    func hasParameterValue(value: String): Bool {
        if (this.parameters == null) {
            return false
        }
        
        for (param in this.parameters!) {
            if (param.value == value) {
                return true
            }
        }
        
        return false
    }
    
    // Get a parameter by index
    func getParameter(index: Int): PrismaAttributeValue? {
        if (this.parameters == null || index < 0 || index >= this.parameters!.length()) {
            return null
        }
        return this.parameters![index]
    }
    
    // Get number of parameters
    func getParameterCount(): Int {
        if (this.parameters == null) {
            return 0
        }
        return this.parameters!.length()
    }
    
    // Set documentation for the annotation
    func setDocumentation(doc: String) {
        this.documentation = doc
    }
    
    // Get documentation for the annotation
    func getDocumentation(): String? {
        return this.documentation
    }
}