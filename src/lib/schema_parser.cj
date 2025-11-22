// Schema Parser Utility
// Implements Prisma-compatible schema parsing logic

package umi.lib

import std.io.File
import std.time.DateTime

class SchemaParser {
    
    // Parse a Prisma schema file and return a PrismaCompatibleSchemaDefinition
    func parseSchemaFile(filePath: String): PrismaCompatibleSchemaDefinition? {
        try {
            var content = File.readText(filePath)
            return this.parseSchemaContent(content, filePath)
        } catch (e) {
            // Log error and return null
            console.error("Failed to read schema file: " + filePath + ", error: " + e.message())
            return null
        }
    }
    
    // Parse schema content directly and return a PrismaCompatibleSchemaDefinition
    func parseSchemaContent(content: String, fileName: String = "schema.prisma"): PrismaCompatibleSchemaDefinition? {
        var lines = content.split("\n")
        var currentLineIndex = 0
        
        var models: [PrismaModelDefinition] = []
        var datasource: PrismaDatasourceDefinition? = null
        var generators: [PrismaGeneratorDefinition] = []
        
        while (currentLineIndex < lines.length()) {
            var line = lines[currentLineIndex].trim()
            
            // Skip empty lines and comments
            if (line.isEmpty() || line.startsWith("//") || line.startsWith("///")) {
                currentLineIndex++
                continue
            }
            
            // Check for datasource block
            if (line.startsWith("datasource")) {
                var result = this.parseDatasourceBlock(lines, currentLineIndex)
                if (result != null) {
                    datasource = result.value
                    currentLineIndex = result.nextIndex
                } else {
                    currentLineIndex++
                }
                continue
            }
            
            // Check for generator block
            if (line.startsWith("generator")) {
                var result = this.parseGeneratorBlock(lines, currentLineIndex)
                if (result != null) {
                    generators.add(result.value)
                    currentLineIndex = result.nextIndex
                } else {
                    currentLineIndex++
                }
                continue
            }
            
            // Check for model block
            if (line.startsWith("model") || line.startsWith("type")) {
                var result = this.parseModelBlock(lines, currentLineIndex)
                if (result != null) {
                    models.add(result.value)
                    currentLineIndex = result.nextIndex
                } else {
                    currentLineIndex++
                }
                continue
            }
            
            currentLineIndex++
        }
        
        if (datasource == null) {
            // Create a default datasource if none found
            datasource = new PrismaDatasourceDefinition("db", "postgresql", "postgresql://localhost:5432/default")
        }
        
        var schemaDef = new PrismaCompatibleSchemaDefinition(
            fileName, 
            content, 
            DateTime.now(), 
            models, 
            datasource!
        )
        
        if (!generators.isEmpty()) {
            schemaDef.generators = generators
        }
        
        return schemaDef
    }
    
