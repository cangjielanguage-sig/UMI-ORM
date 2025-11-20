/*
 * UMI-ORM - Sync Operation Entity
 *
 * This file defines the SyncOperation entity class that represents
 * a data synchronization operation with id, type, source, target, and status.
 */

package umi.orm.core.sync

import std.collections.{Array, HashMap}
import std.string.{String}
import std.convert.{Int32, Int64, Double}
import std.time.{DateTime, Duration}
import umi.orm.core.{Any, Error, Logger}

/// Sync Operation Type
/// Defines the type of synchronization to perform
public enum SyncType {
    case FullSync          // Complete data synchronization
    case IncrementalSync   // Synchronize only changes since last sync
    case RealTimeSync      // Real-time synchronization with low latency
}

/// Sync Operation Status
/// Represents the current status of a synchronization operation
public enum SyncStatus {
    case Pending           // Operation is pending execution
    case InProgress        // Operation is currently in progress
    case Completed         // Operation completed successfully
    case Failed            // Operation failed with errors
    case Cancelled         // Operation was cancelled
    case Paused            // Operation is paused
}

/// Conflict Severity
/// Represents the severity of conflicts detected during synchronization
public enum ConflictSeverity {
    case Low              // Minor conflict, can be auto-resolved
    case Medium           // Moderate conflict, may need user attention
    case High             // Major conflict, requires manual resolution
    case Critical         // Critical conflict, may cause data inconsistency
}

/// Sync Operation Entity
/// Represents a data synchronization operation with all necessary details
public class SyncOperation {
    public var id: String
    public var type: SyncType
    public var source: String          // Source data location/connection string
    public var target: String          // Target data location/connection string
    public var status: SyncStatus      // Current status of the operation
    public var timestamp: DateTime     // When the operation was created/started
    public var lastUpdated: DateTime   // When the status was last updated
    public var conflicts: Array<Conflict>
    public var resolution: ConflictResolutionStrategy?
    public var progress: SyncProgress  // Progress tracking information
    public var options: HashMap<String, Any>  // Additional sync options
    
    public init(
        id: String,
        type: SyncType,
        source: String,
        target: String,
        status: SyncStatus = SyncStatus.Pending,
        timestamp: DateTime = DateTime.now(),
        lastUpdated: DateTime = DateTime.now(),
        conflicts: Array<Conflict> = [],
        resolution: ConflictResolutionStrategy? = nil,
        progress: SyncProgress = SyncProgress(),
        options: HashMap<String, Any> = HashMap<String, Any>()
    ) {
        self.id = id
        self.type = type
        self.source = source
        self.target = target
        self.status = status
        self.timestamp = timestamp
        self.lastUpdated = lastUpdated
        self.conflicts = conflicts
        self.resolution = resolution
        self.progress = progress
        self.options = options
    }
    
    /// Update the status of this sync operation
    public func updateStatus(newStatus: SyncStatus) -> Void {
        self.status = newStatus
        self.lastUpdated = DateTime.now()
    }
    
    /// Add a conflict to this sync operation
    public func addConflict(conflict: Conflict) -> Void {
        self.conflicts.append(conflict)
        self.lastUpdated = DateTime.now()
    }
    
    /// Set the resolution strategy for conflicts
    public func setResolutionStrategy(strategy: ConflictResolutionStrategy) -> Void {
        self.resolution = strategy
        self.lastUpdated = DateTime.now()
    }
    
    /// Get the duration of this operation
    public func getDuration() -> Duration {
        return self.lastUpdated.timeIntervalSince(self.timestamp)
    }
    
    /// Check if this operation is still active
    public func isActive() -> Bool {
        return self.status == SyncStatus.InProgress || self.status == SyncStatus.Pending
    }
    
    /// Check if this operation has completed (successfully or not)
    public func isCompleted() -> Bool {
        return self.status == SyncStatus.Completed || 
               self.status == SyncStatus.Failed || 
               self.status == SyncStatus.Cancelled
    }
}

/// Conflict Resolution Strategy
/// Defines how conflicts should be resolved during synchronization
public enum ConflictResolutionStrategy {
    case LastWriteWins              // Use the most recently modified value
    case SourceWins                 // Always prefer source value
    case TargetWins                 // Always prefer target value
    case Manual                     // Require manual resolution
    case Merge                      // Attempt to merge values intelligently
    case Custom(rule: String)       // Use a custom resolution rule
}

/// Sync Progress Tracking
/// Tracks the progress of a synchronization operation
public class SyncProgress {
    public var totalRecords: Int64 = 0      // Total records to sync
    public var processedRecords: Int64 = 0  // Records processed so far
    public var syncedRecords: Int64 = 0     // Records successfully synced
    public var failedRecords: Int64 = 0     // Records that failed to sync
    public var percentage: Double = 0.0     // Completion percentage (0.0 to 100.0)
    
    public init(
        totalRecords: Int64 = 0,
        processedRecords: Int64 = 0,
        syncedRecords: Int64 = 0,
        failedRecords: Int64 = 0,
        percentage: Double = 0.0
    ) {
        self.totalRecords = totalRecords
        self.processedRecords = processedRecords
        self.syncedRecords = syncedRecords
        self.failedRecords = failedRecords
        self.percentage = percentage
    }
    
