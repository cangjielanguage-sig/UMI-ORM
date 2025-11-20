/*
 * UMI-ORM - Conflict Entity
 *
 * This file defines the Conflict entity class that represents
 * conflicts detected during data synchronization operations.
 */

package umi.orm.core.sync

import std.collections.{Array}
import std.string.{String}
import std.convert.{Int64, Double}
import std.time.{DateTime, Duration}
import umi.orm.core.{Any}

/// Conflict Severity
/// Represents the severity of conflicts detected during synchronization
public enum ConflictSeverity {
    case Low              // Minor conflict, can be auto-resolved
    case Medium           // Moderate conflict, may need user attention
    case High             // Major conflict, requires manual resolution
    case Critical         // Critical conflict, may cause data inconsistency
}

/// Conflict Resolution Status
/// Status of conflict resolution
public enum ConflictResolutionStatus {
    case Pending          // Resolution is pending
    case Resolved         // Conflict has been resolved
    case Unresolved       // Conflict remains unresolved
    case Escalated        // Conflict has been escalated for manual handling
}

/// Conflict Entity
/// Represents a conflict detected during synchronization with field, values, timestamp, and severity
public class Conflict {
    public var id: String
    public var field: String                    // The field that has conflicting values
    public var sourceValue: Any                 // Value from source
    public var targetValue: Any                 // Value from target
    public var timestamp: DateTime              // When conflict was detected
    public var severity: ConflictSeverity       // Severity of the conflict
    public var description: String              // Description of the conflict
    public var resolved: Bool = false           // Whether the conflict has been resolved
    public var resolutionValue: Any?            // Value chosen after resolution
    public var resolutionStatus: ConflictResolutionStatus = .Pending
    public var resolutionTimestamp: DateTime?   // When conflict was resolved (if resolved)
    public var resolver: String?                // Who/what resolved the conflict
    public var resolutionNotes: String = ""     // Notes about how the conflict was resolved
    
    public init(
        id: String,
        field: String,
        sourceValue: Any,
        targetValue: Any,
        timestamp: DateTime = DateTime.now(),
        severity: ConflictSeverity = ConflictSeverity.Medium,
        description: String = "",
        resolved: Bool = false,
        resolutionValue: Any? = nil,
        resolutionStatus: ConflictResolutionStatus = .Pending,
        resolutionTimestamp: DateTime? = nil,
        resolver: String? = nil,
        resolutionNotes: String = ""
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
        self.resolutionStatus = resolutionStatus
        self.resolutionTimestamp = resolutionTimestamp
        self.resolver = resolver
        self.resolutionNotes = resolutionNotes
    }
    
    /// Mark this conflict as resolved with a specific value
    public func resolveWithValue(value: Any, by resolver: String? = nil, notes: String = "") -> Void {
        self.resolved = true
        self.resolutionValue = value
        self.resolutionStatus = .Resolved
        self.resolutionTimestamp = DateTime.now()
        self.resolver = resolver
        self.resolutionNotes = notes
    }
    
    /// Mark this conflict as resolved by choosing the source value
    public func resolveWithSource(by resolver: String? = nil, notes: String = "") -> Void {
        self.resolveWithValue(value: self.sourceValue, by: resolver, notes: notes)
    }
    
    /// Mark this conflict as resolved by choosing the target value
    public func resolveWithTarget(by resolver: String? = nil, notes: String = "") -> Void {
        self.resolveWithValue(value: self.targetValue, by: resolver, notes: notes)
    }
    
    /// Mark this conflict as unresolved
    public func markAsUnresolved() -> Void {
        self.resolved = false
        self.resolutionStatus = .Unresolved
        self.resolutionTimestamp = nil
        self.resolver = nil
        self.resolutionValue = nil
        self.resolutionNotes = ""
    }
    
    /// Escalate this conflict for manual handling
    public func escalate(by resolver: String? = nil, notes: String = "") -> Void {
        self.resolutionStatus = .Escalated
        self.resolver = resolver
        if !notes.isEmpty {
            self.resolutionNotes = notes
        }
    }
    
    /// Check if this conflict is critical
    public func isCritical() -> Bool {
        return self.severity == ConflictSeverity.Critical
    }
    
    /// Check if this conflict is high or critical severity
    public func isHighSeverity() -> Bool {
        return self.severity == ConflictSeverity.High || self.severity == ConflictSeverity.Critical
    }
    
    /// Check if this conflict is resolved
    public func isResolved() -> Bool {
        return self.resolved
    }
    
    /// Get the age of this conflict
    public func getAge() -> Duration {
        return DateTime.now().timeIntervalSince(self.timestamp)
    }
    
    /// Get a string representation of the conflict
    public func toString() -> String {
        return "Conflict(id: \(self.id), field: \(self.field), sourceValue: \(self.sourceValue), targetValue: \(self.targetValue), severity: \(self.severity), resolved: \(self.resolved))"
    }
    
    /// Get a detailed string representation of the conflict
    public func toDetailedString() -> String {
        var details = "Conflict Details:\n"
        details += "  ID: \(self.id)\n"
        details += "  Field: \(self.field)\n"
        details += "  Source Value: \(self.sourceValue)\n"
        details += "  Target Value: \(self.targetValue)\n"
        details += "  Timestamp: \(self.timestamp)\n"
        details += "  Severity: \(self.severity)\n"
        details += "  Description: \(self.description)\n"
        details += "  Resolved: \(self.resolved)\n"
        
        if self.resolved {
            details += "  Resolution Value: \(self.resolutionValue ?? "nil")\n"
            details += "  Resolution Timestamp: \(self.resolutionTimestamp ?? DateTime(0))\n"
            details += "  Resolver: \(self.resolver ?? "nil")\n"
            details += "  Resolution Notes: \(self.resolutionNotes)\n"
        }
        
        return details
    }
}

