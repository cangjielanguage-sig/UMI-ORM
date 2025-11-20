/*
 * UMI-ORM - Sync Alerts System Implementation
 *
 * This file implements the sync alerts system that provides notifications
 * when latency exceeds the 500ms target, as specified in the requirements.
 */

package umi.orm.monitoring

import std.collections.{Array, HashMap}
import std.string.{String}
import std.convert.{Int32, Int64, Double}
import std.time.{DateTime, Duration}
import std.json.{JsonObject, JsonValue, JsonArray}
import umi.orm.core.{Any, Error, Logger}
import umi.orm.core.database.{DatabaseConfig}
import umi.orm.core.sync.{SyncType}
import umi.orm.core.schema.{Schema}
import umi.orm.utils.{NodeInfo, NodeStatus}

/// Alert Level
public enum AlertLevel {
    case Info      // Informational
    case Warning   // Potential issue
    case Alert     // Action required
    case Critical  // Critical issue
    case Emergency // Emergency issue requiring immediate action
}

/// Alert Type
public enum AlertType {
    case LatencyExceeded     // Sync latency exceeded threshold
    case SyncFailed         // Sync operation failed
    case ConnectionLost     // Connection to database lost
    case HighErrorRate      // Error rate above threshold
    case LowThroughput      // Throughput below threshold
    case ResourceExhausted  // System resources exhausted
    case ConsistencyError   // Data consistency issue
    case PerformanceIssue   // General performance issue
    case ConnectionIssue    // Connection-related issue
    case Custom(typeName: String)  // Custom alert type
    
    public func toString() -> String {
        switch self {
            case .LatencyExceeded: return "latency_exceeded"
            case .SyncFailed: return "sync_failed"
            case .ConnectionLost: return "connection_lost"
            case .HighErrorRate: return "high_error_rate"
            case .LowThroughput: return "low_throughput"
            case .ResourceExhausted: return "resource_exhausted"
            case .ConsistencyError: return "consistency_error"
            case .PerformanceIssue: return "performance_issue"
            case .ConnectionIssue: return "connection_issue"
            case .Custom(let typeName): return typeName
        }
    }
}

/// Sync Alert
public class SyncAlert {
    public let id: String
    public let level: AlertLevel
    public let alertType: AlertType
    public let message: String
    public let operationId: String?
    public let timestamp: DateTime
    public let details: HashMap<String, Any>
    public let source: String?
    public let target: String?
    public let duration: Duration?
    public let resolved: Bool
    public let acknowledged: Bool
    public let acknowledgedBy: String?
    public let acknowledgedAt: DateTime?
    public let resolvedBy: String?
    public let resolvedAt: DateTime?
    
    public init(
        id: String = "alert_" + String(Int64.random(in: 0...Int64.max)),
        level: AlertLevel,
        alertType: AlertType,
        message: String,
        operationId: String? = None,
        timestamp: DateTime = DateTime.now(),
        details: HashMap<String, Any> = HashMap<String, Any>(),
        source: String? = None,
        target: String? = None,
        duration: Duration? = None,
        resolved: Bool = false,
        acknowledged: Bool = false
    ) {
        self.id = id
        self.level = level
        self.alertType = alertType
        self.message = message
        self.operationId = operationId
        self.timestamp = timestamp
        self.details = details
        self.source = source
        self.target = target
        self.duration = duration
        self.resolved = resolved
        self.acknowledged = acknowledged
        self.acknowledgedBy = None
        self.acknowledgedAt = None
        self.resolvedBy = None
        self.resolvedAt = None
    }
    
    /// Acknowledge the alert
    public func acknowledge(byUser: String) {
        self.acknowledged = true
        self.acknowledgedBy = byUser
        self.acknowledgedAt = DateTime.now()
    }
    
    /// Resolve the alert
    public func resolve(byUser: String) {
        self.resolved = true
        self.resolvedBy = byUser
        self.resolvedAt = DateTime.now()
    }
    
    /// Check if alert is active (not acknowledged or resolved)
    public func isActive() -> Bool {
        return !self.acknowledged && !self.resolved
    }
    
    /// Get the age of the alert
    public func getAge() -> Duration {
        return DateTime.now().timeIntervalSince(self.timestamp)
    }
    
    /// Check if alert is critical or above
    public func isCriticalOrAbove() -> Bool {
        switch self.level {
            case .Critical, .Emergency: return true
            case .Info, .Warning, .Alert: return false
        }
    }
    
    /// Convert to JSON representation
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "id", value: JsonValue(self.id))
        json.set(key: "level", value: JsonValue(self.level.toString()))
        json.set(key: "alertType", value: JsonValue(self.alertType.toString()))
        json.set(key: "message", value: JsonValue(self.message))
        json.set(key: "operationId", value: JsonValue(self.operationId ?? ""))
        json.set(key: "timestamp", value: JsonValue(self.timestamp.toString()))
        json.set(key: "source", value: JsonValue(self.source ?? ""))
        json.set(key: "target", value: JsonValue(self.target ?? ""))
        json.set(key: "resolved", value: JsonValue(self.resolved))
        json.set(key: "acknowledged", value: JsonValue(self.acknowledged))
        json.set(key: "durationMs", value: JsonValue(self.duration?.milliseconds ?? 0))
        
        // Add details as JSON object
        let detailsJson = JsonObject()
        for (key, value) in self.details {
            detailsJson.set(key: key, value: SyncAlertUtils.anyToJson(value: value))
        }
        json.set(key: "details", value: JsonValue(detailsJson))
        
        if let ackBy = self.acknowledgedBy {
            json.set(key: "acknowledgedBy", value: JsonValue(ackBy))
        }
        
        if let ackAt = self.acknowledgedAt {
            json.set(key: "acknowledgedAt", value: JsonValue(ackAt.toString()))
        }
        
        if let resBy = self.resolvedBy {
            json.set(key: "resolvedBy", value: JsonValue(resBy))
        }
        
        if let resAt = self.resolvedAt {
            json.set(key: "resolvedAt", value: JsonValue(resAt.toString()))
        }
        
        return json
    }
}

/// Alert Configuration
public class AlertConfig {
    public let latencyThreshold: Duration
    public let errorRateThreshold: Double
    public let throughputThreshold: Double
    public let enableNotifications: Bool
    public let notificationChannels: Array<NotificationChannel>
    public let alertCooldown: Duration  // Minimum time between alerts for same operation
    public let enableDetailedLogging: Bool
    public let maxAlertHistory: Int64
    public let autoAcknowledgeCritical: Bool
    public let enableSLAAlerts: Bool
    
