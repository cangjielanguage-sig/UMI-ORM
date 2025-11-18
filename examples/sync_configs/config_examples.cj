/*
 * UMI-ORM - Sync Configuration Examples
 *
 * This file provides examples of sync configuration for different use cases
 * and database combinations.
 */

package umi.orm.examples.sync_configs

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.sync.*
import umi.orm.core.schema.*

/// Sync Configuration Examples
public class SyncConfigurationExamples {
    
    /// Example 1: Basic Sync Configuration for MySQL to PostgreSQL
    public static func getBasicMysqlToPostgresSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 1000,
            maxRetries: 3,
            retryDelay: Duration.seconds(1),
            conflictResolution: .LastWriteWins,
            enableChangeDetection: true,
            enableConsistencyCheck: true,
            syncTimeout: Duration.minutes(5),
            networkTimeout: Duration.seconds(30),
            enableCompression: true,
            compressionThreshold: 10240,  // 10KB
            enableEncryption: false,
            enableAuditTrail: true,
            maxParallelOperations: 5,
            changeDetectionWindow: Duration.minutes(10),
            consistencyCheckInterval: Duration.seconds(30),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.milliseconds(500),
            maxErrorRateThreshold: 5.0  // 5%
        )
        
        return config
    }
    
    /// Example 2: Real-time Sync Configuration for critical data
    public static func getRealTimeSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 10,
            maxRetries: 5,
            retryDelay: Duration.milliseconds(100),
            conflictResolution: .Custom(strategy: "lastWriteWinsWithTimestamp"),
            enableChangeDetection: true,
            enableConsistencyCheck: true,
            syncTimeout: Duration.milliseconds(500),
            networkTimeout: Duration.milliseconds(200),
            enableCompression: false,  // Compression adds overhead, avoid for real-time
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 10,
            changeDetectionWindow: Duration.milliseconds(50),  // Very short window for real-time detection
            consistencyCheckInterval: Duration.milliseconds(100),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.milliseconds(100),  // Stricter latency target for real-time
            maxErrorRateThreshold: 2.0,  // Lower error threshold for critical data
            syncType: .RealTimeSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 2
        )
        
        return config
    }
    
    /// Example 3: Batch Sync Configuration for large dataset synchronization
    public static func getBatchSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 10000,  // Larger batches for efficiency
            maxRetries: 2,
            retryDelay: Duration.seconds(5),
            conflictResolution: .Manual,  // Manual resolution for large datasets
            enableChangeDetection: false,  // Not needed for full batch sync
            enableConsistencyCheck: true,
            syncTimeout: Duration.minutes(30),  // Longer timeout for large operations
            networkTimeout: Duration.minutes(5),
            enableCompression: true,
            compressionThreshold: 102400,  // 100KB threshold for compression
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 2,
            changeDetectionWindow: Duration.hours(1),
            consistencyCheckInterval: Duration.minutes(5),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.seconds(5),  // Higher threshold for batch operations
            maxErrorRateThreshold: 1.0,  // Very low error threshold for batch sync
            syncType: .FullSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 1
        )
        
        return config
    }
    
    /// Example 4: Incremental Sync Configuration with CDC
    public static func getIncrementalCdcSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 500,
            maxRetries: 3,
            retryDelay: Duration.milliseconds(500),
            conflictResolution: .SourceWins,
            enableChangeDetection: true,
            enableConsistencyCheck: true,
            syncTimeout: Duration.minutes(10),
            networkTimeout: Duration.seconds(45),
            enableCompression: true,
            compressionThreshold: 51200,  // 50KB
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 8,
            changeDetectionWindow: Duration.seconds(30),  // Moderate window for incremental sync
            consistencyCheckInterval: Duration.seconds(60),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.milliseconds(500),
            maxErrorRateThreshold: 3.0,
            syncType: .IncrementalSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 3,
            enableNetworkResilience: true,
            enableConnectionPooling: true,
            connectionPoolSize: 10
        )
        
        return config
    }
    
    /// Example 5: Cross-database sync (MongoDB to SQL)
    public static func getCrossDatabaseSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 100,
            maxRetries: 4,
            retryDelay: Duration.seconds(2),
            conflictResolution: .LastWriteWins,
            enableChangeDetection: true,
            enableConsistencyCheck: true,
            syncTimeout: Duration.minutes(15),
            networkTimeout: Duration.seconds(60),
            enableCompression: true,
            compressionThreshold: 20480,  // 20KB
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 3,
            changeDetectionWindow: Duration.minutes(5),
            consistencyCheckInterval: Duration.minutes(2),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.milliseconds(750),
            maxErrorRateThreshold: 3.0,
            syncType: .IncrementalSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 2,
            enableNetworkResilience: true,
            enableConnectionPooling: true,
            connectionPoolSize: 5
        )
        
        return config
    }
    
    /// Example 6: Geo-distributed sync configuration
    public static func getGeoDistributedSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 100,
            maxRetries: 5,
            retryDelay: Duration.seconds(3),
            conflictResolution: .Custom(strategy: "lastWriterWinsWithLocationPriority"),
            enableChangeDetection: true,
            enableConsistencyCheck: false,  // Eventually consistent for geo-distributed
            syncTimeout: Duration.minutes(5),
            networkTimeout: Duration.seconds(60),
            enableCompression: true,
            compressionThreshold: 10240,
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 15,
            changeDetectionWindow: Duration.seconds(10),
            consistencyCheckInterval: Duration.minutes(10),  // Longer interval for distributed
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.milliseconds(2000),  // Higher latency tolerance for geo-dist
            maxErrorRateThreshold: 5.0,
            syncType: .RealTimeSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 3,
            enableNetworkResilience: true,
            enableConnectionPooling: true,
            connectionPoolSize: 20,
            enableLoadBalancing: true,
            loadBalancingStrategy: .RoundRobin
        )
        
        return config
    }
    
    /// Example 7: Disaster recovery sync configuration
    public static func getDisasterRecoverySyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 5000,
            maxRetries: 10,
            retryDelay: Duration.seconds(10),
            conflictResolution: .TargetWins,  // In DR, target is authoritative
            enableChangeDetection: false,
            enableConsistencyCheck: true,
            syncTimeout: Duration.minutes(60),  // Longer for DR syncs
            networkTimeout: Duration.minutes(10),
            enableCompression: true,
            compressionThreshold: 51200,
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 1,
            changeDetectionWindow: Duration.days(1),
            consistencyCheckInterval: Duration.minutes(1),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.seconds(10),  // Looser target for DR
            maxErrorRateThreshold: 0.1,  // Very strict error threshold for DR
            syncType: .FullSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 5,  // More retries for DR
            enableNetworkResilience: true,
            enableConnectionPooling: true,
            connectionPoolSize: 5
        )
        
        return config
    }
    
    /// Example 8: Multi-master sync configuration
    public static func getMultiMasterSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 50,
            maxRetries: 5,
            retryDelay: Duration.milliseconds(200),
            conflictResolution: .Custom(strategy: "businessRuleBased"),
            enableChangeDetection: true,
            enableConsistencyCheck: false,  // Eventually consistent for multi-master
            syncTimeout: Duration.minutes(5),
            networkTimeout: Duration.seconds(30),
            enableCompression: true,
            compressionThreshold: 10240,
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 20,
            changeDetectionWindow: Duration.milliseconds(100),
            consistencyCheckInterval: Duration.seconds(10),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.milliseconds(1000),
            maxErrorRateThreshold: 2.0,
            syncType: .RealTimeSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 3,
            enableNetworkResilience: true,
            enableConnectionPooling: true,
            connectionPoolSize: 15,
            enableLoadBalancing: true,
            loadBalancingStrategy: .Weighted
        )
        
        return config
    }
    
    /// Example 9: Read replica sync configuration
    public static func getReadReplicaSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 1000,
            maxRetries: 3,
            retryDelay: Duration.seconds(1),
            conflictResolution: .SourceWins,  // Always prefer source in read replicas
            enableChangeDetection: true,
            enableConsistencyCheck: false,  // Replicas are eventually consistent
            syncTimeout: Duration.minutes(10),
            networkTimeout: Duration.seconds(45),
            enableCompression: true,
            compressionThreshold: 51200,
            enableEncryption: false,  // May not be needed for internal read replicas
            enableAuditTrail: false,  // May impact read replica write performance
            maxParallelOperations: 10,
            changeDetectionWindow: Duration.seconds(30),
            consistencyCheckInterval: Duration.minutes(5),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.milliseconds(1000),
            maxErrorRateThreshold: 1.0,
            syncType: .IncrementalSync,
            enableConflictLogging: false,  // No conflicts expected in read replica
            maxConflictResolutionRetries: 1,
            enableNetworkResilience: true,
            enableConnectionPooling: true,
            connectionPoolSize: 10
        )
        
        return config
    }
    
    /// Example 10: ETL sync configuration (Extract, Transform, Load)
    public static func getEtLSyncConfig() -> SyncConfig {
        let config = SyncConfig(
            batchSize: 5000,
            maxRetries: 2,
            retryDelay: Duration.seconds(5),
            conflictResolution: .Custom(strategy: "transformBased"),
            enableChangeDetection: false,  // ETL typically processes all data
            enableConsistencyCheck: true,
            syncTimeout: Duration.hours(1),
            networkTimeout: Duration.minutes(15),
            enableCompression: true,
            compressionThreshold: 102400,
            enableEncryption: true,
            enableAuditTrail: true,
            maxParallelOperations: 5,
            changeDetectionWindow: Duration.days(1),  // ETL is full data sync
            consistencyCheckInterval: Duration.minutes(10),
            performanceMonitoringEnabled: true,
            maxSyncLatencyThreshold: Duration.seconds(30),  // Latency is less critical for ETL
            maxErrorRateThreshold: 0.1,
            syncType: .FullSync,
            enableConflictLogging: true,
            maxConflictResolutionRetries: 2,
            enableNetworkResilience: true,
            enableConnectionPooling: true,
            connectionPoolSize: 8,
            enableTransformations: true,
            transformationRules: ["dateFormat", "fieldMapping", "dataCleaning"]
        )
        
        return config
    }
    
    /// Get all configuration examples
    public static func getAllSyncConfigExamples() -> Array<SyncConfig> {
        return [
            getBasicMysqlToPostgresSyncConfig(),
            getRealTimeSyncConfig(),
            getBatchSyncConfig(),
            getIncrementalCdcSyncConfig(),
            getCrossDatabaseSyncConfig(),
            getGeoDistributedSyncConfig(),
            getDisasterRecoverySyncConfig(),
            getMultiMasterSyncConfig(),
            getReadReplicaSyncConfig(),
            getEtLSyncConfig()
        ]
    }
    
    /// Get configuration by use case
    public static func getSyncConfig(useCase: SyncUseCase) -> SyncConfig {
        switch useCase {
            case .RealTime: return getRealTimeSyncConfig()
            case .Batch: return getBatchSyncConfig()
            case .Incremental: return getIncrementalCdcSyncConfig()
            case .CrossDatabase: return getCrossDatabaseSyncConfig()
            case .GeoDistributed: return getGeoDistributedSyncConfig()
            case .DisasterRecovery: return getDisasterRecoverySyncConfig()
            case .MultiMaster: return getMultiMasterSyncConfig()
            case .ReadReplica: return getReadReplicaSyncConfig()
            case .ETL: return getEtLSyncConfig()
            case .Basic: return getBasicMysqlToPostgresSyncConfig()
        }
    }
}