    // Parse a datasource block
    private func parseDatasourceBlock(lines: [String], startIndex: Int): ParseResult<PrismaDatasourceDefinition>? {
        var currentLineIndex = startIndex
        var line = lines[currentLineIndex].trim()

        // Extract datasource name
        var name = this.extractBlockName(line, "datasource")
        if (name == null) {
            return null
        }

        // Find the opening brace
        var braceStartIndex = line.indexOf("{")
        if (braceStartIndex == -1) {
            // Look for opening brace in next lines
            currentLineIndex++
            while (currentLineIndex < lines.length()) {
                line = lines[currentLineIndex].trim()
                if (line.contains("{")) {
                    braceStartIndex = line.indexOf("{")
                    break
                }
                currentLineIndex++
            }
        }

        // Find the closing brace
        var braceCount = 1
        if (braceStartIndex != -1) {
            // Already found opening brace on the same line
            var remainingLine = line.substring(braceStartIndex + 1)
            // Count remaining tokens on the same line to see if closing brace is there
            for (i in 0..remainingLine.length()) {
                var char = remainingLine.charAt(i)
                if (char == '{') {
                    braceCount++
                } else if (char == '}') {
                    braceCount--
                    if (braceCount == 0) {
                        // Found the closing brace on the same line
                        var blockContent = remainingLine.substring(0, i)
                        return this.createDatasourceFromContent(name, blockContent, currentLineIndex)
                    }
                }
            }
        }

        // Look for the closing brace in subsequent lines
        var blockContentBuilder = new StringBuilder()
        currentLineIndex++
        var blockStartIndex = currentLineIndex

        while (currentLineIndex < lines.length()) {
            line = lines[currentLineIndex]

            // Count braces in the line
            for (i in 0..line.length()) {
                var char = line.charAt(i)
                if (char == '{') {
                    braceCount++
                } else if (char == '}') {
                    braceCount--
                }
            }

            if (braceCount == 0) {
                // Found the closing brace
                // Add content from blockStartIndex to current line (before closing brace)
                var lineParts = line.split("}", 2)
                blockContentBuilder.append(lineParts[0])

                var datasource = this.createDatasourceFromContent(name, blockContentBuilder.toString(), blockStartIndex)
                if (datasource != null) {
                    return new ParseResult(datasource, currentLineIndex + 1)
                }
                return null
            }

            blockContentBuilder.append(line)
            blockContentBuilder.append("\n")
            currentLineIndex++
        }

        return null  // No closing brace found
    }

    // Parse a generator block
    private func parseGeneratorBlock(lines: [String], startIndex: Int): ParseResult<PrismaGeneratorDefinition>? {
        var currentLineIndex = startIndex
        var line = lines[currentLineIndex].trim()

        // Extract generator name
        var name = this.extractBlockName(line, "generator")
        if (name == null) {
            return null
        }

        // Find the closing brace (similar to datasource parsing)
        var braceCount = 1
        var braceStartIndex = line.indexOf("{")
        if (braceStartIndex == -1) {
            // Find opening brace in next lines
            currentLineIndex++
            while (currentLineIndex < lines.length()) {
                line = lines[currentLineIndex].trim()
                if (line.contains("{")) {
                    braceStartIndex = line.indexOf("{")
                    break
                }
                currentLineIndex++
            }
        }

        // Process content to find the closing brace
        var blockContentBuilder = new StringBuilder()
        if (braceStartIndex != -1) {
            var remainingLine = line.substring(braceStartIndex + 1)
            // Check if closing brace is on the same line
            for (i in 0..remainingLine.length()) {
                var char = remainingLine.charAt(i)
                if (char == '{') {
                    braceCount++
                } else if (char == '}') {
                    braceCount--
                    if (braceCount == 0) {
                        // Found the closing brace on the same line
                        var blockContent = remainingLine.substring(0, i)
                        var generator = this.createGeneratorFromContent(name, blockContent, currentLineIndex)
                        if (generator != null) {
                            return new ParseResult(generator, currentLineIndex + 1)
                        }
                        return null
                    }
                }
            }
        }

        // Look for the closing brace in subsequent lines
        currentLineIndex++
        var blockStartIndex = currentLineIndex

        while (currentLineIndex < lines.length()) {
            line = lines[currentLineIndex]

            // Count braces in the line
            for (i in 0..line.length()) {
                var char = line.charAt(i)
                if (char == '{') {
                    braceCount++
                } else if (char == '}') {
                    braceCount--
                }
            }

            if (braceCount == 0) {
                // Found the closing brace
                var lineParts = line.split("}", 2)
                blockContentBuilder.append(lineParts[0])

                var generator = this.createGeneratorFromContent(name, blockContentBuilder.toString(), blockStartIndex)
                if (generator != null) {
                    return new ParseResult(generator, currentLineIndex + 1)
                }
                return null
            }

            blockContentBuilder.append(line)
            blockContentBuilder.append("\n")
            currentLineIndex++
        }

        return null  // No closing brace found
    }
    