    public init(
        latencyThreshold: Duration = Duration.milliseconds(500),
        errorRateThreshold: Double = 5.0,  // Percentage
        throughputThreshold: Double = 1000.0,  // Operations per second
        enableNotifications: Bool = true,
        notificationChannels: Array<NotificationChannel> = [.Log],
        alertCooldown: Duration = Duration.seconds(30),
        enableDetailedLogging: Bool = true,
        maxAlertHistory: Int64 = 10000,
        autoAcknowledgeCritical: Bool = false,
        enableSLAAlerts: Bool = true
    ) {
        self.latencyThreshold = latencyThreshold
        self.errorRateThreshold = errorRateThreshold
        self.throughputThreshold = throughputThreshold
        self.enableNotifications = enableNotifications
        self.notificationChannels = notificationChannels
        self.alertCooldown = alertCooldown
        self.enableDetailedLogging = enableDetailedLogging
        self.maxAlertHistory = maxAlertHistory
        self.autoAcknowledgeCritical = autoAcknowledgeCritical
        self.enableSLAAlerts = enableSLAAlerts
    }
}

/// Notification Channel
public enum NotificationChannel {
    case Log
    case Email(address: String)
    case Slack(webhookUrl: String)
    case Webhook(url: String)
    case Sms(phoneNumber: String)
    case Console
    case Custom(channelName: String)
    
    public func toString() -> String {
        switch self {
            case .Log: return "log"
            case .Email(_): return "email"
            case .Slack(_): return "slack"
            case .Webhook(_): return "webhook"
            case .Sms(_): return "sms"
            case .Console: return "console"
            case .Custom(let channelName): return channelName
        }
    }
}

/// Alert Manager Interface
public interface AlertManagerInterface {
    func createAlert(alert: SyncAlert) throws -> String
    func getAlert(id: String) -> SyncAlert?
    func getAllAlerts() -> Array<SyncAlert>
    func getActiveAlerts() -> Array<SyncAlert>
    func getAlertsByType(type: AlertType) -> Array<SyncAlert>
    func getAlertsByLevel(level: AlertLevel) -> Array<SyncAlert>
    func acknowledgeAlert(id: String, user: String) throws -> Bool
    func resolveAlert(id: String, user: String) throws -> Bool
    func sendNotification(alert: SyncAlert, channel: NotificationChannel) throws
    func processLatencyAlert(operationId: String, actualLatency: Duration, targetLatency: Duration) throws
    func getAlertStats() -> AlertStats
    func clearResolvedAlerts() throws
}

/// Sync Alert Manager Implementation
public class SyncAlertManager : AlertManagerInterface {
    private var alerts: Array<SyncAlert> = []
    private var config: AlertConfig
    private var logger: Logger
    private var lastLatencyAlertTime: HashMap<String, DateTime> = HashMap<String, DateTime>()
    private var stats: AlertStats
    
    public init(config: AlertConfig = AlertConfig()) {
        self.config = config
        self.logger = Logger.getLogger(for: "SyncAlertManager")
        self.stats = AlertStats()
    }
    
    /// Create a new alert
    public func createAlert(alert: SyncAlert) throws -> String {
        // Check if alert should be subject to cooldown
        if self.shouldApplyCooldown(alert: alert) {
            self.logger.info("Alert suppressed due to cooldown for operation \(alert.operationId ?? 'unknown')")
            return alert.id  // Return ID but don't process the alert
        }
        
        // Add alert to the list
        self.alerts.append(alert)
        
        // Update statistics
        self.updateStatsForNewAlert(alert: alert)
        
        // Send notifications if enabled
        if self.config.enableNotifications {
            for channel in self.config.notificationChannels {
                do {
                    try self.sendNotification(alert: alert, channel: channel)
                } catch error {
                    self.logger.error("Failed to send notification via \(channel.toString()): \(error)")
                }
            }
        }
        
        // Log the alert creation
        self.logger.log(
            level: self.mapAlertLevelToLoggerLevel(alert.level),
            message: "Alert created [\(alert.level)]: \(alert.message)"
        )
        
        // Trim alert history if needed to maintain size
        if self.alerts.size > self.config.maxAlertHistory {
            let excess = self.alerts.size - Int(Int(self.config.maxAlertHistory))
            self.alerts = Array(self.alerts[excess...])
        }
        
        return alert.id
    }
    
    /// Get an alert by ID
    public func getAlert(id: String) -> SyncAlert? {
        return self.alerts.first { $0.id == id }
    }
    
    /// Get all alerts
    public func getAllAlerts() -> Array<SyncAlert> {
        return self.alerts
    }
    
    /// Get active alerts
    public func getActiveAlerts() -> Array<SyncAlert> {
        return self.alerts.filter { $0.isActive() }
    }
    
    /// Get alerts by type
    public func getAlertsByType(type: AlertType) -> Array<SyncAlert> {
        return self.alerts.filter { $0.alertType == type }
    }
    
    /// Get alerts by level
    public func getAlertsByLevel(level: AlertLevel) -> Array<SyncAlert> {
        return self.alerts.filter { $0.level == level }
    }
    
    /// Acknowledge an alert
    public func acknowledgeAlert(id: String, user: String) throws -> Bool {
        if let index = self.alerts.firstIndex(where: { $0.id == id }) {
            var alert = self.alerts[index]
            alert.acknowledge(byUser: user)
            self.alerts[index] = alert
            
            // Update stats
            self.stats.acknowledgedAlerts += 1
            self.stats.activeAlerts -= 1
            
            self.logger.info("Alert \(id) acknowledged by \(user)")
            return true
        }
        
        throw AlertError.alertNotFound(id: id)
    }
    
    /// Resolve an alert
    public func resolveAlert(id: String, user: String) throws -> Bool {
        if let index = self.alerts.firstIndex(where: { $0.id == id }) {
            var alert = self.alerts[index]
            alert.resolve(byUser: user)
            self.alerts[index] = alert
            
            // Update stats
            self.stats.resolvedAlerts += 1
            self.stats.activeAlerts -= 1
            
            self.logger.info("Alert \(id) resolved by \(user)")
            return true
        }
        
        throw AlertError.alertNotFound(id: id)
    }
    
    /// Send notification for an alert
    public func sendNotification(alert: SyncAlert, channel: NotificationChannel) throws {
        switch channel {
            case .Log:
                self.logger.log(
                    level: self.mapAlertLevelToLoggerLevel(alert.level),
                    message: "[\(alert.level)] \(alert.message) - Operation: \(alert.operationId ?? 'unknown')"
                )
                
            case .Console:
                print("[\(alert.level)] \(alert.message) - Operation: \(alert.operationId ?? 'unknown')")
                
            case .Email(let address):
                // In a real implementation, would send actual email
                // For this demo, just logging
                self.logger.info("Would send email alert to \(address) about: \(alert.message)")
                
            case .Slack(let webhookUrl):
                // In a real implementation, would send to Slack webhook
                // For this demo, just logging
                self.logger.info("Would send Slack alert to \(webhookUrl) about: \(alert.message)")
                
            case .Webhook(let url):
                // In a real implementation, would make HTTP request
                self.logger.info("Would send webhook alert to \(url) about: \(alert.message)")
                
            case .Sms(let phone):
                // In a real implementation, would send SMS
                self.logger.info("Would send SMS alert to \(phone) about: \(alert.message)")
                
            case .Custom(let channelName):
                // Custom channel implementation
                self.logger.info("Sending custom channel alert via \(channelName) about: \(alert.message)")
        }
    }
    
