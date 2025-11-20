/*
 * UMI-ORM - Sync Performance Validation Implementation
 *
 * This file implements validation to ensure 95% of sync operations complete 
 * within 3 seconds as specified in the performance requirements.
 */

package umi.orm.src.sync

import std.collections.Array
import std.collections.Dictionary
import std.collections.HashMap
import std.string.String
import std.convert
import std.time.DateTime
import std.time.Duration
import umi.orm.core.Logger
import umi.orm.core.Error
import umi.orm.core.UMIError
import umi.orm.core.ValidationError
import umi.orm.core.database.DatabaseAdapter
import umi.orm.core.sync.SyncEngine
import umi.orm.core.sync.SyncOperation
import umi.orm.core.sync.Conflict
import umi.orm.core.schema.Schema
import umi.orm.core.schema.Table
import umi.orm.core.schema.Field
import umi.orm.utils.WhereClause
import umi.orm.utils.ComparisonOperator
import umi.orm.utils.ValidationResult
import umi.orm.utils.JwtPayload
import umi.orm.utils.TokenValidationResult

/// Performance Validation Result
public class PerformanceValidationResult {
    public let isValid: Bool
    public let violations: Array<String>
    public let warnings: Array<String>
    public let complianceRate: Double  // Percentage of operations meeting target
    public let totalOperations: Int64
    public let compliantOperations: Int64
    public let nonCompliantOperations: Int64
    public let avgLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let maxLatency: Duration
    public let minLatency: Duration
    public let throughput: Double  // Operations per second
    public let timestamp: DateTime
    
    public init(
        isValid: Bool,
        violations: Array<String>,
        warnings: Array<String>,
        complianceRate: Double,
        totalOperations: Int64,
        compliantOperations: Int64,
        nonCompliantOperations: Int64,
        avgLatency: Duration,
        p95Latency: Duration,
        p99Latency: Duration,
        maxLatency: Duration,
        minLatency: Duration,
        throughput: Double,
        timestamp: DateTime = DateTime.now()
    ) {
        self.isValid = isValid
        self.violations = violations
        self.warnings = warnings
        self.complianceRate = complianceRate
        self.totalOperations = totalOperations
        self.compliantOperations = compliantOperations
        self.nonCompliantOperations = nonCompliantOperations
        self.avgLatency = avgLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.maxLatency = maxLatency
        self.minLatency = minLatency
        self.throughput = throughput
        self.timestamp = timestamp
    }
}

/// Performance Validation Configuration
public class PerformanceValidationConfig {
    public var targetLatency: Duration  // 3 seconds per requirement SC-004
    public var complianceThreshold: Double  // 95% compliance required
    public var measurementWindow: Duration  // Time window for validation
    public var sampleSize: Int64  // Number of operations to validate
    public var enableContinuousMonitoring: Bool
    public var validationInterval: Duration
    public var performanceMetricsStorage: StorageType
    public var alertOnViolation: Bool
    public var alertThreshold: Double  // Percentage of violations that trigger alert
    
    public init(
        targetLatency: Duration = Duration.seconds(3),  // 3 seconds from requirement
        complianceThreshold: Double = 95.0,  // 95% from requirement
        measurementWindow: Duration = Duration.minutes(5),
        sampleSize: Int64 = 1000,
        enableContinuousMonitoring: Bool = true,
        validationInterval: Duration = Duration.seconds(30),
        performanceMetricsStorage: StorageType = .InMemory,
        alertOnViolation: Bool = true,
        alertThreshold: Double = 5.0  // Alert if more than 5% of ops violate target
    ) {
        self.targetLatency = targetLatency
        self.complianceThreshold = complianceThreshold
        self.measurementWindow = measurementWindow
        self.sampleSize = sampleSize
        self.enableContinuousMonitoring = enableContinuousMonitoring
        self.validationInterval = validationInterval
        self.performanceMetricsStorage = performanceMetricsStorage
        self.alertOnViolation = alertOnViolation
        self.alertThreshold = alertThreshold
    }
}

/// Storage Type for performance metrics
public enum StorageType {
    case InMemory
    case Database(table: String)
    case File(path: String)
    case Remote(endpoint: String)
}

