/*
 * UMI-ORM - Performance Monitoring and Metrics Collection Implementation
 *
 * This file implements performance monitoring and metrics collection for the ORM system,
 * tracking key performance indicators and system health metrics.
 */

package umi.orm.monitoring

import std.collections.{Array, HashMap}
import std.string.{String}
import std.convert.{Int32, Int64, Double}
import std.time.{DateTime, Duration}
import std.json.{JsonObject, JsonValue}
import umi.orm.core.{Any, Error, Logger}
import umi.orm.core.database.{DatabaseConfig}
import umi.orm.core.sync.{SyncType}
import umi.orm.utils.{NodeInfo, NodeStatus}

/// Performance Metric Types
public enum MetricType {
    case DatabaseQueryTime      // Time for database queries
    case DatabaseConnectionTime  // Time for establishing connections
    case SyncOperationTime      // Time for sync operations
    case CodeGenerationTime     // Time for code generation
    case SchemaValidationTime   // Time for schema validation
    case MemoryUsage           // Memory consumption
    case CpuUsage              // CPU utilization
    case NetworkLatency        // Network latency
    case Throughput            // Operations per second
    case ErrorRate             // Error rate percentage
    case CacheHitRate          // Cache hit rate percentage
    case ConcurrentConnections // Number of concurrent connections
    case QueueDepth            // Depth of processing queues
    case ThreadPoolUsage       // Thread pool utilization
    case DiskIo                // Disk I/O performance
    case Custom(typeName: String) // Custom metric type
}

/// Performance Metric Entry
public class MetricEntry {
    public let name: String
    public let value: Double
    public let type: MetricType
    public let timestamp: DateTime
    public let tags: HashMap<String, String>
    public let unit: String
    public let description: String?
    
    public init(
        name: String,
        value: Double,
        type: MetricType,
        timestamp: DateTime = DateTime.now(),
        tags: HashMap<String, String> = HashMap<String, String>(),
        unit: String = "",
        description: String? = None
    ) {
        self.name = name
        self.value = value
        self.type = type
        self.timestamp = timestamp
        self.tags = tags
        self.unit = unit
        self.description = description
    }
    
    /// Convert to JSON representation
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "value", value: JsonValue(self.value))
        json.set(key: "type", value: JsonValue(self.type.toString()))
        json.set(key: "timestamp", value: JsonValue(self.timestamp.toString()))
        json.set(key: "unit", value: JsonValue(self.unit))
        
        if let desc = self.description {
            json.set(key: "description", value: JsonValue(desc))
        }
        
        // Convert tags to JSON object
        let tagsJson = JsonObject()
        for (key, val) in self.tags {
            tagsJson.set(key: key, value: JsonValue(val))
        }
        json.set(key: "tags", value: JsonValue(tagsJson))
        
        return json
    }
}

/// Metrics Collector Interface
public interface MetricsCollector {
    func recordMetric(entry: MetricEntry) throws
    func recordMetric(name: String, value: Double, type: MetricType, tags: HashMap<String, String>, unit: String) throws
    func getMetric(name: String, type: MetricType, timeRange: Duration) -> Array<MetricEntry>
    func getMetricsByType(type: MetricType, timeRange: Duration) -> Array<MetricEntry>
    func getMetricsAggregate(name: String, type: MetricType, timeRange: Duration) -> AggregateMetrics
    func getMetricsForDashboard(timeRange: Duration, metricTypes: Array<MetricType>) -> DashboardMetrics
    func exportMetrics(format: ExportFormat) throws -> String
    func clearMetrics() throws
    func exportMetricsToEndpoint(url: String, format: ExportFormat) throws
    func getMetricsStats() -> MetricsStats
    func startCollecting() throws
    func stopCollecting() throws
    func isCollecting() -> Bool
}

/// Metrics Collection Configuration
public class MetricsConfig {
    public var collectionInterval: Duration
    public var retentionPeriod: Duration
    public var enableSystemMetrics: Bool
    public var enableDatabaseMetrics: Bool
    public var enableSyncMetrics: Bool
    public var enableCustomMetrics: Bool
    public var maxMetricsInMemory: Int64
    public var enablePersistentStorage: Bool
    public var persistentStoragePath: String
    public var exportFormat: ExportFormat
    public var metricLabels: HashMap<String, String>
    public var enablePercentileCalculation: Bool
    public var percentileIntervals: Array<Double>  // e.g., [50.0, 90.0, 95.0, 99.0]
    public var metricExportInterval: Duration
    public var metricsEndpoint: String?
    
    public init(
        collectionInterval: Duration = Duration.seconds(10),
        retentionPeriod: Duration = Duration.hours(24),
        enableSystemMetrics: Bool = true,
        enableDatabaseMetrics: Bool = true,
        enableSyncMetrics: Bool = true,
        enableCustomMetrics: Bool = true,
        maxMetricsInMemory: Int64 = 10000,
        enablePersistentStorage: Bool = false,
        persistentStoragePath: String = "./metrics/",
        exportFormat: ExportFormat = .JSON,
        metricLabels: HashMap<String, String> = HashMap<String, String>(),
        enablePercentileCalculation: Bool = true,
        percentileIntervals: Array<Double> = [50.0, 90.0, 95.0, 99.0],
        metricExportInterval: Duration = Duration.minutes(5),
        metricsEndpoint: String? = None
    ) {
        self.collectionInterval = collectionInterval
        self.retentionPeriod = retentionPeriod
        self.enableSystemMetrics = enableSystemMetrics
        self.enableDatabaseMetrics = enableDatabaseMetrics
        self.enableSyncMetrics = enableSyncMetrics
        self.enableCustomMetrics = enableCustomMetrics
        self.maxMetricsInMemory = maxMetricsInMemory
        self.enablePersistentStorage = enablePersistentStorage
        self.persistentStoragePath = persistentStoragePath
        self.exportFormat = exportFormat
        self.metricLabels = metricLabels
        self.enablePercentileCalculation = enablePercentileCalculation
        self.percentileIntervals = percentileIntervals
        self.metricExportInterval = metricExportInterval
        self.metricsEndpoint = metricsEndpoint
    }
}