    // Create a datasource from content
    private func createDatasourceFromContent(name: String, content: String, lineIndex: Int): PrismaDatasourceDefinition? {
        var provider: String? = null
        var url: String? = null
        
        var lines = content.split("\n")
        for (line in lines) {
            line = line.trim()
            if (line.startsWith("provider")) {
                var value = this.extractValueFromAssignment(line, "provider")
                if (value != null) {
                    provider = this.cleanValue(value)
                }
            } else if (line.startsWith("url")) {
                var value = this.extractValueFromAssignment(line, "url")
                if (value != null) {
                    url = this.cleanValue(value)
                }
            }
        }
        
        if (provider != null && url != null) {
            return new PrismaDatasourceDefinition(name, provider, url)
        }
        
        return null
    }
    
    // Create a generator from content
    private func createGeneratorFromContent(name: String, content: String, lineIndex: Int): PrismaGeneratorDefinition? {
        var provider: String? = null
        var output: String? = null
        var binaryTargets: [String]? = null
        
        var lines = content.split("\n")
        for (line in lines) {
            line = line.trim()
            if (line.startsWith("provider")) {
                var value = this.extractValueFromAssignment(line, "provider")
                if (value != null) {
                    provider = this.cleanValue(value)
                }
            } else if (line.startsWith("output")) {
                var value = this.extractValueFromAssignment(line, "output")
                if (value != null) {
                    output = this.cleanValue(value)
                }
            } else if (line.startsWith("binaryTargets")) {
                var value = this.extractValueFromAssignment(line, "binaryTargets")
                if (value != null) {
                    // Parse binary targets array
                    var cleanedValue = this.cleanValue(value)
                    if (cleanedValue.startsWith("[") && cleanedValue.endsWith("]")) {
                        var inner = cleanedValue.substring(1, cleanedValue.length() - 1)
                        var targets = inner.split(",")
                        binaryTargets = []
                        for (target in targets) {
                            binaryTargets.add(target.trim().replace("\"", ""))
                        }
                    }
                }
            }
        }
        
        var generator = new PrismaGeneratorDefinition(name, provider ?: "client")
        if (output != null) {
            generator.output = output
        }
        if (binaryTargets != null) {
            generator.binaryTargets = binaryTargets
        }
        
        return generator
    }
    
    // Parse a model block
    private func parseModelBlock(lines: [String], startIndex: Int): ParseResult<PrismaModelDefinition>? {
        if (startIndex >= lines.length()) {
            console.error("Invalid start index for parsing model block")
            return null
        }

        var currentLineIndex = startIndex
        var line = lines[currentLineIndex].trim()

        // Extract model name
        var name = this.extractBlockName(line, "model")
        if (name == null) {
            // Try for 'type' which is also valid in Prisma
            name = this.extractBlockName(line, "type")
            if (name == null) {
                console.debug("No valid model or type block found at line: " + currentLineIndex)
                return null
            }
        }

        // Find the opening brace
        var braceStartIndex = line.indexOf("{")
        var processedLinesContent = ""

        if (braceStartIndex == -1) {
            // Look for opening brace in next lines
            currentLineIndex++
            while (currentLineIndex < lines.length()) {
                line = lines[currentLineIndex].trim()
                if (line.contains("{")) {
                    braceStartIndex = line.indexOf("{")
                    // Capture content from after the opening brace
                    processedLinesContent = line.substring(braceStartIndex + 1)
                    break
                }
                currentLineIndex++
            }
        } else {
            // Opening brace is on the same line as the model declaration
            processedLinesContent = line.substring(braceStartIndex + 1)
        }

        if (braceStartIndex == -1) {
            console.error("No opening brace found for model: " + name + " starting at line: " + startIndex)
            return null
        }

        // We've already processed the content after the opening brace on the same line
        var blockContentBuilder = new StringBuilder(processedLinesContent + "\n")

        // Start searching from the next line after the opening brace was found
        currentLineIndex++
        var blockStartIndex = currentLineIndex
        var braceCount = 1  // Start with 1 since we already found the opening brace

        // Calculate expected closing line for debugging
        var linesProcessed = 0
        while (currentLineIndex < lines.length() && braceCount > 0) {
            line = lines[currentLineIndex]
            linesProcessed++

            // Count braces in the line
            for (i in 0..line.length()) {
                var char = line.charAt(i)
                if (char == '{') {
                    braceCount++
                } else if (char == '}') {
                    braceCount--
                    if (braceCount == 0) {
                        // Found the closing brace, split the line
                        var beforeClosingBrace = line.substring(0, i)
                        blockContentBuilder.append(beforeClosingBrace)

                        var model = this.createModelFromContent(name, blockContentBuilder.toString(), blockStartIndex)
                        if (model != null) {
                            // Return index of line AFTER the closing brace
                            return new ParseResult(model, currentLineIndex + 1)
                        } else {
                            console.error("Failed to create model from content for model: " + name)
                            return null
                        }
                    }
                }
            }

            // If we haven't closed all braces, append the entire line
            if (braceCount > 0) {
                blockContentBuilder.append(line)
                blockContentBuilder.append("\n")
            }

            currentLineIndex++
        }

        if (braceCount > 0) {
            console.error("Unmatched braces for model: " + name + ". Started at line: " + startIndex +
                         " and processed " + linesProcessed + " lines without finding closing brace")
            return null
        }

        return null  // This shouldn't be reached if the logic above is correct
    }
    