    /// Process latency alert - the main functionality for detecting latency >500ms
    public func processLatencyAlert(operationId: String, actualLatency: Duration, targetLatency: Duration) throws {
        if actualLatency > targetLatency {
            let overrun = actualLatency.subtracting(targetLatency)
            let overrunPercent = Double(actualLatency.milliseconds) / Double(targetLatency.milliseconds) * 100.0
            
            let alertMessage = "Latency exceeded target: \(actualLatency.milliseconds)ms > \(targetLatency.milliseconds)ms (overrun: \(overrun.milliseconds)ms, \(overrunPercent.formatted(to: 2))% exceed)"
            
            var details = HashMap<String, Any>()
            details["operationId"] = operationId
            details["actualLatency"] = Double(actualLatency.milliseconds)
            details["targetLatency"] = Double(targetLatency.milliseconds)
            details["overrunMs"] = Double(overrun.milliseconds)
            details["overrunPercent"] = overrunPercent
            
            let alert = SyncAlert(
                level: .Warning,  // For latency threshold exceeded
                alertType: .LatencyExceeded,
                message: alertMessage,
                operationId: operationId,
                details: details,
                duration: actualLatency
            )
            
            try self.createAlert(alert: alert)
            
            self.logger.warn("Latency threshold exceeded: \(actualLatency.milliseconds)ms > \(targetLatency.milliseconds)ms")
        }
    }
    
    /// Process sync failure alert
    public func processSyncFailure(operationId: String, error: Error) throws {
        let alert = SyncAlert(
            level: .Alert,
            alertType: .SyncFailed,
            message: "Sync operation failed: \(error)",
            operationId: operationId,
            details: ["operationId": operationId, "error": String(describing: error)],
            duration: None
        )
        
        try self.createAlert(alert: alert)
        
        self.logger.error("Sync failure alert created: \(error)")
    }
    
    /// Process high error rate alert
    public func processHighErrorRate(currentRate: Double, threshold: Double) throws {
        if currentRate > threshold {
            let alert = SyncAlert(
                level: .Warning,
                alertType: .HighErrorRate,
                message: "Error rate exceeded threshold: \(currentRate.formatted(to: 2))% > \(threshold.formatted(to: 2))%",
                details: ["currentRate": currentRate, "threshold": threshold],
                duration: None
            )
            
            try self.createAlert(alert: alert)
            
            self.logger.warn("High error rate detected: \(currentRate.formatted(to: 2))% > \(threshold.formatted(to: 2))%")
        }
    }
    
    /// Process low throughput alert
    public func processLowThroughput(currentThroughput: Double, threshold: Double) throws {
        if currentThroughput < threshold {
            let alert = SyncAlert(
                level: .Warning,
                alertType: .LowThroughput,
                message: "Throughput below threshold: \(currentThroughput.formatted(to: 2)) ops/sec < \(threshold.formatted(to: 2)) ops/sec",
                details: ["currentThroughput": currentThroughput, "threshold": threshold],
                duration: None
            )
            
            try self.createAlert(alert: alert)
            
            self.logger.warn("Low throughput detected: \(currentThroughput.formatted(to: 2)) ops/sec < \(threshold.formatted(to: 2)) ops/sec")
        }
    }
    
    /// Get alert statistics
    public func getAlertStats() -> AlertStats {
        return self.stats
    }
    
    /// Clear resolved alerts from memory
    public func clearResolvedAlerts() throws {
        let initialCount = self.alerts.size
        self.alerts = self.alerts.filter { !$0.resolved }
        let removedCount = initialCount - self.alerts.size
        
        self.logger.info("Cleared \(removedCount) resolved alerts from alert history")
    }
    
    /// Check if alert is subject to cooldown period
    private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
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
    
    /// Update statistics for new alert
    private func updateStatsForNewAlert(alert: SyncAlert) {
        self.stats.totalAlerts += 1
        self.stats.activeAlerts += 1
        self.stats.lastAlertTime = DateTime.now()
        
        switch alert.level {
            case .Info: self.stats.infoAlerts += 1
            case .Warning: self.stats.warningAlerts += 1
            case .Alert: self.stats.alertAlerts += 1
            case .Critical: self.stats.criticalAlerts += 1
            case .Emergency: self.stats.emergencyAlerts += 1
        }
        
        switch alert.alertType {
            case .LatencyExceeded: self.stats.latencyAlerts += 1
            case .SyncFailed, .ConnectionLost: self.stats.syncFailureAlerts += 1
            case .HighErrorRate: self.stats.errorRateAlerts += 1
            case .LowThroughput: self.stats.throughputAlerts += 1
            case .ConnectionIssue: self.stats.connectionAlerts += 1
            default: break
        }
    }
    
    /// Map alert level to logger level
    private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
        switch level {
            case .Info: return .INFO
            case .Warning: return .WARN
            case .Alert: return .ERROR
            case .Critical: return .ERROR
            case .Emergency: return .FATAL
        }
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
    
    public func getAverageAlertFrequency() -> Double {
        if let lastTime = self.lastAlertTime {
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            let minutesSince = max(1.0, timeDiff.seconds / 60.0)  // Minimum 1 minute to avoid division by zero
            return Double(self.totalAlerts) / minutesSince
        }
        return 0.0
    }
}

/// Alert Error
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

