/*
 * UMI-ORM - Sync Type Enumeration
 *
 * This file defines the SyncType enumeration that specifies different
 * types of synchronization operations: FullSync, IncrementalSync, RealTimeSync.
 */

package umi.orm.core.sync

import std.collections.{Array}
import std.string.{String}
import std.convert.{Int64}
import std.time.{Duration}

/// Sync Type Enumeration
/// Defines the different types of synchronization operations
public enum SyncType {
    case FullSync          // Complete data synchronization
    case IncrementalSync   // Synchronize only changes since last sync
    case RealTimeSync      // Real-time synchronization with low latency
}

/// Extension to provide utility methods for SyncType
extension SyncType {
    /// Get the string representation of the sync type
    public func toString() -> String {
        switch self {
            case .FullSync => return "FullSync"
            case .IncrementalSync => return "IncrementalSync" 
            case .RealTimeSync => return "RealTimeSync"
        }
    }
    
    /// Get a description of the sync type
    public func getDescription() -> String {
        switch self {
            case .FullSync => return "Complete data synchronization - copies all data from source to target"
            case .IncrementalSync => return "Synchronize only changes since the last synchronization"
            case .RealTimeSync => return "Real-time synchronization with low latency for immediate data updates"
        }
    }
    
    /// Check if this sync type requires initial full sync
    public func requiresInitialFullSync() -> Bool {
        switch self {
            case .FullSync, .IncrementalSync => return true
            case .RealTimeSync => return false  // Real-time sync assumes initial sync is already done
        }
    }
    
    /// Check if this sync type is continuous
    public func isContinuous() -> Bool {
        switch self {
            case .FullSync => return false      // One-time sync
            case .IncrementalSync => return false // Periodic sync, not continuous
            case .RealTimeSync => return true   // Continuous real-time sync
        }
    }
    
    /// Get appropriate default batch size for this sync type
    public func getDefaultBatchSize() -> Int64 {
        switch self {
            case .FullSync => return 10000      // Larger batches for efficiency
            case .IncrementalSync => return 1000 // Moderate batch size
            case .RealTimeSync => return 10     // Small batches for low latency
        }
    }
    
    /// Get appropriate default sync interval for this sync type
    public func getDefaultSyncInterval() -> Duration {
        switch self {
            case .FullSync => return Duration.minutes(60)      // Hourly for full syncs
            case .IncrementalSync => return Duration.minutes(5) // Every 5 minutes for incremental
            case .RealTimeSync => return Duration.milliseconds(100) // Every 100ms for real-time
        }
    }
}

/// Sync Type Utilities
public class SyncTypeUtils {
    /// Convert string to SyncType
    public static func fromString(value: String) -> SyncType? {
        switch value.lowercased() {
            case "fullsync" => return .FullSync
            case "full_sync" => return .FullSync
            case "incrementalsync" => return .IncrementalSync
            case "incremental_sync" => return .IncrementalSync
            case "realtimesync" => return .RealTimeSync
            case "real_time_sync" => return .RealTimeSync
            case "full" => return .FullSync
            case "incremental" => return .IncrementalSync
            case "realtime" => return .RealTimeSync
            default => return nil
        }
    }
    
    /// Get all supported sync types
    public static func getAllSyncTypes() -> Array<SyncType> {
        return [.FullSync, .IncrementalSync, .RealTimeSync]
    }
    
    /// Get sync types that are appropriate for initial synchronization
    public static func getInitialSyncTypes() -> Array<SyncType> {
        return [.FullSync]  // Only full sync is appropriate for initial sync
    }
    
    /// Get sync types that are appropriate for ongoing synchronization
    public static func getOngoingSyncTypes() -> Array<SyncType> {
        return [.IncrementalSync, .RealTimeSync]  // Incremental and real-time for ongoing sync
    }
}