    // Create a model from content
    private func createModelFromContent(name: String, content: String, lineIndex: Int): PrismaModelDefinition? {
        var fields: [PrismaFieldDefinition] = []
        var annotations: [PrismaAnnotation] = []

        var lines = content.split("\n")
        for (line in lines) {
            line = line.trim()

            // Skip empty lines and comments
            if (line.isEmpty() || line.startsWith("//") || line.startsWith("///")) {
                continue
            }

            // Check if it's a model-level annotation (starts with @@)
            if (line.startsWith("@@")) {
                var annotation = this.parseModelAnnotation(line)
                if (annotation != null) {
                    annotations.add(annotation)
                }
                continue
            }

            // Parse field definition
            var field = this.parseFieldDefinition(line)
            if (field != null) {
                fields.add(field)
            }
        }

        if (fields.isEmpty() && annotations.isEmpty()) {
            // If no fields or annotations found, at least create the model with an empty field array
            return new PrismaModelDefinition(name, fields)
        }

        var model = new PrismaModelDefinition(name, fields)
        if (!annotations.isEmpty()) {
            model.annotations = annotations
        }

        return model
    }

    // Parse a model-level annotation
    private func parseModelAnnotation(line: String): PrismaAnnotation? {
        // Annotation format: @@annotationType(args)
        if (!line.startsWith("@@")) {
            return null
        }

        var annotationStr = line.substring(2)  // Remove @@

        var name: String = ""
        var paramsStr: String? = null

        if (annotationStr.contains("(")) {
            var parenIndex = annotationStr.indexOf("(")
            name = annotationStr.substring(0, parenIndex).trim()

            // Extract parameters from within parentheses (including nested ones)
            var parenCount = 1
            var startIndex = parenIndex + 1
            var searchIndex = startIndex

            while (searchIndex < annotationStr.length() && parenCount > 0) {
                var char = annotationStr.charAt(searchIndex)
                if (char == '(') {
                    parenCount++
                } else if (char == ')') {
                    parenCount--
                }

                searchIndex++
            }

            if (parenCount == 0) {
                paramsStr = annotationStr.substring(startIndex, searchIndex - 1)
            } else {
                // Malformed parentheses
                name = annotationStr.trim()  // Take as name only
            }
        } else {
            name = annotationStr.trim()
        }

        var annotation = new PrismaAnnotation(name)

        if (paramsStr != null) {
            var params = this.parseAnnotationParameters(paramsStr!)
            if (!params.isEmpty()) {
                annotation.parameters = params
            }
        }

        return annotation
    }