/// Alert Utilities
public class SyncAlertUtils {
    /// Convert any value to JSON value
    public static func anyToJson(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(string: str)
            case let int64 as Int64:
                return JsonValue(number: Double(int64))
            case let int32 as Int32:
                return JsonValue(number: Double(int32))
            case let double as Double:
                return JsonValue(number: double)
            case let float as Float:
                return JsonValue(number: Double(float))
            case let bool as Bool:
                return JsonValue(bool: bool)
            case let date as DateTime:
                return JsonValue(string: date.toString())
            case let jsonObj as JsonObject:
                return JsonValue(object: jsonObj)
            case let jsonArr as JsonArray:
                return JsonValue(array: jsonArr)
            default:
                return JsonValue(string: String(describing: value))
        }
    }
    
    /// Format duration for display
    public static func formatDuration(duration: Duration) -> String {
        if duration.milliseconds < 1000 {
            return "\(duration.milliseconds)ms"
        } else if duration.seconds < 60 {
            return "\(duration.seconds)s"
        } else {
            return "\(duration.minutes)m\(duration.remainderSeconds)s"
        }
    }
    
    /// Check if a latency value exceeds the 500ms threshold
    public static func exceedsLatencyThreshold(latency: Duration, threshold: Duration = Duration.milliseconds(500)) -> Bool {
        return latency > threshold
    }
    
    /// Calculate latency overrun percentage
    public static func calculateLatencyOverrunPercentage(actual: Duration, target: Duration) -> Double {
        if target.milliseconds == 0 {
            return 0.0
        }
        return (Double(actual.milliseconds) - Double(target.milliseconds)) / Double(target.milliseconds) * 100.0
    }
    
    /// Create alert message for latency exceeded
    public static func createLatencyExceededMessage(actual: Duration, target: Duration) -> String {
        let overrunPercent = self.calculateLatencyOverrunPercentage(actual: actual, target: target)
        return "Latency exceeded target: \(self.formatDuration(duration: actual)) > \(self.formatDuration(duration: target)) (\(overrunPercent.formatted(to: 2))% overrun)"
    }
    
    /// Create alert message for sync failure
    public static func createSyncFailureMessage(operationId: String, error: Error) -> String {
        return "Sync operation \(operationId) failed: \(String(describing: error))"
    }
    
    /// Create alert message for high error rate
    public static func createHighErrorRateMessage(currentRate: Double, threshold: Double) -> String {
        return "Error rate exceeded threshold: \(currentRate.formatted(to: 2))% > \(threshold.formatted(to: 2))%"
    }
    
    /// Create alert message for low throughput
    public static func createLowThroughputMessage(currentThroughput: Double, threshold: Double) -> String {
        return "Throughput below threshold: \(currentThroughput.formatted(to: 2)) ops/sec < \(threshold.formatted(to: 2)) ops/sec"
    }
    
    /// Get appropriate alert level based on severity
    public static func getAlertLevelBySeverity(
        metric: Double,
        minWarning: Double,
        minAlert: Double,
        minCritical: Double
    ) -> AlertLevel {
        if metric >= minCritical {
            return .Critical
        } else if metric >= minAlert {
            return .Alert
        } else if metric >= minWarning {
            return .Warning
        } else {
            return .Info
        }
    }
    
    /// Map alert type to logger level
    public static func mapAlertTypeToLevel(alertType: AlertType) -> AlertLevel {
        switch alertType {
            case .LatencyExceeded: return .Warning
            case .SyncFailed: return .Alert
            case .ConnectionLost: return .Critical
            case .HighErrorRate: return .Alert
            case .LowThroughput: return .Warning
            case .ResourceExhausted: return .Critical
            case .ConsistencyError: return .Alert
            case .PerformanceIssue: return .Warning
            case .ConnectionIssue: return .Critical
            case .Custom(_): return .Info  // Default for custom
        }
    }
}

/// Latency Monitor - specifically for monitoring sync latency
public class LatencyMonitor {
    private var config: AlertConfig
    private var alertManager: SyncAlertManager
    private var logger: Logger
    
    public init(config: AlertConfig = AlertConfig(), alertManager: SyncAlertManager) {
        self.config = config
        self.alertManager = alertManager
        self.logger = Logger.getLogger(for: "LatencyMonitor")
    }
    
    /// Record sync operation latency and trigger alert if exceeds threshold
    public func recordSyncOperationLatency(operationId: String, actualLatency: Duration) throws {
        // Check if latency exceeds target of 500ms (from requirements)
        if actualLatency > self.config.latencyThreshold {
            // Create an alert for exceeding latency threshold
            let alert = SyncAlert(
                level: .Warning,
                alertType: .LatencyExceeded,
                message: SyncAlertUtils.createLatencyExceededMessage(
                    actual: actualLatency,
                    target: self.config.latencyThreshold
                ),
                operationId: operationId,
                details: [
                    "operationId": operationId,
                    "actualLatencyMs": Double(actualLatency.milliseconds),
                    "targetLatencyMs": Double(self.config.latencyThreshold.milliseconds),
                    "overrunPercent": SyncAlertUtils.calculateLatencyOverrunPercentage(
                        actual: actualLatency,
                        target: self.config.latencyThreshold
                    )
                ],
                duration: actualLatency
            )
            
            try self.alertManager.createAlert(alert: alert)
            
            self.logger.warn("Sync operation \(operationId) exceeded latency target: \(actualLatency.milliseconds)ms > \(self.config.latencyThreshold.milliseconds)ms")
        } else {
            self.logger.debug("Sync operation \(operationId) completed within latency target: \(actualLatency.milliseconds)ms <= \(self.config.latencyThreshold.milliseconds)ms")
        }
    }
    
    /// Check if a specific latency value exceeds the threshold
    public func isLatencyExceedingThreshold(latency: Duration) -> Bool {
        return latency > self.config.latencyThreshold
    }
    
    /// Get the latency threshold
    public func getLatencyThreshold() -> Duration {
        return self.config.latencyThreshold
    }
    
    /// Calculate SLA compliance for latency (percentage of operations under threshold)
    public func calculateLatencySlaCompliance(
        latencies: Array<Duration>,
        target: Duration = Duration.milliseconds(500)
    ) -> Double {
        if latencies.isEmpty {
            return 0.0
        }
        
        let compliantCount = latencies.filter { $0 <= target }.size
        return Double(compliantCount) / Double(latencies.size) * 100.0
    }
    
    /// Check if SLA compliance is adequate (>95% of operations complete within target)
    public func isSlaCompliant(
        latencies: Array<Duration>,
        target: Duration = Duration.milliseconds(500),
        requiredCompliance: Double = 95.0
    ) -> Bool {
        let compliance = self.calculateLatencySlaCompliance(latencies: latencies, target: target)
        return compliance >= requiredCompliance
    }
    
    /// Track operation progress and latency
    public func trackOperationProgress(operationId: String, progress: Double, currentLatency: Duration) {
        if currentLatency > self.config.latencyThreshold {
            // Only log if approaching or exceeded threshold
            self.logger.info("Operation \(operationId) - Progress: \(progress.formatted(to: 2))%, Current Latency: \(currentLatency.milliseconds)ms")
        }
    }
    
    /// Detect latency patterns (increasing, stable, decreasing)
    public func detectLatencyPattern(historicalLatencies: Array<Duration>) -> LatencyPattern {
        if historicalLatencies.size < 3 {
            return .Stable  // Need at least 3 points to detect trend
        }
        
        // Calculate trend by comparing recent values
        let recentSize = min(5, historicalLatencies.size)  // Look at last 5 values
        let recentLatencies = Array(historicalLatencies[(historicalLatencies.size - recentSize)...])
        
        var increasingCount = 0
        var decreasingCount = 0
        
        for i in 1..<recentLatencies.size {
            if recentLatencies[i] > recentLatencies[i-1] {
                increasingCount += 1
            } else if recentLatencies[i] < recentLatencies[i-1] {
                decreasingCount += 1
            }
        }
        
        if Double(increasingCount) / Double(recentLatencies.size - 1) > 0.6 {  // 60% of values increasing
            return .Increasing
        } else if Double(decreasingCount) / Double(recentLatencies.size - 1) > 0.6 {  // 60% of values decreasing
            return .Decreasing
        } else {
            return .Stable
        }
    }
}

