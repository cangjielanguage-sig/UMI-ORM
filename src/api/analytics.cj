/*
 * UMI-ORM - API Usage Analytics Implementation
 *
 * This file implements usage analytics to track AI code generation patterns
 * and provide insights for improving the AI-friendliness of the API.
 */

package umi.orm.api.analytics

import std.collections.HashMap
import std.collections.Array
import std.string.String
import std.convert.Int64
import std.convert.Double
import std.time.DateTime
import std.time.Duration
import umi.orm.core.HttpMethod
import umi.orm.core.Logger
import umi.orm.core.LogLevel
import umi.orm.core.database.DatabaseAdapter
import umi.orm.utils.ConfigManager

/// API Usage Event
public class ApiUsageEvent {
    public let eventId: String
    public let userId: String?  // Optional when anonymous usage tracking
    public let sessionId: String
    public let operation: String
    public let entity: String
    public let parameters: HashMap<String, Any>
    public let method: HttpMethod
    public let path: String
    public let timestamp: DateTime
    public let duration: Duration
    public let success: Bool
    public let error: String?
    public let clientInfo: ClientInformation
    public let ip: String
    public let userAgent: String
    public let tags: Array<String>
    public let isAIGenerated: Bool  // True if the call was AI-generated
    
    public init(
        userId: String? = None,
        sessionId: String = generateSessionId(),
        operation: String,
        entity: String,
        parameters: HashMap<String, Any> = HashMap<String, Any>(),
        method: HttpMethod,
        path: String,
        timestamp: DateTime = DateTime.now(),
        duration: Duration = Duration.zero,
        success: Bool = true,
        error: String? = None,
        clientInfo: ClientInformation = ClientInformation(),
        ip: String = "127.0.0.1",
        userAgent: String = "",
        tags: Array<String> = [],
        isAIGenerated: Bool = false
    ) {
        self.eventId = "usage_event_" + String(Int64.random(in: 0...Int64.max))
        self.userId = userId
        self.sessionId = sessionId
        self.operation = operation
        self.entity = entity
        self.parameters = parameters
        self.method = method
        self.path = path
        self.timestamp = timestamp
        self.duration = duration
        self.success = success
        self.error = error
        self.clientInfo = clientInfo
        self.ip = ip
        self.userAgent = userAgent
        self.tags = tags
        self.isAIGenerated = isAIGenerated
    }
    
    /// Convert to JSON representation
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "eventId", value: JsonValue(self.eventId))
        json.set(key: "sessionId", value: JsonValue(self.sessionId))
        json.set(key: "operation", value: JsonValue(self.operation))
        json.set(key: "entity", value: JsonValue(self.entity))
        json.set(key: "method", value: JsonValue(self.method.toString()))
        json.set(key: "path", value: JsonValue(self.path))
        json.set(key: "timestamp", value: JsonValue(self.timestamp.toString()))
        json.set(key: "durationMs", value: JsonValue(Double(self.duration.milliseconds)))
        json.set(key: "success", value: JsonValue(self.success))
        json.set(key: "isAIGenerated", value: JsonValue(self.isAIGenerated))
        json.set(key: "ip", value: JsonValue(self.ip))
        json.set(key: "userAgent", value: JsonValue(self.userAgent))
        
        // Convert parameters to JSON object
        let paramObj = JsonObject()
        for (key, value) in self.parameters {
            paramObj.set(key: key, value: AnalyticsUtils.anyToJson(value: value))
        }
        json.set(key: "parameters", value: JsonValue(paramObj))
        
        // Convert client info to JSON
        json.set(key: "clientInfo", value: self.clientInfo.toJson())
        
        // Convert tags to JSON array
        let tagArray = JsonArray()
        for tag in self.tags {
            tagArray.add(value: JsonValue(tag))
        }
        json.set(key: "tags", value: JsonValue(tagArray))
        
        if let userId = self.userId {
            json.set(key: "userId", value: JsonValue(userId))
        }
        
        if let error = self.error {
            json.set(key: "error", value: JsonValue(error))
        }
        
        return json
    }
    
    /// Get operation complexity score (based on parameters and operation type)
    public func getComplexityScore() -> Double {
        var score: Double = 1.0  // Base complexity
        
        // Operations with more parameters are more complex
        score += Double(self.parameters.size) * 0.1
        
        // Certain operations are inherently more complex
        switch self.operation.lowercased() {
            case "create", "insert":
                score += 0.5
            case "update", "bulk_update":
                score += 0.7
            case "delete", "bulk_delete":
                score += 0.5
            case "complex_query", "aggregated_read", "join_operation":
                score += 1.0
            default:
                score += 0.2  // Most operations are moderately complex
        }
        
        // Operations with complex parameters are more complex
        for (_, value) in self.parameters {
            if value is HashMap<String, Any> || value is Array<Any> {
                score += 0.3  // Complex parameter types
            }
        }
        
        return score
    }
}