/// Sync Use Case Enumeration
public enum SyncUseCase {
    case Basic              // Basic single-direction sync
    case RealTime          // Real-time data synchronization
    case Batch             // Bulk data synchronization
    case Incremental       // Incremental data synchronization
    case CrossDatabase     // Sync between different database types
    case GeoDistributed    // Geographic distributed sync
    case DisasterRecovery  // Disaster recovery sync
    case MultiMaster       // Multi-master synchronization
    case ReadReplica       // Read replica sync
    case ETL               // Extract, Transform, Load process
}

/// Sync Configuration Utilities
public class SyncConfigUtils {
    
    /// Validate a sync configuration for common issues
    public static func validateSyncConfig(config: SyncConfig) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        
        // Validate batch size
        if config.batchSize <= 0 {
            errors.append("Batch size must be greater than 0")
        }
        
        if config.batchSize > 100000 {
            warnings.append("Extremely large batch size (\(config.batchSize)) may cause memory issues")
        }
        
        // Validate retries
        if config.maxRetries < 0 {
            errors.append("Maximum retries cannot be negative")
        }
        
        if config.maxRetries > 10 {
            warnings.append("High retry count (\(config.maxRetries)) may cause long delays")
        }
        
        // Validate retry delay
        if config.retryDelay.milliseconds < 0 {
            errors.append("Retry delay cannot be negative")
        }
        