/// Latency Pattern
public enum LatencyPattern {
    case Increasing  // Latency is increasing over time
    case Decreasing  // Latency is decreasing over time
    case Stable      // Latency remains consistent
    case Spike       // Irregular spikes in latency
}

/// Alert Level extension for string representation
extension AlertLevel {
    public func toString() -> String {
        switch self {
            case .Info: return "info"
            case .Warning: return "warning"
            case .Alert: return "alert"
            case .Critical: return "critical"
            case .Emergency: return "emergency"
        }
    }
}

/*
 * UMI-ORM - Sync Performance Reporting Implementation
 *
 * This file implements continuous sync performance reporting for monitoring.
 */

package umi.orm.monitoring.performance

import std.collections.{Array, HashMap}
import std.string.{String}
import std.time.{DateTime, Duration}
import std.json.{JsonObject, JsonValue}
import umi.orm.core.{Any, Error, Logger}
import umi.orm.core.sync.{SyncType}
import umi.orm.utils.{NodeInfo, NodeStatus}

/// Performance Report
public class PerformanceReport {
    public let reportId: String
    public let timestamp: DateTime
    public let metrics: PerformanceMetrics
    public let alerts: Array<SyncAlert>
    public let recommendations: Array<String>
    public let summary: String
    public let reportType: ReportType
    
    public init(
        timestamp: DateTime = DateTime.now(),
        metrics: PerformanceMetrics,
        alerts: Array<SyncAlert> = [],
        recommendations: Array<String> = [],
        summary: String = "",
        reportType: ReportType = .Periodic
    ) {
        self.reportId = "perf_report_" + String(Int64.random(in: 0...Int64.max))
        self.timestamp = timestamp
        self.metrics = metrics
        self.alerts = alerts
        self.recommendations = recommendations
        self.summary = summary
        self.reportType = reportType
    }
}

/// Performance Metrics
public class PerformanceMetrics {
    public let operationsCount: Int64
    public let totalLatency: Duration
    public let averageLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let maxLatency: Duration
    public let minLatency: Duration
    public let throughput: Double  // Operations per second
    public let errorRate: Double    // Error rate percentage
    public let successRate: Double  // Success rate percentage
    public let complianceRate: Double  // SLA compliance rate
    public let recordsProcessed: Int64
    public let recordsSynced: Int64
    public let recordsFailed: Int64
    public let cpuUsage: Double     // Percentage
    public let memoryUsage: Double   // MB
    public let networkLatency: Duration
    
    public init(
        operationsCount: Int64 = 0,
        totalLatency: Duration = Duration.zero,
        averageLatency: Duration = Duration.zero,
        p95Latency: Duration = Duration.zero,
        p99Latency: Duration = Duration.zero,
        maxLatency: Duration = Duration.zero,
        minLatency: Duration = Duration.zero,
        throughput: Double = 0.0,
        errorRate: Double = 0.0,
        successRate: Double = 100.0,
        complianceRate: Double = 100.0,
        recordsProcessed: Int64 = 0,
        recordsSynced: Int64 = 0,
        recordsFailed: Int64 = 0,
        cpuUsage: Double = 0.0,
        memoryUsage: Double = 0.0,
        networkLatency: Duration = Duration.zero
    ) {
        self.operationsCount = operationsCount
        self.totalLatency = totalLatency
        self.averageLatency = averageLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.maxLatency = maxLatency
        self.minLatency = minLatency
        self.throughput = throughput
        self.errorRate = errorRate
        self.successRate = successRate
        self.complianceRate = complianceRate
        self.recordsProcessed = recordsProcessed
        self.recordsSynced = recordsSynced
        self.recordsFailed = recordsFailed
        self.cpuUsage = cpuUsage
        self.memoryUsage = memoryUsage
        self.networkLatency = networkLatency
    }
}

/// Report Type
public enum ReportType {
    case Periodic    // Regular periodic report
    case Alert       // Report triggered by alert conditions
    case OnDemand    // On-demand/demand report
    case Performance // Performance-specific report
    case Diagnostic  // Diagnostic report for troubleshooting
}

/// Sync Performance Reporter for continuous monitoring
public class SyncPerformanceReporter {
    private let alertManager: SyncAlertManager
    private let logger: Logger
    private let config: PerformanceReportingConfig
    private var metricsBuffer: Array<SyncOperationMetrics> = []
    private var reportingThread: Thread?
    private var isReporting: Bool = false
    private let bufferMutex: Mutex = Mutex()
    
    public init(
        alertManager: SyncAlertManager,
        config: PerformanceReportingConfig = PerformanceReportingConfig()
    ) {
        self.alertManager = alertManager
        self.config = config
        self.logger = Logger.getLogger(for: "SyncPerformanceReporter")
    }
    
    /// Start continuous performance reporting
    public func startReporting() {
        if self.isReporting {
            self.logger.warn("Performance reporting already started")
            return
        }
        
        self.isReporting = true
        self.reportingThread = Thread() {
            self.reportingLoop()
        }
        self.reportingThread?.start()
        
        self.logger.info("Started continuous sync performance reporting with interval \(self.config.reportingInterval)")
    }
    
    /// Stop continuous performance reporting
    public func stopReporting() {
        self.isReporting = false
        if let thread = self.reportingThread {
            thread.join(timeout: Duration.seconds(5))
        }
        
        self.logger.info("Stopped continuous sync performance reporting")
    }
    
    /// Reporting loop (runs continuously in background thread)
    private func reportingLoop() {
        while self.isReporting {
            do {
                // Generate and send report if enough metrics accumulated
                if self.shouldGenerateReport() {
                    let report = try self.generatePerformanceReport()
                    try self.sendReport(report: report)
                }
                
                // Clean up old metrics if buffer is too large
                self.cleanupMetricsBuffer()
                
            } catch error {
                self.logger.error("Error in performance reporting loop: \(error)")
            }
            
            // Wait until next reporting interval
            Thread.sleep(self.config.reportingInterval)
        }
    }
    