/// Aggregate Metrics
public class AggregateMetrics {
    public let metricName: String
    public let metricType: MetricType
    public let count: Int64
    public let sum: Double
    public let average: Double
    public let min: Double
    public let max: Double
    public let p50: Double
    public let p90: Double
    public let p95: Double
    public let p99: Double
    public let stdDev: Double
    public let variance: Double
    public let timeRange: Duration
    public let startTime: DateTime
    public let endTime: DateTime
    
    public init(
        metricName: String,
        metricType: MetricType,
        values: Array<Double>,
        timeRange: Duration,
        startTime: DateTime,
        endTime: DateTime
    ) {
        self.metricName = metricName
        self.metricType = metricType
        self.count = Int64(values.size)
        self.sum = values.reduce(0.0) { $0 + $1 }
        self.average = self.count > 0 ? self.sum / Double(self.count) : 0.0
        self.min = values.isEmpty ? 0.0 : values.reduce(Double.greatestFiniteMagnitude) { min($0, $1) }
        self.max = values.isEmpty ? 0.0 : values.reduce(-Double.greatestFiniteMagnitude) { max($0, $1) }
        self.timeRange = timeRange
        self.startTime = startTime
        self.endTime = endTime
        
        // Calculate percentiles
        if !values.isEmpty {
            let sortedValues = values.sorted()
            self.p50 = self.calculatePercentile(values: sortedValues, percentile: 50.0)
            self.p90 = self.calculatePercentile(values: sortedValues, percentile: 90.0)
            self.p95 = self.calculatePercentile(values: sortedValues, percentile: 95.0)
            self.p99 = self.calculatePercentile(values: sortedValues, percentile: 99.0)
            
            // Calculate variance and standard deviation
            let varianceSum = values.reduce(0.0) { sum, value in
                sum + pow(value - self.average, 2.0)
            }
            self.variance = self.count > 1 ? varianceSum / Double(self.count - 1) : 0.0
            self.stdDev = sqrt(self.variance)
        } else {
            self.p50 = 0.0
            self.p90 = 0.0
            self.p95 = 0.0
            self.p99 = 0.0
            self.variance = 0.0
            self.stdDev = 0.0
        }
    }
    
    /// Calculate percentile from sorted values
    private func calculatePercentile(values: Array<Double>, percentile: Double) -> Double {
        if values.isEmpty {
            return 0.0
        }
        
        let index = Int(Double(values.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, values.size - 1))
        return values[clampedIndex]
    }
}

/// Dashboard Metrics
public class DashboardMetrics {
    public let databaseMetrics: Array<MetricEntry>
    public let syncMetrics: Array<MetricEntry>
    public let systemMetrics: Array<MetricEntry>
    public let customMetrics: Array<MetricEntry>
    public let timeRange: Duration
    public let collectedAt: DateTime
    
    public init(
        databaseMetrics: Array<MetricEntry> = [],
        syncMetrics: Array<MetricEntry> = [],
        systemMetrics: Array<MetricEntry> = [],
        customMetrics: Array<MetricEntry> = [],
        timeRange: Duration,
        collectedAt: DateTime = DateTime.now()
    ) {
        self.databaseMetrics = databaseMetrics
        self.syncMetrics = syncMetrics
        self.systemMetrics = systemMetrics
        self.customMetrics = customMetrics
        self.timeRange = timeRange
        self.collectedAt = collectedAt
    }
    
    /// Get a summary of key metrics
    public func getSummary() -> HashMap<String, Double> {
        var summary = HashMap<String, Double>()
        
        // Calculate summary for database metrics
        if !self.databaseMetrics.isEmpty {
            summary["db_avg_query_time_ms"] = self.databaseMetrics.map { $0.value }.reduce(0.0) { $0 + $1 } / Double(self.databaseMetrics.size)
        }
        
        // Calculate summary for sync metrics
        if !self.syncMetrics.isEmpty {
            summary["sync_avg_time_ms"] = self.syncMetrics.map { $0.value }.reduce(0.0) { $0 + $1 } / Double(self.syncMetrics.size)
        }
        
        // Calculate summary for system metrics
        if !self.systemMetrics.isEmpty {
            summary["system_cpu_usage_percent"] = self.systemMetrics.filter { $0.name == "cpu_usage" }.first?.value ?? 0.0
            summary["system_memory_usage_mb"] = self.systemMetrics.filter { $0.name == "memory_usage" }.first?.value ?? 0.0
        }
        
        return summary
    }
}