/// Client Information
public class ClientInformation {
    public let clientVersion: String
    public let aiToolUsed: String?  // Which AI tool generated the code (e.g., ChatGPT, Copilot, Claude, etc.)
    public let sdkVersion: String?
    public let language: String
    public let platform: String
    public let framework: String?
    public let isAutomated: Bool
    
    public init(
        clientVersion: String = "1.0.0",
        aiToolUsed: String? = None,
        sdkVersion: String? = None,
        language: String = "Cangjie",
        platform: String = "Cangjie 0.53.4",
        framework: String? = None,
        isAutomated: Bool = false
    ) {
        self.clientVersion = clientVersion
        self.aiToolUsed = aiToolUsed
        self.sdkVersion = sdkVersion
        self.language = language
        self.platform = platform
        self.framework = framework
        self.isAutomated = isAutomated
    }
    
    public func toJson() -> JsonObject {
        let json = JsonObject()
        json.set(key: "clientVersion", value: JsonValue(self.clientVersion))
        json.set(key: "language", value: JsonValue(self.language))
        json.set(key: "platform", value: JsonValue(self.platform))
        json.set(key: "isAutomated", value: JsonValue(self.isAutomated))
        
        if let aiTool = self.aiToolUsed {
            json.set(key: "aiToolUsed", value: JsonValue(aiTool))
        }
        
        if let sdkVer = self.sdkVersion {
            json.set(key: "sdkVersion", value: JsonValue(sdkVer))
        }
        
        if let framework = self.framework {
            json.set(key: "framework", value: JsonValue(framework))
        }
        
        return json
    }
}

/// API Usage Statistics
public class ApiUsageStats {
    public var totalEvents: Int64 = 0
    public var successfulEvents: Int64 = 0
    public var failedEvents: Int64 = 0
    public var aiGeneratedCalls: Int64 = 0
    public var manualCalls: Int64 = 0
    public var operationCounts: HashMap<String, Int64> = HashMap<String, Int64>()
    public var entityCounts: HashMap<String, Int64> = HashMap<String, Int64>()
    public var durationStats: DurationStats = DurationStats()
    public var errorStats: HashMap<String, Int64> = HashMap<String, Int64>()
    public var aiToolStats: HashMap<String, Int64> = HashMap<String, Int64>()
    public var performanceByEntity: HashMap<String, DurationStats> = HashMap<String, DurationStats>()
    public var performanceByOperation: HashMap<String, DurationStats> = HashMap<String, DurationStats>()
    public var complexityDistribution: HashMap<String, Int64> = HashMap<String, Int64>()  // Simple, Medium, Complex
    public var activeUsers: Int64 = 0
    public var peakConcurrentSessions: Int64 = 0
    public var averageSessionDuration: Duration = Duration.zero
    
    public init() {}
    
    /// Update statistics with a new event
    public func update(event: ApiUsageEvent) {
        self.totalEvents += 1
        
        if event.success {
            self.successfulEvents += 1
        } else {
            self.failedEvents += 1
        }
        
        if event.isAIGenerated {
            self.aiGeneratedCalls += 1
        } else {
            self.manualCalls += 1
        }
        
        // Update operation counts
        let operationCount = self.operationCounts[event.operation] ?? 0
        self.operationCounts[event.operation] = operationCount + 1
        
        // Update entity counts
        let entityCount = self.entityCounts[event.entity] ?? 0
        self.entityCounts[event.entity] = entityCount + 1
        
        // Update duration statistics
        self.durationStats.add(duration: event.duration)
        
        // Update error statistics
        if let error = event.error {
            let errorCount = self.errorStats[error] ?? 0
            self.errorStats[error] = errorCount + 1
        }
        
        // Update AI tool statistics
        if let aiTool = event.clientInfo.aiToolUsed {
            let toolCount = self.aiToolStats[aiTool] ?? 0
            self.aiToolStats[aiTool] = toolCount + 1
        }
        
        // Update performance by entity
        if !self.performanceByEntity.containsKey(event.entity) {
            self.performanceByEntity[event.entity] = DurationStats()
        }
        self.performanceByEntity[event.entity]?.add(duration: event.duration)
        
        // Update performance by operation
        if !self.performanceByOperation.containsKey(event.operation) {
            self.performanceByOperation[event.operation] = DurationStats()
        }
        self.performanceByOperation[event.operation]?.add(duration: event.duration)
        
        // Update complexity distribution
        let complexityBucket = self.getComplexityBucket(score: event.getComplexityScore())
        let complexityCount = self.complexityDistribution[complexityBucket] ?? 0
        self.complexityDistribution[complexityBucket] = complexityCount + 1
    }
    
    /// Get complexity bucket based on score
    private func getComplexityBucket(score: Double) -> String {
        if score < 1.5 {
            return "Simple"
        } else if score < 3.0 {
            return "Medium"
        } else {
            return "Complex"
        }
    }
    
    /// Get success rate as percentage
    public func getSuccessRate() -> Double {
        if self.totalEvents == 0 {
            return 0.0
        }
        return Double(self.successfulEvents) / Double(self.totalEvents) * 100.0
    }
    