        // Validate timeouts
        if config.syncTimeout.milliseconds <= 0 {
            errors.append("Sync timeout must be greater than 0")
        }
        
        if config.networkTimeout.milliseconds <= 0 {
            errors.append("Network timeout must be greater than 0")
        }
        
        // Validate parallel operations
        if config.maxParallelOperations <= 0 {
            errors.append("Max parallel operations must be greater than 0")
        }
        
        if config.maxParallelOperations > 100 {
            warnings.append("High parallel operation count (\(config.maxParallelOperations)) may overwhelm the database")
        }
        
        // Validate conflict resolution
        if case .Custom(let strategy) = config.conflictResolution {
            if strategy.isEmpty {
                errors.append("Custom conflict resolution strategy cannot be empty")
            }
        }
        
        // Validate latency threshold
        if config.maxSyncLatencyThreshold.milliseconds <= 0 {
            errors.append("Latency threshold must be greater than 0")
        }
        
        // Validate error rate threshold
        if config.maxErrorRateThreshold < 0 || config.maxErrorRateThreshold > 100 {
            errors.append("Error rate threshold must be between 0 and 100 percent")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: []
        )
    }
    
    /// Compare two sync configurations for differences
    public static func compareSyncConfigs(config1: SyncConfig, config2: SyncConfig) -> Array<ConfigDifference> {
        var differences: Array<ConfigDifference> = []
        
        if config1.batchSize != config2.batchSize {
            differences.append(ConfigDifference(
                field: "batchSize",
                config1Value: String(config1.batchSize),
                config2Value: String(config2.batchSize),
                impact: .High
            ))
        }
        
        if config1.maxRetries != config2.maxRetries {
            differences.append(ConfigDifference(
                field: "maxRetries", 
                config1Value: String(config1.maxRetries),
                config2Value: String(config2.maxRetries),
                impact: .Medium
            ))
        }
        
        if config1.retryDelay != config2.retryDelay {
            differences.append(ConfigDifference(
                field: "retryDelay",
                config1Value: String(config1.retryDelay.milliseconds),
                config2Value: String(config2.retryDelay.milliseconds),
                impact: .Medium
            ))
        }
        
        if config1.conflictResolution != config2.conflictResolution {
            differences.append(ConfigDifference(
                field: "conflictResolution",
                config1Value: String(describing: config1.conflictResolution),
                config2Value: String(describing: config2.conflictResolution),
                impact: .Critical
            ))
        }
        
        if config1.maxSyncLatencyThreshold != config2.maxSyncLatencyThreshold {
            differences.append(ConfigDifference(
                field: "maxSyncLatencyThreshold",
                config1Value: String(config1.maxSyncLatencyThreshold.milliseconds),
                config2Value: String(config2.maxSyncLatencyThreshold.milliseconds),
                impact: .High
            ))
        }
        
        if config1.maxErrorRateThreshold != config2.maxErrorRateThreshold {
            differences.append(ConfigDifference(
                field: "maxErrorRateThreshold",
                config1Value: String(config1.maxErrorRateThreshold),
                config2Value: String(config2.maxErrorRateThreshold),
                impact: .High
            ))
        }
        
        if config1.enableChangeDetection != config2.enableChangeDetection {
            differences.append(ConfigDifference(
                field: "enableChangeDetection",
                config1Value: String(config1.enableChangeDetection),
                config2Value: String(config2.enableChangeDetection),
                impact: .Medium
            ))
        }
        
        if config1.syncType != config2.syncType {
            differences.append(ConfigDifference(
                field: "syncType",
                config1Value: String(describing: config1.syncType),
                config2Value: String(describing: config2.syncType),
                impact: .Critical
            ))
        }
        
        return differences
    }
    
    /// Get configuration summary
    public static func getConfigSummary(config: SyncConfig) -> String {
        var summary = "Sync Configuration Summary:\n"
        summary += "  Batch Size: \(config.batchSize)\n"
        summary += "  Max Retries: \(config.maxRetries)\n"
        summary += "  Retry Delay: \(config.retryDelay.milliseconds)ms\n"
        summary += "  Conflict Resolution: \(config.conflictResolution.toString())\n"
        summary += "  Change Detection: \(config.enableChangeDetection ? 'enabled' : 'disabled')\n"
        summary += "  Sync Type: \(config.syncType.toString())\n"
        summary += "  Latency Threshold: \(config.maxSyncLatencyThreshold.milliseconds)ms\n"
        summary += "  Error Rate Threshold: \(config.maxErrorRateThreshold)%\n"
        summary += "  Max Parallel Operations: \(config.maxParallelOperations)\n"
        summary += "  Sync Timeout: \(config.syncTimeout.seconds)s\n"
        summary += "  Network Timeout: \(config.networkTimeout.seconds)s\n"
        summary += "  Performance Monitoring: \(config.performanceMonitoringEnabled ? 'enabled' : 'disabled')\n"
        
        return summary
    }
    
    /// Get appropriate configuration for a database pair
    public static func getRecommendedConfigForDatabases(sourceType: DatabaseType, targetType: DatabaseType) -> SyncConfig {
        switch (sourceType, targetType) {
            case (.MongoDB, _) where [.MySQL, .PostgreSQL, .SQLite, .Oracle, .MSSQL].contains(targetType):
                // MongoDB to SQL - special configuration considerations
                return SyncConfigurationExamples.getCrossDatabaseSyncConfig()
            case (_, .MongoDB) where [.MySQL, .PostgreSQL, .SQLite, .Oracle, .MSSQL].contains(sourceType):
                // SQL to MongoDB - special configuration considerations
                return SyncConfigurationExamples.getCrossDatabaseSyncConfig()
            case (.MySQL, .PostgreSQL), (.PostgreSQL, .MySQL):
                // SQL to SQL with different systems
                return SyncConfigurationExamples.getBasicMysqlToPostgresSyncConfig()
            case (.MySQL, .MySQL), (.PostgreSQL, .PostgreSQL), (.SQLite, .SQLite):
                // Same database type sync - probably can use optimized config
                return SyncConfigurationExamples.getIncrementalCdcSyncConfig()
            case (.Oracle, _), (_, .Oracle):
                // Oracle typically requires special handling
                return SyncConfigurationExamples.getBasicMysqlToPostgresSyncConfig()  // Use baseline config
            case (.MSSQL, _), (_, .MSSQL):
                // MS SQL typically requires special handling
                return SyncConfigurationExamples.getBasicMysqlToPostgresSyncConfig()  // Use baseline config
            default:
                // For other combinations or unknown, use baseline config
                return SyncConfigurationExamples.getBasicMysqlToPostgresSyncConfig()
        }
    }
}