/// Sync Performance Validator
public class SyncPerformanceValidator {
    private var config: PerformanceValidationConfig
    private var logger: Logger
    private var metricsCollector: PerformanceMetricsCollector
    private var latencyMonitor: LatencyMonitor
    private var validationHistory: Array<PerformanceValidationResult> = []
    private var maxHistorySize: Int64 = 100  // Keep last 100 validation results
    
    public init(
        config: PerformanceValidationConfig = PerformanceValidationConfig(),
        latencyMonitor: LatencyMonitor
    ) {
        self.config = config
        self.logger = Logger.getLogger(for: "SyncPerformanceValidator")
        self.metricsCollector = PerformanceMetricsCollector()
    }
    
    /// Validate performance against the requirements (95% of syncs complete in 3 seconds)
    public func validatePerformance(latencies: Array<Duration>) -> PerformanceValidationResult {
        if latencies.isEmpty {
            return PerformanceValidationResult(
                isValid: false,
                violations: ["No latency data provided for validation"],
                warnings: [],
                complianceRate: 0.0,
                totalOperations: 0,
                compliantOperations: 0,
                nonCompliantOperations: 0,
                avgLatency: Duration.zero,
                p95Latency: Duration.zero,
                p99Latency: Duration.zero,
                maxLatency: Duration.zero,
                minLatency: Duration.zero,
                throughput: 0.0
            )
        }
        
        let totalOps = Int64(latencies.size)
        let compliantOps = Int64(latencies.filter { $0 <= self.config.targetLatency }.size)
        let nonCompliantOps = totalOps - compliantOps
        let complianceRate = Double(compliantOps) / Double(totalOps) * 100.0
        
        var violations: Array<String> = []
        var warnings: Array<String> = []
        
        // Check if compliance rate meets threshold (requirement: 95% of syncs complete in 3 seconds)
        if complianceRate < self.config.complianceThreshold {
            violations.append(
                "Performance compliance too low: \(complianceRate.formatted(to: 2))% < \(self.config.complianceThreshold)% " +
                "threshold. \(nonCompliantOps) operations exceeded \(self.config.targetLatency.milliseconds)ms"
            )
        }
        
        // Calculate average latency
        let avgLatency = self.calculateAverage(latencies: latencies)
        
        // Calculate percentiles
        let p95Latency = self.calculatePercentile(latencies: latencies, percentile: 95.0)
        let p99Latency = self.calculatePercentile(latencies: latencies, percentile: 99.0)
        let maxLatency = self.calculateMax(latencies: latencies)
        let minLatency = self.calculateMin(latencies: latencies)
        
        // Check if P95 latency exceeds target
        if p95Latency > self.config.targetLatency {
            violations.append("P95 latency (\(p95Latency.milliseconds)ms) exceeds target (\(self.config.targetLatency.milliseconds)ms)")
        }
        
        // Check if average latency is concerning
        if avgLatency > self.config.targetLatency.dividing(by: 2.0) {  // If avg is > half the target
            warnings.append("Average latency (\(avgLatency.milliseconds)ms) is high (>\(self.config.targetLatency.dividing(by: 2.0).milliseconds)ms)")
        }
        
        // Check for any operations that severely exceed target
        let severeViolations = latencies.filter { $0 > self.config.targetLatency.multiplying(by: 3.0) }.size
        if severeViolations > 0 {
            warnings.append("\(severeViolations) operations exceeded \(self.config.targetLatency.milliseconds * 3)ms (3x target)")
        }
        
        let isValid = violations.isEmpty
        let throughput = totalOps > 0 ? Double(totalOps) / self.config.measurementWindow.seconds : 0.0
        
        let result = PerformanceValidationResult(
            isValid: isValid,
            violations: violations,
            warnings: warnings,
            complianceRate: complianceRate,
            totalOperations: totalOps,
            compliantOperations: compliantOps,
            nonCompliantOperations: nonCompliantOps,
            avgLatency: avgLatency,
            p95Latency: p95Latency,
            p99Latency: p99Latency,
            maxLatency: maxLatency,
            minLatency: minLatency,
            throughput: throughput
        )
        
        // Store validation result for history
        self.validationHistory.append(result)
        if self.validationHistory.size > self.maxHistorySize {
            // Keep only the most recent results
            self.validationHistory = Array(self.validationHistory[(self.validationHistory.size - Int(self.maxHistorySize))...])
        }
        
        // Log appropriate message
        self.logger.info(
            "Performance validation: \(isValid ? 'PASS' : 'FAIL'), " +
            "Compliance: \(complianceRate.formatted(to: 2))%, " +
            "P95: \(p95Latency.milliseconds)ms, " +
            "Avg: \(avgLatency.milliseconds)ms, " +
            "Throughput: \(throughput.formatted(to: 2)) ops/sec"
        )
        
        return result
    }
    