    /// Generate a performance report
    public func generatePerformanceReport() throws -> PerformanceReport {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        if self.metricsBuffer.isEmpty {
            return PerformanceReport(
                metrics: PerformanceMetrics(),
                summary: "No performance metrics collected during reporting period"
            )
        }
        
        // Calculate performance metrics from the buffer
        let (metrics, alerts) = try self.calculatePerformanceMetrics(from: self.metricsBuffer)
        
        // Generate recommendations based on metrics
        let recommendations = self.generateRecommendations(from: metrics)
        
        // Create summary
        var summary = "Sync Performance Report - "
        summary += "Ops: \(metrics.operationsCount), "
        summary += "Avg Latency: \(metrics.averageLatency.milliseconds)ms, "
        summary += "P95 Latency: \(metrics.p95Latency.milliseconds)ms, "
        summary += "Throughput: \(metrics.throughput.formatted(to: 2)) ops/sec, "
        summary += "Success Rate: \(metrics.successRate.formatted(to: 2))%, "
        summary += "SLA Compliance: \(metrics.complianceRate.formatted(to: 2))%"
        
        return PerformanceReport(
            metrics: metrics,
            alerts: alerts,
            recommendations: recommendations,
            summary: summary,
            reportType: .Periodic
        )
    }
    
    /// Calculate performance metrics from sync operation results
    private func calculatePerformanceMetrics(from metrics: Array<SyncOperationMetrics>) throws -> (PerformanceMetrics, Array<SyncAlert>) {
        var alerts: Array<SyncAlert> = []
        
        // Calculate total and average latency
        let totalLatencyNs = metrics.reduce(Int64(0)) { sum, metric in
            sum + metric.duration.nanoseconds
        }
        
        let avgLatency = if !metrics.isEmpty {
            Duration.nanoseconds(totalLatencyNs / Int64(metrics.size))
        } else {
            Duration.zero
        }
        
        // Calculate P95/P99 latencies
        let sortedLatencies = metrics.map { $0.duration }.sorted { $0.nanoseconds < $1.nanoseconds }
        
        let p95Latency = if !sortedLatencies.isEmpty {
            self.calculatePercentile(values: sortedLatencies, percentile: 95.0)
        } else {
            Duration.zero
        }
        
        let p99Latency = if !sortedLatencies.isEmpty {
            self.calculatePercentile(values: sortedLatencies, percentile: 99.0)
        } else {
            Duration.zero
        }
        
        // Get max/min latencies
        let maxLatency = if !sortedLatencies.isEmpty {
            sortedLatencies.last!
        } else {
            Duration.zero
        }
        
        let minLatency = if !sortedLatencies.isEmpty {
            sortedLatencies.first!
        } else {
            Duration.zero
        }
        
        // Calculate throughput (operations per second over the time window)
        let totalTime = if !metrics.isEmpty {
            metrics.last!.timestamp.timeIntervalSince(metrics.first!.timestamp)
        } else {
            Duration.zero
        }
        
        let throughput = if totalTime.seconds > 0 {
            Double(metrics.size) / totalTime.seconds
        } else {
            0.0
        }
        
        // Calculate success and error rates
        let totalOps = Int64(metrics.size)
        let successfulOps = Int64(metrics.filter { $0.success }.size)
        let failedOps = totalOps - successfulOps
        
        let successRate = if totalOps > 0 {
            Double(successfulOps) / Double(totalOps) * 100.0
        } else {
            100.0
        }
        
        let errorRate = 100.0 - successRate
        
        // Calculate SLA compliance (percentage of operations that meet the 500ms threshold)
        let compliantOps = Int64(metrics.filter { $0.duration <= self.config.latencySlaTarget }.size)
        let complianceRate = if totalOps > 0 {
            Double(compliantOps) / Double(totalOps) * 100.0
        } else {
            100.0
        }
        
        // Check for SLA violations to generate alerts
        if complianceRate < self.config.minSlaComplianceRate {
            let alert = SyncAlert(
                level: .Alert,
                alertType: .PerformanceIssue,
                message: "SLA compliance below threshold: \(complianceRate.formatted(to: 2))% < \(self.config.minSlaComplianceRate.formatted(to: 2))%",
                details: [
                    "slaComplianceRate": complianceRate,
                    "minSlaComplianceRate": self.config.minSlaComplianceRate,
                    "nonCompliantOps": Double(totalOps - compliantOps),
                    "totalOps": Double(totalOps)
                ],
                timestamp: DateTime.now()
            )
            
            alerts.append(alert)
        }
        
        // Check for high error rates
        if errorRate > self.config.maxErrorRate {
            let alert = SyncAlert(
                level: .Warning,
                alertType: .HighErrorRate,
                message: "Error rate above threshold: \(errorRate.formatted(to: 2))% > \(self.config.maxErrorRate.formatted(to: 2))%",
                details: [
                    "errorRate": errorRate,
                    "maxErrorRate": self.config.maxErrorRate
                ],
                timestamp: DateTime.now()
            )
            
            alerts.append(alert)
        }
        
        // Check for low throughput
        if throughput < self.config.minThroughput {
            let alert = SyncAlert(
                level: .Alert,
                alertType: .LowThroughput,
                message: "Throughput below threshold: \(throughput.formatted(to: 2)) ops/sec < \(self.config.minThroughput.formatted(to: 2)) ops/sec",
                details: [
                    "throughput": throughput,
                    "minThroughput": self.config.minThroughput
                ],
                timestamp: DateTime.now()
            )
            
            alerts.append(alert)
        }
        
        // Check for latency issues
        if avgLatency > self.config.latencySlaTarget {
            let alert = SyncAlert(
                level: .Warning,
                alertType: .PerformanceIssue,
                message: "Average latency exceeds SLA target: \(avgLatency.milliseconds)ms > \(self.config.latencySlaTarget.milliseconds)ms",
                details: [
                    "avgLatency": Double(avgLatency.milliseconds),
                    "latencySlaTarget": Double(self.config.latencySlaTarget.milliseconds)
                ],
                timestamp: DateTime.now()
            )
            
            alerts.append(alert)
        }
        
        return (
            PerformanceMetrics(
                operationsCount: totalOps,
                totalLatency: Duration.nanoseconds(totalLatencyNs),
                averageLatency: avgLatency,
                p95Latency: p95Latency,
                p99Latency: p99Latency,
                maxLatency: maxLatency,
                minLatency: minLatency,
                throughput: throughput,
                errorRate: errorRate,
                successRate: successRate,
                complianceRate: complianceRate,
                recordsProcessed: metrics.reduce(0) { $0 + $1.recordsProcessed },
                recordsSynced: metrics.reduce(0) { $0 + $1.recordsSynced },
                recordsFailed: metrics.reduce(0) { $0 + $1.recordsFailed }
            ),
            alerts
        )
    }
    
