package umi.models

import std.time.DateTime

// PushOperation model
// Represents the operation of pushing schema changes to a database from a Prisma-compatible schema definition

class PushOperation {
    var targetConnection: DatabaseConnection                    // Connection to target database
    var inputSchema: PrismaCompatibleSchemaDefinition          // Prisma-compatible schema to apply to database
    var prismaCompatibleOptions: PushOptions?                  // Additional push operation options matching Prisma parameters
    var isDryRun: Bool                                         // Whether this is a dry-run operation
    var startTime: DateTime?                                   // When the operation started
    var endTime: DateTime?                                     // When the operation ended
    var status: PushStatus                                      // Current status of the operation
    var errorMessage: String?                                  // Error message if operation failed
    var appliedChanges: [String]?                              // List of changes that were applied

    new (targetConnection: DatabaseConnection, inputSchema: PrismaCompatibleSchemaDefinition) {
        this.targetConnection = targetConnection
        this.inputSchema = inputSchema
        this.status = PushStatus.PENDING
        this.isDryRun = false
    }

    // Initialize the push operation
    func startPush(): Bool {
        if (this.status != PushStatus.PENDING) {
            return false  // Operation already started
        }
        
        this.startTime = DateTime.now()
        this.status = PushStatus.RUNNING
        return true
    }

    // Complete the push operation successfully
    func completePush(appliedChanges: [String]? = null): Bool {
        if (this.status != PushStatus.RUNNING) {
            return false  // Operation not running
        }
        
        this.appliedChanges = appliedChanges
        this.endTime = DateTime.now()
        this.status = PushStatus.COMPLETED
        return true
    }

    // Fail the push operation
    func failPush(errorMessage: String): Bool {
        if (this.status != PushStatus.RUNNING) {
            return false  // Operation not running
        }
        
        this.errorMessage = errorMessage
        this.endTime = DateTime.now()
        this.status = PushStatus.FAILED
        return true
    }
    
    // Validation method to check if push operation is valid
    func validate(): Bool {
        // targetConnection must be valid and accessible
        if (!this.targetConnection.validate()) {
            return false
        }
        
        // inputSchema must be valid
        if (this.inputSchema == null) {
            return false
        }
        
        // inputSchema must be valid according to schema validator
        var validator = new SchemaValidator()
        var validation = validator.validateSchema(this.inputSchema)
        if (!validation.isValid) {
            return false
        }
        
        // options must be compatible with Prisma's push command parameters (if provided)
        if (this.prismaCompatibleOptions != null) {
            if (!this.prismaCompatibleOptions!.validate()) {
                return false
            }
        }
        
        // If not a dry run, check if the database connection is writable
        if (!this.isDryRun) {
            // In a real implementation, we'd check if we have write permissions
            // For now, we'll assume connection validation covers this
        }
        
        return true
    }
    
    // Get the duration of the operation in seconds
    func getDuration(): Int? {
        if (this.startTime == null || this.endTime == null) {
            return null
        }
        
        // Calculate duration in seconds
        var startMillis = this.startTime!.toMillis()
        var endMillis = this.endTime!.toMillis()
        return ((endMillis - startMillis) / 1000).toInt()
    }
    
    // Check if the operation is still running
    func isRunning(): Bool {
        return this.status == PushStatus.RUNNING
    }
    
    // Check if the operation completed successfully
    func isCompleted(): Bool {
        return this.status == PushStatus.COMPLETED
    }
    
    // Check if the operation failed
    func isFailed(): Bool {
        return this.status == PushStatus.FAILED
    }
    
    // Check if this is a dry run
    func isDryRunOperation(): Bool {
        return this.isDryRun
    }
    
    // Get the status as a string
    func getStatusString(): String {
        switch (this.status) {
            case PushStatus.PENDING: return "PENDING"
            case PushStatus.RUNNING: return "RUNNING"
            case PushStatus.COMPLETED: return "COMPLETED"
            case PushStatus.FAILED: return "FAILED"
            default: return "UNKNOWN"
        }
    }
    
    // Set the push options
    func setOptions(options: PushOptions) {
        this.prismaCompatibleOptions = options
    }
    
    // Set dry run mode
    func setDryRun(dryRun: Bool) {
        this.isDryRun = dryRun
    }
    
    // Get a summary of the push operation
    func getSummary(): String {
        var summary = "Push operation to " + this.targetConnection.getSafeConnectionUrl() + "\n"
        summary += "Status: " + this.getStatusString() + "\n"
        summary += "Dry run: " + this.isDryRun + "\n"
        
        if (this.startTime != null) {
            summary += "Started: " + this.startTime!.toString() + "\n"
        }
        
        if (this.endTime != null) {
            summary += "Ended: " + this.endTime!.toString() + "\n"
        }
        
        if (this.getDuration() != null) {
            summary += "Duration: " + this.getDuration()! + " seconds\n"
        }
        
        if (this.errorMessage != null) {
            summary += "Error: " + this.errorMessage! + "\n"
        }
        
        if (this.appliedChanges != null) {
            summary += "Applied changes: " + this.appliedChanges!.length() + "\n"
            for (change in this.appliedChanges!) {
                summary += "  - " + change + "\n"
            }
        }
        
        return summary
    }
    
    // Compare the input schema with the current database schema
    func compareSchema(): SchemaDiff? {
        // In a real implementation, this would connect to the database, 
        // extract the current schema, and compare it with this.inputSchema
        // For this placeholder, we'll return null
        
        return null
    }
}

// Enum for push operation status
enum PushStatus {
    PENDING,    // Operation created but not started
    RUNNING,    // Operation is in progress
    COMPLETED,  // Operation completed successfully
    FAILED      // Operation failed
}

// Class to represent differences between schemas
class SchemaDiff {
    var addedTables: [String]
    var removedTables: [String]
    var modifiedTables: [ModifiedTableDiff]
    var addedColumns: Map<String, [String]>  // tableName -> [columnNames]
    var removedColumns: Map<String, [String]>  // tableName -> [columnNames]
    var modifiedColumns: Map<String, [ModifiedColumnDiff]>  // tableName -> [columnDiffs]
    
    new () {
        this.addedTables = []
        this.removedTables = []
        this.modifiedTables = []
        this.addedColumns = new Map<String, [String]>()
        this.removedColumns = new Map<String, [String]>()
        this.modifiedColumns = new Map<String, [ModifiedColumnDiff]>()
    }
}

// Class to represent differences in a table
class ModifiedTableDiff {
    var tableName: String
    var addedColumns: [String]
    var removedColumns: [String]
    var modifiedColumns: [ModifiedColumnDiff]
    var warnings: [String]?
    
    new (tableName: String) {
        this.tableName = tableName
        this.addedColumns = []
        this.removedColumns = []
        this.modifiedColumns = []
    }
}

// Class to represent differences in a column
class ModifiedColumnDiff {
    var columnName: String
    var oldDefinition: String
    var newDefinition: String
    var potentialDataLoss: Bool
    
    new (columnName: String, oldDefinition: String, newDefinition: String) {
        this.columnName = columnName
        this.oldDefinition = oldDefinition
        this.newDefinition = newDefinition
        this.potentialDataLoss = false
    }
}