    /// Validate performance against requirements with continuous monitoring
    public func validatePerformanceWithContinuousMonitoring(metrics: PerformanceMetrics) -> PerformanceValidationResult {
        // Gather latencies for a recent time window
        let recentLatencies = self.metricsCollector.getRecentLatencies(
            window: self.config.measurementWindow,
            limit: self.config.sampleSize
        )
        
        if recentLatencies.isEmpty {
            // If no recent metrics available, use the provided metrics
            return self.validatePerformance(latencies: metrics.getLatencies())
        }
        
        return self.validatePerformance(latencies: recentLatencies)
    }
    
    /// Validate individual sync operation performance
    public func validateOperationPerformance(
        operationId: String,
        actualLatency: Duration
    ) -> PerformanceValidationResult {
        var violations: Array<String> = []
        var warnings: Array<String> = []
        
        if actualLatency > self.config.targetLatency {
            violations.append(
                "Operation \(operationId) exceeded performance target: " +
                "\(actualLatency.milliseconds)ms > \(self.config.targetLatency.milliseconds)ms"
            )
        }
        
        // Check if this exceeds alert threshold
        let violationRate = actualLatency > self.config.targetLatency ? 100.0 : 0.0
        
        let result = PerformanceValidationResult(
            isValid: actualLatency <= self.config.targetLatency,
            violations: violations,
            warnings: warnings,
            complianceRate: actualLatency <= self.config.targetLatency ? 100.0 : 0.0,
            totalOperations: 1,
            compliantOperations: actualLatency <= self.config.targetLatency ? 1 : 0,
            nonCompliantOperations: actualLatency > self.config.targetLatency ? 1 : 0,
            avgLatency: actualLatency,
            p95Latency: actualLatency,
            p99Latency: actualLatency,
            maxLatency: actualLatency,
            minLatency: actualLatency,
            throughput: 0.0  // Throughput not applicable for single operation
        )
        
        return result
    }
    
    /// Get validation history
    public func getValidationHistory(limit: Int64? = None) -> Array<PerformanceValidationResult> {
        let limitCount = limit ?? self.validationHistory.size
        let startIndex = max(0, self.validationHistory.size - Int(limitCount))
        
        return Array(self.validationHistory[startIndex...])
    }
    
    /// Get latest validation result
    public func getLatestValidationResult() -> PerformanceValidationResult? {
        return self.validationHistory.last
    }
    
    /// Check if performance is currently compliant
    public func isPerformanceCompliant() -> Bool {
        if let latestResult = self.getLatestValidationResult() {
            return latestResult.isValid
        }
        return true  // Default to compliant if no data
    }
    
    /// Get trending validation results
    public func getTrendingResults(window: Duration) -> Array<PerformanceValidationResult> {
        let cutoffTime = DateTime.now().subtracting(window)
        return self.validationHistory.filter { result in
            result.timestamp >= cutoffTime
        }
    }
    
    /// Get performance trend (improving, declining, stable)
    public func getPerformanceTrend(window: Duration = Duration.hours(1)) -> PerformanceTrend {
        let trends = self.getTrendingResults(window: window)
        if trends.size < 2 {
            return .Stable  // Need at least 2 results to establish trend
        }
        
        // Compare first and last results in the window
        let initialCompliance = trends.first!.complianceRate
        let finalCompliance = trends.last!.complianceRate
        
        let change = finalCompliance - initialCompliance
        let threshold = 5.0  // Consider significant change > 5%
        
        if change > threshold {
            return .Improving
        } else if change < -threshold {
            return .Declining
        } else {
            return .Stable
        }
    }
    
    /// Start continuous performance monitoring
    public func startContinuousMonitoring() -> Unit {
        if !self.config.enableContinuousMonitoring {
            self.logger.warn("Continuous monitoring not enabled in configuration")
            return
        }
        
        // In a real implementation, this would start a background thread/process
        // to continuously validate performance against metrics
        self.logger.info("Started continuous performance monitoring with interval \(self.config.validationInterval)")
    }
    