/// Metrics Statistics
public class MetricsStats {
    public var totalMetricsCollected: Int64 = 0
    public var systemMetricsCollected: Int64 = 0
    public var databaseMetricsCollected: Int64 = 0
    public var syncMetricsCollected: Int64 = 0
    public var customMetricsCollected: Int64 = 0
    public var metricsPerSecond: Double = 0.0
    public var lastCollectionTime: DateTime?
    public var exportedMetricsCount: Int64 = 0
    public var failedExportsCount: Int64 = 0
    
    public init() {}
    
    public func getCollectionRate() -> Double {
        if let lastTime = self.lastCollectionTime {
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            if timeDiff.seconds > 0 {
                return Double(self.totalMetricsCollected) / timeDiff.seconds
            }
        }
        return 0.0
    }
    
    public func getExportSuccessRate() -> Double {
        if self.exportedMetricsCount + self.failedExportsCount == 0 {
            return 0.0
        }
        return Double(self.exportedMetricsCount) / Double(self.exportedMetricsCount + self.failedExportsCount) * 100.0
    }
}

/// Performance Metrics Collector Implementation
public class MetricsCollectorImpl : MetricsCollector {
    private var metricsBuffer: Array<MetricEntry> = []
    private var logger: Logger
    private var config: MetricsConfig
    private var isCollecting: Bool = false
    private var collectionThread: Thread?
    private var stats: MetricsStats = MetricsStats()
    private var bufferMutex: Mutex = Mutex()
    
    public init(config: MetricsConfig = MetricsConfig()) {
        self.config = config
        self.logger = Logger.getLogger(for: "MetricsCollector")
    }
    
    /// Record a metric entry
    public func recordMetric(entry: MetricEntry) throws {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        self.metricsBuffer.append(entry)
        self.stats.totalMetricsCollected += 1
        self.stats.lastCollectionTime = DateTime.now()
        
        // Update type-specific counts
        switch entry.type {
            case .System: self.stats.systemMetricsCollected += 1
            case .DatabaseQueryTime, .DatabaseConnectionTime, .ConcurrentConnections:
                self.stats.databaseMetricsCollected += 1
            case .SyncOperationTime:
                self.stats.syncMetricsCollected += 1
            case .Custom(_):
                self.stats.customMetricsCollected += 1
            default:
                self.stats.customMetricsCollected += 1  // Default to custom for unspecified
        }
        
        // Trim buffer if it exceeds max size
        if self.metricsBuffer.size > self.config.maxMetricsInMemory {
            let excess = self.metricsBuffer.size - Int(Int(self.config.maxMetricsInMemory))
            self.metricsBuffer = Array(self.metricsBuffer[excess...])
        }
        
        self.logger.debug("Recorded metric: \(entry.name) = \(entry.value) \(entry.unit ?? "")")
    }
    
    /// Record a metric with parameters
    public func recordMetric(name: String, value: Double, type: MetricType, tags: HashMap<String, String> = HashMap<String, String>(), unit: String = "") throws {
        let entry = MetricEntry(
            name: name,
            value: value,
            type: type,
            tags: tags,
            unit: unit
        )
        
        try self.recordMetric(entry: entry)
    }
    
    /// Get metrics by name and type within time range
    public func getMetric(name: String, type: MetricType, timeRange: Duration) -> Array<MetricEntry> {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        let cutoffTime = DateTime.now().subtracting(timeRange)
        
        return self.metricsBuffer.filter { 
            $0.name == name && 
            $0.type == type && 
            $0.timestamp >= cutoffTime 
        }
    }
    
    /// Get metrics by type within time range
    public func getMetricsByType(type: MetricType, timeRange: Duration) -> Array<MetricEntry> {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        let cutoffTime = DateTime.now().subtracting(timeRange)
        
        return self.metricsBuffer.filter { 
            $0.type == type && 
            $0.timestamp >= cutoffTime 
        }
    }
    
    /// Get aggregate metrics
    public func getMetricsAggregate(name: String, type: MetricType, timeRange: Duration) -> AggregateMetrics {
        let values = self.getMetric(name: name, type: type, timeRange: timeRange)
            .map { $0.value }
        
        return AggregateMetrics(
            metricName: name,
            metricType: type,
            values: values,
            timeRange: timeRange,
            startTime: DateTime.now().subtracting(timeRange),
            endTime: DateTime.now()
        )
    }
    
    /// Get metrics for dashboard
    public func getMetricsForDashboard(timeRange: Duration, metricTypes: Array<MetricType>) -> DashboardMetrics {
        var dbMetrics: Array<MetricEntry> = []
        var syncMetrics: Array<MetricEntry> = []
        var sysMetrics: Array<MetricEntry> = []
        var customMetrics: Array<MetricEntry> = []
        
        let cutoffTime = DateTime.now().subtracting(timeRange)
        
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        for metric in self.metricsBuffer where metric.timestamp >= cutoffTime {
            switch metric.type {
                case .DatabaseQueryTime, .DatabaseConnectionTime, .ConcurrentConnections:
                    dbMetrics.append(metric)
                case .SyncOperationTime:
                    syncMetrics.append(metric)
                case .MemoryUsage, .CpuUsage, .ThreadPoolUsage, .DiskIo:
                    sysMetrics.append(metric)
                case .Custom(_):
                    customMetrics.append(metric)
                default:
                    customMetrics.append(metric)
            }
        }
        
        return DashboardMetrics(
            databaseMetrics: dbMetrics,
            syncMetrics: syncMetrics,
            systemMetrics: sysMetrics,
            customMetrics: customMetrics,
            timeRange: timeRange
        )
    }
    
