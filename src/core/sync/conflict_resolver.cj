/*
 * UMI-ORM - Conflict Resolution Strategies
 *
 * This file implements conflict resolution strategies for handling
 * conflicts during data synchronization, with a focus on Last-Write-Wins strategy.
 */

package umi.orm.core.sync.conflict_resolver

import std.collections.{Array, HashMap}
import std.string.{String}
import std.convert.{Int64}
import std.time.{DateTime}
import umi.orm.core.sync.{Conflict}

/// Conflict Resolution Context
/// Provides context for conflict resolution including source/target info
public class ConflictResolutionContext {
    public let sourceTimestamp: DateTime?
    public let targetTimestamp: DateTime?
    public let sourceData: Any?
    public let targetData: Any?
    public let fieldName: String
    public let conflictId: String
    
    public init(
        sourceTimestamp: DateTime?,
        targetTimestamp: DateTime?,
        sourceData: Any?,
        targetData: Any?,
        fieldName: String,
        conflictId: String
    ) {
        self.sourceTimestamp = sourceTimestamp
        self.targetTimestamp = targetTimestamp
        self.sourceData = sourceData
        self.targetData = targetData
        self.fieldName = fieldName
        self.conflictId = conflictId
    }
}

/// Conflict Resolution Strategy Interface
/// Defines the interface for all conflict resolution strategies
public interface ConflictResolutionStrategy {
    func resolve(context: ConflictResolutionContext) -> ConflictResolutionResult
    func getName() -> String
    func getDescription() -> String
}

/// Conflict Resolution Result
/// Represents the result of a conflict resolution operation
public class ConflictResolutionResult {
    public let resolvedValue: Any?
    public let strategyUsed: String
    public let notes: String
    public let timestamp: DateTime
    
    public init(resolvedValue: Any?, strategyUsed: String, notes: String = "", timestamp: DateTime = DateTime.now()) {
        self.resolvedValue = resolvedValue
        self.strategyUsed = strategyUsed
        self.notes = notes
        self.timestamp = timestamp
    }
}

/// Last Write Wins Conflict Resolution Strategy
/// Resolves conflicts by using the value with the more recent timestamp
public class LastWriteWinsStrategy : ConflictResolutionStrategy {
    public func resolve(context: ConflictResolutionContext) -> ConflictResolutionResult {
        // Check if timestamps are available
        if let sourceTs = context.sourceTimestamp, let targetTs = context.targetTimestamp {
            if sourceTs > targetTs {
                return ConflictResolutionResult(
                    resolvedValue: context.sourceData,
                    strategyUsed: "LastWriteWins",
                    notes: "Source timestamp (\(sourceTs)) is more recent than target timestamp (\(targetTs))"
                )
            } else if targetTs > sourceTs {
                return ConflictResolutionResult(
                    resolvedValue: context.targetData,
                    strategyUsed: "LastWriteWins",
                    notes: "Target timestamp (\(targetTs)) is more recent than source timestamp (\(sourceTs))"
                )
            } else {
                // Timestamps are equal, use source as default
                return ConflictResolutionResult(
                    resolvedValue: context.sourceData,
                    strategyUsed: "LastWriteWins",
                    notes: "Equal timestamps, using source value by default"
                )
            }
        } else if context.sourceTimestamp != nil {
            // Only source has timestamp
            return ConflictResolutionResult(
                resolvedValue: context.sourceData,
                strategyUsed: "LastWriteWins",
                notes: "Only source has timestamp, using source value"
            )
        } else if context.targetTimestamp != nil {
            // Only target has timestamp
            return ConflictResolutionResult(
                resolvedValue: context.targetData,
                strategyUsed: "LastWriteWins",
                notes: "Only target has timestamp, using target value"
            )
        } else {
            // No timestamps available, use source as default
            return ConflictResolutionResult(
                resolvedValue: context.sourceData,
                strategyUsed: "LastWriteWins",
                notes: "No timestamps available, using source value by default"
            )
        }
    }
    