    /// Stop continuous performance monitoring
    public func stopContinuousMonitoring() -> Unit {
        // In a real implementation, this would stop the background monitoring
        self.logger.info("Stopped continuous performance monitoring")
    }
    
    /// Check if alert should be triggered based on validation result
    public func shouldTriggerAlert(result: PerformanceValidationResult) -> Bool {
        let violationRate = Double(result.nonCompliantOperations) / Double(result.totalOperations) * 100.0
        return violationRate > self.config.alertThreshold && !result.isValid
    }
    
    // MARK: - Private Helper Methods
    
    /// Calculate average latency
    private func calculateAverage(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let totalNs = latencies.reduce(Int64(0)) { sum, duration in
            sum + duration.nanoseconds
        }
        
        return Duration.nanoseconds(totalNs / Int64(latencies.size))
    }
    
    /// Calculate percentile latency
    private func calculatePercentile(latencies: Array<Duration>, percentile: Double) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let sortedLatencies = latencies.sorted { $0.nanoseconds < $1.nanoseconds }
        let index = Int(Double(sortedLatencies.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, sortedLatencies.size - 1))
        
        return sortedLatencies[clampedIndex]
    }
    
    /// Calculate max latency
    private func calculateMax(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        return latencies.max { $0.nanoseconds < $1.nanoseconds } ?? Duration.zero
    }
    
    /// Calculate min latency
    private func calculateMin(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        return latencies.min { $0.nanoseconds < $1.nanoseconds } ?? Duration.zero
    }
}

/// Performance Metrics Collector
public class PerformanceMetricsCollector {
    private var latencyHistory: Array<(timestamp: DateTime, latency: Duration)> = []
    private var maxHistorySize: Int64 = 10000  // Keep last 10k measurements
    
    public init(initialMaxHistorySize: Int64 = 10000) {
        self.maxHistorySize = initialMaxHistorySize
    }
    
    /// Record a latency measurement
    public func recordLatency(latency: Duration) -> Unit {
        self.latencyHistory.append((timestamp: DateTime.now(), latency: latency))
        
        // Trim history if needed
        if self.latencyHistory.size > self.maxHistorySize {
            let excess = self.latencyHistory.size - Int(Int(self.maxHistorySize))
            self.latencyHistory = Array(self.latencyHistory[excess...])
        }
    }
    
    /// Get recent latencies within a time window
    public func getRecentLatencies(window: Duration, limit: Int64) -> Array<Duration> {
        let cutoffTime = DateTime.now().subtracting(window)
        let recentEntries = self.latencyHistory.filter { entry in
            entry.timestamp >= cutoffTime
        }
        
        let recentLatencies = recentEntries.map { $0.latency }
        let limitedLatencies = Array(recentLatencies[0..<min(recentLatencies.size, Int(limit))])
        
        return limitedLatencies
    }
    
    /// Get all recorded latencies
    public func getAllLatencies() -> Array<Duration> {
        return self.latencyHistory.map { $0.latency }
    }
    
    /// Clear the metrics history
    public func clearHistory() -> Unit {
        self.latencyHistory = []
    }
    
    /// Get latency history size
    public func getHistorySize() -> Int64 {
        return Int64(self.latencyHistory.size)
    }
    
    /// Get average latency for the last duration window
    public func getAverageLatency(window: Duration) -> Duration? {
        let recent = self.getRecentLatencies(window: window, limit: self.maxHistorySize)
        if recent.isEmpty {
            return None
        }
        
        let totalNs = recent.reduce(Int64(0)) { sum, duration in sum + duration.nanoseconds }
        return Duration.nanoseconds(totalNs / Int64(recent.size))
    }
    
    /// Get P95 latency for the last duration window
    public func getP95Latency(window: Duration) -> Duration? {
        let recent = self.getRecentLatencies(window: window, limit: self.maxHistorySize)
        if recent.isEmpty {
            return None
        }
        
        let sorted = recent.sorted { $0.nanoseconds < $1.nanoseconds }
        let p95Index = Int(Double(sorted.size - 1) * 95.0 / 100.0)
        let clampedIndex = max(0, min(p95Index, sorted.size - 1))
        
        return sorted[clampedIndex]
    }
    
