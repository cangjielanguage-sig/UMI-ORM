// Prisma Compatibility Utility
// Implements Prisma-compatible data structures and utilities

package umi.lib

// Prisma Compatibility Utilities
// Helper functions and utilities for maintaining Prisma compatibility

class PrismaCompatibilityUtils {
    
    // Validate if a schema string follows Prisma format
    static func isValidPrismaSchema(schemaContent: String): Bool {
        // Check for essential Prisma schema elements
        var hasModel = schemaContent.toLowerCase().contains("model ")
        var hasDatasource = schemaContent.toLowerCase().contains("datasource ")
        var hasGenerator = schemaContent.toLowerCase().contains("generator ")
        
        // A valid Prisma schema should have at least models, and typically also has datasource
        return hasModel && (hasDatasource || hasGenerator)
    }
    
    // Convert a Prisma schema to a standardized format
    static func standardizeSchemaFormat(schemaContent: String): String {
        // This would implement logic to ensure the schema follows Prisma conventions
        // For now, a simple implementation that cleans up basic formatting issues
        
        var lines = schemaContent.split("\n")
        var result = new StringBuilder()
        
        for (line in lines) {
            // Trim whitespace
            line = line.trim()
            
            // Skip empty lines
            if (line.isEmpty()) {
                continue
            }
            
            // Ensure proper spacing around = operators
            line = this.ensureProperSpacing(line, "=")
            
            // Ensure proper spacing around : in field definitions
            line = this.ensureProperSpacing(line, ":")
            
            result.append(line)
            result.append("\n")
        }
        
        return result.toString().trim()
    }
    
    // Ensure proper spacing around a specific operator
    private static func ensureProperSpacing(line: String, operator: String): String {
        var result = line.replace(operator, " " + operator + " ")
        
        // Clean up duplicate spaces
        while (result.contains("  ")) {
            result = result.replace("  ", " ")
        }
        
        return result
    }
    
    // Get common Prisma data type mappings
    static func getPrismaTypeMappings(): Map<String, String> {
        var mappings = new Map<String, String>()
        mappings["int"] = "Int"
        mappings["integer"] = "Int"
        mappings["bigint"] = "BigInt"
        mappings["smallint"] = "Int"
        mappings["tinyint"] = "Int"
        mappings["serial"] = "Int"
        mappings["bigserial"] = "BigInt"
        
        mappings["varchar"] = "String"
        mappings["char"] = "String"
        mappings["text"] = "String"
        mappings["ntext"] = "String"
        mappings["nchar"] = "String"
        mappings["nvarchar"] = "String"
        mappings["clob"] = "String"
        
        mappings["float"] = "Float"
        mappings["double"] = "Float"
        mappings["real"] = "Float"
        mappings["number"] = "Decimal"
        mappings["numeric"] = "Decimal"
        mappings["decimal"] = "Decimal"
        mappings["money"] = "Decimal"
        mappings["smallmoney"] = "Decimal"
        
        mappings["boolean"] = "Boolean"
        mappings["bool"] = "Boolean"
        mappings["bit"] = "Boolean"
        
        mappings["date"] = "DateTime"
        mappings["time"] = "DateTime"
        mappings["datetime"] = "DateTime"
        mappings["timestamp"] = "DateTime"
        mappings["timestamptz"] = "DateTime"
        mappings["datetime2"] = "DateTime"
        mappings["smalldatetime"] = "DateTime"
        
        mappings["json"] = "Json"
        mappings["jsonb"] = "Json"
        mappings["xml"] = "Xml"  // Note: Prisma doesn't have an Xml type, so this might map to String or Json
        
        mappings["blob"] = "Bytes"
        mappings["binary"] = "Bytes"
        mappings["varbinary"] = "Bytes"
        mappings["image"] = "Bytes"
        mappings["bytea"] = "Bytes"
        
        return mappings
    }
    