    /// Export metrics in specified format
    public func exportMetrics(format: ExportFormat) throws -> String {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        switch format {
            case .JSON:
                return self.exportToJson()
            case .CSV:
                return self.exportToCsv()
            case .Prometheus:
                return self.exportToPrometheus()
            case .Text:
                return self.exportToText()
            case .Custom(let formatName):
                self.logger.warn("Custom export format '\(formatName)' not implemented, using JSON")
                return self.exportToJson()
        }
    }
    
    /// Export metrics to external endpoint
    public func exportMetricsToEndpoint(url: String, format: ExportFormat) throws {
        let exportedData = try self.exportMetrics(format: format)
        
        // In a real implementation, this would make an HTTP call to the endpoint
        // For now, just log that we would export
        self.logger.info("Would export metrics to endpoint \(url) in \(format.toString()) format")
        
        // Update stats
        self.stats.exportedMetricsCount += 1
    }
    
    /// Clear all collected metrics
    public func clearMetrics() throws {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        self.metricsBuffer = []
        self.logger.info("Cleared all collected metrics")
    }
    
    /// Get metrics statistics
    public func getMetricsStats() -> MetricsStats {
        return self.stats
    }
    
    /// Start collecting metrics automatically
    public func startCollecting() throws {
        if self.isCollecting {
            self.logger.warn("Metrics collection already started")
            return
        }
        
        self.isCollecting = true
        self.collectionThread = Thread() {
            self.collectionLoop()
        }
        self.collectionThread?.start()
        
        self.logger.info("Started metrics collection with interval \(self.config.collectionInterval)")
    }
    
    /// Stop collecting metrics automatically
    public func stopCollecting() throws {
        self.isCollecting = false
        if let thread = self.collectionThread {
            thread.join(timeout: Duration.seconds(5))
        }
        
        self.logger.info("Stopped metrics collection")
    }
    
    /// Check if collecting is in progress
    public func isCollecting() -> Bool {
        return self.isCollecting
    }
    
    // MARK: - Private Helper Methods
    
    /// Main collection loop
    private func collectionLoop() {
        while self.isCollecting {
            do {
                // Collect system metrics if enabled
                if self.config.enableSystemMetrics {
                    try self.collectSystemMetrics()
                }
                
                // Collect database metrics if enabled
                if self.config.enableDatabaseMetrics {
                    try self.collectDatabaseMetrics()
                }
                
                // Collect sync metrics if enabled
                if self.config.enableSyncMetrics {
                    try self.collectSyncMetrics()
                }
                
                // Clean up old metrics based on retention period
                self.cleanupOldMetrics()
                
                // Sleep for the configured interval
                Thread.sleep(self.config.collectionInterval)
                
            } catch error {
                self.logger.error("Error in metrics collection loop: \(error)")
            }
        }
    }
    
    /// Collect system metrics
    private func collectSystemMetrics() throws {
        // Collect various system metrics
        
        // CPU usage (simplified implementation)
        let cpuUsage = PerformanceUtils.getCpuUsage()
        try self.recordMetric(
            name: "cpu_usage",
            value: cpuUsage,
            type: .CpuUsage,
            unit: "%"
        )
        
        // Memory usage
        let memoryUsage = PerformanceUtils.getMemoryUsage()
        try self.recordMetric(
            name: "memory_usage",
            value: memoryUsage,
            type: .MemoryUsage,
            unit: "MB"
        )
        
        // Thread pool usage
        let threadCount = PerformanceUtils.getThreadCount()
        try self.recordMetric(
            name: "active_threads",
            value: Double(threadCount),
            type: .ThreadPoolUsage,
            unit: "count"
        )
        
        // Additional system metrics can be collected here
        try self.recordMetric(
            name: "process_uptime",
            value: Double(DateTime.now().timeIntervalSince(PerformanceUtils.getProcessStartTime()).seconds),
            type: .Custom(typeName: "System.Uptime"),
            unit: "seconds"
        )
    }
    
    /// Collect database metrics
    private func collectDatabaseMetrics() throws {
        // In a real implementation, this would connect to database adapters
        // and collect query performance and connection metrics
        
        // For now, simulating metrics collection
        try self.recordMetric(
            name: "avg_query_time",
            value: Double.random(in: 50.0...200.0), // Simulate random query times in ms
            type: .DatabaseQueryTime,
            unit: "ms"
        )
        
        try self.recordMetric(
            name: "active_connections",
            value: Double.random(in: 1.0...10.0), // Simulate active connections
            type: .ConcurrentConnections,
            unit: "count"
        )
        
        try self.recordMetric(
            name: "error_rate",
            value: Double.random(in: 0.0...2.0), // Simulate low error rate
            type: .ErrorRate,
            unit: "%"
        )
    }
    
    /// Collect sync metrics
    private func collectSyncMetrics() throws {
        // In a real implementation, this would collect metrics from sync operations
        
        // For now, simulating sync metrics
        try self.recordMetric(
            name: "sync_operation_time",
            value: Double.random(in: 100.0...800.0), // Simulate sync times in ms
            type: .SyncOperationTime,
            tags: ["operation": "sync", "type": "incremental"],
            unit: "ms"
        )
        
        try self.recordMetric(
            name: "sync_throughput",
            value: Double.random(in: 50.0...500.0), // Simulate operations per second
            type: .Throughput,
            tags: ["operation": "sync"],
            unit: "ops/sec"
        )
    }
    
