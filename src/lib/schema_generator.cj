// Schema Generator Utility
// Implements Prisma-compatible schema generation logic

package umi.lib

import std.io.File
import std.time.DateTime

class SchemaGenerator {
    
    // Generate schema content from components
    func generateSchema(models: [PrismaModelDefinition], datasource: PrismaDatasourceDefinition, 
                        generators: [PrismaGeneratorDefinition]? = null, 
                        customHeader: String? = null): String {
        var schemaBuilder = new StringBuilder()
        
        // Add header comment if provided
        if (customHeader != null) {
            schemaBuilder.append(customHeader)
            schemaBuilder.append("\n\n")
        }
        
        // Add generator blocks if provided
        if (generators != null) {
            for (generator in generators!) {
                schemaBuilder.append(this.generateGeneratorBlock(generator))
                schemaBuilder.append("\n")
            }
            schemaBuilder.append("\n")
        }
        
        // Add datasource block
        schemaBuilder.append(this.generateDatasourceBlock(datasource))
        schemaBuilder.append("\n\n")
        
        // Add model blocks
        for (model in models) {
            schemaBuilder.append(this.generateModelBlock(model))
            schemaBuilder.append("\n")
        }
        
        return schemaBuilder.toString().trim()
    }
    
    // Generate a complete schema and save to file with performance optimization
    func generateSchemaToFile(models: [PrismaModelDefinition], datasource: PrismaDatasourceDefinition,
                              generators: [PrismaGeneratorDefinition]? = null,
                              filePath: String, customHeader: String? = null): Bool {
        // Use a StringBuilder for efficient string concatenation
        var schemaBuilder = new StringBuilder()
        var startTime = DateTime.now()

        // Add header comment if provided
        if (customHeader != null) {
            schemaBuilder.append(customHeader)
            schemaBuilder.append("\n\n")
        }

        // Add generator blocks if provided
        if (generators != null && !generators.isEmpty()) {
            for (generator in generators) {
                schemaBuilder.append(this.generateGeneratorBlock(generator))
                schemaBuilder.append("\n")
            }
            schemaBuilder.append("\n")
        }

        // Add datasource block
        schemaBuilder.append(this.generateDatasourceBlock(datasource))
        schemaBuilder.append("\n\n")

        // Add model blocks - this is the most time-consuming part
        var modelCount = models.length()
        for (idx in 0..modelCount) {
            var model = models[idx]
            schemaBuilder.append(this.generateModelBlock(model))
            schemaBuilder.append("\n")

            // Optional progress logging for large schemas
            if (modelCount > 50 && idx % 10 == 0) {
                console.debug("Generating schema - processed " + idx + " of " + modelCount + " models")
            }
        }

        var schemaContent = schemaBuilder.toString().trim()

        // Measure generation time
        var generationTime = DateTime.now().toMillis() - startTime.toMillis()
        if (generationTime > 1000) {  // If took more than 1 second
            console.warn("Schema generation took " + generationTime + "ms for " + modelCount + " models")
        }

        try {
            File.writeText(filePath, schemaContent)

            // Log performance metrics
            var endTime = DateTime.now()
            var totalTime = endTime.toMillis() - startTime.toMillis()
            console.log("Schema generated and saved to " + filePath + " (" +
                       this.formatFileSize(schemaContent.length()) + ", took " + totalTime + "ms)")
            return true
        } catch (e) {
            console.error("Failed to write schema to file: " + filePath + ", error: " + e.message())
            return false
        }
    }

    // Helper method to format file size for logging
    private func formatFileSize(sizeInBytes: Int): String {
        var size = sizeInBytes.toDouble()
        var units = ["B", "KB", "MB", "GB"]
        var unitIndex = 0

        while (size >= 1024 && unitIndex < units.length() - 1) {
            size /= 1024
            unitIndex++
        }

        return Math.round(size * 100) / 100 + units[unitIndex]
    }

    // Optimized method to generate schema content with better performance
    func generateSchemaOptimized(models: [PrismaModelDefinition], datasource: PrismaDatasourceDefinition,
                                generators: [PrismaGeneratorDefinition]? = null,
                                customHeader: String? = null): String {
        var builder = new StringBuilder()
        var expectedSize = this.estimateSchemaSize(models, datasource, generators, customHeader)
        builder.ensureCapacity(expectedSize)

        // Add components in sequence
        if (customHeader != null) {
            builder.append(customHeader)
            builder.append("\n\n")
        }

        if (generators != null && !generators.isEmpty()) {
            for (generator in generators) {
                builder.append(this.generateGeneratorBlock(generator))
                builder.append("\n")
            }
            builder.append("\n")
        }

        builder.append(this.generateDatasourceBlock(datasource))
        builder.append("\n\n")

        for (model in models) {
            builder.append(this.generateModelBlock(model))
            builder.append("\n")
        }

        return builder.toString().trim()
    }