/// Conflict Utilities
public class ConflictUtils {
    /// Create a conflict with low severity for minor differences
    public static func createLowSeverityConflict(
        id: String,
        field: String,
        sourceValue: Any,
        targetValue: Any,
        description: String = ""
    ) -> Conflict {
        return Conflict(
            id: id,
            field: field,
            sourceValue: sourceValue,
            targetValue: targetValue,
            severity: .Low,
            description: description
        )
    }
    
    /// Create a conflict with medium severity for moderate differences
    public static func createMediumSeverityConflict(
        id: String,
        field: String,
        sourceValue: Any,
        targetValue: Any,
        description: String = ""
    ) -> Conflict {
        return Conflict(
            id: id,
            field: field,
            sourceValue: sourceValue,
            targetValue: targetValue,
            severity: .Medium,
            description: description
        )
    }
    
    /// Create a conflict with high severity for major differences
    public static func createHighSeverityConflict(
        id: String,
        field: String,
        sourceValue: Any,
        targetValue: Any,
        description: String = ""
    ) -> Conflict {
        return Conflict(
            id: id,
            field: field,
            sourceValue: sourceValue,
            targetValue: targetValue,
            severity: .High,
            description: description
        )
    }
    
    /// Create a conflict with critical severity for critical differences
    public static func createCriticalSeverityConflict(
        id: String,
        field: String,
        sourceValue: Any,
        targetValue: Any,
        description: String = ""
    ) -> Conflict {
        return Conflict(
            id: id,
            field: field,
            sourceValue: sourceValue,
            targetValue: targetValue,
            severity: .Critical,
            description: description
        )
    }
    
    /// Compare two values to detect conflicts
    public static func detectConflict(
        id: String,
        field: String,
        sourceValue: Any,
        targetValue: Any,
        description: String = ""
    ) -> Conflict? {
        // Simple comparison - in practice, you might need more sophisticated comparison logic
        // depending on the data types involved
        
        if sourceValue != targetValue {
            // Determine severity based on the type of data and difference
            let severity = determineConflictSeverity(sourceValue: sourceValue, targetValue: targetValue)
            return Conflict(
                id: id,
                field: field,
                sourceValue: sourceValue,
                targetValue: targetValue,
                severity: severity,
                description: description
            )
        }
        
        return nil  // No conflict detected
    }
    
    /// Determine conflict severity based on the values
    private static func determineConflictSeverity(sourceValue: Any, targetValue: Any) -> ConflictSeverity {
        // This is a simplified approach - in a real implementation, you'd want more 
        // sophisticated logic based on the types of data and business rules
        switch (sourceValue, targetValue) {
            case (let s as String, let t as String):
                // Check if the difference is just whitespace or case
                if s.lowercased().trimmingCharacters(in: .whitespaces) == t.lowercased().trimmingCharacters(in: .whitespaces) {
                    return .Low  // Minor formatting difference
                }
            case (let s as DateTime, let t as DateTime):
                // Check if timestamps are very close (within a tolerance)
                let timeDiff = abs(s.timeIntervalSince(t))
                if timeDiff < 1000 {  // Less than 1 second difference
                    return .Low  // Minor timing difference
                }
            case (let s as Bool, let t as Bool):
                if s != t {
                    // Boolean conflicts might be critical depending on the field
                    return .High
                }
            default:
                break
        }
        
        // For all other cases, assume medium severity
        return .Medium
    }
    
    /// Filter conflicts by severity
    public static func filterBySeverity(conflicts: Array<Conflict>, severity: ConflictSeverity) -> Array<Conflict> {
        return conflicts.filter { $0.severity == severity }
    }
    
    /// Filter conflicts by resolution status
    public static func filterByResolutionStatus(conflicts: Array<Conflict>, status: ConflictResolutionStatus) -> Array<Conflict> {
        return conflicts.filter { $0.resolutionStatus == status }
    }
    
    /// Get statistics about conflicts
    public static func getConflictStats(conflicts: Array<Conflict>) -> ConflictStats {
        var stats = ConflictStats()
        
        for conflict in conflicts {
            switch conflict.severity {
                case .Low => stats.lowSeverity += 1
                case .Medium => stats.mediumSeverity += 1
                case .High => stats.highSeverity += 1
                case .Critical => stats.criticalSeverity += 1
            }
            
            switch conflict.resolutionStatus {
                case .Pending => stats.pending += 1
                case .Resolved => stats.resolved += 1
                case .Unresolved => stats.unresolved += 1
                case .Escalated => stats.escalated += 1
            }
        }
        
        stats.total = Int64(conflicts.count)
        return stats
    }
}

/// Conflict Statistics
public class ConflictStats {
    public var total: Int64 = 0
    public var lowSeverity: Int64 = 0
    public var mediumSeverity: Int64 = 0
    public var highSeverity: Int64 = 0
    public var criticalSeverity: Int64 = 0
    public var pending: Int64 = 0
    public var resolved: Int64 = 0
    public var unresolved: Int64 = 0
    public var escalated: Int64 = 0
    
    public func getUnresolvedCount() -> Int64 {
        return self.unresolved + self.pending
    }
    
    public func getResolvedPercentage() -> Double {
        if self.total == 0 {
            return 0.0
        }
        return (Double(self.resolved) / Double(self.total)) * 100.0
    }
    
    public func getHighSeverityPercentage() -> Double {
        if self.total == 0 {
            return 0.0
        }
        return (Double(self.highSeverity + self.criticalSeverity) / Double(self.total)) * 100.0
    }
}
