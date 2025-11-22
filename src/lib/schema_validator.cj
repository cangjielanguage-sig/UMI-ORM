// Schema Validator Utility
// Implements Prisma-compatible schema validation logic

package umi.lib

// Schema Validator
// Validates Prisma-compatible schema definitions for correctness and compatibility

class SchemaValidator {
    
    // Validate a complete Prisma-compatible schema definition
    func validateSchema(schemaDef: PrismaCompatibleSchemaDefinition): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        // Validate schema definition properties
        if (schemaDef.fileName.isEmpty()) {
            errors.add("Schema file name cannot be empty")
        }
        
        if (!schemaDef.fileName.endsWith(".prisma") && !schemaDef.fileName.endsWith(".umi")) {
            warnings.add("Schema file should typically have .prisma or .umi extension")
        }
        
        if (schemaDef.content.isEmpty()) {
            errors.add("Schema content cannot be empty")
        }
        
        // Validate datasource
        var dsResult = this.validateDatasource(schemaDef.datasource)
        errors.addAll(dsResult.errors)
        warnings.addAll(dsResult.warnings)
        
        // Validate all models
        for (model in schemaDef.models) {
            var modelResult = this.validateModel(model)
            errors.addAll(modelResult.errors)
            warnings.addAll(modelResult.warnings)
        }
        
        // Validate generators if present
        if (schemaDef.generators != null) {
            for (generator in schemaDef.generators!) {
                var genResult = this.validateGenerator(generator)
                errors.addAll(genResult.errors)
                warnings.addAll(genResult.warnings)
            }
        }

        // Validate Prisma-specific format requirements
        var prismaResult = this.validatePrismaSpecificRequirements(schemaDef)
        errors.addAll(prismaResult.errors)
        warnings.addAll(prismaResult.warnings)