/// Configuration Difference
public class ConfigDifference {
    public let field: String
    public let config1Value: String
    public let config2Value: String
    public let impact: ImpactLevel
    
    public init(field: String, config1Value: String, config2Value: String, impact: ImpactLevel) {
        self.field = field
        self.config1Value = config1Value
        self.config2Value = config2Value
        self.impact = impact
    }
    
    public func toString() -> String {
        return "\(self.field): '\(self.config1Value)' vs '\(self.config2Value)' (Impact: \(self.impact))"
    }
}

/// Impact Level
public enum ImpactLevel {
    case Low      // Low impact on performance/sync behavior
    case Medium   // Moderate impact on performance/sync behavior
    case High     // High impact on performance/sync behavior
    case Critical // Critical impact on sync correctness
    
    public func toString() -> String {
        switch self {
            case .Low: return "Low"
            case .Medium: return "Medium"
            case .High: return "High"
            case .Critical: return "Critical"
        }
    }
}

/// Sync Configuration Tutorial
public class SyncConfigTutorial {
    
    /// Basic configuration example with explanations
    public static func getBasicConfigTutorial() -> String {
        return """
        # Sync Configuration Tutorial
        
        This tutorial explains how to configure UMI-ORM sync operations for different scenarios.
        
        ## Basic Real-time Sync Configuration
        
        ```cangjie
        let config = SyncConfig(
            batchSize: 100,                    // Process 100 records at a time
            maxRetries: 3,                     // Retry failed operations up to 3 times
            retryDelay: Duration.seconds(1),   // Wait 1 second between retries
            conflictResolution: .LastWriteWins, // Use last write wins for conflicts
            enableChangeDetection: true,       // Enable CDC to detect changes
            syncTimeout: Duration.minutes(5),  // Cancel sync if takes longer than 5 mins
            networkTimeout: Duration.seconds(30), // Network timeout for operations
            maxSyncLatencyThreshold: Duration.milliseconds(500), // Target latency
            maxErrorRateThreshold: 5.0         // Max 5% error rate
        )
        ```
        
        ## Common Configuration Scenarios
        
        1. **Real-time sync**: Small batch sizes, low timeouts, fast conflict resolution
        2. **Batch sync**: Large batch sizes, high timeouts, manual conflict resolution
        3. **Geo-distributed**: Higher latency tolerance, network resilience features
        4. **Disaster recovery**: Large batch sizes, high retry counts, strict error handling
        
        ## Best Practices
        
        - Set appropriate batch sizes based on your data volume and memory constraints
        - Choose conflict resolution strategies based on your business requirements
        - Enable performance monitoring to track sync metrics
        - Tune timeouts based on your network and database capabilities
        - Use compression for large data transfers
        - Validate configurations before using in production
        """
    }
    