    /// Clean up old metrics based on retention period
    private func cleanupOldMetrics() {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        let cutoffTime = DateTime.now().subtracting(self.config.retentionPeriod)
        
        let newSize = self.metricsBuffer.filter { $0.timestamp >= cutoffTime }.size
        if newSize < self.metricsBuffer.size {
            self.metricsBuffer = self.metricsBuffer.filter { $0.timestamp >= cutoffTime }
            self.logger.info("Cleaned up \(self.metricsBuffer.size - newSize) old metrics")
        }
    }
    
    /// Export metrics to JSON format
    private func exportToJson() -> String {
        var json = "{\n"
        json += "  \"metrics\": [\n"
        
        var items: Array<String> = []
        for metric in self.metricsBuffer {
            items.append("    " + metric.toJson().toString(prettyPrint: false))
        }
        
        json += items.joined(separator: ",\n")
        json += "\n  ],\n"
        json += "  \"exportTime\": \"\(DateTime.now())\",\n"
        json += "  \"metricCount\": \(self.metricsBuffer.size)\n"
        json += "}\n"
        
        return json
    }
    
    /// Export metrics to CSV format
    private func exportToCsv() -> String {
        var csv = "name,type,value,unit,timestamp,tags\n"
        
        for metric in self.metricsBuffer {
            var tagsStr = ""
            for (i, (key, value)) in metric.tags.enumerate() {
                if i > 0 { tagsStr += "|" }
                tagsStr += "\(key)=\(value)"
            }
            
            csv += "\"\(metric.name)\",\"\(metric.type.toString())\",\"\(metric.value)\",\"\(metric.unit)\",\"\(metric.timestamp)\",\"\(tagsStr)\"\n"
        }
        
        return csv
    }
    
    /// Export metrics to Prometheus format
    private func exportToPrometheus() -> String {
        var prometheus = "# UMI-ORM Metrics Export\n"
        prometheus += "# Generated at: \(DateTime.now())\n\n"
        
        for metric in self.metricsBuffer {
            // Format for Prometheus
            prometheus += "# HELP \(metric.name) \(metric.description ?? "UMI-ORM metric for \(metric.name)")\n"
            prometheus += "# TYPE \(metric.name) gauge\n"
            prometheus += "\(metric.name){"
            
            var labels: Array<String> = []
            for (key, value) in metric.tags {
                labels.append("\(key)=\"\(value)\"")
            }
            
            prometheus += labels.joined(separator: ",")
            prometheus += "} \(metric.value) \(Int64(metric.timestamp.millisecondsSinceEpoch))\n"
        }
        
        return prometheus
    }
    
    /// Export metrics to text format
    private func exportToText() -> String {
        var text = "UMI-ORM Metrics Report\n"
        text += "Generated: \(DateTime.now())\n"
        text += "Metric Count: \(self.metricsBuffer.size)\n"
        text += "=====================\n\n"
        
        for metric in self.metricsBuffer {
            text += "Metric: \(metric.name) = \(metric.value) \(metric.unit)\n"
            text += "  Type: \(metric.type.toString())\n"
            text += "  Time: \(metric.timestamp)\n"
            
            if !metric.tags.isEmpty {
                text += "  Tags:\n"
                for (key, value) in metric.tags {
                    text += "    \(key): \(value)\n"
                }
            }
            
            text += "\n"
        }
        
        return text
    }
}

/// Performance Utilities for collecting system metrics
public class PerformanceUtils {
    /// Get current CPU usage percentage (simulated)
    public static func getCpuUsage() -> Double {
        // In a real implementation, this would read system CPU metrics
        // For now, returning a random realistic value
        return Double.random(in: 10.0...80.0)
    }
    
    /// Get current memory usage in MB (simulated)
    public static func getMemoryUsage() -> Double {
        // In a real implementation, this would read system memory metrics
        // For now, returning a random realistic value
        return Double.random(in: 50.0...1000.0)
    }
    
    /// Get number of active threads (simulated)
    public static func getThreadCount() -> Int32 {
        // In a real implementation, this would count actual threads
        // For now, returning a random realistic value
        return Int32.random(in: 1...20)
    }
    
    /// Get process start time (simulated)
    public static func getProcessStartTime() -> DateTime {
        // In a real implementation, this would return the actual process start time
        // For now, returning a fixed time
        return DateTime.now().subtracting(Duration.hours(1))
    }
    
    /// Get disk I/O metrics (simulated)
    public static func getDiskIoMetrics() -> (readSpeed: Double, writeSpeed: Double) {  // MB/s
        return (Double.random(in: 1.0...100.0), Double.random(in: 1.0...50.0))
    }
    
    /// Get network metrics (simulated)
    public static func getNetworkMetrics() -> (throughput: Double, latency: Double) {  // MB/s, ms
        return (Double.random(in: 1.0...100.0), Double.random(in: 0.5...100.0))
    }
    