        return new ValidationResult(errors, warnings)
    }

    // Validate Prisma-specific format requirements
    private func validatePrismaSpecificRequirements(schemaDef: PrismaCompatibleSchemaDefinition): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []

        // Check for Prisma-specific syntax and conventions
        var content = schemaDef.content

        // Check for proper block syntax
        var hasValidModels = this.hasValidModelSyntax(content)
        if (!hasValidModels) {
            warnings.add("Schema may have model syntax issues")
        }

        // Check for standard datasource name (convention is "db")
        if (schemaDef.datasource.name != "db") {
            warnings.add("Datasource name is not 'db' (standard Prisma convention is to use 'db')")
        }

        // Check if provider is one of the standard Prisma providers
        var standardProviders = ["postgresql", "mysql", "sqlite", "sqlserver", "mongodb", "cockroachdb"]
        var isStandardProvider = standardProviders.contains(schemaDef.datasource.provider.toLowerCase())
        if (!isStandardProvider) {
            warnings.add("Datasource provider '" + schemaDef.datasource.provider + "' is not a standard Prisma provider")
        }

        // Check for proper attribute syntax in models
        for (model in schemaDef.models) {
            for (field in model.fields) {
                if (field.attributes != null) {
                    for (attr in field.attributes!) {
                        // Validate standard Prisma attributes
                        if (this.isStandardPrismaAttribute(attr.name) && !this.isValidPrismaAttributeValue(attr)) {
                            warnings.add("Attribute '" + attr.name + "' on field '" + field.name + "' may have invalid value format")
                        }
                    }
                }
            }

            // Validate model-level annotations
            if (model.annotations != null) {
                for (annotation in model.annotations!) {
                    if (this.isStandardPrismaAnnotation(annotation.type) && !this.isValidPrismaAnnotationValue(annotation)) {
                        warnings.add("Annotation '" + annotation.type + "' on model '" + model.name + "' may have invalid parameter format")
                    }
                }
            }
        }

        return new ValidationResult(errors, warnings)
    }

    // Check if the content has valid model syntax
    private func hasValidModelSyntax(content: String): Bool {
        // Very basic check: look for model blocks with proper syntax
        var hasModelStart = content.toLowerCase().contains("model ")
        var hasOpeningBraces = content.contains("{")
        var hasClosingBraces = content.contains("}")

        // More sophisticated check would involve parsing, but this is a basic validation
        return hasModelStart && hasOpeningBraces && hasClosingBraces
    }

    // Check if attribute name is a standard Prisma attribute
    private func isStandardPrismaAttribute(attrName: String): Bool {
        var standardAttrs = ["id", "unique", "default", "relation", "ignore", "map",
                            "updatedAt", "index", "fulltext", "cuid", "uuid", "dbgenerated"]

        return standardAttrs.contains(attrName.toLowerCase())
    }

    // Check if annotation type is a standard Prisma annotation
    private func isStandardPrismaAnnotation(annotationType: String): Bool {
        var standardAnnots = ["index", "unique", "map", "ignore"]

        return standardAnnots.contains(annotationType.toLowerCase())
    }

    // Validate if an attribute has valid Prisma values
    private func isValidPrismaAttributeValue(attr: PrismaAttribute): Bool {
        if (attr.arguments == null || attr.arguments!.isEmpty()) {
            // Some attributes like @id don't need arguments
            if (attr.name.toLowerCase() == "id" || attr.name.toLowerCase() == "ignore" ||
                attr.name.toLowerCase() == "updatedAt") {
                return true
            }
            // Others like @default, @relation do need arguments
            if (attr.name.toLowerCase() == "default" || attr.name.toLowerCase() == "relation") {
                return false  // Should have arguments
            }
            return true  // For custom attributes or those that may not require args
        }

        // Validate argument format for known attributes
        switch (attr.name.toLowerCase()) {
            case "default":
                // Should have valid default value format
                return true
            case "relation":
                // Should have valid relation format
                return true
            default:
                // For other attributes, basic validation
                return true
        }
    }

    // Validate if an annotation has valid Prisma values
    private func isValidPrismaAnnotationValue(annotation: PrismaAnnotation): Bool {
        if (annotation.parameters == null || annotation.parameters!.isEmpty()) {
            // Some annotations like @@ignore don't need parameters
            if (annotation.type.toLowerCase() == "ignore") {
                return true
            }
            // Others like @@index, @@unique typically have parameters
            if (annotation.type.toLowerCase() == "index" || annotation.type.toLowerCase() == "unique") {
                return false  // Should have parameters
            }
            return true
        }

        // For now, accept all parameters as valid (more detailed validation would be complex)
        return true
    }
    
    // Validate a datasource definition
    func validateDatasource(datasource: PrismaDatasourceDefinition): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        if (datasource.name.isEmpty()) {
            errors.add("Datasource name cannot be empty")
        }
        
        if (!this.isValidIdentifier(datasource.name)) {
            errors.add("Datasource name '" + datasource.name + "' is not a valid identifier")
        }
        
        if (datasource.provider.isEmpty()) {
            errors.add("Datasource provider cannot be empty")
        } else {
            var validProviders = ["postgresql", "mysql", "sqlite", "sqlserver", "mongodb", "cockroachdb"]
            if (!validProviders.contains(datasource.provider.toLowerCase())) {
                errors.add("Datasource provider '" + datasource.provider + "' is not supported")
            }
        }
        
        if (datasource.url.isEmpty()) {
            errors.add("Datasource URL cannot be empty")
        } else if (!this.isValidDatabaseUrl(datasource.url)) {
            errors.add("Datasource URL '" + datasource.url + "' is not in a valid format")
        }
        
        return new ValidationResult(errors, warnings)
    }
    
    // Validate a model definition
    func validateModel(model: PrismaModelDefinition): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        if (model.name.isEmpty()) {
            errors.add("Model name cannot be empty")
        }
        
        if (!this.isValidIdentifier(model.name)) {
            errors.add("Model name '" + model.name + "' is not a valid identifier")
        }
        
        // Check for duplicate field names within the model
        var fieldNames: [String] = []
        for (field in model.fields) {
            if (fieldNames.contains(field.name)) {
                errors.add("Duplicate field name '" + field.name + "' in model '" + model.name + "'")
            } else {
                fieldNames.add(field.name)
            }
            
            var fieldResult = this.validateField(field, model.name)
            errors.addAll(fieldResult.errors)
            warnings.addAll(fieldResult.warnings)
        }
        
        // Validate model-level annotations
        if (model.annotations != null) {
            for (annotation in model.annotations!) {
                var annotationResult = this.validateAnnotation(annotation, model.name)
                errors.addAll(annotationResult.errors)
                warnings.addAll(annotationResult.warnings)
            }
        }
        
        return new ValidationResult(errors, warnings)
    }
    
    // Validate a field definition
    func validateField(field: PrismaFieldDefinition, modelName: String): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        if (field.name.isEmpty()) {
            errors.add("Field name cannot be empty in model '" + modelName + "'")
        }
        
        if (!this.isValidIdentifier(field.name)) {
            errors.add("Field name '" + field.name + "' in model '" + modelName + "' is not a valid identifier")
        }
        
        if (field.dataType.isEmpty()) {
            errors.add("Field '" + field.name + "' in model '" + modelName + "' has an empty data type")
        } else {
            var validTypes = [
                "String", "Int", "Int32", "Int64", "BigInt", "Float", "Decimal", 
                "Boolean", "DateTime", "Json", "Bytes", "Unsupported"
            ]
            
            // Check if it's a valid scalar type or a reference to another model
            var baseType = field.dataType
            var isList = false
            var isOptional = false
            
            // Check for list notation []
            if (field.dataType.endsWith("[]")) {
                baseType = field.dataType.substring(0, field.dataType.length() - 2)
                isList = true
            }
            
            // Check for optional notation ?
            if (baseType.endsWith("?")) {
                baseType = baseType.substring(0, baseType.length() - 1)
                isOptional = true
            }
            
            // Validate base type
            if (!validTypes.contains(baseType) && !this.isValidModelReference(baseType)) {
                errors.add("Field '" + field.name + "' in model '" + modelName + "' has invalid data type '" + field.dataType + "'")
            }
            
            // Validate that only one of required/list/optional is set properly
            var modifiersCount = 0
            if (field.isRequired) modifiersCount++
            if (field.isList) modifiersCount++
            if (field.isOptional) modifiersCount++
            
            // In most cases, we need to check this alignment with the type string
            // If type string has [], field.isList should be true
            // If type string has ?, field.isOptional should be true, etc.
            if (isList != field.isList) {
                warnings.add("Field '" + field.name + "' in model '" + modelName + "' has inconsistent list notation")
            }
            
            if (isOptional != field.isOptional) {
                warnings.add("Field '" + field.name + "' in model '" + modelName + "' has inconsistent optional notation")
            }
        }
        
        // Validate attributes
        if (field.attributes != null) {
            for (attr in field.attributes!) {
                var attrResult = this.validateAttribute(attr, field.name, modelName)
                errors.addAll(attrResult.errors)
                warnings.addAll(attrResult.warnings)
            }
        }
        
        return new ValidationResult(errors, warnings)
    }
    
    // Validate an attribute
    func validateAttribute(attr: PrismaAttribute, fieldName: String, modelName: String): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        if (attr.name.isEmpty()) {
            errors.add("Empty attribute name for field '" + fieldName + "' in model '" + modelName + "'")
        }
        
        // Validate known attribute types and their arguments
        switch (attr.name.toLowerCase()) {
            case "id":
                // @id should not have arguments
                if (attr.arguments != null && !attr.arguments!.isEmpty()) {
                    warnings.add("@id attribute for field '" + fieldName + "' in model '" + modelName + "' should not have arguments")
                }
                break
            case "unique":
                // @unique can have arguments like @unique(map: "custom_name")
                // For now, just accept any arguments
                break
            case "default":
                // @default should have arguments
                if (attr.arguments == null || attr.arguments!.isEmpty()) {
                    errors.add("@default attribute for field '" + fieldName + "' in model '" + modelName + "' must have arguments")
                }
                break
            case "relation":
                // @relation should have arguments
                if (attr.arguments == null || attr.arguments!.isEmpty()) {
                    errors.add("@relation attribute for field '" + fieldName + "' in model '" + modelName + "' must have arguments")
                }
                break
            case "updatedat":
                // @updatedAt should not have arguments
                if (attr.arguments != null && !attr.arguments!.isEmpty()) {
                    warnings.add("@updatedAt attribute for field '" + fieldName + "' in model '" + modelName + "' should not have arguments")
                }
                break
            default:
                // For unknown attributes, just validate that the name is valid
                if (!this.isValidAttributeName(attr.name)) {
                    warnings.add("Attribute '" + attr.name + "' for field '" + fieldName + "' in model '" + modelName + "' might not be a standard Prisma attribute")
                }
        }
        
        return new ValidationResult(errors, warnings)
    }
    
    // Validate an annotation
    func validateAnnotation(annotation: PrismaAnnotation, modelName: String): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []

        if (annotation.type.isEmpty()) {
            errors.add("Empty annotation type for model '" + modelName + "'")
        }

        // Validate known annotation types
        this.validateAnnotationType(annotation, modelName, warnings)

        // @@index and @@unique should have parameters
        this.validateAnnotationParameters(annotation, modelName, warnings)

        // Validate parameters if they exist
        this.validateAnnotationParameterValues(annotation, modelName, warnings)

        // Special validation for specific annotations
        this.validateSpecificAnnotationRules(annotation, modelName, warnings)

        return new ValidationResult(errors, warnings)
    }
    
    // Validate annotation type
    private func validateAnnotationType(annotation: PrismaAnnotation, modelName: String, warnings: [String]) {
        switch (annotation.type.toLowerCase()) {
            case "index":
            case "unique":
            case "map":
            case "ignore":
                // These are valid annotation types
                break
            default:
                // For unknown annotations, just validate that the name is valid
                if (!this.isValidAttributeName(annotation.type)) {
                    warnings.add("Annotation type '" + annotation.type + "' for model '" + modelName + "' might not be a standard Prisma annotation")
                }
        }
    }
    
    // Validate annotation parameters
    private func validateAnnotationParameters(annotation: PrismaAnnotation, modelName: String, warnings: [String]) {
        if ((annotation.type.toLowerCase() == "index" || annotation.type.toLowerCase() == "unique")
            && (annotation.parameters == null || annotation.parameters!.isEmpty())) {
            warnings.add("@@" + annotation.type + " annotation for model '" + modelName + "' should have parameters")
        }
    }
    
    // Validate annotation parameter values
    private func validateAnnotationParameterValues(annotation: PrismaAnnotation, modelName: String, warnings: [String]) {
        if (annotation.parameters != null) {
            for (param in annotation.parameters!) {
                // Basic validation for parameter format
                if (param.value.isEmpty()) {
                    warnings.add("@@" + annotation.type + " annotation for model '" + modelName + "' has an empty parameter")
                }

                // Check for proper syntax in parameter values
                if (param.value.contains("  ")) { // Double spaces might indicate formatting issues
                    warnings.add("@@" + annotation.type + " annotation for model '" + modelName + "' has extra spacing in parameter: " + param.value)
                }
            }
        }
    }
    
    // Validate specific annotation rules
    private func validateSpecificAnnotationRules(annotation: PrismaAnnotation, modelName: String, warnings: [String]) {
        if (annotation.type.toLowerCase() == "map" && annotation.parameters != null) {
            // @map should typically have a single string value for the database column name
            if (annotation.parameters!.length() != 1) {
                warnings.add("@@map annotation for model '" + modelName + "' should typically have one parameter")
            } else {
                var mapValue = annotation.parameters![0].value
                // The value should be in quotes for a column name
                if (!(mapValue.startsWith("\"") && mapValue.endsWith("\"")) &&
                    !(mapValue.startsWith("'") && mapValue.endsWith("'"))) {
                    warnings.add("@@map annotation for model '" + modelName + "' parameter should be a quoted string")
                }
            }
        }
    }
    
    // Validate a generator definition
    func validateGenerator(generator: PrismaGeneratorDefinition): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        if (generator.name.isEmpty()) {
            errors.add("Generator name cannot be empty")
        }
        
        if (!this.isValidIdentifier(generator.name)) {
            errors.add("Generator name '" + generator.name + "' is not a valid identifier")
        }
        
        if (generator.provider.isEmpty()) {
            errors.add("Generator provider cannot be empty")
        }
        
        return new ValidationResult(errors, warnings)
    }
    
    // Check if a string is a valid identifier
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
    
    // Check if a string is a valid attribute name
    private func isValidAttributeName(name: String): Bool {
        // Attribute names start with a letter and can contain letters, numbers, and hyphens
        if (name.isEmpty()) {
            return false
        }
        
        // After removing @, check if it's a valid identifier
        var cleanName = name.replace("@", "")
        return this.isValidIdentifier(cleanName)
    }
    
    // Check if a string is a valid model reference (for relation fields)
    private func isValidModelReference(name: String): Bool {
        // A model reference starts with uppercase letter, unlike scalar types
        if (name.isEmpty()) {
            return false
        }
        
        var firstChar = name.charAt(0)
        return firstChar.isUpper()
    }
    
    // Check if a database URL is valid
    private func isValidDatabaseUrl(url: String): Bool {
        // Basic validation for common database URL formats
        return url.startsWith("postgresql://") || 
               url.startsWith("mysql://") || 
               url.startsWith("sqlite:") ||
               url.startsWith("file:") ||
               url.startsWith("sqlserver://") ||
               url.startsWith("jdbc:") ||
               url.startsWith("env(")  // For environment variable references
    }
    
    // Validate schema content string directly
    func validateSchemaContent(content: String): ValidationResult {
        // This would perform syntax-level validation of the schema content
        // For now, just basic validation
        
        var errors: [String] = []
        var warnings: [String] = []
        
        // Check for proper block structure
        var openBraces = 0
        var lines = content.split("\n")
        for (line in lines) {
            for (i in 0..line.length()) {
                var char = line.charAt(i)
                if (char == '{') {
                    openBraces++
                } else if (char == '}') {
                    openBraces--
                    if (openBraces < 0) {
                        errors.add("Unmatched closing brace in schema content")
                    }
                }
            }
        }
        
        if (openBraces > 0) {
            errors.add("Unmatched opening braces in schema content")
        }
        
        // Check for common syntax errors
        if (content.contains("  =") || content.contains("=  ")) {
            warnings.add("Extra spaces around = operator found (should be single space)")
        }
        
        return new ValidationResult(errors, warnings)
    }
    
    // Validate compatibility with Prisma schema format
    func validatePrismaCompatibility(schemaDef: PrismaCompatibleSchemaDefinition): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        // Check if schema follows Prisma conventions
        if (schemaDef.models.isEmpty()) {
            warnings.add("Schema has no models defined")
        }
        
        // Check for standard datasource name
        if (schemaDef.datasource.name != "db") {
            warnings.add("Datasource name is not 'db' (standard Prisma convention)")
        }
        
        // Check for standard generator name
        if (schemaDef.generators != null) {
            for (generator in schemaDef.generators!) {
                if (generator.name == "client" && generator.provider != "prisma-client-js") {
                    warnings.add("Client generator provider is not 'prisma-client-js' (standard for Prisma)")
                }
            }
        }
        
        return new ValidationResult(errors, warnings)
    }
}

// Result class for validation
class ValidationResult {
    var errors: [String]
    var warnings: [String]
    var isValid: Bool {
        get { return this.errors.isEmpty() }
    }
    
    new (errors: [String], warnings: [String]) {
        this.errors = errors
        this.warnings = warnings
    }
    
    // Add another validation result to this one
    func addAll(other: ValidationResult) {
        this.errors.addAll(other.errors)
        this.warnings.addAll(other.warnings)
    }
    
    // Get a summary of the validation result
    func getSummary(): String {
        var summary = "Validation completed with " + this.errors.length() + " errors and " + this.warnings.length() + " warnings"
        return summary
    }
    
    // Print the validation result
    func printResult() {
        if (!this.errors.isEmpty()) {
            console.error("Validation Errors:")
            for (error in this.errors) {
                console.error("  - " + error)
            }
        }
        
        if (!this.warnings.isEmpty()) {
            console.warn("Validation Warnings:")
            for (warning in this.warnings) {
                console.warn("  - " + warning)
            }
        }
        
        if (this.errors.isEmpty() && this.warnings.isEmpty()) {
            console.log("Schema validation passed with no errors or warnings")
        }
    }
}