    /// Update progress with the number of records processed
    public func updateProgress(processed: Int64, synced: Int64, failed: Int64) -> Void {
        self.processedRecords += processed
        self.syncedRecords += synced
        self.failedRecords += failed
        
        if self.totalRecords > 0 {
            self.percentage = (Double(self.syncedRecords + self.failedRecords) / Double(self.totalRecords)) * 100.0
        }
    }
    
    /// Set the total number of records (for calculating percentage)
    public func setTotalRecords(count: Int64) -> Void {
        self.totalRecords = count
        if self.totalRecords > 0 {
            self.percentage = (Double(self.syncedRecords + self.failedRecords) / Double(self.totalRecords)) * 100.0
        }
    }
    
    /// Get the number of remaining records
    public func getRemainingRecords() -> Int64 {
        return self.totalRecords - self.processedRecords
    }
    
    /// Get the success rate as a percentage
    public func getSuccessRate() -> Double {
        if self.processedRecords == 0 {
            return 0.0
        }
        return (Double(self.syncedRecords) / Double(self.processedRecords)) * 100.0
    }
}

/// Conflict Entity
/// Represents a conflict detected during synchronization
public class Conflict {
    public var id: String
    public var field: String              // The field that has conflicting values
    public var sourceValue: Any           // Value from source
    public var targetValue: Any           // Value from target
    public var timestamp: DateTime        // When conflict was detected
    public var severity: ConflictSeverity // Severity of the conflict
    public var description: String        // Description of the conflict
    public var resolved: Bool = false     // Whether the conflict has been resolved
    public var resolutionValue: Any?      // Value chosen after resolution
    
    public init(
        id: String,
        field: String,
        sourceValue: Any,
        targetValue: Any,
        timestamp: DateTime = DateTime.now(),
        severity: ConflictSeverity = ConflictSeverity.Medium,
        description: String = "",
        resolved: Bool = false,
        resolutionValue: Any? = nil
    ) {
        self.id = id
        self.field = field
        self.sourceValue = sourceValue
        self.targetValue = targetValue
        self.timestamp = timestamp
        self.severity = severity
        self.description = description
        self.resolved = resolved
        self.resolutionValue = resolutionValue
    }
    
    /// Mark this conflict as resolved with a specific value
    public func resolveWithValue(value: Any) -> Void {
        self.resolved = true
        self.resolutionValue = value
    }
    
    /// Mark this conflict as resolved by choosing the source value
    public func resolveWithSource() -> Void {
        self.resolved = true
        self.resolutionValue = self.sourceValue
    }
    
    /// Mark this conflict as resolved by choosing the target value
    public func resolveWithTarget() -> Void {
        self.resolved = true
        self.resolutionValue = self.targetValue
    }
    
    /// Check if this conflict is critical
    public func isCritical() -> Bool {
        return self.severity == ConflictSeverity.Critical
    }
    
    /// Get a string representation of the conflict
    public func toString() -> String {
        return "Conflict(id: \(self.id), field: \(self.field), sourceValue: \(self.sourceValue), targetValue: \(self.targetValue), severity: \(self.severity))"
    }
}

/// Sync Configuration
/// Configuration settings for a synchronization operation
public class SyncConfig {
    public var batchSize: Int64 = 1000           // Number of records to sync in each batch
    public var maxRetries: Int32 = 3             // Maximum number of retry attempts
    public var conflictResolution: ConflictResolutionStrategy = .LastWriteWins
    public var enableConflictLogging: Bool = true
    public var syncTimeout: Duration = Duration.seconds(300)  // 5 minutes timeout
    public var networkTimeout: Duration = Duration.seconds(30) // 30 seconds network timeout
    public var enableProgressTracking: Bool = true
    public var tablesToSync: Array<String>? = nil // Specific tables to sync (nil means all)
    public var syncDirection: SyncDirection = .Bidirectional
    
    public init() {}
}

/// Sync Direction
/// Defines the direction of data synchronization
public enum SyncDirection {
    case SourceToTarget    // Sync from source to target only
    case TargetToSource    // Sync from target to source only
    case Bidirectional     // Sync in both directions
}

/// Change Type for incremental sync
public enum ChangeType {
    case Insert
    case Update
    case Delete
}

/// Change Record for incremental sync
public class ChangeRecord {
    public let tableName: String
    public let recordId: String
    public let changeType: ChangeType
    public let oldValue: HashMap<String, Any>?
    public let newValue: HashMap<String, Any>
    public let timestamp: DateTime
    public let sourceConnectionString: String

    public init(
        tableName: String,
        recordId: String,
        changeType: ChangeType,
        newValue: HashMap<String, Any>,
        sourceConnectionString: String,
        oldValue: HashMap<String, Any>? = nil,
        timestamp: DateTime = DateTime.now()
    ) {
        self.tableName = tableName
        self.recordId = recordId
        self.changeType = changeType
        self.oldValue = oldValue
        self.newValue = newValue
        self.timestamp = timestamp
        self.sourceConnectionString = sourceConnectionString
    }
}