    /// Get AI generation adoption rate
    public func getAiAdoptionRate() -> Double {
        if self.totalEvents == 0 {
            return 0.0
        }
        return Double(self.aiGeneratedCalls) / Double(self.totalEvents) * 100.0
    }
    
    /// Get failure rate as percentage
    public func getFailureRate() -> Double {
        if self.totalEvents == 0 {
            return 0.0
        }
        return Double(self.failedEvents) / Double(self.totalEvents) * 100.0
    }
    
    /// Get average operation duration
    public func getAverageDuration() -> Duration {
        if self.totalEvents == 0 {
            return Duration.zero
        }
        return self.durationStats.getAverage()
    }
}

/// Duration Statistics
public class DurationStats {
    public var count: Int64 = 0
    public var total: Duration = Duration.zero
    public var min: Duration?
    public var max: Duration?
    
    public init() {}
    
    /// Add a duration to the statistics
    public func add(duration: Duration) {
        self.count += 1
        self.total = self.total.adding(duration)
        
        if self.min == None || duration < self.min! {
            self.min = duration
        }
        
        if self.max == None || duration > self.max! {
            self.max = duration
        }
    }
    
    /// Get average duration
    public func getAverage() -> Duration {
        if self.count == 0 {
            return Duration.zero
        }
        return Duration.nanoseconds(self.total.nanoseconds / self.count)
    }
    
    /// Get the duration value
    public func getValue() -> Duration {
        return self.getAverage()
    }
}

/// Analytics Tracker Interface
public interface AnalyticsTracker {
    func trackEvent(event: ApiUsageEvent) throws
    func getStats() -> ApiUsageStats
    func getStatsByTimeRange(start: DateTime, end: DateTime) -> ApiUsageStats
    func getStatsByEntity(entity: String) -> ApiUsageStats
    func getStatsByOperation(operation: String) -> ApiUsageStats
    func getStatsByAiTool(aiTool: String) -> ApiUsageStats
    func getTopOperations(limit: Int32) -> HashMap<String, Int64>
    func getTopEntities(limit: Int32) -> HashMap<String, Int64>
    func getTopErrors(limit: Int32) -> HashMap<String, Int64>
    func getTopAiTools(limit: Int32) -> HashMap<String, Int64>
    func exportAnalytics(format: ExportFormat) throws -> String
    func resetStats() throws
}

/// Analytics Tracker Implementation
public class AnalyticsTrackerImpl : AnalyticsTracker {
    private var events: Array<ApiUsageEvent> = []
    private var stats: ApiUsageStats = ApiUsageStats()
    private var logger: Logger
    private var maxEventHistory: Int64
    private var persistenceEnabled: Bool
    private var persistencePath: String?
    
    public init(
        maxEventHistory: Int64 = 100000,  // Keep last 100k events
        persistenceEnabled: Bool = false,
        persistencePath: String? = None
    ) {
        self.maxEventHistory = maxEventHistory
        self.persistenceEnabled = persistenceEnabled
        self.persistencePath = persistencePath
        self.logger = Logger.getLogger(for: "AnalyticsTracker")
    }
    
    /// Track an API usage event
    public func trackEvent(event: ApiUsageEvent) throws {
        // Add event to tracking
        self.events.append(event)
        
        // Update statistics
        self.stats.update(event: event)
        
        // Maintain event history size
        if self.events.size > self.maxEventHistory {
            let excess = self.events.size - Int(self.maxEventHistory)
            self.events = Array(self.events[excess...])
        }
        
        // Log the event if detailed logging is enabled
        if event.isAIGenerated {
            self.logger.info("AI-Generated API Call: \(event.operation) on \(event.entity), Duration: \(event.duration), Success: \(event.success)")
        } else {
            self.logger.debug("Manual API Call: \(event.operation) on \(event.entity), Duration: \(event.duration), Success: \(event.success)")
        }
        
        // Persist to storage if enabled
        if self.persistenceEnabled {
            try self.persistEvent(event: event)
        }
    }
    
    /// Get overall statistics
    public func getStats() -> ApiUsageStats {
        return self.stats
    }
    
    /// Get statistics for a specific time range
    public func getStatsByTimeRange(start: DateTime, end: DateTime) -> ApiUsageStats {
        let filteredEvents = self.events.filter { event in
            event.timestamp >= start && event.timestamp <= end
        }
        
        let temporalStats = ApiUsageStats()
        for event in filteredEvents {
            temporalStats.update(event: event)
        }
        
        return temporalStats
    }
    
    /// Get statistics for a specific entity
    public func getStatsByEntity(entity: String) -> ApiUsageStats {
        let filteredEvents = self.events.filter { event in
            event.entity.lowercased() == entity.lowercased()
        }
        
        let entityStats = ApiUsageStats()
        for event in filteredEvents {
            entityStats.update(event: event)
        }
        
        return entityStats
    }
    
    /// Get statistics for a specific operation
    public func getStatsByOperation(operation: String) -> ApiUsageStats {
        let filteredEvents = self.events.filter { event in
            event.operation.lowercased() == operation.lowercased()
        }
        
        let operationStats = ApiUsageStats()
        for event in filteredEvents {
            operationStats.update(event: event)
        }
        
        return operationStats
    }
    