    /// Performance-focused configuration guide
    public static func getPerformanceConfigGuide() -> String {
        return """
        # Performance Configuration Guide
        
        Optimizing sync performance requires balancing various configuration parameters.
        
        ## Key Performance Parameters
        
        1. **batchSize**: Larger = better throughput, smaller = better latency
           - Real-time: 10-100
           - Batch: 1000-10000
           - Large datasets: 10000+
        
        2. **maxParallelOperations**: More operations = better throughput but potential resource contention
           - General: 5-20
           - High-performance systems: up to 50
           - Resource-constrained: 1-5
        
        3. **enableChangeDetection**: Impacts sync speed but reduces data transfer
           - Enable for incremental syncs
           - Disable for full syncs
        
        4. **enableCompression**: Trade CPU for bandwidth
           - Enable for large text/json fields
           - Disable for mostly numeric data
           - Set appropriate compressionThreshold
        
        5. **Connection Pooling**: Essential for high-performance systems
           - Set poolSize based on expected concurrent operations
           - Monitor pool usage to avoid exhaustion
        """
    }
    
    /// Troubleshooting guide for sync configurations
    public static func getTroubleshootingGuide() -> String {
        return """
        # Sync Configuration Troubleshooting Guide
        
        ## Common Issues and Solutions
        
        ### High Latency Issues
        - Cause: Large batch sizes or heavy processing
        - Solution: Reduce batchSize or optimize processing
        
        ### High Error Rates
        - Cause: Insufficient retries or inappropriate conflict resolution
        - Solution: Increase maxRetries or adjust conflictResolution strategy
        
        ### Memory Issues  
        - Cause: Large batch sizes or parallel operations
        - Solution: Reduce batchSize or maxParallelOperations
        
        ### Low Throughput
        - Cause: Small batch sizes, low parallel operations, or small pool size
        - Solution: Increase batchSize, maxParallelOperations, and connection pool size
        
        ### Sync Failures
        - Cause: Network issues, timeout configurations, or database unavailability
        - Solution: Increase timeouts, enable network resilience, verify connections
        
        ### Data Inconsistency
        - Cause: Inappropriate conflict resolution or consistency settings
        - Solution: Review conflictResolution and enableConsistencyCheck settings
        
        ## Configuration Validation Checklist
        
        - [ ] Ensure timeouts are appropriate for your data volume
        - [ ] Verify conflict resolution strategy matches business requirements
        - [ ] Check that batch size is appropriate for your memory constraints
        - [ ] Validate that parallel operations won't overwhelm database resources
        - [ ] Confirm network resilience features are enabled for unstable environments
        - [ ] Ensure connection pooling is properly configured
        """
    }
}

