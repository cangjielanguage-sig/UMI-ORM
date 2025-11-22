package umi.models
// PrismaCompatibleSchemaDefinition model
// Represents a Prisma-compatible schema definition with annotations
import std.time.DateTime

class PrismaCompatibleSchemaDefinition {
    var fileName: String  // Path to the schema definition file (e.g., schema.prisma)
    var content: String   // The actual Prisma-compatible schema content
    var version: String?  // Version of the schema format
    var createdAt: DateTime  // When the schema was created
    var updatedAt: DateTime? // When the schema was last modified
    var models: [PrismaModelDefinition]  // Collection of model definitions in the schema
    var datasource: PrismaDatasourceDefinition  // Database connection configuration
    var generators: [PrismaGeneratorDefinition]?  // Code generation configurations

    new (fileName: String, content: String, createdAt: DateTime, models: [PrismaModelDefinition], 
         datasource: PrismaDatasourceDefinition) {
        this.fileName = fileName
        this.content = content
        this.createdAt = createdAt
        this.models = models
        this.datasource = datasource
        
        // Initialize with defaults
        this.version = null
        this.updatedAt = null
        this.generators = null
    }

    // Validation method to check if schema definition is valid
    func validate(): Bool {
        // fileName must have .prisma or .umi extension
        if (!this.fileName.endsWith(".prisma") && !this.fileName.endsWith(".umi")) {
            return false
        }
        
        // content must follow Prisma schema format with annotations (basic check)
        if (this.content.isEmpty()) {
            return false
        }
        
        // models array must not be empty
        if (this.models.isEmpty()) {
            return false
        }
        
        // datasource must be properly configured with required fields
        if (this.datasource == null) {
            return false
        }
        
        return true
    }
    
    // Update the updated timestamp
    func updateTimestamp() {
        this.updatedAt = DateTime.now()
    }
}