    /// Calculate performance score based on multiple metrics
    public static func calculatePerformanceScore(
        avgQueryLatency: Duration,
        errorRate: Double,
        throughput: Double,
        cpuUsage: Double,
        memoryUsage: Double,
        targetLatency: Duration,
        targetErrorRate: Double,
        targetThroughput: Double
    ) -> PerformanceScore {
        var score: Double = 0.0
        
        // Latency score (higher weight)
        if avgQueryLatency <= targetLatency {
            score += 40.0  // Perfect if under target
        } else {
            let latencyRatio = Double(targetLatency.milliseconds) / Double(avgQueryLatency.milliseconds)
            score += min(40.0, latencyRatio * 40.0)  // Proportional scoring
        }
        
        // Error rate score (higher weight for reliability)
        if errorRate <= targetErrorRate {
            score += 30.0  // Perfect if at or below target
        } else {
            let errorRatio = targetErrorRate / errorRate
            score += min(30.0, errorRatio * 30.0)
        }
        
        // Throughput score (higher is better)
        if throughput >= targetThroughput {
            score += 20.0  // Perfect if at or above target
        } else {
            let throughputRatio = throughput / targetThroughput
            score += min(20.0, throughputRatio * 20.0)
        }
        
        // Resource usage score (lower is better)
        let resourceScore = max(0.0, 10.0 * (1.0 - min(1.0, cpuUsage / 100.0))) + 
                           max(0.0, 10.0 * (1.0 - min(1.0, memoryUsage / 2000.0)))  // Assuming 2GB max for memory
        score += resourceScore
        
        return PerformanceScore(
            overallScore: min(100.0, score),
            latencyScore: avgQueryLatency <= targetLatency ? 100.0 : (Double(targetLatency.milliseconds) / Double(avgQueryLatency.milliseconds)) * 100.0,
            reliabilityScore: errorRate <= targetErrorRate ? 100.0 : (targetErrorRate / errorRate) * 100.0,
            throughputScore: throughput >= targetThroughput ? 100.0 : (throughput / targetThroughput) * 100.0,
            resourceScore: resourceScore
        )
    }
    
    /// Convert duration to milliseconds for metrics
    public static func durationToMs(duration: Duration) -> Double {
        return Double(duration.nanoseconds) / 1_000_000.0  // Convert nanoseconds to milliseconds
    }
    
    /// Convert duration to seconds for metrics
    public static func durationToSec(duration: Duration) -> Double {
        return Double(duration.nanoseconds) / 1_000_000_000.0  // Convert nanoseconds to seconds
    }
    
    /// Calculate moving average
    public static func calculateMovingAverage(values: Array<Double>, windowSize: Int32) -> Array<Double> {
        if values.isEmpty || windowSize <= 0 || Int(windowSize) > values.size {
            return []
        }
        
        var averages: Array<Double> = []
        
        for i in 0..<(values.size - Int(windowSize) + 1) {
            let window = Array(values[i..<(i + Int(windowSize))])
            let avg = window.reduce(0.0, +) / Double(windowSize)
            averages.append(avg)
        }
        
        return averages
    }
}

/// Performance Score
public class PerformanceScore {
    public let overallScore: Double
    public let latencyScore: Double
    public let reliabilityScore: Double
    public let throughputScore: Double
    public let resourceScore: Double
    
    public init(
        overallScore: Double,
        latencyScore: Double,
        reliabilityScore: Double,
        throughputScore: Double,
        resourceScore: Double
    ) {
        self.overallScore = overallScore
        self.latencyScore = latencyScore
        self.reliabilityScore = reliabilityScore
        self.throughputScore = throughputScore
        self.resourceScore = resourceScore
    }
}

/// Export Format for metrics
public enum ExportFormat {
    case JSON
    case CSV
    case Prometheus
    case Text
    case Custom(formatName: String)
    
    public func toString() -> String {
        switch self {
            case .JSON: return "json"
            case .CSV: return "csv"
            case .Prometheus: return "prometheus"
            case .Text: return "text"
            case .Custom(let formatName): return formatName
        }
    }
}

/// Performance Monitoring Service
public class PerformanceMonitoringService {
    private var metricsCollector: MetricsCollectorImpl
    private var logger: Logger
    private var alertsManager: SyncAlertManager?
    private var config: MetricsConfig
    
    public init(
        collector: MetricsCollectorImpl,
        alertsManager: SyncAlertManager? = None,
        config: MetricsConfig = MetricsConfig()
    ) {
        self.metricsCollector = collector
        self.logger = Logger.getLogger(for: "PerformanceMonitoringService")
        self.alertsManager = alertsManager
        self.config = config
    }
    
    /// Start monitoring with alerts for performance issues
    public func startMonitoring() throws {
        try self.metricsCollector.startCollecting()
        self.logger.info("Performance monitoring started")
    }
    
    /// Stop monitoring
    public func stopMonitoring() throws {
        try self.metricsCollector.stopCollecting()
        self.logger.info("Performance monitoring stopped")
    }
    
    /// Get current system metrics
    public func getSystemMetrics() -> DashboardMetrics {
        return self.metricsCollector.getMetricsForDashboard(
            timeRange: Duration.minutes(5),
            metricTypes: [.CpuUsage, .MemoryUsage, .ThreadPoolUsage]
        )
    }
    
    /// Get database performance metrics
    public func getDatabaseMetrics() -> DashboardMetrics {
        return self.metricsCollector.getMetricsForDashboard(
            timeRange: Duration.minutes(5),
            metricTypes: [.DatabaseQueryTime, .DatabaseConnectionTime, .ConcurrentConnections, .ErrorRate]
        )
    }
    
    /// Get sync performance metrics
    public func getSyncMetrics() -> DashboardMetrics {
        return self.metricsCollector.getMetricsForDashboard(
            timeRange: Duration.minutes(5),
            metricTypes: [.SyncOperationTime, .Throughput, .ErrorRate]
        )
    }
    