/// Validation Result for configurations
public class ValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    public let suggestions: Array<String>
    
    public init(
        isValid: Bool,
        errors: Array<String> = [],
        warnings: Array<String> = [],
        suggestions: Array<String> = []
    ) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.suggestions = suggestions
    }
    
    public func hasErrors() -> Bool {
        return !self.errors.isEmpty
    }
    
    public func hasWarnings() -> Bool {
        return !self.warnings.isEmpty
    }
    
    public func getErrorSummary() -> String {
        return self.errors.joined(separator: "; ")
    }
    
    public func getWarningSummary() -> String {
        return self.warnings.joined(separator: "; ")
    }
}

/// Alert Statistics
public class AlertStats {
    public var totalAlerts: Int64 = 0
    public var activeAlerts: Int64 = 0
    public var acknowledgedAlerts: Int64 = 0
    public var resolvedAlerts: Int64 = 0
    public var infoAlerts: Int64 = 0
    public var warningAlerts: Int64 = 0
    public var alertAlerts: Int64 = 0
    public var criticalAlerts: Int64 = 0
    public var emergencyAlerts: Int64 = 0
    public var latencyAlerts: Int64 = 0
    public var syncFailureAlerts: Int64 = 0
    public var errorRateAlerts: Int64 = 0
    public var throughputAlerts: Int64 = 0
    public var connectionAlerts: Int64 = 0
    public var lastAlertTime: DateTime?
    