    // Convert a database type to Prisma type with compatibility check
    static func convertDatabaseTypeToPrisma(dbType: String, isList: Bool = false): String {
        var mappings = this.getPrismaTypeMappings()
        var lowerDbType = dbType.toLowerCase()
        
        var prismaType = mappings[lowerDbType]
        if (prismaType == null) {
            // If not found in mappings, use the database type as-is (might be a custom type)
            prismaType = this.capitalizedName(dbType)
        }
        
        if (isList) {
            prismaType = prismaType + "[]"
        }
        
        return prismaType
    }
    
    // Convert Prisma attribute names to standardized format
    static func standardizeAttributeName(attrName: String): String {
        // Remove @ symbols and standardize
        var cleanName = attrName.replace("@", "")
        
        // Convert to lowercase for comparison
        var lowerName = cleanName.toLowerCase()
        
        // Map common variations to standard Prisma attributes
        switch (lowerName) {
            case "id":
                return "id"
            case "unique":
                return "unique"
            case "default":
                return "default"
            case "updatedat":
                return "updatedAt"
            case "relation":
                return "relation"
            case "ignore":
                return "ignore"
            case "map":
                return "map"
            case "index":
                return "index"
            case "fulltext":
                return "fulltext"
            case "cuid":
                return "cuid"
            case "uuid":
                return "uuid"
            default:
                // If it's not a standard attribute, return as is
                return cleanName
        }
    }
    
    // Generate a Prisma schema string from Prisma model definitions
    static func generateSchemaString(models: [PrismaModelDefinition], datasource: PrismaDatasourceDefinition, 
                                     generators: [PrismaGeneratorDefinition]? = null): String {
        var schemaBuilder = new StringBuilder()
        
        // Add generator block if provided
        if (generators != null) {
            for (generator in generators!) {
                schemaBuilder.append(this.generateGeneratorBlock(generator))
                schemaBuilder.append("\n\n")
            }
        }
        
        // Add datasource block
        schemaBuilder.append(this.generateDatasourceBlock(datasource))
        schemaBuilder.append("\n\n")
        
        // Add model blocks
        for (model in models) {
            schemaBuilder.append(this.generateModelBlock(model))
            schemaBuilder.append("\n\n")
        }
        
        return schemaBuilder.toString().trim()
    }
    
    // Generate a generator block string
    private static func generateGeneratorBlock(generator: PrismaGeneratorDefinition): String {
        var blockBuilder = new StringBuilder()
        blockBuilder.append("generator " + generator.name + " {")
        blockBuilder.append("\n  provider = \"" + generator.provider + "\"")
        
        if (generator.output != null) {
            blockBuilder.append("\n  output = \"" + generator.output! + "\"")
        }
        
        if (generator.binaryTargets != null && !generator.binaryTargets!.isEmpty()) {
            blockBuilder.append("\n  binaryTargets = [")
            var targetsStr = ""
            for (i in 0..generator.binaryTargets!.length()) {
                if (i > 0) targetsStr += ", "
                targetsStr += "\"" + generator.binaryTargets![i] + "\""
            }
            blockBuilder.append(targetsStr)
            blockBuilder.append("]")
        }
        
        blockBuilder.append("\n}")
        return blockBuilder.toString()
    }
    
    // Generate a datasource block string
    private static func generateDatasourceBlock(datasource: PrismaDatasourceDefinition): String {
        var blockBuilder = new StringBuilder()
        blockBuilder.append("datasource " + datasource.name + " {")
        blockBuilder.append("\n  provider = \"" + datasource.provider + "\"")
        blockBuilder.append("\n  url      = env(\"" + this.extractEnvVarName(datasource.url) + "\")")
        
        if (datasource.shadowDatabaseUrl != null) {
            blockBuilder.append("\n  shadowDatabaseUrl = \"" + datasource.shadowDatabaseUrl! + "\"")
        }
        
        blockBuilder.append("\n}")
        return blockBuilder.toString()
    }
    