    /// Get compliance rate for the last duration window
    public func getComplianceRate(window: Duration, target: Duration) -> Double {
        let recent = self.getRecentLatencies(window: window, limit: self.maxHistorySize)
        if recent.isEmpty {
            return 0.0
        }
        
        let compliant = Int64(recent.filter { $0 <= target }.size)
        return Double(compliant) / Double(recent.size) * 100.0
    }
}

/// Performance Trend
public enum PerformanceTrend {
    case Improving   // Performance is getting better
    case Declining   // Performance is getting worse
    case Stable      // Performance is holding steady
    
    public func toString() -> String {
        switch self {
            case .Improving: return "improving"
            case .Declining: return "declining"
            case .Stable: return "stable"
        }
    }
}

/// Performance Validation Utilities
public class PerformanceValidationUtils {
    /// Calculate SLA compliance percentage
    public static func calculateSlaCompliance(latencies: Array<Duration>, target: Duration) -> Double {
        if latencies.isEmpty {
            return 0.0
        }
        
        let compliant = latencies.filter { $0 <= target }.size
        return Double(compliant) / Double(latencies.size) * 100.0
    }
    
    /// Calculate percentile from latencies
    public static func calculatePercentile(latencies: Array<Duration>, percentile: Double) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let sorted = latencies.sorted { $0.nanoseconds < $1.nanoseconds }
        let index = Int(Double(sorted.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, sorted.size - 1))
        
        return sorted[clampedIndex]
    }
    
    /// Calculate moving average latency
    public static func calculateMovingAverage(latencies: Array<Duration>, windowSize: Int) -> Array<Duration> {
        if latencies.isEmpty || windowSize <= 0 {
            return []
        }
        
        var averages: Array<Duration> = []
        
        for i in 0..<(latencies.size - windowSize + 1) {
            let window = Array(latencies[i..<(i + windowSize)])
            let avg = calculateAverage(latencies: window)
            averages.append(avg)
        }
        
        return averages
    }
    
    /// Calculate average from latencies
    private static func calculateAverage(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let totalNs = latencies.reduce(Int64(0)) { sum, duration in sum + duration.nanoseconds }
        return Duration.nanoseconds(totalNs / Int64(latencies.size))
    }
    
    /// Detect performance anomalies
    public static func detectAnomalies(latencies: Array<Duration>, threshold: Double) -> Array<Int> {
        if latencies.isEmpty {
            return []
        }
        
        let avg = calculateAverage(latencies: latencies)
        let thresholdValue = Duration.nanoseconds(Int64(Double(avg.nanoseconds) * threshold))
        
        var anomalyIndices: Array<Int> = []
        
        for (i, latency) in latencies.enumerated() {
            if latency > avg.adding(thresholdValue) {
                anomalyIndices.append(i)
            }
        }
        
        return anomalyIndices
    }
    
    /// Get performance rating based on compliance rate
    public static func getPerformanceRating(complianceRate: Double) -> PerformanceRating {
        if complianceRate >= 95.0 {
            return .Excellent
        } else if complianceRate >= 90.0 {
            return .Good
        } else if complianceRate >= 80.0 {
            return .Fair
        } else if complianceRate >= 70.0 {
            return .Poor
        } else {
            return .Unacceptable
        }
    }
}

/// Performance Rating
public enum PerformanceRating {
    case Excellent   // 95%+ compliance
    case Good        // 90-94.9% compliance
    case Fair        // 80-89.9% compliance
    case Poor        // 70-79.9% compliance
    case Unacceptable // <70% compliance
    
    public func toString() -> String {
        switch self {
            case .Excellent: return "excellent"
            case .Good: return "good"
            case .Fair: return "fair"
            case .Poor: return "poor"
            case .Unacceptable: return "unacceptable"
        }
    }
    
    public func getColorCode() -> String {
        switch self {
            case .Excellent: return "green"
            case .Good: return "lightgreen"
            case .Fair: return "yellow"
            case .Poor: return "orange"
            case .Unacceptable: return "red"
        }
    }
    
    public func getScore() -> Double {
        switch self {
            case .Excellent: return 95.0
            case .Good: return 85.0
            case .Fair: return 70.0
            case .Poor: return 50.0
            case .Unacceptable: return 25.0
        }
    }
}