    // Parse parameters for an annotation
    private func parseAnnotationParameters(paramsStr: String): [PrismaAttributeValue] {
        var params: [PrismaAttributeValue] = []

        // This is a simplified parameter parser that handles basic comma-separated values
        // It doesn't handle nested structures perfectly but covers most common cases
        var currentParam = ""
        var parenCount = 0
        var inString = false
        var stringChar = '\0'
        var isEscaped = false

        for (i in 0..paramsStr.length()) {
            var char = paramsStr.charAt(i)

            if (isEscaped) {
                currentParam += char
                isEscaped = false
                continue
            }

            if (char == '\\') {
                isEscaped = true
                currentParam += char
                continue
            }

            if ((char == '"' || char == '\'') && !inString) {
                inString = true
                stringChar = char
            } else if (char == stringChar && inString) {
                inString = false
            } else if (char == '(' && !inString) {
                parenCount++
            } else if (char == ')' && !inString) {
                parenCount--
            } else if (char == ',' && parenCount == 0 && !inString) {
                // Found a parameter separator
                var paramValue = currentParam.trim()
                if (!paramValue.isEmpty()) {
                    params.add(new PrismaAttributeValue(paramValue))
                }
                currentParam = ""
                continue
            }

            currentParam += char
        }

        // Add the last parameter
        var paramValue = currentParam.trim()
        if (!paramValue.isEmpty()) {
            params.add(new PrismaAttributeValue(paramValue))
        }

        return params
    }
    
    // Parse a field definition from a line
    private func parseFieldDefinition(line: String): PrismaFieldDefinition? {
        // Field definition looks like: "fieldName      FieldType   @attribute"
        // Or: "fieldName      FieldType[]   @attribute" for arrays
        // Or: "fieldName      FieldType?   @attribute" for optional
        // Or: "fieldName      FieldType[]?   @attribute" for optional arrays
        
        // Skip if line is an attribute at the model level (starts with @@)
        if (line.startsWith("@@")) {
            return null
        }
        
        // Skip if line is just an attribute (starts with @ but not part of field)
        if (line.startsWith("@") && !line.contains(":")) {
            return null
        }
        
        // Split the line by whitespace to extract field name and type
        var parts = this.splitRespectingStrings(line)
        if (parts.length() < 2) {
            return null
        }
        
        var fieldName = parts[0]
        var fieldTypeStr = parts[1]
        
        // Parse field type for list and optional modifiers
        var dataType = fieldTypeStr
        var isList = false
        var isOptional = false
        var isRequired = true  // By default, fields are required unless explicitly optional
        
        // Check for array (list) notation []
        if (fieldTypeStr.contains("[]")) {
            dataType = fieldTypeStr.replace("[]", "")
            isList = true
            isRequired = false  // Lists are not required in the same way
        }
        
        // Check for optional notation ?
        if (dataType.endsWith("?")) {
            dataType = dataType.substring(0, dataType.length() - 1)
            isOptional = true
            isRequired = false
        }
        
        // Check for attributes in the line
        var attributes: [PrismaAttribute]? = null
        for (i in 2..parts.length()) {
            var part = parts[i]
            if (part.startsWith("@")) {
                // Parse attribute
                if (attributes == null) {
                    attributes = []
                }
                
                // Simple parsing of @attribute(name) or @attribute format
                var attr = this.parseAttribute(part)
                if (attr != null) {
                    attributes.add(attr)
                    
                    // Update field requirements based on attributes
                    if (attr.name == "id") {
                        // Primary key fields might have special handling
                    } else if (attr.name == "default") {
                        // Fields with defaults are often not required
                        isRequired = false
                    }
                }
            }
        }
        
        var fieldDef = new PrismaFieldDefinition(fieldName, dataType, isRequired, isList, isOptional)
        if (attributes != null && !attributes.isEmpty()) {
            fieldDef.attributes = attributes
        }
        
        return fieldDef
    }
    
    // Parse an attribute from string
    private func parseAttribute(attrStr: String): PrismaAttribute? {
        var name = attrStr
        var args: [PrismaAttributeValue]? = null
        
        if (attrStr.contains("(")) {
            var parenIndex = attrStr.indexOf("(")
            name = attrStr.substring(0, parenIndex)
            
            // Extract arguments from within parentheses
            var argsStr = attrStr.substring(parenIndex + 1, attrStr.length() - 1)  // Remove closing )
            args = this.parseAttributeArguments(argsStr)
        }
        
        // Remove the leading @
        if (name.startsWith("@")) {
            name = name.substring(1)
        }
        
        var attr = new PrismaAttribute(name)
        if (args != null) {
            attr.arguments = args
        }
        
        return attr
    }
    