    /// Get custom metrics
    public func getCustomMetrics() -> DashboardMetrics {
        return self.metricsCollector.getMetricsForDashboard(
            timeRange: Duration.minutes(5),
            metricTypes: [.Custom(typeName: "All")]
        )
    }
    
    /// Get all metrics for dashboard
    public func getAllMetrics(timeRange: Duration = Duration.minutes(5)) -> DashboardMetrics {
        return self.metricsCollector.getMetricsForDashboard(
            timeRange: timeRange,
            metricTypes: [.CpuUsage, .MemoryUsage, .DatabaseQueryTime, .SyncOperationTime, .Throughput, .ErrorRate]
        )
    }
    
    /// Check for performance issues and create alerts if needed
    public func checkForPerformanceIssues() throws {
        // Get recent metrics
        let recentMetrics = self.metricsCollector.getMetricsForDashboard(
            timeRange: Duration.minutes(1),
            metricTypes: [.DatabaseQueryTime, .SyncOperationTime, .ErrorRate, .Throughput]
        )
        
        // Check for latency issues
        if let latencies = self.metricsCollector.getMetricsByType(type: .DatabaseQueryTime, timeRange: Duration.minutes(1)),
           !latencies.isEmpty {
            let avgLatency = latencies.map { $0.value }.reduce(0.0, +) / Double(latencies.size)
            
            // Define performance thresholds
            let latencyThreshold = 500.0  // 500ms threshold
            
            if avgLatency > latencyThreshold {
                // Create alert about high latency
                let alert = SyncAlert(
                    level: .Warning,
                    alertType: .PerformanceIssue,
                    message: "Database average query latency \(avgLatency.formatted(to: 2))ms exceeded threshold \(latencyThreshold)ms",
                    details: [
                        "metricName": "database_query_time",
                        "actualValue": avgLatency,
                        "thresholdValue": latencyThreshold,
                        "timeRange": "1_minute"
                    ],
                    timestamp: DateTime.now()
                )
                
                if let alertsMgr = self.alertsManager {
                    try alertsMgr.createAlert(alert: alert)
                }
                
                self.logger.warn("Performance alert created for high query latency")
            }
        }
        
        // Check for error rate issues
        if let errors = self.metricsCollector.getMetricsByType(type: .ErrorRate, timeRange: Duration.minutes(1)),
           !errors.isEmpty {
            let avgErrorRate = errors.map { $0.value }.reduce(0.0, +) / Double(errors.size)
            
            let errorRateThreshold = 5.0  // 5% threshold
            
            if avgErrorRate > errorRateThreshold {
                // Create alert about high error rate
                let alert = SyncAlert(
                    level: .Alert,
                    alertType: .HighErrorRate,
                    message: "Error rate \(avgErrorRate.formatted(to: 2))% exceeded threshold \(errorRateThreshold)%",
                    details: [
                        "metricName": "error_rate",
                        "actualValue": avgErrorRate,
                        "thresholdValue": errorRateThreshold,
                        "timeRange": "1_minute"
                    ],
                    timestamp: DateTime.now()
                )
                
                if let alertsMgr = self.alertsManager {
                    try alertsMgr.createAlert(alert: alert)
                }
                
                self.logger.error("Performance alert created for high error rate")
            }
        }
        
        // Check for throughput issues
        if let throughput = self.metricsCollector.getMetricsByType(type: .Throughput, timeRange: Duration.minutes(1)),
           !throughput.isEmpty {
            let avgThroughput = throughput.map { $0.value }.reduce(0.0, +) / Double(throughput.size)
            
            let throughputThreshold = 100.0  // 100 ops/sec threshold
            
            if avgThroughput < throughputThreshold {
                // Create alert about low throughput
                let alert = SyncAlert(
                    level: .Warning,
                    alertType: .LowThroughput,
                    message: "Throughput \(avgThroughput.formatted(to: 2)) ops/sec is below threshold \(throughputThreshold) ops/sec",
                    details: [
                        "metricName": "throughput",
                        "actualValue": avgThroughput,
                        "thresholdValue": throughputThreshold,
                        "timeRange": "1_minute"
                    ],
                    timestamp: DateTime.now()
                )
                
                if let alertsMgr = self.alertsManager {
                    try alertsMgr.createAlert(alert: alert)
                }
                
                self.logger.warn("Performance alert created for low throughput")
            }
        }
        
        self.logger.debug("Performance issue check completed")
    }
    
    /// Export metrics on schedule
    public func exportMetricsOnSchedule() throws {
        if !self.config.enablePersistentStorage {
            return
        }
        
        let exportStr = try self.metricsCollector.exportMetrics(format: self.config.exportFormat)
        let filename = "metrics_\(DateTime.now().format("yyyyMMdd_HHmmss")).\(self.config.exportFormat.getFileExtension())"
        let filepath = self.config.persistentStoragePath + filename
        
        // In a real implementation, this would write to storage
        // For now, just logging
        self.logger.info("Would export metrics to: \(filepath)")
    }
    