    /// Get statistics for a specific AI tool
    public func getStatsByAiTool(aiTool: String) -> ApiUsageStats {
        let filteredEvents = self.events.filter { event in
            event.clientInfo.aiToolUsed?.lowercased() == aiTool.lowercased()
        }
        
        let toolStats = ApiUsageStats()
        for event in filteredEvents {
            toolStats.update(event: event)
        }
        
        return toolStats
    }
    
    /// Get top operations by usage count
    public func getTopOperations(limit: Int32) -> HashMap<String, Int64> {
        var operationCounts: HashMap<String, Int64> = HashMap<String, Int64>()
        
        for event in self.events {
            let count = operationCounts[event.operation] ?? 0
            operationCounts[event.operation] = count + 1
        }
        
        // Sort by count descending and take top 'limit' operations
        let sortedOperations = operationCounts.entries()
            .sorted { entry1, entry2 in entry1.value > entry2.value }
        
        let topOperations = HashMap<String, Int64>()
        for (i, entry) in sortedOperations.enumerate() {
            if Int32(i) >= limit {
                break
            }
            topOperations[entry.key] = entry.value
        }
        
        return topOperations
    }
    
    /// Get top entities by usage count
    public func getTopEntities(limit: Int32) -> HashMap<String, Int64> {
        var entityCounts: HashMap<String, Int64> = HashMap<String, Int64>()
        
        for event in self.events {
            let count = entityCounts[event.entity] ?? 0
            entityCounts[event.entity] = count + 1
        }
        
        // Sort by count descending and take top 'limit' entities
        let sortedEntities = entityCounts.entries()
            .sorted { entry1, entry2 in entry1.value > entry2.value }
        
        let topEntities = HashMap<String, Int64>()
        for (i, entry) in sortedEntities.enumerate() {
            if Int32(i) >= limit {
                break
            }
            topEntities[entry.key] = entry.value
        }
        
        return topEntities
    }
    
    /// Get top errors by occurrence count
    public func getTopErrors(limit: Int32) -> HashMap<String, Int64> {
        var errorCounts: HashMap<String, Int64> = HashMap<String, Int64>()
        
        let errorEvents = self.events.filter { event in event.error != None }
        
        for event in errorEvents {
            if let error = event.error {
                let count = errorCounts[error] ?? 0
                errorCounts[error] = count + 1
            }
        }
        
        // Sort by count descending and take top 'limit' errors
        let sortedErrors = errorCounts.entries()
            .sorted { entry1, entry2 in entry1.value > entry2.value }
        
        let topErrors = HashMap<String, Int64>()
        for (i, entry) in sortedErrors.enumerate() {
            if Int32(i) >= limit {
                break
            }
            topErrors[entry.key] = entry.value
        }
        
        return topErrors
    }
    
    /// Get top AI tools by usage
    public func getTopAiTools(limit: Int32) -> HashMap<String, Int64> {
        var aiToolCounts: HashMap<String, Int64> = HashMap<String, Int64>()
        
        let aiEvents = self.events.filter { event in event.clientInfo.aiToolUsed != None }
        
        for event in aiEvents {
            if let aiTool = event.clientInfo.aiToolUsed {
                let count = aiToolCounts[aiTool] ?? 0
                aiToolCounts[aiTool] = count + 1
            }
        }
        
        // Sort by count descending and take top 'limit' tools
        let sortedTools = aiToolCounts.entries()
            .sorted { entry1, entry2 in entry1.value > entry2.value }
        
        let topTools = HashMap<String, Int64>()
        for (i, entry) in sortedTools.enumerate() {
            if Int32(i) >= limit {
                break
            }
            topTools[entry.key] = entry.value
        }
        
        return topTools
    }
    
    /// Export analytics in specified format
    public func exportAnalytics(format: ExportFormat) throws -> String {
        switch format {
            case .JSON:
                return self.exportAnalyticsAsJson()
            case .CSV:
                return self.exportAnalyticsAsCsv()
            case .Text:
                return self.exportAnalyticsAsText()
            case .Custom(let formatName):
                self.logger.warn("Custom export format not implemented: \(formatName), defaulting to JSON")
                return self.exportAnalyticsAsJson()
        }
    }
    
    /// Reset statistics
    public func resetStats() throws {
        self.events = []
        self.stats = ApiUsageStats()
        self.logger.info("Analytics statistics reset")
    }
    
    // MARK: - Export Methods
    