    /// Generate recommendations based on performance metrics
    private func generateRecommendations(from metrics: PerformanceMetrics) -> Array<String> {
        var recommendations: Array<String> = []
        
        // Check if average latency is too high
        if metrics.averageLatency > Duration.milliseconds(500) {
            recommendations.append("Optimize queries and database operations to reduce average latency")
            recommendations.append("Consider implementing caching for frequently accessed data")
        }
        
        // Check if P95 latency is too high
        if metrics.p95Latency > Duration.milliseconds(1000) {
            recommendations.append("Address performance bottlenecks causing high latency for 95% of operations")
            recommendations.append("Review query execution plans and database indexes")
        }
        
        // Check if error rate is too high
        if metrics.errorRate > 5.0 {
            recommendations.append("Investigate and resolve causes of high error rate")
            recommendations.append("Review connection handling and retry mechanisms")
        }
        
        // Check if throughput is low
        if metrics.throughput < 100.0 {
            recommendations.append("Optimize for higher throughput if needed")
            recommendations.append("Consider batch operations instead of individual operations")
        }
        
        // Check if SLA compliance is low
        if metrics.complianceRate < 95.0 {
            recommendations.append("Investigate latency exceeding SLA targets (500ms)")
            recommendations.append("Consider resource scaling or query optimization")
        }
        
        // If recommendations list is empty, add a general one
        if recommendations.isEmpty {
            recommendations.append("Performance metrics are within acceptable ranges. Continue monitoring.")
        }
        
        return recommendations
    }
    
    /// Add metrics to the buffer for reporting
    public func addMetrics(metrics: SyncOperationMetrics) {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        self.metricsBuffer.append(metrics)
    }
    
    /// Add multiple metrics to the buffer
    public func addMetrics(metrics: Array<SyncOperationMetrics>) {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        self.metricsBuffer.append(contentsOf: metrics)
    }
    
    /// Calculate percentile from sorted values
    private func calculatePercentile<T: Comparable>(values: Array<T>, percentile: Double) -> T {
        if values.isEmpty {
            fatalError("Cannot calculate percentile of empty array")
        }
        
        let index = Int(Double(values.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, values.size - 1))
        return values[clampedIndex]
    }
    
    /// Check if a report should be generated
    private func shouldGenerateReport() -> Bool {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        // Generate report if we have enough metrics or enough time has passed
        return self.metricsBuffer.size >= self.config.minMetricsForReport
    }
    
    /// Clean up the metrics buffer to prevent unlimited growth
    private func cleanupMetricsBuffer() {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        if self.metricsBuffer.size > self.config.maxMetricsBuffer {
            // Keep only the most recent metrics
            let removeCount = self.metricsBuffer.size - Int(self.config.maxMetricsBuffer / 2)
            self.metricsBuffer = Array(self.metricsBuffer[removeCount...])
        }
    }
    
    /// Send report via configured channels
    private func sendReport(report: PerformanceReport) throws {
        // Send to configured notification channels
        for channel in self.config.reportingChannels {
            try self.alertManager.sendNotification(
                alert: SyncAlert(
                    level: .Info,
                    alertType: .Custom(typeName: "PerformanceReport"),
                    message: report.summary,
                    details: [
                        "reportId": report.reportId,
                        "timestamp": report.timestamp.toString(),
                        "metrics": report.metrics.toJson(),
                        "recommendations": report.recommendations,
                        "reportType": report.reportType.toString()
                    ],
                    timestamp: report.timestamp
                ),
                channel: channel
            )
        }
        
        self.logger.info("Performance report \(report.reportId) sent via \(self.config.reportingChannels.size) channels")
    }
    
    /// Get current performance metrics
    public func getCurrentMetrics() -> PerformanceMetrics {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        if self.metricsBuffer.isEmpty {
            return PerformanceMetrics()
        }
        
        // Calculate from current buffer
        let (metrics, _) = try? self.calculatePerformanceMetrics(from: self.metricsBuffer) ?? (PerformanceMetrics(), [])
        return metrics
    }
    
    /// Clear the metrics buffer
    public func clearMetrics() {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        self.metricsBuffer = []
        self.logger.info("Performance metrics buffer cleared")
    }
    
    /// Export metrics in JSON format
    public func exportMetrics() -> String {
        self.bufferMutex.lock()
        defer { self.bufferMutex.unlock() }
        
        var json = "{\n"
        json += "  \"exportTimestamp\": \"\(DateTime.now().toString())\",\n"
        json += "  \"metricsCount\": \(self.metricsBuffer.size),\n"
        json += "  \"metrics\": [\n"
        
        var items: Array<String> = []
        for metric in self.metricsBuffer {
            items.append("    " + metric.toJson().toString())
        }
        
        json += items.joined(separator: ",\n")
        json += "\n  ]\n"
        json += "}\n"
        
        return json
    }
}

/// Performance Reporting Configuration
public class PerformanceReportingConfig {
    public let reportingInterval: Duration
    public let latencySlaTarget: Duration
    public let minSlaComplianceRate: Double
    public let maxErrorRate: Double
    public let minThroughput: Double
    public let minMetricsForReport: Int64
    public let maxMetricsBuffer: Int64
    public let reportingChannels: Array<NotificationChannel>
    public let enableDetailedLogging: Bool
    public let includeLatencyHistogram: Bool
    public let histogramBucketSize: Duration
    public let enableAnomalyDetection: Bool
    public let anomalyThreshold: Double
    
    public init(
        reportingInterval: Duration = Duration.minutes(5),
        latencySlaTarget: Duration = Duration.milliseconds(500),  // 500ms target from requirements
        minSlaComplianceRate: Double = 95.0,  // From requirements: 95% of syncs should complete in time
        maxErrorRate: Double = 5.0,  // 5% max error rate
        minThroughput: Double = 100.0,  // 100 ops/sec minimum
        minMetricsForReport: Int64 = 10,
        maxMetricsBuffer: Int64 = 10000,
        reportingChannels: Array<NotificationChannel> = [.Log],
        enableDetailedLogging: Bool = false,
        includeLatencyHistogram: Bool = false,
        histogramBucketSize: Duration = Duration.milliseconds(10),
        enableAnomalyDetection: Bool = true,
        anomalyThreshold: Double = 2.0  // 2 standard deviations from mean
    ) {
        self.reportingInterval = reportingInterval
        self.latencySlaTarget = latencySlaTarget
        self.minSlaComplianceRate = minSlaComplianceRate
        self.maxErrorRate = maxErrorRate
        self.minThroughput = minThroughput
        self.minMetricsForReport = minMetricsForReport
        self.maxMetricsBuffer = maxMetricsBuffer
        self.reportingChannels = reportingChannels
        self.enableDetailedLogging = enableDetailedLogging
        self.includeLatencyHistogram = includeLatencyHistogram
        self.histogramBucketSize = histogramBucketSize
        self.enableAnomalyDetection = enableAnomalyDetection
        self.anomalyThreshold = anomalyThreshold
    }
}