    public func getName() -> String {
        return "LastWriteWins"
    }
    
    public func getDescription() -> String {
        return "Resolves conflicts by choosing the value with the most recent timestamp, falling back to source value if timestamps are equal or unavailable."
    }
}

/// Source Wins Conflict Resolution Strategy
/// Always resolves conflicts by choosing the source value
public class SourceWinsStrategy : ConflictResolutionStrategy {
    public func resolve(context: ConflictResolutionContext) -> ConflictResolutionResult {
        return ConflictResolutionResult(
            resolvedValue: context.sourceData,
            strategyUsed: "SourceWins",
            notes: "Using source value as per SourceWins strategy"
        )
    }
    
    public func getName() -> String {
        return "SourceWins"
    }
    
    public func getDescription() -> String {
        return "Always resolves conflicts by choosing the source value, regardless of timestamps or other factors."
    }
}

/// Target Wins Conflict Resolution Strategy
/// Always resolves conflicts by choosing the target value
public class TargetWinsStrategy : ConflictResolutionStrategy {
    public func resolve(context: ConflictResolutionContext) -> ConflictResolutionResult {
        return ConflictResolutionResult(
            resolvedValue: context.targetData,
            strategyUsed: "TargetWins",
            notes: "Using target value as per TargetWins strategy"
        )
    }
    
    public func getName() -> String {
        return "TargetWins"
    }
    
    public func getDescription() -> String {
        return "Always resolves conflicts by choosing the target value, regardless of timestamps or other factors."
    }
}

/// Manual Resolution Strategy
/// Indicates that the conflict should be resolved manually
public class ManualResolutionStrategy : ConflictResolutionStrategy {
    public func resolve(context: ConflictResolutionContext) -> ConflictResolutionResult {
        return ConflictResolutionResult(
            resolvedValue: nil,
            strategyUsed: "Manual",
            notes: "Conflict marked for manual resolution - no automatic resolution performed"
        )
    }
    
    public func getName() -> String {
        return "Manual"
    }
    
    public func getDescription() -> String {
        return "Marks the conflict for manual resolution by a human operator."
    }
}

/// Merge Conflict Resolution Strategy
/// Attempts to intelligently merge values from source and target
public class MergeResolutionStrategy : ConflictResolutionStrategy {
    public func resolve(context: ConflictResolutionContext) -> ConflictResolutionResult {
        // Attempt to merge values based on their types
        let mergedValue = tryMergeValues(source: context.sourceData, target: context.targetData)
        
        return ConflictResolutionResult(
            resolvedValue: mergedValue,
            strategyUsed: "Merge",
            notes: mergedValue != nil ? "Values were successfully merged" : "Could not merge values, returning source"
        )
    }
    
    private func tryMergeValues(source: Any?, target: Any?) -> Any? {
        // This is a simplified implementation - in practice you'd have more sophisticated merging logic
        // based on the data types and structure
        
        // If both are strings, you might concatenate or use more elaborate logic
        if let sourceStr = source as? String, let targetStr = target as? String {
            // For string values, you might want to implement specific logic
            // Here we'll return the source as a default
            return sourceStr
        }
        
        // If both are arrays, you might merge them
        if let sourceArr = source as? Array<Any>, let targetArr = target as? Array<Any> {
            // Simple append logic - in practice might be more complex
            var merged = sourceArr
            for item in targetArr {
                if !merged.contains(item) {
                    merged.append(item)
                }
            }
            return merged
        }
        
        // If both are dictionaries/objects, you might merge them
        if let sourceDict = source as? HashMap<String, Any>, let targetDict = target as? HashMap<String, Any> {
            var merged = sourceDict
            for (key, value) in targetDict {
                if !merged.containsKey(key) {
                    merged[key] = value
                }
            }
            return merged
        }
        
        // For other types, default to source wins
        return source
    }
    