    /// Export analytics as JSON
    private func exportAnalyticsAsJson() -> String {
        let analyticsReport = JsonObject()
        
        // Add summary statistics
        let summary = JsonObject()
        summary.set(key: "totalEvents", value: JsonValue(Double(self.stats.totalEvents)))
        summary.set(key: "successfulEvents", value: JsonValue(Double(self.stats.successfulEvents)))
        summary.set(key: "failedEvents", value: JsonValue(Double(self.stats.failedEvents)))
        summary.set(key: "aiGeneratedCalls", value: JsonValue(Double(self.stats.aiGeneratedCalls)))
        summary.set(key: "manualCalls", value: JsonValue(Double(self.stats.manualCalls)))
        summary.set(key: "successRate", value: JsonValue(self.stats.getSuccessRate()))
        summary.set(key: "aiAdoptionRate", value: JsonValue(self.stats.getAiAdoptionRate()))
        
        if let minDuration = self.stats.durationStats.min {
            summary.set(key: "minDurationMs", value: JsonValue(Double(minDuration.milliseconds)))
        }
        
        if let maxDuration = self.stats.durationStats.max {
            summary.set(key: "maxDurationMs", value: JsonValue(Double(maxDuration.milliseconds)))
        }
        
        summary.set(key: "avgDurationMs", value: JsonValue(Double(self.stats.getAverageDuration().milliseconds)))
        analyticsReport.set(key: "summary", value: JsonValue(summary))
        
        // Add operation breakdown
        let opsBreakdown = JsonObject()
        for (op, count) in self.stats.operationCounts {
            opsBreakdown.set(key: op, value: JsonValue(Double(count)))
        }
        analyticsReport.set(key: "operationBreakdown", value: JsonValue(opsBreakdown))
        
        // Add entity breakdown
        let entityBreakdown = JsonObject()
        for (entity, count) in self.stats.entityCounts {
            entityBreakdown.set(key: entity, value: JsonValue(Double(count)))
        }
        analyticsReport.set(key: "entityBreakdown", value: JsonValue(entityBreakdown))
        
        // Add error breakdown
        let errorBreakdown = JsonObject()
        for (error, count) in self.stats.errorStats {
            errorBreakdown.set(key: error, value: JsonValue(Double(count)))
        }
        analyticsReport.set(key: "errorBreakdown", value: JsonValue(errorBreakdown))
        
        // Add AI tool breakdown
        let aiToolBreakdown = JsonObject()
        for (tool, count) in self.stats.aiToolStats {
            aiToolBreakdown.set(key: tool, value: JsonValue(Double(count)))
        }
        analyticsReport.set(key: "aiToolBreakdown", value: JsonValue(aiToolBreakdown))
        
        // Add performance by entity
        let performanceByEntity = JsonObject()
        for (entity, durationStats) in self.stats.performanceByEntity {
            let entityPerf = JsonObject()
            if let minDur = durationStats.min {
                entityPerf.set(key: "minDurationMs", value: JsonValue(Double(minDur.milliseconds)))
            }
            if let maxDur = durationStats.max {
                entityPerf.set(key: "maxDurationMs", value: JsonValue(Double(maxDur.milliseconds)))
            }
            entityPerf.set(key: "avgDurationMs", value: JsonValue(Double(durationStats.getAverage().milliseconds)))
            entityPerf.set(key: "callCount", value: JsonValue(Double(durationStats.count)))
            performanceByEntity.set(key: entity, value: JsonValue(entityPerf))
        }
        analyticsReport.set(key: "performanceByEntity", value: JsonValue(performanceByEntity))
        
        // Add complexity distribution
        let complexityDist = JsonObject()
        for (complexity, count) in self.stats.complexityDistribution {
            complexityDist.set(key: complexity, value: JsonValue(Double(count)))
        }
        analyticsReport.set(key: "complexityDistribution", value: JsonValue(complexityDist))
        
        // Add timestamp
        analyticsReport.set(key: "timestamp", value: JsonValue(DateTime.now().toString()))
        
        return analyticsReport.toString(prettyPrint: true)
    }
    
    /// Export analytics as CSV
    private func exportAnalyticsAsCsv() -> String {
        var csv = "Metric,Value\n"
        csv += "Total Events,\(self.stats.totalEvents)\n"
        csv += "Successful Events,\(self.stats.successfulEvents)\n"
        csv += "Failed Events,\(self.stats.failedEvents)\n"
        csv += "AI Generated Calls,\(self.stats.aiGeneratedCalls)\n"
        csv += "Manual Calls,\(self.stats.manualCalls)\n"
        csv += "Success Rate (%),\(self.stats.getSuccessRate())\n"
        csv += "AI Adoption Rate (%),\(self.stats.getAiAdoptionRate())\n"
        csv += "Failure Rate (%),\(self.stats.getFailureRate())\n"
        csv += "Average Duration (ms),\(self.stats.getAverageDuration().milliseconds)\n"
        
        if let minDur = self.stats.durationStats.min {
            csv += "Minimum Duration (ms),\(minDur.milliseconds)\n"
        }
        
        if let maxDur = self.stats.durationStats.max {
            csv += "Maximum Duration (ms),\(maxDur.milliseconds)\n"
        }
        
        csv += "\nOperation Counts:\n"
        csv += "Operation,Count\n"
        for (op, count) in self.stats.operationCounts {
            csv += "\(op),\(count)\n"
        }
        
        csv += "\nEntity Counts:\n"
        csv += "Entity,Count\n"
        for (entity, count) in self.stats.entityCounts {
            csv += "\(entity),\(count)\n"
        }
        
        csv += "\nError Counts:\n"
        csv += "Error,Count\n"
        for (error, count) in self.stats.errorStats {
            csv += "\(error),\(count)\n"
        }
        
        csv += "\nAI Tool Usage:\n"
        csv += "Tool,Count\n"
        for (tool, count) in self.stats.aiToolStats {
            csv += "\(tool),\(count)\n"
        }
        
        csv += "\nComplexity Distribution:\n"
        csv += "Complexity,Count\n"
        for (complexity, count) in self.stats.complexityDistribution {
            csv += "\(complexity),\(count)\n"
        }
        
        return csv
    }
    