    public init() {}
    
    public func getActiveAlertRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getAlertRatePerMinute() -> Double {
        if let lastTime = self.lastAlertTime {
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            let minsDiff = max(0.01, timeDiff.seconds / 60.0)  // Avoid division by zero
            return Double(self.totalAlerts) / minsDiff
        }
        return 0.0
    }
}

/// Alert Error definitions
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(destination: String, error: String)
    case configError(message: String)
    
    public var message: String {
        switch self {
            case .alertNotFound(let id):
                return "Alert with ID \(id) not found"
            case .invalidAlertData(let details):
                return "Invalid alert data: \(details.joined(separator: ", "))"
            case .notificationFailed(let destination, let error):
                return "Failed to send notification to \(destination): \(error)"
            case .configError(let message):
                return "Alert configuration error: \(message)"
        }
    }
}

/// Helper to map alert level to logger level
private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Should apply cooldown to alert
private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
    // Check if this type of alert should be subject to cooldown
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = self.lastLatencyAlertTime[operationId] {
            let timeSinceLast = DateTime.now().timeIntervalSince(lastAlertTime)
            return timeSinceLast < self.config.alertCooldown
        }
        // Update the time for this operation
        self.lastLatencyAlertTime[operationId] = DateTime.now()
    }
    
    return false
}

/// Update stats for new alert
private func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
    stats.totalAlerts += 1
    stats.activeAlerts += 1
    stats.lastAlertTime = DateTime.now()
    
    switch alert.level {
        case .Info: stats.infoAlerts += 1
        case .Warning: stats.warningAlerts += 1
        case .Alert: stats.alertAlerts += 1
        case .Critical: stats.criticalAlerts += 1
        case .Emergency: stats.emergencyAlerts += 1
    }
    
    switch alert.alertType {
        case .LatencyExceeded: stats.latencyAlerts += 1
        case .SyncFailed, .ConnectionLost: stats.syncFailureAlerts += 1
        case .HighErrorRate: stats.errorRateAlerts += 1
        case .LowThroughput: stats.throughputAlerts += 1
        case .ConnectionIssue: stats.connectionAlerts += 1
        default: break
    }
}