    /// Get performance health report
    public func getHealthReport() -> PerformanceHealthReport {
        let allMetrics = self.getAllMetrics(timeRange: Duration.minutes(10))
        let summary = allMetrics.getSummary()
        
        var healthStatus = PerformanceHealthStatus.Good
        
        if let avgQueryTime = summary["db_avg_query_time_ms"], avgQueryTime > 1000.0 {
            healthStatus = .Degraded
        }
        
        if let errorRate = summary["error_rate_percent"], errorRate > 10.0 {
            healthStatus = .Degraded
        }
        
        if let cpuUsage = summary["system_cpu_usage_percent"], cpuUsage > 90.0 {
            healthStatus = .Degraded
        }
        
        if let memoryUsage = summary["system_memory_usage_mb"], memoryUsage > 2000.0 {  // 2GB threshold
            healthStatus = .Degraded
        }
        
        return PerformanceHealthReport(
            status: healthStatus,
            metricsSummary: summary,
            timestamp: DateTime.now(),
            timeRange: Duration.minutes(10)
        )
    }
    
    /// Get metrics stats
    public func getMetricsStats() -> MetricsStats {
        return self.metricsCollector.getMetricsStats()
    }
}

/// Performance Health Status
public enum PerformanceHealthStatus {
    case Excellent  // All metrics in green range
    case Good       // Minor issues but performing well
    case Degraded   // Noticeable performance degradation
    case Critical   // Significant performance issues
    case Warning    // Approaching critical thresholds
}

/// Performance Health Report
public class PerformanceHealthReport {
    public let status: PerformanceHealthStatus
    public let metricsSummary: HashMap<String, Double>
    public let timestamp: DateTime
    public let timeRange: Duration
    public let recommendations: Array<String>
    public let alerts: Array<SyncAlert>
    
    public init(
        status: PerformanceHealthStatus,
        metricsSummary: HashMap<String, Double>,
        timestamp: DateTime,
        timeRange: Duration,
        recommendations: Array<String> = [],
        alerts: Array<SyncAlert> = []
    ) {
        self.status = status
        self.metricsSummary = metricsSummary
        self.timestamp = timestamp
        self.timeRange = timeRange
        self.recommendations = recommendations
        self.alerts = alerts
    }
    
    /// Get performance status as percentage
    public func getStatusPercentage() -> Double {
        switch self.status {
            case .Excellent: return 100.0
            case .Good: return 85.0
            case .Warning: return 70.0
            case .Degraded: return 50.0
            case .Critical: return 30.0
        }
    }
}

/// System Metrics Provider
public class SystemMetricsProvider {
    public init() {}
    
    /// Get system CPU usage
    public func getCpuUsage() -> Double {
        return PerformanceUtils.getCpuUsage()
    }
    
    /// Get system memory usage
    public func getMemoryUsage() -> Double {
        return PerformanceUtils.getMemoryUsage()
    }
    
    /// Get disk I/O metrics
    public func getDiskIoMetrics() -> (readSpeed: Double, writeSpeed: Double) {
        return PerformanceUtils.getDiskIoMetrics()
    }
    
    /// Get network metrics
    public func getNetworkMetrics() -> (throughput: Double, latency: Double) {
        return PerformanceUtils.getNetworkMetrics()
    }
    
    /// Get heap usage
    public func getHeapUsage() -> Double {
        // In a real implementation, this would get the actual heap usage
        // For now, returning a random value
        return Double.random(in: 50.0...800.0)  // MB
    }
    
    /// Get garbage collection metrics
    public func getGarbageCollectionMetrics() -> (collectionCount: Int64, totalPauseTime: Duration) {
        // In a real implementation, this would get GC metrics from the runtime
        // For now, returning sample values
        return (Int64.random(in: 0...100), Duration.milliseconds(Int64.random(in: 1...100)))
    }
}

/// Alert Error for metrics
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

/// Alert Statistics for monitoring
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
            let timeSince = DateTime.now().timeIntervalSince(lastTime)
            let minutesSince = max(0.1, timeSince.seconds / 60.0)  // Prevent division by zero
            return Double(self.totalAlerts) / minutesSince
        }
        return 0.0
    }
    
    public func getTimeSinceLastAlert() -> Duration? {
        if let lastTime = self.lastAlertTime {
            return DateTime.now().timeIntervalSince(lastTime)
        }
        return None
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

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        // Update the time for this operation
        lastAlertTimes[operationId] = DateTime.now()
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

/// Helper method to map metric type to logger level
private func mapMetricTypeToLoggerLevel(_ type: MetricType) -> LogLevel {
    switch type {
        case .ErrorRate: return .WARN
        case .DatabaseQueryTime, .SyncOperationTime:
            // Log high latency as warn/error depending on threshold
            return .INFO  // For metrics, we'll return INFO as default
        case .Custom(_): return .INFO
        default: return .INFO
    }
}

/// Create test user schema for validation
private func createTestUserSchema() -> Schema {
    return Schema(
        name: "TestUserSchema",
        version: "1.0.0",
        description: "Test schema for performance metrics validation",
        entities: [
            EntitySchema(
                name: "User",
                description: "Test user entity for metrics validation",
                fields: [
                    FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true),
                    FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
                    FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255)
                ],
                primaryKey: ["id"],
                indexes: [
                    IndexSchema(name: "idx_user_email", fields: ["email"], isUnique: true)
                ],
                constraints: [
                    ConstraintSchema(
                        name: "chk_user_email_valid",
                        type: .Check,
                        fields: ["email"],
                        expression: "email LIKE '%@%.%'",
                        description: "Email must be valid"
                    )
                ],
                relationships: []
            )
        ],
        enums: [],
        relationships: []
    )
}