    // Estimate the size of the schema to pre-allocate StringBuilder capacity
    private func estimateSchemaSize(models: [PrismaModelDefinition], datasource: PrismaDatasourceDefinition,
                                   generators: [PrismaGeneratorDefinition]?, header: String?): Int {
        var estimatedSize = 0

        if (header != null) {
            estimatedSize += header.length()
        }

        if (generators != null) {
            estimatedSize += generators.length() * 200  // Rough estimate per generator
        }

        estimatedSize += 200  // Estimate for datasource block

        for (model in models) {
            estimatedSize += 50 + (model.fields.length() * 50)  // Rough estimate per model and fields
        }

        // Add padding for spacing and formatting
        return estimatedSize + 1000
    }
    
    // Generate a generator block string
    private func generateGeneratorBlock(generator: PrismaGeneratorDefinition): String {
        var blockBuilder = new StringBuilder()
        blockBuilder.append("generator " + generator.name + " {")
        blockBuilder.append("\n  provider = \"" + generator.provider + "\"")
        
        if (generator.output != null) {
            blockBuilder.append("\n  output = \"" + generator.output! + "\"")
        }
        
        if (generator.binaryTargets != null && !generator.binaryTargets!.isEmpty()) {
            blockBuilder.append("\n  binaryTargets = [")
            for (i in 0..generator.binaryTargets!.length()) {
                if (i > 0) blockBuilder.append(", ")
                blockBuilder.append("\"" + generator.binaryTargets![i] + "\"")
            }
            blockBuilder.append("]")
        }
        
        blockBuilder.append("\n}")
        return blockBuilder.toString()
    }
    
    // Generate a datasource block string
    private func generateDatasourceBlock(datasource: PrismaDatasourceDefinition): String {
        var blockBuilder = new StringBuilder()
        blockBuilder.append("datasource " + datasource.name + " {")
        blockBuilder.append("\n  provider = \"" + datasource.provider + "\"")
        blockBuilder.append("\n  url      = \"" + datasource.url + "\"")
        
        if (datasource.shadowDatabaseUrl != null) {
            blockBuilder.append("\n  shadowDatabaseUrl = \"" + datasource.shadowDatabaseUrl! + "\"")
        }
        
        blockBuilder.append("\n}")
        return blockBuilder.toString()
    }
    
    // Generate a model block string
    private func generateModelBlock(model: PrismaModelDefinition): String {
        var blockBuilder = new StringBuilder()
        
        // Add documentation if present
        if (model.documentation != null) {
            blockBuilder.append(model.documentation!)
            blockBuilder.append("\n")
        }
        
        blockBuilder.append("model " + model.name + " {")
        
        // Add fields
        for (field in model.fields) {
            blockBuilder.append("\n  ")
            blockBuilder.append(this.generateFieldDefinition(field))
        }
        
        // Add model-level annotations (like @@index, @@unique, etc.)
        if (model.annotations != null) {
            for (annotation in model.annotations!) {
                blockBuilder.append("\n  ")
                blockBuilder.append(this.generateAnnotation(annotation))
            }
        }
        
        blockBuilder.append("\n}")
        return blockBuilder.toString()
    }
    
    // Generate a field definition string
    private func generateFieldDefinition(field: PrismaFieldDefinition): String {
        var fieldStr = field.name + " " + field.getTypeString()
        
        // Add documentation if present
        if (field.documentation != null) {
            fieldStr = field.documentation! + "\n  " + fieldStr
        }
        
        // Add attributes
        if (field.attributes != null) {
            for (attr in field.attributes!) {
                fieldStr += " " + this.generateAttribute(attr)
            }
        }
        
        return fieldStr
    }
    