    // Parse arguments for an attribute
    private func parseAttributeArguments(argsStr: String): [PrismaAttributeValue] {
        var args: [PrismaAttributeValue] = []
        
        // For now, just split by comma and create basic value attributes
        var argParts = argsStr.split(",")
        for (argPart in argParts) {
            argPart = argPart.trim()
            var value = new PrismaAttributeValue(argPart)
            args.add(value)
        }
        
        return args
    }
    
    // Helper to extract block name (e.g., from "model User {" extract "User")
    private func extractBlockName(line: String, blockType: String): String? {
        var lowerLine = line.toLowerCase()
        if (!lowerLine.startsWith(blockType)) {
            return null
        }
        
        // Find the name after the block type
        var afterBlockType = line.substring(blockType.length()).trim()
        if (afterBlockType.isEmpty()) {
            return null
        }
        
        // Extract name before the brace or first space
        var nameEndIndex = afterBlockType.indexOf(" ")
        if (nameEndIndex == -1) {
            nameEndIndex = afterBlockType.indexOf("{")
        }
        
        if (nameEndIndex != -1) {
            return afterBlockType.substring(0, nameEndIndex).trim()
        } else {
            return afterBlockType.trim()
        }
    }
    
    // Helper to extract value from assignment (e.g., from "provider = "postgresql"" extract "postgresql")
    private func extractValueFromAssignment(line: String, key: String): String? {
        var lowerLine = line.toLowerCase()
        if (!lowerLine.contains(key.toLowerCase() + " ") && !lowerLine.startsWith(key.toLowerCase())) {
            return null
        }
        
        var equalsIndex = line.indexOf("=")
        if (equalsIndex != -1) {
            return line.substring(equalsIndex + 1).trim()
        }
        
        return null
    }
    
    // Clean up a value string (remove quotes, extra whitespace)
    private func cleanValue(value: String): String {
        var cleaned = value.trim()
        if (cleaned.startsWith("\"") && cleaned.endsWith("\"")) {
            cleaned = cleaned.substring(1, cleaned.length() - 1)
        }
        return cleaned
    }
    
    // Split a line into parts while respecting string literals
    private func splitRespectingStrings(line: String): [String] {
        var parts: [String] = []
        var currentPart = ""
        var insideString = false
        var stringChar = '\0'  // Single or double quote
        
        for (i in 0..line.length()) {
            var char = line.charAt(i)
            
            if ((char == '"' || char == '\'') && !isEscaped(line, i)) {
                if (!insideString) {
                    // Starting a string
                    insideString = true
                    stringChar = char
                    if (!currentPart.isEmpty()) {
                        parts.add(currentPart)
                        currentPart = ""
                    }
                } else if (char == stringChar) {
                    // Ending the string
                    insideString = false
                    currentPart += char
                    continue  // Don't process further
                }
            }
            
            if (char == ' ' && !insideString) {
                if (!currentPart.isEmpty()) {
                    parts.add(currentPart)
                    currentPart = ""
                }
            } else {
                currentPart += char
            }
        }
        
        if (!currentPart.isEmpty()) {
            parts.add(currentPart)
        }
        
        return parts
    }
    
    // Check if character at position is escaped
    private func isEscaped(line: String, pos: Int): Bool {
        if (pos == 0) {
            return false
        }
        return line.charAt(pos - 1) == '\\'
    }
}

// Helper class for parse results
class ParseResult<T> {
    var value: T
    var nextIndex: Int
    
    new (value: T, nextIndex: Int) {
        this.value = value
        this.nextIndex = nextIndex
    }
}

// Helper class for attribute values
class PrismaAttributeValue {
    var value: String
    
    new (value: String) {
        this.value = value
    }
}