/// Performance Metrics
public class PerformanceMetrics {
    public let latencies: Array<Duration>
    public let throughput: Double     // Operations per second
    public let operationCount: Int64
    public let startTime: DateTime
    public let endTime: DateTime
    public let errors: Int64
    public let errorRate: Double      // Percentage of errors
    
    public init(
        latencies: Array<Duration> = [],
        throughput: Double = 0.0,
        operationCount: Int64 = 0,
        startTime: DateTime,
        endTime: DateTime,
        errors: Int64 = 0
    ) {
        self.latencies = latencies
        self.throughput = throughput
        self.operationCount = operationCount
        self.startTime = startTime
        self.endTime = endTime
        self.errors = errors
        self.errorRate = operationCount > 0 ? Double(errors) / Double(operationCount) * 100.0 : 0.0
    }
    
    /// Get all latencies
    public func getLatencies() -> Array<Duration> {
        return self.latencies
    }
    
    /// Get average latency
    public func getAverageLatency() -> Duration {
        if self.latencies.isEmpty {
            return Duration.zero
        }
        
        let totalNs = self.latencies.reduce(Int64(0)) { sum, duration in sum + duration.nanoseconds }
        return Duration.nanoseconds(totalNs / Int64(self.latencies.size))
    }
    
    /// Get P95 latency
    public func getP95Latency() -> Duration {
        return PerformanceValidationUtils.calculatePercentile(latencies: self.latencies, percentile: 95.0)
    }
    
    /// Get P99 latency
    public func getP99Latency() -> Duration {
        return PerformanceValidationUtils.calculatePercentile(latencies: self.latencies, percentile: 99.0)
    }
    
    /// Get max latency
    public func getMaxLatency() -> Duration {
        if self.latencies.isEmpty {
            return Duration.zero
        }
        
        return self.latencies.max { $0.nanoseconds < $1.nanoseconds } ?? Duration.zero
    }
    
    /// Get min latency
    public func getMinLatency() -> Duration {
        if self.latencies.isEmpty {
            return Duration.zero
        }
        
        return self.latencies.min { $0.nanoseconds < $1.nanoseconds } ?? Duration.zero
    }
    
    /// Get compliance rate against a target
    public func getComplianceRate(target: Duration) -> Double {
        return PerformanceValidationUtils.calculateSlaCompliance(latencies: self.latencies, target: target)
    }
}

/// Performance Alert
public class PerformanceAlert {
    public let alertId: String
    public let alertType: AlertType
    public let level: AlertLevel
    public let message: String
    public let details: HashMap<String, Any>
    public let timestamp: DateTime
    public let operationId: String?
    public let actualValue: Duration
    public let targetValue: Duration
    public let violationPercentage: Double
    
    public init(
        alertType: AlertType,
        level: AlertLevel,
        message: String,
        actualValue: Duration,
        targetValue: Duration,
        details: HashMap<String, Any> = HashMap<String, Any>(),
        operationId: String? = None,
        timestamp: DateTime = DateTime.now()
    ) {
        self.alertId = "perf_alert_" + String(Int64.random(in: 0...Int64.max))
        self.alertType = alertType
        self.level = level
        self.message = message
        self.details = details
        self.actualValue = actualValue
        self.targetValue = targetValue
        self.operationId = operationId
        self.timestamp = timestamp
        self.violationPercentage = (Double(actualValue.milliseconds) - Double(targetValue.milliseconds)) / Double(targetValue.milliseconds) * 100.0
    }
    
    public func toAlert() -> SyncAlert {
        return SyncAlert(
            id: self.alertId,
            level: self.level,
            alertType: .PerformanceIssue,
            message: self.message,
            operationId: self.operationId,
            timestamp: self.timestamp,
            details: self.details
        )
    }
}

/// Alert Statistics for tracking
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
    public var alertRatePerMinute: Double = 0.0
    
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
            let minsSince = max(0.001, timeDiff.seconds / 60.0)  // Avoid division by zero
            return Double(self.totalAlerts) / minsSince
        }
        return 0.0
    }
}

/// Alert error definitions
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
            case .notificationFailed(let dest, let err):
                return "Failed to send notification to \(dest): \(err)"
            case .configError(let configMessage):
                return "Alert configuration error: \(configMessage)"
        }
    }
}

/// Helper to map alert level to log level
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
        
        // Update the alert time for this operation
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
