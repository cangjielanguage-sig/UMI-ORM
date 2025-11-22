package umi.models

import std.time.DateTime
// PullOperation model
// Represents the operation of pulling database schema to generate Prisma-compatible schema definition

class PullOperation {
    var sourceConnection: DatabaseConnection                    // Connection to source database
    var outputSchema: PrismaCompatibleSchemaDefinition?       // Generated Prisma-compatible schema definition
    var prismaCompatibleOptions: PullOptions?                 // Additional pull operation options matching Prisma parameters
    var startTime: DateTime?                                  // When the operation started
    var endTime: DateTime?                                    // When the operation ended
    var status: PullStatus                                     // Current status of the operation
    var errorMessage: String?                                 // Error message if operation failed

    new (sourceConnection: DatabaseConnection) {
        this.sourceConnection = sourceConnection
        this.status = PullStatus.PENDING
    }

    // Initialize the pull operation
    func startPull(): Bool {
        if (this.status != PullStatus.PENDING) {
            return false  // Operation already started
        }
        
        this.startTime = DateTime.now()
        this.status = PullStatus.RUNNING
        return true
    }

    // Complete the pull operation successfully
    func completePull(outputSchema: PrismaCompatibleSchemaDefinition): Bool {
        if (this.status != PullStatus.RUNNING) {
            return false  // Operation not running
        }
        
        this.outputSchema = outputSchema
        this.endTime = DateTime.now()
        this.status = PullStatus.COMPLETED
        return true
    }

    // Fail the pull operation
    func failPull(errorMessage: String): Bool {
        if (this.status != PullStatus.RUNNING) {
            return false  // Operation not running
        }
        
        this.errorMessage = errorMessage
        this.endTime = DateTime.now()
        this.status = PullStatus.FAILED
        return true
    }
    
    // Validation method to check if pull operation is valid
    func validate(): Bool {
        // sourceConnection must be valid and accessible
        if (!this.sourceConnection.validate()) {
            return false
        }
        
        // options must be compatible with Prisma's pull command parameters (if provided)
        if (this.prismaCompatibleOptions != null) {
            if (!this.prismaCompatibleOptions!.validate()) {
                return false
            }
        }
        
        // outputSchema must have valid file path with .prisma extension (when exists)
        if (this.outputSchema != null) {
            if (!this.outputSchema!.fileName.endsWith(".prisma") && 
                !this.outputSchema!.fileName.endsWith(".umi")) {
                return false
            }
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
        return this.status == PullStatus.RUNNING
    }
    
    // Check if the operation completed successfully
    func isCompleted(): Bool {
        return this.status == PullStatus.COMPLETED
    }
    
    // Check if the operation failed
    func isFailed(): Bool {
        return this.status == PullStatus.FAILED
    }
    
    // Get the status as a string
    func getStatusString(): String {
        switch (this.status) {
            case PullStatus.PENDING: return "PENDING"
            case PullStatus.RUNNING: return "RUNNING"
            case PullStatus.COMPLETED: return "COMPLETED"
            case PullStatus.FAILED: return "FAILED"
            default: return "UNKNOWN"
        }
    }
    
    // Set the pull options
    func setOptions(options: PullOptions) {
        this.prismaCompatibleOptions = options
    }
    
    // Get a summary of the pull operation
    func getSummary(): String {
        var summary = "Pull operation from " + this.sourceConnection.getSafeConnectionUrl() + "\n"
        summary += "Status: " + this.getStatusString() + "\n"
        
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
        
        if (this.outputSchema != null) {
            summary += "Output schema: " + this.outputSchema!.fileName + "\n"
            summary += "Models count: " + this.outputSchema!.models.length() + "\n"
        }
        
        return summary
    }
}

// Enum for pull operation status
enum PullStatus {
    PENDING,    // Operation created but not started
    RUNNING,    // Operation is in progress
    COMPLETED,  // Operation completed successfully
    FAILED      // Operation failed
}