    /// Export analytics as text
    private func exportAnalyticsAsText() -> String {
        var text = "UMI-ORM API Usage Analytics Report\n"
        text += "===================================\n"
        text += "Generated: \(DateTime.now())\n\n"
        
        text += "Summary:\n"
        text += "--------\n"
        text += "Total Events: \(self.stats.totalEvents)\n"
        text += "Successful Events: \(self.stats.successfulEvents)\n"
        text += "Failed Events: \(self.stats.failedEvents)\n"
        text += "AI Generated Calls: \(self.stats.aiGeneratedCalls)\n"
        text += "Manual Calls: \(self.stats.manualCalls)\n"
        text += "Success Rate: \(self.stats.getSuccessRate())%\n"
        text += "AI Adoption Rate: \(self.stats.getAiAdoptionRate())%\n"
        text += "Average Duration: \(self.stats.getAverageDuration())\n"
        
        if let minDur = self.stats.durationStats.min {
            text += "Minimum Duration: \(minDur)\n"
        }
        
        if let maxDur = self.stats.durationStats.max {
            text += "Maximum Duration: \(maxDur)\n"
        }
        
        text += "\nTop Operations:\n"
        text += "---------------\n"
        let topOps = self.getTopOperations(limit: 10)
        for (op, count) in topOps {
            text += "  \(op): \(count)\n"
        }
        
        text += "\nTop Entities:\n"
        text += "-------------\n"
        let topEntities = self.getTopEntities(limit: 10)
        for (entity, count) in topEntities {
            text += "  \(entity): \(count)\n"
        }
        
        text += "\nTop Errors:\n"
        text += "-----------\n"
        let topErrors = self.getTopErrors(limit: 10)
        for (error, count) in topErrors {
            text += "  \(error): \(count)\n"
        }
        
        text += "\nAI Tool Usage:\n"
        text += "--------------\n"
        let topTools = self.getTopAiTools(limit: 10)
        for (tool, count) in topTools {
            text += "  \(tool): \(count)\n"
        }
        
        text += "\nComplexity Distribution:\n"
        text += "-------------------------\n"
        for (complexity, count) in self.stats.complexityDistribution {
            text += "  \(complexity): \(count)\n"
        }
        
        return text
    }
    
    // MARK: - Private Helper Methods
    
    /// Persist event to storage
    private func persistEvent(event: ApiUsageEvent) throws {
        if let path = self.persistencePath {
            // In a real implementation, this would save the event to a persistent storage
            // like a database or file system
            self.logger.debug("Persisting event to \(path) - implementation not shown for brevity")
        }
    }
    
    /// Generate a session ID
    private func generateSessionId() -> String {
        return "session_" + String(Int64.random(in: 0...Int64.max), radix: 36)
    }
}

/// Export Format
public enum ExportFormat {
    case JSON
    case CSV
    case XML
    case HTML
    case Text
    case Custom(formatName: String)
}

/// AI Code Generation Metrics
public class AiCodeGenerationMetrics {
    public var totalRequests: Int64 = 0
    public var successfulGenerations: Int64 = 0
    public var failedGenerations: Int64 = 0
    public var averageQualityScore: Double = 0.0
    public var compilationSuccessRate: Double = 0.0
    public var runtimeSuccessRate: Double = 0.0
    public var adoptionRate: Double = 0.0
    public var improvementOverBaseline: Double = 0.0
    public var timestamp: DateTime = DateTime.now()
    
    public init() {}
    
    /// Calculate overall quality score
    public func getOverallQualityScore() -> Double {
        let generationQuality = self.successfulGenerations > 0 ? 
            Double(self.successfulGenerations) / Double(self.totalRequests) * 50.0 : 0.0
            
        let compilationQuality = self.compilationSuccessRate * 0.3
        let runtimeQuality = self.runtimeSuccessRate * 0.2
        
        return generationQuality + compilationQuality + runtimeQuality
    }
    
    /// Get success rate
    public func getSuccessRate() -> Double {
        if self.totalRequests == 0 {
            return 0.0
        }
        return Double(self.successfulGenerations) / Double(self.totalRequests) * 100.0
    }
    
    /// Get failure rate
    public func getFailureRate() -> Double {
        if self.totalRequests == 0 {
            return 0.0
        }
        return Double(self.failedGenerations) / Double(self.totalRequests) * 100.0
    }
}