    public func getName() -> String {
        return "Merge"
    }
    
    public func getDescription() -> String {
        return "Attempts to intelligently merge values from source and target based on their data types."
    }
}

/// Conflict Resolver Service
/// Manages conflict resolution strategies and provides resolution services
public class ConflictResolverService {
    private var strategies: HashMap<String, ConflictResolutionStrategy>
    
    public init() {
        self.strategies = HashMap<String, ConflictResolutionStrategy>()
        self.registerDefaultStrategies()
    }
    
    /// Register a conflict resolution strategy
    public func registerStrategy(strategy: ConflictResolutionStrategy) -> Void {
        self.strategies[strategy.getName()] = strategy
    }
    
    /// Get a registered conflict resolution strategy by name
    public func getStrategy(name: String) -> ConflictResolutionStrategy? {
        return self.strategies[name]
    }
    
    /// Resolve a conflict using the specified strategy
    public func resolveConflict(
        strategyName: String,
        context: ConflictResolutionContext
    ) -> ConflictResolutionResult? {
        if let strategy = self.strategies[strategyName] {
            return strategy.resolve(context: context)
        }
        return nil
    }
    
    /// Register default strategies
    private func registerDefaultStrategies() {
        self.registerStrategy(strategy: LastWriteWinsStrategy())
        self.registerStrategy(strategy: SourceWinsStrategy())
        self.registerStrategy(strategy: TargetWinsStrategy())
        self.registerStrategy(strategy: ManualResolutionStrategy())
        self.registerStrategy(strategy: MergeResolutionStrategy())
    }
    
    /// Get all registered strategy names
    public func getStrategyNames() -> Array<String> {
        return self.strategies.keys()
    }
    
    /// Create a resolution context from source and target values
    public func createContext(
        sourceValue: Any,
        targetValue: Any,
        sourceTimestamp: DateTime? = nil,
        targetTimestamp: DateTime? = nil,
        fieldName: String = "unknown",
        conflictId: String = "unknown"
    ) -> ConflictResolutionContext {
        return ConflictResolutionContext(
            sourceTimestamp: sourceTimestamp,
            targetTimestamp: targetTimestamp,
            sourceData: sourceValue,
            targetData: targetValue,
            fieldName: fieldName,
            conflictId: conflictId
        )
    }
}

/// Resolution Utilities
public class ResolutionUtils {
    /// Resolve a single conflict with last-write-wins strategy
    public static func resolveWithLastWriteWins(
        sourceValue: Any,
        targetValue: Any,
        sourceTimestamp: DateTime?,
        targetTimestamp: DateTime?
    ) -> ConflictResolutionResult {
        let resolver = ConflictResolverService()
        let context = resolver.createContext(
            sourceValue: sourceValue,
            targetValue: targetValue,
            sourceTimestamp: sourceTimestamp,
            targetTimestamp: targetTimestamp
        )
        
        return resolver.resolveConflict(strategyName: "LastWriteWins", context: context)!
    }
    
    /// Resolve a set of conflicts using the same strategy
    public static func resolveConflicts(
        conflicts: Array<Conflict>,
        strategyName: String
    ) -> Array<ConflictResolutionResult> {
        let resolver = ConflictResolverService()
        var results: Array<ConflictResolutionResult> = []
        
        for conflict in conflicts {
            let context = resolver.createContext(
                sourceValue: conflict.sourceValue,
                targetValue: conflict.targetValue,
                sourceTimestamp: conflict.timestamp, // Using conflict timestamp as source timestamp
                targetTimestamp: conflict.timestamp, // Using conflict timestamp as target timestamp
                fieldName: conflict.field,
                conflictId: conflict.id
            )
            
            if let result = resolver.resolveConflict(strategyName: strategyName, context: context) {
                results.append(result)
            }
        }
        
        return results
    }
}