/// Sync Operation Metrics
public class SyncOperationMetrics {
    public let operationId: String
    public let type: SyncType
    public let timestamp: DateTime
    public let duration: Duration
    public let success: Bool
    public let recordsProcessed: Int64
    public let recordsSynced: Int64
    public let recordsFailed: Int64
    public let source: String
    public let target: String
    public let error: String?
    
    public init(
        operationId: String,
        type: SyncType,
        timestamp: DateTime,
        duration: Duration,
        success: Bool,
        recordsProcessed: Int64 = 0,
        recordsSynced: Int64 = 0,
        recordsFailed: Int64 = 0,
        source: String = "",
        target: String = "",
        error: String? = None
    ) {
        self.operationId = operationId
        self.type = type
        self.timestamp = timestamp
        self.duration = duration
        self.success = success
        self.recordsProcessed = recordsProcessed
        self.recordsSynced = recordsSynced
        self.recordsFailed = recordsFailed
        self.source = source
        self.target = target
        self.error = error
    }
    
    /// Convert to JSON for serialization
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "operationId", value: JsonValue(self.operationId))
        json.set(key: "type", value: JsonValue(self.type.toString()))
        json.set(key: "timestamp", value: JsonValue(self.timestamp.toString()))
        json.set(key: "durationMs", value: JsonValue(Double(self.duration.milliseconds)))
        json.set(key: "success", value: JsonValue(self.success))
        json.set(key: "recordsProcessed", value: JsonValue(Double(self.recordsProcessed)))
        json.set(key: "recordsSynced", value: JsonValue(Double(self.recordsSynced)))
        json.set(key: "recordsFailed", value: JsonValue(Double(self.recordsFailed)))
        json.set(key: "source", value: JsonValue(self.source))
        json.set(key: "target", value: JsonValue(self.target))
        
        if let error = self.error {
            json.set(key: "error", value: JsonValue(error))
        }
        
        return json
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
            let timeSince = DateTime.now().timeIntervalSince(lastTime)
            let minutes = max(0.01, timeSince.seconds / 60.0)  // Avoid division by zero
            return Double(self.totalAlerts) / minutes
        }
        return 0.0
    }
}

/// Alert Error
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

// MARK: - Helper Extensions

extension Array {
    /// Shuffle the array in place
    public func shuffle() {
        for i in (1..<self.size).reversed() {
            let j = Int.random(in: 0...i)
            if i != j {
                let temp = self[i]
                self[i] = self[j]
                self[j] = temp
            }
        }
    }
}

extension String {
    /// Convert camelCase to PascalCase
    public func camelCaseToPascalCase() -> String {
        if self.isEmpty {
            return self
        }
        
        return self[0].uppercased() + String(self.dropFirst())
    }
    
    /// Convert to lowercase first character
    public func lowercaseFirstCharacter() -> String {
        if self.isEmpty {
            return self
        }
        
        return self[0].lowercased() + String(self.dropFirst())
    }
    
    /// Convert to randomly cased string (for testing)
    public func randomCased() -> String {
        var result = ""
        for char in self {
            if Bool.random() {
                result += char.uppercased()
            } else {
                result += char.lowercased()
            }
        }
        return result
    }
    
    /// Format string for pluralization
    public func pluralize() -> String {
        if self.endsWith("s") || self.endsWith("x") || self.endsWith("z") || 
           self.endsWith("ch") || self.endsWith("sh") {
            return self + "es"
        } else if self.endsWith("y") && !self.endsWith("ay") && !self.endsWith("ey") {
            return self.dropLast() + "ies"
        } else if self.endsWith("fe") {
            return self.dropLast() + "ves"
        } else if self.endsWith("f") {
            return self.dropLast() + "ves"
        } else if self.endsWith("o") {
            return self + "es"
        } else {
            return self + "s"
        }
    }
    
    /// Check if string starts with specific sequence
    public func starts(with prefix: String) -> Bool {
        if prefix.count > self.count {
            return false
        }
        
        let prefixRange = self.startIndex..<self.index(self.startIndex, offsetBy: prefix.count)
        return self[prefixRange] == prefix
    }
    
    /// Get string after last occurrence of separator
    public func substringAfterLast(separator: Character) -> String {
        if let lastIndex = self.lastIndex(of: separator) {
            return String(self[self.index(after: lastIndex)...])
        }
        return self
    }
}

extension PerformanceMetrics {
    /// Convert to JSON object
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "operationsCount", value: JsonValue(Double(self.operationsCount)))
        json.set(key: "totalLatencyMs", value: JsonValue(Double(self.totalLatency.milliseconds)))
        json.set(key: "averageLatencyMs", value: JsonValue(Double(self.averageLatency.milliseconds)))
        json.set(key: "p95LatencyMs", value: JsonValue(Double(self.p95Latency.milliseconds)))
        json.set(key: "p99LatencyMs", value: JsonValue(Double(self.p99Latency.milliseconds)))
        json.set(key: "maxLatencyMs", value: JsonValue(Double(self.maxLatency.milliseconds)))
        json.set(key: "minLatencyMs", value: JsonValue(Double(self.minLatency.milliseconds)))
        json.set(key: "throughputOpsPerSec", value: JsonValue(self.throughput))
        json.set(key: "errorRatePercent", value: JsonValue(self.errorRate))
        json.set(key: "successRatePercent", value: JsonValue(self.successRate))
        json.set(key: "slaComplianceRatePercent", value: JsonValue(self.complianceRate))
        json.set(key: "recordsProcessed", value: JsonValue(Double(self.recordsProcessed)))
        json.set(key: "recordsSynced", value: JsonValue(Double(self.recordsSynced)))
        json.set(key: "recordsFailed", value: JsonValue(Double(self.recordsFailed)))
        json.set(key: "cpuUsagePercent", value: JsonValue(self.cpuUsage))
        json.set(key: "memoryUsageMB", value: JsonValue(self.memoryUsage))
        json.set(key: "networkLatencyMs", value: JsonValue(Double(self.networkLatency.milliseconds)))
        
        return json
    }
}

extension ReportType {
    public func toString() -> String {
        switch self {
            case .Periodic: return "periodic"
            case .Alert: return "alert"
            case .OnDemand: return "on_demand"
            case .Performance: return "performance"
            case .Diagnostic: return "diagnostic"
        }
    }
}

/// Helper function to create test user schema
private func createTestUserSchema() -> Schema {
    return Schema(
        name: "TestUserSchema",
        version: "1.0.0",
        description: "Test schema for documentation generation",
        entities: [
            EntitySchema(
                name: "User",
                description: "Test user entity",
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
                        name: "chk_user_email_format",
                        type: .Check,
                        fields: ["email"],
                        expression: "email LIKE '%@%.%'",
                        description: "Email must have valid format"
                    )
                ],
                relationships: []
            )
        ],
        enums: [],
        relationships: []
    )
}