    // Extract environment variable name from database URL
    private static func extractEnvVarName(url: String): String {
        if (url.startsWith("env(") && url.endsWith(")")) {
            // Already an env reference
            return url.substring(4, url.length() - 1)  // Remove env( and )
        } else if (url.startsWith("\"") && url.endsWith("\"")) {
            // It's a direct URL in quotes, return a default env var name
            return "DATABASE_URL"
        } else {
            // Direct URL
            return "DATABASE_URL"
        }
    }
    
    // Generate a model block string
    private static func generateModelBlock(model: PrismaModelDefinition): String {
        var blockBuilder = new StringBuilder()
        blockBuilder.append("model " + model.name + " {")
        
        // Add fields
        for (field in model.fields) {
            blockBuilder.append("\n  " + this.generateFieldDefinition(field))
        }
        
        // Add model-level attributes (like @@index, @@unique, etc.)
        if (model.annotations != null) {
            for (annotation in model.annotations!) {
                blockBuilder.append("\n  " + this.generateAnnotation(annotation))
            }
        }
        
        blockBuilder.append("\n}")
        return blockBuilder.toString()
    }
    
    // Generate a field definition string
    private static func generateFieldDefinition(field: PrismaFieldDefinition): String {
        var fieldStr = field.name + " " + field.getTypeString()
        
        // Add attributes
        if (field.attributes != null) {
            for (attr in field.attributes!) {
                fieldStr += " " + this.generateAttribute(attr)
            }
        }
        
        // Add documentation if present
        if (field.documentation != null) {
            fieldStr = field.documentation! + "\n  " + fieldStr
        }
        
        return fieldStr
    }
    
    // Generate an attribute string
    private static func generateAttribute(attr: PrismaAttribute): String {
        var attrStr = "@" + attr.name
        
        if (attr.arguments != null && !attr.arguments!.isEmpty()) {
            attrStr += "("
            for (i in 0..attr.arguments!.length()) {
                if (i > 0) attrStr += ", "
                attrStr += attr.arguments![i].value
            }
            attrStr += ")"
        }
        
        return attrStr
    }
    
    // Generate an annotation string
    private static func generateAnnotation(annotation: PrismaAnnotation): String {
        var annotationStr = "@@" + annotation.type
        
        if (annotation.parameters != null && !annotation.parameters!.isEmpty()) {
            annotationStr += "("
            for (i in 0..annotation.parameters!.length()) {
                if (i > 0) annotationStr += ", "
                annotationStr += annotation.parameters![i].value
            }
            annotationStr += ")"
        }
        
        return annotationStr
    }
    
    // Validate if a model name is a valid Prisma identifier
    static func isValidModelName(name: String): Bool {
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
    
    // Validate if a field name is a valid Prisma identifier
    static func isValidFieldName(name: String): Bool {
        // Field names follow the same validation as model names
        return this.isValidModelName(name)
    }
    
    // Convert a name to Prisma convention (capitalized)
    private static func capitalizedName(name: String): String {
        if (name.isEmpty()) {
            return name
        }
        
        return name.charAt(0).toUpper() + name.substring(1)
    }
    
    // Format an error message in Prisma style
    static func formatPrismaError(errorCode: String, message: String): String {
        return "Error: " + errorCode + ": " + message
    }
    
    // Check if a command-line argument is compatible with Prisma
    static func isPrismaCompatibleArgument(arg: String, prismaArgs: [String]): Bool {
        // Check if the argument is in the list of Prisma-compatible arguments
        return prismaArgs.contains(arg)
    }
    
    // Get list of Prisma-compatible command-line arguments for pull command
    static func getPrismaPullArguments(): [String] {
        return [
            "--schema", "--url", "--force", "--print", "--composite-type-depth", "--verbose", "--help",
            "-h",  // help shorthand
        ]
    }
    
    // Get list of Prisma-compatible command-line arguments for push command
    static func getPrismaPushArguments(): [String] {
        return [
            "--schema", "--url", "--force", "--skip-generate", "--accept-data-loss", "--verbose", "--help",
            "-h",  // help shorthand
        ]
    }
}