    // Generate an attribute string
    private func generateAttribute(attr: PrismaAttribute): String {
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
    private func generateAnnotation(annotation: PrismaAnnotation): String {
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
    
    // Generate a simple schema with minimal configuration
    func generateSimpleSchema(models: [PrismaModelDefinition], databaseUrl: String, 
                              provider: String = "postgresql"): String {
        var datasource = new PrismaDatasourceDefinition("db", provider, databaseUrl)
        return this.generateSchema(models, datasource)
    }
    
    // Generate schema with common default generator
    func generateSchemaWithDefaultGenerator(models: [PrismaModelDefinition], datasource: PrismaDatasourceDefinition): String {
        var generator = new PrismaGeneratorDefinition("client", "prisma-client-js")
        var generators: [PrismaGeneratorDefinition] = [generator]
        return this.generateSchema(models, datasource, generators)
    }
    
    // Create a model definition from database table information
    func createModelFromDatabaseTable(tableName: String, columns: [ColumnInfo]): PrismaModelDefinition {
        var fields: [PrismaFieldDefinition] = []
        
        for (column in columns) {
            var field = this.createFieldFromColumnInfo(column)
            fields.add(field)
        }
        
        var model = new PrismaModelDefinition(tableName, fields)
        return model
    }
    
    // Create a field definition from column information
    private func createFieldFromColumnInfo(column: ColumnInfo): PrismaFieldDefinition {
        // Map database type to Prisma type
        var prismaType = this.mapDatabaseTypeToPrismaType(column.dataType)
        
        // Determine if required/optional
        var isRequired = !column.isNullable
        var isOptional = column.isNullable
        
        // Create field
        var field = new PrismaFieldDefinition(
            column.name, 
            prismaType, 
            isRequired, 
            false,  // not a list by default
            isOptional
        )
        
        // Add attributes based on column properties
        var attributes: [PrismaAttribute] = []
        
        // Add @id attribute if it's a primary key
        if (column.isPrimaryKey) {
            attributes.add(new PrismaAttribute("id"))
        }
        
        // Add @unique attribute if it's unique
        if (column.isUnique) {
            attributes.add(new PrismaAttribute("unique"))
        }
        
        // Add @default attribute if it has a default value
        if (column.defaultValue != null) {
            var defaultAttr = new PrismaAttribute("default")
            defaultAttr.arguments = [new PrismaAttributeValue(column.defaultValue!)]
            attributes.add(defaultAttr)
        }
        
        if (!attributes.isEmpty()) {
            field.attributes = attributes
        }
        
        return field
    }
    
    // Map database type to Prisma type
    private func mapDatabaseTypeToPrismaType(dbType: String): String {
        var lowerType = dbType.toLowerCase()
        
        if (lowerType.contains("int") || lowerType.contains("integer")) {
            return "Int"
        } else if (lowerType.contains("bigint")) {
            return "BigInt"
        } else if (lowerType.contains("varchar") || lowerType.contains("char") || 
                  lowerType.contains("text") || lowerType.contains("clob")) {
            return "String"
        } else if (lowerType.contains("bool")) {
            return "Boolean"
        } else if (lowerType.contains("float") || lowerType.contains("double") || 
                  lowerType.contains("real")) {
            return "Float"
        } else if (lowerType.contains("decimal") || lowerType.contains("numeric")) {
            return "Decimal"
        } else if (lowerType.contains("date") || lowerType.contains("time") || 
                  lowerType.contains("timestamp")) {
            return "DateTime"
        } else if (lowerType.contains("json") || lowerType.contains("jsonb")) {
            return "Json"
        } else if (lowerType.contains("byte") || lowerType.contains("blob")) {
            return "Bytes"
        } else {
            // Default to String for unknown types
            return "String"
        }
    }
    
    // Format schema content to Prisma conventions
    func formatSchemaContent(content: String): String {
        // This would implement formatting rules to make the schema follow Prisma conventions
        // For now, we'll just ensure consistent indentation and spacing
        
        var lines = content.split("\n")
        var formattedLines: [String] = []
        var indentLevel = 0
        var indentSize = 2
        
        for (line in lines) {
            var trimmedLine = line.trim()
            
            if (trimmedLine.isEmpty()) {
                formattedLines.add("")
                continue
            }
            
            // Adjust indent level based on braces
            if (trimmedLine.endsWith("{")) {
                var indentedLine = this.createIndent(indentLevel) + trimmedLine
                formattedLines.add(indentedLine)
                indentLevel++
            } else if (trimmedLine.startsWith("}")) {
                indentLevel--
                if (indentLevel < 0) indentLevel = 0
                var indentedLine = this.createIndent(indentLevel) + trimmedLine
                formattedLines.add(indentedLine)
            } else {
                // Special handling for model/field attributes
                if (trimmedLine.startsWith("@")) {
                    // Attributes should be indented to align with fields
                    var indentedLine = this.createIndent(indentLevel) + trimmedLine
                    formattedLines.add(indentedLine)
                } else {
                    var indentedLine = this.createIndent(indentLevel) + trimmedLine
                    formattedLines.add(indentedLine)
                }
            }
        }
        
        return formattedLines.join("\n")
    }
    
    // Helper to create proper indentation
    private func createIndent(level: Int): String {
        var indent = ""
        for (i in 0..level * 2) {  // Using 2 spaces per indent level
            indent += " "
        }
        return indent
    }
}

// Convenience function to quickly generate a schema from models
func quickGenerateSchema(models: [PrismaModelDefinition], databaseUrl: String, 
                         provider: String = "postgresql"): String {
    var generator = new SchemaGenerator()
    return generator.generateSimpleSchema(models, databaseUrl, provider)
}