/// Analytics Utilities
public class AnalyticsUtils {
    /// Convert any value to JSON value for serialization
    public static func anyToJson(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(str)
            case let int as Int64:
                return JsonValue(Double(int))
            case let int32 as Int32:
                return JsonValue(Double(int32))
            case let double as Double:
                return JsonValue(double)
            case let float as Float:
                return JsonValue(Double(float))
            case let bool as Bool:
                return JsonValue(bool)
            case let date as DateTime:
                return JsonValue(date.toString())
            case let jsonObj as JsonObject:
                return JsonValue(jsonObj)
            case let jsonArray as JsonArray:
                return JsonValue(jsonArray)
            default:
                return JsonValue(String(describing: value))
        }
    }
    
    /// Format duration for display
    public static func formatDuration(duration: Duration) -> String {
        if duration.milliseconds < 1000 {
            return "\(duration.milliseconds)ms"
        } else if duration.seconds < 60 {
            return "\(duration.seconds)s"
        } else {
            return "\(Int32(duration.minutes))m\(Int32(duration.seconds % 60))s"
        }
    }
    
    /// Calculate percentile from array of durations
    public static func calculatePercentile(durations: Array<Duration>, percentile: Double) -> Duration {
        if durations.isEmpty {
            return Duration.zero
        }
        
        let sorted = durations.sorted { $0.nanoseconds < $1.nanoseconds }
        let index = Int(Double(sorted.size) * percentile / 100.0)
        let clampedIndex = max(0, min(index, sorted.size - 1))
        return sorted[clampedIndex]
    }
    
    /// Detect if code was AI-generated based on patterns
    public static func isAIGeneratedCode(code: String) -> Bool {
        // In a real implementation, this would use more sophisticated heuristics
        // such as analyzing code structure, comments, variable naming patterns, etc.
        
        let aiIndicators = [
            "generated by", "automatically generated", "DO NOT MODIFY", 
            "autogenerated", "auto-generated", "machine generated"
        ]
        
        for indicator in aiIndicators {
            if code.lowercased().contains(indicator.lowercased()) {
                return true
            }
        }
        
        // Check for specific API usage patterns that might be common in AI-generated code
        // This is simplified for demonstration
        return false
    }
}

/// Analytics Configuration
public class AnalyticsConfiguration {
    public var enabled: Bool
    public var collectionInterval: Duration
    public var maxRetainDays: Int32
    public var enableRealtimeTracking: Bool
    public var enablePerformanceTracking: Bool
    public var enableErrorTracking: Bool
    public var enableAIDetection: Bool
    public var aiDetectionThreshold: Double  // Confidence threshold for AI detection
    public var exportPath: String?
    public var enableRemoteSync: Bool
    public var remoteSyncUrl: String?
    public var syncInterval: Duration
    public var sensitiveDataMasking: Bool
    
    public init(
        enabled: Bool = true,
        collectionInterval: Duration = Duration.seconds(30),
        maxRetainDays: Int32 = 90,
        enableRealtimeTracking: Bool = true,
        enablePerformanceTracking: Bool = true,
        enableErrorTracking: Bool = true,
        enableAIDetection: Bool = true,
        aiDetectionThreshold: Double = 0.7,  // 70% confidence threshold
        exportPath: String? = "./analytics/",
        enableRemoteSync: Bool = false,
        remoteSyncUrl: String? = None,
        syncInterval: Duration = Duration.minutes(5),
        sensitiveDataMasking: Bool = true
    ) {
        self.enabled = enabled
        self.collectionInterval = collectionInterval
        self.maxRetainDays = maxRetainDays
        self.enableRealtimeTracking = enableRealtimeTracking
        self.enablePerformanceTracking = enablePerformanceTracking
        self.enableErrorTracking = enableErrorTracking
        self.enableAIDetection = enableAIDetection
        self.aiDetectionThreshold = aiDetectionThreshold
        self.exportPath = exportPath
        self.enableRemoteSync = enableRemoteSync
        self.remoteSyncUrl = remoteSyncUrl
        self.syncInterval = syncInterval
        self.sensitiveDataMasking = sensitiveDataMasking
    }
}

/// Analytics Service
public class AnalyticsService {
    private var tracker: AnalyticsTracker
    private var config: AnalyticsConfiguration
    private var logger: Logger
    private var running: Bool = false
    private var collectionThread: Thread?
    private var aiDetector: AICodeDetector
    
    public init(
        tracker: AnalyticsTracker = AnalyticsTrackerImpl(),
        config: AnalyticsConfiguration = AnalyticsConfiguration()
    ) {
        self.tracker = tracker
        self.config = config
        self.logger = Logger.getLogger(for: "AnalyticsService")
        self.aiDetector = AICodeDetector(threshold: config.aiDetectionThreshold)
    }
    
    /// Start the analytics service
    public func start() {
        if self.running {
            return
        }
        
        self.running = true
        self.collectionThread = Thread() {
            self.collectionLoop()
        }
        self.collectionThread?.start()
        
        self.logger.info("Analytics service started")
    }
    
    /// Stop the analytics service
    public func stop() {
        self.running = false
        if let thread = self.collectionThread {
            thread.join(timeout: Duration.seconds(5))
        }
        
        self.logger.info("Analytics service stopped")
    }
    
    /// Track an API usage event
    public func track(event: ApiUsageEvent) throws {
        if self.config.enabled {
            try self.tracker.trackEvent(event: event)
        }
    }
    
    /// Get analytics statistics
    public func getStats() -> ApiUsageStats {
        return self.tracker.getStats()
    }
    
    /// Get AI generation metrics
    public func getAIGenerationMetrics() -> AiCodeGenerationMetrics {
        let stats = self.getStats()
        
        let metrics = AiCodeGenerationMetrics()
        metrics.totalRequests = stats.totalEvents
        metrics.successfulGenerations = stats.aiGeneratedCalls
        metrics.failedGenerations = stats.failedEvents
        metrics.adoptionRate = stats.getAiAdoptionRate()
        
        // Calculate other metrics based on the available data
        if stats.totalEvents > 0 {
            metrics.averageQualityScore = calculateEstimatedQualityScore(stats: stats)
        }
        
        return metrics
    }
    
    /// Export analytics data
    public func export(format: ExportFormat = .JSON) throws -> String {
        return try self.tracker.exportAnalytics(format: format)
    }
    
    /// Collection loop running in background thread
    private func collectionLoop() {
        while self.running {
            // Perform any periodic analytics tasks
            // For now, there are no periodic tasks in this simplified implementation
            
            Thread.sleep(self.config.collectionInterval)
        }
    }
    
    /// Calculate estimated quality score based on available stats
    private func calculateEstimatedQualityScore(stats: ApiUsageStats) -> Double {
        // This is a simplified estimation
        // In a real implementation, this would use more sophisticated metrics
        var score: Double = 0.0
        
        // Success rate contributes positively
        score += stats.getSuccessRate() * 0.5
        
        // Low error rate contributes positively  
        let errorRate = stats.getFailureRate()
        score += (100.0 - errorRate) * 0.3
        
        // Good performance contributes positively
        let avgDuration = stats.getAverageDuration().milliseconds
        if avgDuration < 100 {  // Under 100ms is excellent
            score += 20.0
        } else if avgDuration < 200 {  // Under 200ms is good
            score += 10.0
        } else if avgDuration < 500 {  // Under 500ms is acceptable
            score += 5.0
        }
        
        return min(100.0, score)  // Cap at 100
    }
}

/// AI Code Detector
public class AICodeDetector {
    private let threshold: Double
    
    public init(threshold: Double = 0.7) {  // Default 70% confidence threshold
        self.threshold = threshold
    }
    
    /// Detect if the usage reflects AI-generated code
    public func detectAIGeneratedUsage(
        operation: String,
        parameters: HashMap<String, Any>,
        userAgent: String
    ) -> Double -> Double {  // Return confidence level 0.0-1.0
        var confidence: Double = 0.0
        
        // Check for patterns that suggest AI usage
        if self.isAIPattern(operation: operation) {
            confidence += 0.3
        }
        
        if self.hasAIPatternParameters(parameters: parameters) {
            confidence += 0.3
        }
        
        if self.hasAIPatternUserAgent(userAgent: userAgent) {
            confidence += 0.4
        }
        
        return min(1.0, confidence)  // Cap at 1.0 (100%)
    }
    
    /// Check if operation follows AI usage patterns
    private func isAIPattern(operation: String) -> Bool {
        // AI often generates more repetitive patterns than humans
        // This is a simplified implementation
        let commonAIOperations = [
            "create", "get", "update", "delete", "find", 
            "select", "insert", "upsert", "patch"
        ]
        return commonAIOperations.contains { op in operation.lowercased().contains(op) }
    }
    
    /// Check if parameters follow AI usage patterns
    private func hasAIPatternParameters(parameters: HashMap<String, Any>) -> Bool {
        // AI-generated code often uses more standardized naming and structure
        // This is a simplified check
        return parameters.size > 0
    }
    
    /// Check if user agent suggests AI tool
    private func hasAIPatternUserAgent(userAgent: String) -> Bool {
        let aiUserAgents = [
            "chatgpt", "copilot", "github-copilot", "openai", 
            "codex", "cohere", "anthropic", "claude", "bard", 
            "ai-agent", "code-generator"
        ]
        
        for aiAgent in aiUserAgents {
            if userAgent.lowercased().contains(aiAgent) {
                return true
            }
        }
        
        return false
    }
}

/// Alert statistics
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
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getLastAlertTimeAgo() -> Duration? {
        if let lastTime = self.lastAlertTime {
            return DateTime.now().timeIntervalSince(lastTime)
        }
        return None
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
            case .notificationFailed(let destination, let error):
                return "Failed to send notification to \(destination): \(error)"
            case .configError(let message):
                return "Alert configuration error: \(message)"
        }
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

/// Check if alert is subject to cooldown period
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
    }
    return false
}

/// Update statistics when a new alert is created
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
